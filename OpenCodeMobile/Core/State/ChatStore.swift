//
//  ChatStore.swift
//  OpenCodeMobile
//
//  一个会话的完整状态机：
//  · 持久状态（消息、会话、权限）始终以 REST 为准，事件只触发「去抖刷新」
//  · 易失增量（text/reasoning delta）直接拼进 liveBuffer，实现逐字输出
//  · 会话忙碌时额外做 3s 轮询兜底，避免 SSR 断流造成界面卡住
//

import Combine
import Foundation

struct PendingPrompt: Identifiable, Equatable {
    let id: String
    let text: String
    let attachments: [String]
}

@MainActor
final class ChatStore: ObservableObject {
    let sessionID: String

    @Published private(set) var session: Session?
    @Published private(set) var messages: [ChatMessage] = []
    @Published private(set) var status: SessionStatus = .idle
    @Published private(set) var permissions: [PermissionRequest] = []
    @Published private(set) var isLoading = true
    @Published private(set) var isLoadingOlder = false
    @Published private(set) var hasOlder = false
    @Published private(set) var isSending = false
    @Published private(set) var isCompacting = false
    @Published var errorMessage: String?
    @Published var pendingPrompt: PendingPrompt?

    /// assistantMessageID -> 当前正在流式的文本
    @Published private(set) var liveText: [String: String] = [:]
    @Published private(set) var liveReasoning: [String: String] = [:]

    private let client: APIClient
    private let hub: EventHub
    private var token: UUID?
    private var cursor: String?
    private var refreshTask: Task<Void, Never>?
    private var pollTask: Task<Void, Never>?
    private var activeRefreshes = 0

    init(sessionID: String, client: APIClient, hub: EventHub) {
        self.sessionID = sessionID
        self.client = client
        self.hub = hub
    }

    var api: APIClient { client }

    var isBusy: Bool { status.isBusy }

    var streamingMessageID: String? {
        liveText.keys.first
    }

    // MARK: 生命周期

    func start() async {
        guard token == nil else { return }
        token = hub.subscribe { [weak self] event in
            self?.handle(event)
        }
        await refresh(force: true)
        await refreshPermissions()
        startPolling()
    }

    func stop() {
        refreshTask?.cancel()
        pollTask?.cancel()
        hub.unsubscribe(token)
        token = nil
    }

    // MARK: 拉取

