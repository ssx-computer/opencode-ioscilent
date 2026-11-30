//
//  AppModel.swift
//  OpenCodeMobile
//

import Foundation
import SwiftUI

enum ConnectionPhase: Equatable {
    case offline
    case connecting
    case online
    case unauthorized
    case failed(String)

    var isOnline: Bool { self == .online }
}

@MainActor
final class AppModel: ObservableObject {
    let theme: ThemeManager
    let toast: ToastCenter
    let servers: ServerStore
    let hub = EventHub()

    @Published private(set) var phase: ConnectionPhase = .offline
    @Published private(set) var serverInfo: ServerInfo?
    @Published private(set) var activeServer: ServerConfig?
    @Published private(set) var sessionList: SessionListStore?
    @Published private(set) var models: [ModelInfo] = []
    @Published private(set) var agents: [AgentInfo] = []
    @Published private(set) var commands: [SlashCommand] = []
    @Published private(set) var streamConnected = false
    @Published var connectionError: String?

    private(set) var client: APIClient?
    private var stream: EventStream?
    private var didBootstrap = false

    init() {
        self.theme = ThemeManager()
        self.toast = ToastCenter()
        self.servers = ServerStore()
    }

    // MARK: 连接

    func bootstrap() async {
        guard !didBootstrap else { return }
        didBootstrap = true
        guard let server = servers.active else { return }
        await connect(server: server, password: servers.password(for: server), persist: false)
    }

    @discardableResult
    func connect(server: ServerConfig, password: String, persist: Bool) async -> Bool {
        guard let urlText = ServerConfig.normalize(server.baseURL) else {
            phase = .failed("服务器地址格式不正确")
            connectionError = "服务器地址格式不正确"
            return false
        }
        var candidate = server
        candidate.baseURL = urlText

        phase = .connecting
        connectionError = nil
        let client = APIClient(config: candidate, password: password)

        do {
            let info = try await client.info()
            self.client = client
            serverInfo = info

            let saved: ServerConfig
            if persist {
                saved = servers.add(
                    name: candidate.name,
                    baseURL: candidate.baseURL,
                    directory: candidate.directory,
                    password: password
                )
            } else {
                servers.activate(candidate)
                servers.touch(candidate)
                saved = candidate
            }

            activeServer = saved
            phase = .online
            theme.notify(.success)

            startStream(client: client)
            sessionList?.dispose()
            let list = SessionListStore(client: client, hub: hub)
            sessionList = list
            await list.load(reset: true)
            await refreshCatalog(client: client)
            return true
        } catch {
            self.client = nil
            stream?.stop()
            stream = nil
            let message = error.localizedDescription
            if let apiError = error as? APIError, apiError.isUnauthorized {
                phase = .unauthorized
            } else {
                phase = .failed(message)
            }
            connectionError = message
            return false
        }
    }

    func retry() async {
        guard let server = activeServer ?? servers.active else { return }
        await connect(server: server, password: servers.password(for: server), persist: false)
    }

    func disconnect() {
        stream?.stop()
        stream = nil
        client = nil
        sessionList?.dispose()
        sessionList = nil
        activeServer = nil
        serverInfo = nil
        phase = .offline
        streamConnected = false
    }

    func forget(_ server: ServerConfig) {
        if activeServer?.id == server.id { disconnect() }
        servers.remove(server)
    }

    // MARK: 目录

    func refreshCatalog(client: APIClient? = nil) async {
        guard let client = client ?? self.client else { return }
        async let modelTask = client.models()
        async let agentTask = client.agents()
        async let commandTask = client.commands()

        if let fetched = try? await modelTask {
            models = fetched.filter { $0.isEnabled }
        }
        if let fetched = try? await agentTask {
            agents = fetched
        }
        if let fetched = try? await commandTask {
            commands = fetched
        }
    }

    var visibleAgents: [AgentInfo] {
        agents.filter(\.isVisible)
    }

    func model(for ref: ModelRef?) -> ModelInfo? {
        guard let ref else { return nil }
        return models.first { $0.modelID == ref.id && $0.providerID == ref.providerID }
    }

    func agent(for id: String?) -> AgentInfo? {
        guard let id else { return nil }
        return agents.first { $0.id == id }
    }

    // MARK: 实时连接

    private func startStream(client: APIClient) {
        stream?.stop()
        let stream = EventStream(client: client)
        stream.onEvent = { [weak self] event in
            guard let self else { return }
            self.hub.publish(event)
            if event.type == EventType.connected {
                self.streamConnected = true
            }
        }
        stream.onStateChange = { [weak self] state in
            guard let self else { return }
            switch state {
            case .connected:
                self.streamConnected = true
            case .failed(let message):
                self.streamConnected = false
                self.connectionError = message
            case .unauthorized:
                self.streamConnected = false
                self.phase = .unauthorized
            case .idle, .connecting:
                self.streamConnected = false
            }
        }
        self.stream = stream
        stream.start()
    }

    func pauseStream() {
        stream?.stop()
        stream = nil
        streamConnected = false
    }

    func resumeStream() {
        guard phase.isOnline, let client, stream == nil else { return }
        startStream(client: client)
    }
}
