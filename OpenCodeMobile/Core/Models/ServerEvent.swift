//
//  ServerEvent.swift
//  OpenCodeMobile
//
//  GET /api/event 的 SSE 帧。data 是一个带 type 的事件对象，
//  这里只声明客户端真正消费的负载。
//

import Foundation

struct ServerEvent: Decodable, Identifiable {
    var id: String
    var type: String
    var created: Double?
    var data: AnyJSON

    func payload<T: Decodable>(_ type: T.Type) -> T? {
        guard let encoded = try? JSONEncoder.compact.encode(data) else { return nil }
        return try? JSONDecoder().decode(T.self, from: encoded)
    }
}

struct TextDeltaPayload: Decodable {
    var sessionID: String
    var assistantMessageID: String
    var ordinal: Int
    var delta: String
}

struct ReasoningDeltaPayload: Decodable {
    var sessionID: String
    var assistantMessageID: String
    var ordinal: Int
    var delta: String
}

struct ToolStreamPayload: Decodable {
    var sessionID: String
    var assistantMessageID: String
    var id: String
    var name: String?
    var delta: String?
    var text: String?
    var input: JSONObject?
    var metadata: JSONObject?
    var content: AnyJSON?
}

struct SessionRefPayload: Decodable {
    var sessionID: String
}

struct ServerConnectedPayload: Decodable {
    var stream: String?
}

enum EventType {
    static let connected = "server.connected"
    static let status = "session.status"
    static let textDelta = "session.text.delta"
    static let textEnded = "session.text.ended"
    static let reasoningDelta = "session.reasoning.delta"
    static let reasoningEnded = "session.reasoning.ended"
    static let toolCalled = "session.tool.called"
    static let toolSuccess = "session.tool.success"
    static let toolFailed = "session.tool.failed"
    static let toolInputStarted = "session.tool.input.started"
    static let toolInputDelta = "session.tool.input.delta"
    static let toolInputEnded = "session.tool.input.ended"
    static let toolProgress = "session.tool.progress"
    static let contentUpdated = "session.message.content.updated"
    static let usageUpdated = "session.usage.updated"
    static let executionStarted = "session.execution.started"
    static let executionFinished = "session.execution.succeeded"
    static let executionFailed = "session.execution.failed"
    static let executionInterrupted = "session.execution.interrupted"
    static let idle = "session.idle"
    static let permissionAsked = "permission.asked"
    static let permissionReplied = "permission.replied"

    /// 通过 SSE 订阅裁剪，避免把文件系统、PTY 等无关事件推到手机上。
    static let subscribed: [String] = [
        connected,
        status,
        textDelta,
        textEnded,
        reasoningDelta,
        reasoningEnded,
        toolCalled,
        toolSuccess,
        toolFailed,
        toolInputEnded,
        contentUpdated,
        usageUpdated,
        executionStarted,
        executionFinished,
        executionFailed,
        executionInterrupted,
        idle,
        permissionAsked,
        permissionReplied,
        "session.created",
        "session.renamed",
        "session.deleted",
        "session.archived",
        "session.unarchived",
        "session.model.selected",
        "session.agent.selected",
        "session.inbox.enqueued",
        "session.inbox.delivered",
        "session.inbox.cancelled"
    ]
}
