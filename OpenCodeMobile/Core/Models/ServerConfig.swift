//
//  ServerConfig.swift
//  OpenCodeMobile
//

import Foundation

/// 一台 opencode 服务。密码不进 UserDefaults，存在钥匙串里。
struct ServerConfig: Codable, Identifiable, Hashable {
    var id: UUID
    var name: String
    var baseURL: String
    var directory: String
    var lastConnected: Date?

    init(id: UUID = UUID(), name: String = "", baseURL: String, directory: String = "") {
        self.id = id
        self.name = name
        self.baseURL = baseURL
        self.directory = directory
    }

    var url: URL? { URL(string: baseURL) }

    var displayName: String {
        if !name.trimmingCharacters(in: .whitespaces).isEmpty { return name }
        return url?.host ?? baseURL
    }

    var hostLabel: String {
        guard let url else { return baseURL }
        let port = url.port.map { ":\($0)" } ?? ""
        return "\(url.host ?? baseURL)\(port)"
    }

    /// 接受 `192.168.1.8:4096`、`http://host:4096/` 等写法。
    static func normalize(_ input: String) -> String? {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if !text.lowercased().hasPrefix("http://") && !text.lowercased().hasPrefix("https://") {
            text = "http://" + text
        }
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), url.host != nil else { return nil }
        return text
    }
}
