//
//  Message.swift
//  OpenCodeMobile
//
//  v2 的会话记录是一串带类型标签的消息，助手消息内部再按 content
//  数组保存 text / reasoning / tool 三类片段。这里把它们映射成值类型，
//  视图层只做排版，不再关心 JSON 结构。
//

import Foundation

struct MessageTime: Codable, Hashable {
    var created: Double
    var firstToken: Double?
    var streamed: Double?
    var completed: Double?
}

struct SessionErrorInfo: Codable, Hashable {
    var type: String
    var message: String
    var status: Int?
}

// MARK: - 消息

enum ChatMessage: Identifiable, Decodable {
    case user(UserMessage)
    case assistant(AssistantMessage)
    case system(SystemMessage)
    case shell(ShellMessage)
    case compaction(CompactionMessage)
    case idle(IdleMessage)
    case synthetic(SyntheticMessage)
    case notice(NoticeMessage)

    private enum Keys: String, CodingKey {
        case id, type
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        let type = try container.decode(String.self, forKey: .type)
        switch type {
        case "user":
            self = .user(try UserMessage(from: decoder))
        case "assistant":
            self = .assistant(try AssistantMessage(from: decoder))
        case "system":
            self = .system(try SystemMessage(from: decoder))
        case "shell":
            self = .shell(try ShellMessage(from: decoder))
        case "compaction":
            self = .compaction(try CompactionMessage(from: decoder))
        case "idle":
            self = .idle(try IdleMessage(from: decoder))
        case "synthetic":
            self = .synthetic(try SyntheticMessage(from: decoder))
        default:
            self = .notice(try NoticeMessage(from: decoder))
        }
    }

    var id: String {
        switch self {
        case .user(let message): return message.id
        case .assistant(let message): return message.id
        case .system(let message): return message.id
        case .shell(let message): return message.id
        case .compaction(let message): return message.id
        case .idle(let message): return message.id
        case .synthetic(let message): return message.id
        case .notice(let message): return message.id
        }
    }

    var created: Double {
        switch self {
        case .user(let message): return message.time.created
        case .assistant(let message): return message.time.created
        case .system(let message): return message.time.created
        case .shell(let message): return message.time.created
        case .compaction(let message): return message.time.created
        case .idle(let message): return message.time.created
        case .synthetic(let message): return message.time.created
        case .notice(let message): return message.time?.created ?? 0
        }
    }

    var assistant: AssistantMessage? {
        if case .assistant(let message) = self { return message }
        return nil
    }
}

// MARK: - 用户

struct UserMessage: Decodable, Identifiable {
    var id: String
    var text: String
    var files: [Attachment]
    var time: MessageTime

    struct Attachment: Decodable, Hashable {
        var name: String?
        var mime: String?
        var uri: String?

        var displayName: String {
            if let name, !name.isEmpty { return name }
            if let mime { return mime }
            return "附件"
        }

        var isImage: Bool {
            (mime ?? "").hasPrefix("image/") || (uri ?? "").hasPrefix("data:image/")
        }
    }

    private enum Keys: String, CodingKey {
        case id, text, files, time
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        id = try container.decode(String.self, forKey: .id)
        text = (try? container.decode(String.self, forKey: .text)) ?? ""
        files = (try? container.decode([Attachment].self, forKey: .files)) ?? []
        time = try container.decode(MessageTime.self, forKey: .time)
    }
}

// MARK: - 助手

struct AssistantMessage: Decodable, Identifiable {
    var id: String
    var agent: String?
    var model: ModelRef?
    var content: [ContentPart]
    var cost: Double?
    var tokens: TokenUsage?
    var error: SessionErrorInfo?
    var finish: String?
    var time: MessageTime
    var retry: Retry?

    struct Retry: Decodable, Hashable {
        var attempt: Int
        var at: Double?
        var error: SessionErrorInfo?
    }

    private enum Keys: String, CodingKey {
        case id, agent, model, content, cost, tokens, error, finish, time, retry
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        id = try container.decode(String.self, forKey: .id)
        agent = try? container.decodeIfPresent(String.self, forKey: .agent)
        model = try? container.decodeIfPresent(ModelRef.self, forKey: .model)
        content = (try? container.decode([ContentPart].self, forKey: .content)) ?? []
        cost = try? container.decodeIfPresent(Double.self, forKey: .cost)
        tokens = try? container.decodeIfPresent(TokenUsage.self, forKey: .tokens)
        error = try? container.decodeIfPresent(SessionErrorInfo.self, forKey: .error)
        finish = try? container.decodeIfPresent(String.self, forKey: .finish)
        time = try container.decode(MessageTime.self, forKey: .time)
        retry = try? container.decodeIfPresent(Retry.self, forKey: .retry)
    }
}

// MARK: - 内容片段

enum ContentPart: Decodable {
    case text(String)
    case reasoning(String, completed: Bool)
    case tool(ToolPart)
    case unknown(String)

    private enum Keys: String, CodingKey {
        case type, text, time
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        let type = (try? container.decode(String.self, forKey: .type)) ?? ""
        switch type {
        case "text":
            self = .text((try? container.decode(String.self, forKey: .text)) ?? "")
        case "reasoning":
            let text = (try? container.decode(String.self, forKey: .text)) ?? ""
            let time = (try? container.decodeIfPresent(MessageTime.self, forKey: .time)) ?? nil
            self = .reasoning(text, completed: time?.completed != nil)
        case "tool":
            self = .tool(try ToolPart(from: decoder))
        default:
            self = .unknown(type)
        }
    }
}

