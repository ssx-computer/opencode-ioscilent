//
//  AnyJSON.swift
//  OpenCodeMobile
//
//  opencode 的工具输入、元数据和错误体都是自由结构。用一个宽容的
//  JSON 值类型承接，避免因为服务端新增字段而整条消息解码失败。
//

import Foundation

enum AnyJSON: Codable, Hashable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([AnyJSON])
    case object([String: AnyJSON])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode(Double.self) {
            self = .number(value)
        } else if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode([AnyJSON].self) {
            self = .array(value)
        } else if let value = try? container.decode([String: AnyJSON].self) {
            self = .object(value)
        } else {
            self = .null
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value):
            if value.rounded() == value, abs(value) < 1e15 {
                try container.encode(Int64(value))
            } else {
                try container.encode(value)
            }
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }

    subscript(key: String) -> AnyJSON? {
        if case .object(let dict) = self { return dict[key] }
        return nil
    }

    var stringValue: String? {
        switch self {
        case .string(let value): return value
        case .number(let value):
            return value.rounded() == value ? String(Int64(value)) : String(value)
        case .bool(let value): return value ? "true" : "false"
        default: return nil
        }
    }

    var doubleValue: Double? {
        switch self {
        case .number(let value): return value
        case .string(let value): return Double(value)
        default: return nil
        }
    }

    var intValue: Int? { doubleValue.map { Int($0) } }

    var boolValue: Bool? {
        switch self {
        case .bool(let value): return value
        case .string(let value): return value == "true"
        default: return nil
        }
    }

    var arrayValue: [AnyJSON]? {
        if case .array(let value) = self { return value }
        return nil
    }

    var objectValue: [String: AnyJSON]? {
        if case .object(let value) = self { return value }
        return nil
    }

    var isEmpty: Bool {
        switch self {
        case .null: return true
        case .string(let value): return value.isEmpty
        case .array(let value): return value.isEmpty
        case .object(let value): return value.isEmpty
        default: return false
        }
    }

    /// 缩进后的 JSON，用于工具详情。
    var prettyPrinted: String {
        guard let data = try? JSONEncoder.pretty.encode(self),
              let text = String(data: data, encoding: .utf8) else {
            return stringValue ?? ""
        }
        return text
    }

    /// 适合单行展示的紧凑文本。
    var compactDescription: String {
        switch self {
        case .null: return ""
        case .string(let value): return value
        case .bool(let value): return value ? "true" : "false"
        case .number(let value):
            return value.rounded() == value ? String(Int64(value)) : String(format: "%.2f", value)
        case .array, .object:
            guard let data = try? JSONEncoder.compact.encode(self),
                  let text = String(data: data, encoding: .utf8) else { return "" }
            return text
        }
    }
}

typealias JSONObject = [String: AnyJSON]

extension Dictionary where Key == String, Value == AnyJSON {
    /// 让工具入参这类字典也能直接拿到缩进后的 JSON。
    var prettyPrinted: String { AnyJSON.object(self).prettyPrinted }
}

extension JSONEncoder {
    static let compact: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = []
        return encoder
    }()

    static let pretty: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .withoutEscapingSlashes, .sortedKeys]
        return encoder
    }()
}

extension Dictionary where Key == String, Value == AnyJSON {
    func string(_ key: String) -> String? { self[key]?.stringValue }
    func int(_ key: String) -> Int? { self[key]?.intValue }
    func bool(_ key: String) -> Bool? { self[key]?.boolValue }

    /// 依次尝试多个键，工具之间的命名并不统一（filePath / path / filename）。
    func firstString(_ keys: [String]) -> String? {
        for key in keys {
            if let value = self[key]?.stringValue, !value.isEmpty { return value }
        }
        return nil
    }
}
