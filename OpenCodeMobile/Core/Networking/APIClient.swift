//
//  APIClient.swift
//  OpenCodeMobile
//
//  直接对接 opencode server 的 HTTP API（v2.4.x）：
//  · HTTP Basic，用户名固定 opencode，密码即 OPENCODE_SERVER_PASSWORD
//  · 多目录场景用 x-opencode-directory 头声明工作目录
//  · 事件走 GET /api/event 的 SSE
//

import Foundation

// MARK: - 错误

enum APIError: LocalizedError {
    case invalidURL
    case unauthorized
    case http(status: Int, message: String)
    case transport(String)
    case decoding(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "服务器地址无效"
        case .unauthorized:
            return "认证失败，请检查服务器密码"
        case .http(let status, let message):
            return message.isEmpty ? "请求失败（HTTP \(status)）" : message
        case .transport(let message):
            return message
        case .decoding(let message):
            return "响应解析失败：\(message)"
        }
    }

    var isUnauthorized: Bool {
        if case .unauthorized = self { return true }
        return false
    }
}

// MARK: - 请求体

struct PromptFileInput: Encodable {
    var uri: String
    var name: String?
    var mime: String?
}

struct PromptBody: Encodable {
    var text: String
    var files: [PromptFileInput]?
    var agents: [String]?
    var skills: [String]?
    var delivery: String?
}

struct CreateSessionBody: Encodable {
    var title: String?
    var agent: String?
    var model: ModelRef?
}

struct UpdateSessionBody: Encodable {
    var title: String?
    var archived: Bool?
}

struct ForkBody: Encodable {
    var before: String?
}

struct ModelBody: Encodable {
    var model: ModelRef
}

struct AgentBody: Encodable {
    var agent: String
}

struct PermissionReplyBody: Encodable {
    var decision: String
}

struct CommandBody: Encodable {
    var name: String
    var text: String
}

struct CompactBody: Encodable {
    var delivery: String?
}

// MARK: - 客户端

final class APIClient {
    let config: ServerConfig
    private let password: String
    private let http: URLSession

    init(config: ServerConfig, password: String) {
        self.config = config
        self.password = password

        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 120
        configuration.httpAdditionalHeaders = ["Accept": "application/json"]
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        self.http = URLSession(configuration: configuration)
    }

    // MARK: 基础

    private func makeRequest(
        path: String,
        method: String,
        query: [URLQueryItem] = [],
        body: Data? = nil,
        timeout: TimeInterval? = nil
    ) throws -> URLRequest {
        guard let base = config.url else { throw APIError.invalidURL }
        guard var components = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.invalidURL
        }
        if !query.isEmpty { components.queryItems = query }
        guard let url = components.url else { throw APIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let timeout { request.timeoutInterval = timeout }
        if !password.isEmpty {
            let token = Data("opencode:\(password)".utf8).base64EncodedString()
            request.setValue("Basic \(token)", forHTTPHeaderField: "Authorization")
        }
        let directory = config.directory.trimmingCharacters(in: .whitespacesAndNewlines)
        if !directory.isEmpty {
            request.setValue(directory, forHTTPHeaderField: "x-opencode-directory")
        }
        request.httpBody = body
        return request
    }