    func refresh(force: Bool = false) async {
        if activeRefreshes > 2 && !force { return }
        activeRefreshes += 1
        defer { activeRefreshes -= 1 }

        do {
            async let sessionTask = client.session(sessionID)
            async let messagesTask = client.messages(sessionID, limit: 100, order: "desc")
            let (freshSession, page) = try await (sessionTask, messagesTask)

            session = freshSession
            let ordered = page.data.sorted { $0.created < $1.created }
            messages = ordered
            if cursor == nil {
                cursor = page.cursor?.next
                hasOlder = page.cursor?.next != nil
            }
            reconcile()
            inferStatusIfNeeded()
            clearPendingIfDelivered()
            errorMessage = nil
        } catch let error as APIError {
            errorMessage = error.localizedDescription
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func loadOlder() async {
        guard let cursor, !isLoadingOlder else { return }
        isLoadingOlder = true
        defer { isLoadingOlder = false }
        do {
            let page = try await client.messages(sessionID, limit: 100, cursor: cursor)
            let ordered = page.data.sorted { $0.created < $1.created }
            let known = Set(messages.map(\.id))
            messages = ordered.filter { !known.contains($0.id) } + messages
            self.cursor = page.cursor?.next
            hasOlder = page.cursor?.next != nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func scheduleRefresh(after delay: Double = 0.25) {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            await self.refresh(force: true)
        }
    }

    // MARK: 发送

    @discardableResult
    func send(text: String, files: [PromptFileInput] = [], agent: String? = nil) async -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !files.isEmpty else { return false }
        isSending = true
        let pending = PendingPrompt(
            id: UUID().uuidString,
            text: trimmed,
            attachments: files.compactMap { $0.name }
        )
        pendingPrompt = pending

        do {
            try await client.sendPrompt(
                sessionID,
                text: trimmed,
                files: files,
                agents: agent.map { [$0] },
                delivery: nil
            )
            isSending = false
            status = .busy
            startPolling()
            scheduleRefresh(after: 0.2)
            return true
        } catch {
            isSending = false
            pendingPrompt = nil
            errorMessage = error.localizedDescription
            return false
        }
    }

    @discardableResult
    func runCommand(name: String, arguments: String) async -> Bool {
        isSending = true
        defer { isSending = false }
        do {
            try await client.runCommand(sessionID, name: name, text: arguments)
            status = .busy
            startPolling()
            scheduleRefresh(after: 0.2)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func interrupt() async {
        do {
            try await client.interrupt(sessionID)
            status = .idle
            scheduleRefresh(after: 0.3)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func compact() async {
        isCompacting = true
        defer { isCompacting = false }
        do {
            try await client.compact(sessionID)
            status = .busy
            scheduleRefresh(after: 0.4)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: 会话操作

    func rename(_ title: String) async {
        do {
            try await client.updateSession(sessionID, title: title)
            await refresh(force: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func fork() async -> Session? {
        do {
            return try await client.forkSession(sessionID)
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func setModel(_ model: ModelRef) async {
        do {
            try await client.setModel(sessionID, model: model)
            await refresh(force: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setAgent(_ agent: String) async {
        do {
            try await client.setAgent(sessionID, agent: agent)
            await refresh(force: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func refreshPermissions() async {
        do {
            permissions = try await client.permissions(sessionID)
        } catch {
            // 权限查询失败不打扰用户，下一次刷新会重试。
        }
    }

    func reply(_ request: PermissionRequest, decision: PermissionRequest.Decision) async {
        do {
            try await client.replyPermission(sessionID, requestID: request.id, decision: decision)
            permissions.removeAll { $0.id == request.id }
            scheduleRefresh(after: 0.3)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func diff() async throws -> [FileDiff] {
        try await client.diff(sessionID)
    }

    // MARK: 事件

    private func handle(_ event: ServerEvent) {
        switch event.type {
        case EventType.status:
            guard let payload = event.payload(StatusEventPayload.self), payload.sessionID == sessionID else { return }
            switch payload.status.type {
            case "busy":
                status = .busy
                startPolling()
            case "retry":
                status = .retry(
                    attempt: payload.status.attempt ?? 1,
                    message: payload.status.message ?? "",
                    next: payload.status.next ?? 0
                )
                startPolling()
            default:
                status = .idle
                scheduleRefresh(after: 0.2)
            }

        case EventType.textDelta:
            guard let payload = event.payload(TextDeltaPayload.self), payload.sessionID == sessionID else { return }
            liveText[payload.assistantMessageID, default: ""] += payload.delta
            status = .busy

        case EventType.textEnded:
            guard let payload = event.payload(SessionRefPayload.self), payload.sessionID == sessionID else { return }
            scheduleRefresh()

        case EventType.reasoningDelta:
            guard let payload = event.payload(ReasoningDeltaPayload.self), payload.sessionID == sessionID else { return }
            liveReasoning[payload.assistantMessageID, default: ""] += payload.delta
            status = .busy

        case EventType.reasoningEnded:
            scheduleRefresh()

        case EventType.toolCalled, EventType.toolSuccess, EventType.toolFailed, EventType.contentUpdated:
            scheduleRefresh()

        case EventType.executionStarted:
            status = .busy
            startPolling()

        case EventType.executionFinished, EventType.executionFailed, EventType.executionInterrupted, EventType.idle:
            status = .idle
            scheduleRefresh(after: 0.2)

        case EventType.permissionAsked, EventType.permissionReplied:
            Task { await refreshPermissions() }
            scheduleRefresh(after: 0.3)

        case EventType.usageUpdated:
            if let payload = event.payload(UsageEventPayload.self), payload.sessionID == sessionID {
                if let cost = payload.cost { session?.cost = cost }
                if let tokens = payload.tokens { session?.tokens = tokens }
            }

        case "session.renamed":
            scheduleRefresh(after: 0.3)

        default:
            break
        }
    }

    // MARK: 轮询兜底

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 3_000_000_000)
                guard let self, !Task.isCancelled else { return }
                guard self.status.isBusy else { return }
                await self.refresh()
                await self.refreshPermissions()
            }
        }
    }

    // MARK: 辅助

    private func reconcile() {
        for (messageID, buffer) in liveText {
            guard let assistant = messages.first(where: { $0.id == messageID })?.assistant else { continue }
            let durable = assistant.content.compactMap { part -> String? in
                if case .text(let text) = part { return text }
                return nil
            }.joined()
            if durable.hasSuffix(buffer) || buffer.isEmpty {
                liveText[messageID] = nil
            }
        }
        for (messageID, buffer) in liveReasoning {
            guard let assistant = messages.first(where: { $0.id == messageID })?.assistant else { continue }
            let durable = assistant.content.compactMap { part -> String? in
                if case .reasoning(let text, _) = part { return text }
                return nil
            }.joined()
            if durable.hasSuffix(buffer) || buffer.isEmpty {
                liveReasoning[messageID] = nil
            }
        }
    }

    private func inferStatusIfNeeded() {
        guard !status.isBusy else { return }
        guard let last = messages.last else { return }
        if case .assistant(let assistant) = last {
            if assistant.time.completed == nil {
                status = .busy
                startPolling()
            }
        }
    }

    private func clearPendingIfDelivered() {
        guard let pending = pendingPrompt else { return }
        let delivered = messages.contains { message in
            if case .user(let user) = message {
                return user.text.trimmingCharacters(in: .whitespacesAndNewlines) == pending.text
            }
            return false
        }
        if delivered { pendingPrompt = nil }
    }
}