struct ToolPart: Decodable, Identifiable {
    var id: String
    var name: String
    var state: ToolState
    var executed: Bool
    var time: ToolTime?

    struct ToolTime: Decodable, Hashable {
        var created: Double?
        var ran: Double?
        var completed: Double?
    }

    private enum Keys: String, CodingKey {
        case id, name, state, executed, time
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        id = (try? container.decode(String.self, forKey: .id)) ?? UUID().uuidString
        name = (try? container.decode(String.self, forKey: .name)) ?? "tool"
        state = (try? container.decode(ToolState.self, forKey: .state)) ?? .running(input: [:], metadata: [:])
        executed = (try? container.decode(Bool.self, forKey: .executed)) ?? false
        time = try? container.decodeIfPresent(ToolTime.self, forKey: .time)
    }
}

// MARK: - 工具状态

enum ToolState {
    case streaming(input: String)
    case running(input: JSONObject, metadata: JSONObject)
    case completed(input: JSONObject, output: [ToolOutput], metadata: JSONObject)
    case failed(input: JSONObject, error: SessionErrorInfo, output: [ToolOutput], metadata: JSONObject)

    var isRunning: Bool {
        switch self {
        case .running, .streaming: return true
        case .completed, .failed: return false
        }
    }

    var isFailed: Bool {
        if case .failed = self { return true }
        return false
    }

    var input: JSONObject {
        switch self {
        case .streaming: return [:]
        case .running(let input, _): return input
        case .completed(let input, _, _): return input
        case .failed(let input, _, _, _): return input
        }
    }

    var metadata: JSONObject {
        switch self {
        case .streaming: return [:]
        case .running(_, let metadata): return metadata
        case .completed(_, _, let metadata): return metadata
        case .failed(_, _, _, let metadata): return metadata
        }
    }

    var outputText: String {
        let outputs: [ToolOutput]
        switch self {
        case .completed(_, let content, _): outputs = content
        case .failed(_, _, let content, _): outputs = content
        default: outputs = []
        }
        return outputs.compactMap { item -> String? in
            switch item {
            case .text(let text): return text
            case .file(let name, let uri, _): return "[\(name ?? "file")] \(uri)"
            }
        }.joined(separator: "\n")
    }

    var errorMessage: String? {
        if case .failed(_, let error, _, _) = self { return error.message }
        return nil
    }
}

extension ToolState: Decodable {
    private enum Keys: String, CodingKey {
        case status, input, metadata, content, error
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        let status = (try? container.decode(String.self, forKey: .status)) ?? "running"
        let input = (try? container.decode(JSONObject.self, forKey: .input)) ?? [:]
        let metadata = (try? container.decode(JSONObject.self, forKey: .metadata)) ?? [:]
        let content = (try? container.decode([ToolOutput].self, forKey: .content)) ?? []
        switch status {
        case "streaming":
            let raw = (try? container.decode(String.self, forKey: .input)) ?? ""
            self = .streaming(input: raw)
        case "completed":
            self = .completed(input: input, output: content, metadata: metadata)
        case "error":
            let error = (try? container.decode(SessionErrorInfo.self, forKey: .error))
                ?? SessionErrorInfo(type: "error", message: "工具执行失败", status: nil)
            self = .failed(input: input, error: error, output: content, metadata: metadata)
        default:
            self = .running(input: input, metadata: metadata)
        }
    }
}

enum ToolOutput: Decodable {
    case text(String)
    case file(name: String?, uri: String, mime: String?)

    private enum Keys: String, CodingKey {
        case type, text, uri, mime, name
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: Keys.self)
        let type = (try? container.decode(String.self, forKey: .type)) ?? "text"
        if type == "file" {
            self = .file(
                name: try? container.decodeIfPresent(String.self, forKey: .name),
                uri: (try? container.decode(String.self, forKey: .uri)) ?? "",
                mime: try? container.decodeIfPresent(String.self, forKey: .mime)
            )
        } else {
            self = .text((try? container.decode(String.self, forKey: .text)) ?? "")
        }
    }
}

// MARK: - 其余消息类型

struct SystemMessage: Decodable, Identifiable {
    var id: String
    var text: String
    var description: String?
    var time: MessageTime
}

struct SyntheticMessage: Decodable, Identifiable {
    var id: String
    var text: String
    var description: String?
    var time: MessageTime
}

struct ShellMessage: Decodable, Identifiable {
    var id: String
    var command: String
    var status: String
    var output: ShellOutput?
    var exit: Int?
    var time: ShellTime

    struct ShellOutput: Decodable, Hashable {
        var output: String
        var truncated: Bool?
    }

    struct ShellTime: Decodable, Hashable {
        var created: Double
        var completed: Double?
    }
}

struct CompactionMessage: Decodable, Identifiable {
    var id: String
    var status: String
    var reason: String?
    var summary: String?
    var error: SessionErrorInfo?
    var time: MessageTime
}

struct IdleMessage: Decodable, Identifiable {
    var id: String
    var outcome: String
    var error: SessionErrorInfo?
    var time: MessageTime
}

struct NoticeMessage: Decodable, Identifiable {
    var id: String
    var type: String
    var time: MessageTime?
}

struct MessagesResponse: Decodable {
    var data: [ChatMessage]
    var cursor: Cursor?

    struct Cursor: Codable {
        var next: String?
        var previous: String?
    }
}
