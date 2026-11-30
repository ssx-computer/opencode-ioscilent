//
//  Session.swift
//  OpenCodeMobile
//
//  GET /api/session 返回结构（opencode 2.4.x）。
//

import Foundation

struct ModelRef: Codable, Hashable, Identifiable {
    var id: String
    var providerID: String
    var variant: String?

    var compositeID: String { "\(providerID)/\(id)" }

    /// 展示用：去掉常见的日期后缀，保留可辨识部分。
    var shortName: String {
        let base = id.split(separator: "/").last.map(String.init) ?? id
        return base
    }
}

struct TokenUsage: Codable, Hashable {
    var input: Double
    var output: Double
    var reasoning: Double
    var cache: Cache

    struct Cache: Codable, Hashable {
        var read: Double
        var write: Double
    }

    static let zero = TokenUsage(input: 0, output: 0, reasoning: 0, cache: .init(read: 0, write: 0))

    var total: Double { input + output + reasoning }
}

struct SessionLocation: Codable, Hashable {
    var directory: String
}

struct SessionTime: Codable, Hashable {
    var created: Double
    var updated: Double
    var busy: Double?
    var idle: Double?
    var viewed: Double?
    var archived: Double?
}

struct Session: Codable, Identifiable, Hashable {
    var id: String
    var parentID: String?
    var projectID: String?
    var title: String?
    var agent: String?
    var model: ModelRef?
    var cost: Double?
    var tokens: TokenUsage?
    var time: SessionTime
    var location: SessionLocation?
    var outcome: String?
    var revert: Revert?

    struct Revert: Codable, Hashable {
        var messageID: String?
        var snapshot: String?
        var staged: Bool?
    }

    var displayTitle: String {
        if let title, !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return title
        }
        return "未命名会话"
    }

    var isArchived: Bool { time.archived != nil }
    var isSubagent: Bool { parentID != nil }
    var isRunning: Bool { time.busy != nil && time.idle == nil }

    var updatedDate: Date { Date(timeIntervalSince1970: time.updated / 1000) }

    var directoryName: String? {
        guard let directory = location?.directory, !directory.isEmpty else { return nil }
        if directory == "/" { return "/" }
        return directory.split(separator: "/").last.map(String.init)
    }

    var costText: String {
        guard let cost, cost > 0 else { return "" }
        if cost < 0.01 { return String(format: "$%.4f", cost) }
        return String(format: "$%.2f", cost)
    }
}

struct SessionsResponse: Codable {
    var data: [Session]
    var cursor: Cursor?

    struct Cursor: Codable {
        var next: String?
        var previous: String?
    }
}

struct SessionResponse: Codable {
    var data: Session
}

// MARK: - 运行状态

enum SessionStatus: Equatable {
    case idle
    case busy
    case retry(attempt: Int, message: String, next: Int)

    var isBusy: Bool {
        if case .idle = self { return false }
        return true
    }

    var label: String {
        switch self {
        case .idle: return "idle"
        case .busy: return "working"
        case .retry(let attempt, _, _): return "retry \(attempt)"
        }
    }
}

// MARK: - 事件负载

struct StatusEventPayload: Codable {
    var sessionID: String
    var status: Status

    struct Status: Codable {
        var type: String
        var attempt: Int?
        var message: String?
        var next: Int?
    }
}

struct UsageEventPayload: Codable {
    var sessionID: String
    var cost: Double?
    var tokens: TokenUsage?
}