    private func execute(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        do {
            let (data, response) = try await http.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw APIError.transport("服务端返回了非 HTTP 响应")
            }
            if http.statusCode == 401 {
                throw APIError.unauthorized
            }
            if !(200..<300).contains(http.statusCode) {
                throw APIError.http(status: http.statusCode, message: message(from: data, status: http.statusCode))
            }
            return (data, http)
        } catch let error as APIError {
            throw error
        } catch let error as URLError {
            throw APIError.transport(transportMessage(error))
        } catch {
            throw APIError.transport(error.localizedDescription)
        }
    }

    private func transportMessage(_ error: URLError) -> String {
        switch error.code {
        case .cannotConnectToHost:
            return "无法连接 \(config.hostLabel)，请确认 opencode serve 正在运行"
        case .timedOut:
            return "连接超时，设备与服务器可能不在同一网络"
        case .notConnectedToInternet:
            return "设备未联网"
        case .cannotFindHost:
            return "找不到主机 \(config.hostLabel)"
        case .networkConnectionLost:
            return "网络连接中断"
        default:
            return error.localizedDescription
        }
    }

    private func message(from data: Data, status: Int) -> String {
        if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let message = object["message"] as? String { return message }
            if let error = object["error"] as? String { return error }
            if let nested = object["error"] as? [String: Any], let message = nested["message"] as? String {
                return message
            }
        }
        let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return text.count > 180 ? String(text.prefix(180)) + "…" : text
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            let snippet = String(data: data.prefix(400), encoding: .utf8) ?? ""
            throw APIError.decoding("\(error.localizedDescription) \(snippet)")
        }
    }

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        let request = try makeRequest(path: path, method: "GET", query: query)
        let (data, _) = try await execute(request)
        return try decode(T.self, from: data)
    }

    private func post<T: Decodable, B: Encodable>(_ path: String, body: B) async throws -> T {
        let data = try JSONEncoder().encode(body)
        let request = try makeRequest(path: path, method: "POST", body: data)
        let (responseData, _) = try await execute(request)
        return try decode(T.self, from: responseData)
    }

    private func postEmpty<B: Encodable>(_ path: String, body: B) async throws {
        let data = try JSONEncoder().encode(body)
        let request = try makeRequest(path: path, method: "POST", body: data)
        _ = try await execute(request)
    }

    private func postNoBody(_ path: String) async throws {
        let request = try makeRequest(path: path, method: "POST")
        _ = try await execute(request)
    }

    // MARK: 服务

    func info() async throws -> ServerInfo {
        try await get("api/info")
    }

    // MARK: 会话

    func sessions(limit: Int = 40, search: String? = nil, archived: Bool? = nil, cursor: String? = nil) async throws -> SessionsResponse {
        var query: [URLQueryItem] = [URLQueryItem(name: "limit", value: String(limit))]
        if let search, !search.isEmpty { query.append(URLQueryItem(name: "search", value: search)) }
        if let archived { query.append(URLQueryItem(name: "archived", value: archived ? "true" : "false")) }
        if let cursor { query.append(URLQueryItem(name: "cursor", value: cursor)) }
        return try await get("api/session", query: query)
    }

    func session(_ id: String) async throws -> Session {
        let response: SessionResponse = try await get("api/session/\(id)")
        return response.data
    }

    func createSession(title: String? = nil, agent: String? = nil, model: ModelRef? = nil) async throws -> Session {
        let response: SessionResponse = try await post(
            "api/session",
            body: CreateSessionBody(title: title, agent: agent, model: model)
        )
        return response.data
    }

    func updateSession(_ id: String, title: String? = nil, archived: Bool? = nil) async throws {
        let data = try JSONEncoder().encode(UpdateSessionBody(title: title, archived: archived))
        let request = try makeRequest(path: "api/session/\(id)", method: "PATCH", body: data)
        _ = try await execute(request)
    }

    func deleteSession(_ id: String) async throws {
        let request = try makeRequest(path: "api/session/\(id)", method: "DELETE")
        _ = try await execute(request)
    }

    func forkSession(_ id: String, before: String? = nil) async throws -> Session {
        let response: SessionResponse = try await post("api/session/\(id)/fork", body: ForkBody(before: before))
        return response.data
    }

    func messages(_ sessionID: String, limit: Int = 200, order: String? = nil, cursor: String? = nil) async throws -> MessagesResponse {
        var query: [URLQueryItem] = [URLQueryItem(name: "limit", value: String(limit))]
        if let order { query.append(URLQueryItem(name: "order", value: order)) }
        if let cursor { query.append(URLQueryItem(name: "cursor", value: cursor)) }
        return try await get("api/session/\(sessionID)/message", query: query)
    }

    func sendPrompt(
        _ sessionID: String,
        text: String,
        files: [PromptFileInput],
        agents: [String]?,
        delivery: String?
    ) async throws {
        let body = PromptBody(
            text: text,
            files: files.isEmpty ? nil : files,
            agents: agents,
            skills: nil,
            delivery: delivery
        )
        try await postEmpty("api/session/\(sessionID)/prompt", body: body)
    }

    func interrupt(_ sessionID: String) async throws {
        try await postNoBody("api/session/\(sessionID)/interrupt")
    }

    func compact(_ sessionID: String) async throws {
        try await postEmpty("api/session/\(sessionID)/compact", body: CompactBody(delivery: nil))
    }

    func runCommand(_ sessionID: String, name: String, text: String) async throws {
        try await postEmpty("api/session/\(sessionID)/command", body: CommandBody(name: name, text: text))
    }

    func setModel(_ sessionID: String, model: ModelRef) async throws {
        try await postEmpty("api/session/\(sessionID)/model", body: ModelBody(model: model))
    }

    func setAgent(_ sessionID: String, agent: String) async throws {
        try await postEmpty("api/session/\(sessionID)/agent", body: AgentBody(agent: agent))
    }

    // MARK: 目录

    func models() async throws -> [ModelInfo] {
        let response: ModelListResponse = try await get("api/model")
        return response.data
    }

    func agents() async throws -> [AgentInfo] {
        let response: AgentListResponse = try await get("api/agent")
        return response.data
    }

    func commands() async throws -> [SlashCommand] {
        let response: CommandListResponse = try await get("api/command")
        return response.data
    }

    // MARK: 权限

    func permissions(_ sessionID: String) async throws -> [PermissionRequest] {
        let response: PermissionListResponse = try await get("api/session/\(sessionID)/permission")
        return response.data
    }

    func replyPermission(_ sessionID: String, requestID: String, decision: PermissionRequest.Decision) async throws {
        try await postEmpty(
            "api/session/\(sessionID)/permission/\(requestID)/reply",
            body: PermissionReplyBody(decision: decision.rawValue)
        )
    }

    // MARK: 差异

    func diff(_ sessionID: String) async throws -> [FileDiff] {
        let response: DiffResponse = try await get("api/session/\(sessionID)/diff")
        return response.data
    }

    // MARK: 事件流

    func eventRequest(types: [String]) throws -> URLRequest {
        var query: [URLQueryItem] = []
        if !types.isEmpty {
            // ArrayEnsure 编码：重复 types 参数即可。
            query = types.map { URLQueryItem(name: "types", value: $0) }
        }
        return try makeRequest(path: "api/event", method: "GET", query: query, body: nil, timeout: 600)
    }

    func streamingSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 600
        configuration.timeoutIntervalForResource = 7 * 24 * 3600
        configuration.httpAdditionalHeaders = ["Accept": "text/event-stream"]
        return URLSession(configuration: configuration)
    }
}
