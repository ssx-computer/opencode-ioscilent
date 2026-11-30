//
//  SessionListStore.swift
//  OpenCodeMobile
//

import Combine
import Foundation

@MainActor
final class SessionListStore: ObservableObject {
    @Published private(set) var sessions: [Session] = []
    @Published private(set) var running: Set<String> = []
    @Published private(set) var isLoading = false
    @Published private(set) var isLoadingMore = false
    @Published var searchText: String = ""
    @Published var showArchived: Bool = false {
        didSet { reloadSoon(immediate: true) }
    }
    @Published var errorMessage: String?

    private let client: APIClient
    private let hub: EventHub
    private var nextCursor: String?
    private var token: UUID?
    private var reloadTask: Task<Void, Never>?
    private var searchTask: Task<Void, Never>?
    private var hasLoaded = false

    init(client: APIClient, hub: EventHub) {
        self.client = client
        self.hub = hub
        token = hub.subscribe { [weak self] event in
            self?.handle(event)
        }
    }

    /// 断开服务器时释放订阅，避免旧的列表继续响应事件。
    func dispose() {
        reloadTask?.cancel()
        searchTask?.cancel()
        hub.unsubscribe(token)
        token = nil
    }

    var isEmpty: Bool { sessions.isEmpty && hasLoaded && !isLoading }

    // MARK: 加载

    func loadIfNeeded() async {
        guard !hasLoaded else { return }
        await load(reset: true)
    }

    func load(reset: Bool, silent: Bool = false) async {
        if reset && !silent {
            isLoading = sessions.isEmpty
        }

        do {
            let response: SessionsResponse
            if reset {
                response = try await client.sessions(
                    limit: 40,
                    search: searchText.isEmpty ? nil : searchText,
                    archived: showArchived
                )
                nextCursor = response.cursor?.next
                sessions = response.data
                hasLoaded = true
                updateRunning(from: response.data)
            } else {
                guard let cursor = nextCursor else { return }
                response = try await client.sessions(
                    limit: 40,
                    search: searchText.isEmpty ? nil : searchText,
                    archived: showArchived,
                    cursor: cursor
                )
                nextCursor = response.cursor?.next
                let known = Set(sessions.map(\.id))
                sessions.append(contentsOf: response.data.filter { !known.contains($0.id) })
            }
            errorMessage = nil
        } catch {
            if !silent { errorMessage = error.localizedDescription }
        }
        isLoading = false
    }

    func loadMore(current: Session) async {
        guard current.id == sessions.last?.id else { return }
        await load(reset: false)
    }

    func scheduleSearch() {
        searchTask?.cancel()
        searchTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 320_000_000)
            guard let self, !Task.isCancelled else { return }
            await self.load(reset: true, silent: true)
        }
    }

    private func reloadSoon(immediate: Bool = false) {
        reloadTask?.cancel()
        reloadTask = Task { [weak self] in
            if !immediate {
                try? await Task.sleep(nanoseconds: 400_000_000)
            }
            guard let self, !Task.isCancelled else { return }
            await self.load(reset: true, silent: true)
        }
    }

    // MARK: 变更

    @discardableResult
    func createSession() async -> Session? {
        do {
            let session = try await client.createSession()
            sessions.insert(session, at: 0)
            return session
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

    func rename(_ session: Session, title: String) async {
        do {
            try await client.updateSession(session.id, title: title)
            if let index = sessions.firstIndex(where: { $0.id == session.id }) {
                sessions[index].title = title
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func setArchived(_ session: Session, archived: Bool) async {
        do {
            try await client.updateSession(session.id, archived: archived)
            sessions.removeAll { $0.id == session.id }
            reloadSoon(immediate: true)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func delete(_ session: Session) async {
        do {
            try await client.deleteSession(session.id)
            sessions.removeAll { $0.id == session.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: 事件

    private func handle(_ event: ServerEvent) {
        switch event.type {
        case EventType.connected:
            reloadSoon(immediate: true)
        case EventType.status, EventType.executionStarted, EventType.executionFinished,
             EventType.executionFailed, EventType.executionInterrupted, EventType.idle:
            if let payload = event.payload(StatusEventPayload.self) {
                if event.type == EventType.status {
                    if payload.status.type == "idle" {
                        running.remove(payload.sessionID)
                    } else {
                        running.insert(payload.sessionID)
                    }
                } else if event.type == EventType.executionStarted {
                    running.insert(payload.sessionID)
                } else {
                    running.remove(payload.sessionID)
                }
            } else if let payload = event.payload(SessionRefPayload.self) {
                running.remove(payload.sessionID)
            }
            reloadSoon()
        case "session.created", "session.renamed", "session.deleted", "session.archived", "session.unarchived":
            reloadSoon()
        case "session.model.selected", "session.agent.selected":
            reloadSoon()
        default:
            break
        }
    }

    private func updateRunning(from list: [Session]) {
        for session in list where session.isRunning {
            running.insert(session.id)
        }
    }
}
