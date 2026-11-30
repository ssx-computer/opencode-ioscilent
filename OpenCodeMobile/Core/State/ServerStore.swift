//
//  ServerStore.swift
//  OpenCodeMobile
//

import Foundation
import Combine

@MainActor
final class ServerStore: ObservableObject {
    @Published private(set) var servers: [ServerConfig] = []
    @Published var activeID: UUID?

    private let defaults = UserDefaults.standard
    private let serversKey = "servers.v1"
    private let activeKey = "servers.active"

    init() {
        load()
    }

    var active: ServerConfig? {
        guard let activeID else { return nil }
        return servers.first { $0.id == activeID }
    }

    func password(for server: ServerConfig) -> String {
        Keychain.value(for: server.id.uuidString) ?? ""
    }

    @discardableResult
    func add(name: String, baseURL: String, directory: String, password: String) -> ServerConfig {
        let existing = servers.first { $0.baseURL == baseURL && $0.directory == directory }
        var config = existing ?? ServerConfig(name: name, baseURL: baseURL, directory: directory)
        if !name.trimmingCharacters(in: .whitespaces).isEmpty { config.name = name }
        config.lastConnected = Date()
        if let index = servers.firstIndex(where: { $0.id == config.id }) {
            servers[index] = config
        } else {
            servers.append(config)
        }
        Keychain.set(password, for: config.id.uuidString)
        activeID = config.id
        persist()
        return config
    }

    func update(_ server: ServerConfig, password: String?) {
        guard let index = servers.firstIndex(where: { $0.id == server.id }) else { return }
        servers[index] = server
        if let password { Keychain.set(password, for: server.id.uuidString) }
        persist()
    }

    func touch(_ server: ServerConfig) {
        guard let index = servers.firstIndex(where: { $0.id == server.id }) else { return }
        servers[index].lastConnected = Date()
        persist()
    }

    func remove(_ server: ServerConfig) {
        servers.removeAll { $0.id == server.id }
        Keychain.delete(server.id.uuidString)
        if activeID == server.id { activeID = servers.first?.id }
        persist()
    }

    func activate(_ server: ServerConfig) {
        activeID = server.id
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(servers) {
            defaults.set(data, forKey: serversKey)
        }
        if let activeID {
            defaults.set(activeID.uuidString, forKey: activeKey)
        } else {
            defaults.removeObject(forKey: activeKey)
        }
    }

    private func load() {
        if let data = defaults.data(forKey: serversKey),
           let decoded = try? JSONDecoder().decode([ServerConfig].self, from: data) {
            servers = decoded
        }
        if let raw = defaults.string(forKey: activeKey), let uuid = UUID(uuidString: raw) {
            activeID = uuid
        } else {
            activeID = servers.first?.id
        }
    }
}
