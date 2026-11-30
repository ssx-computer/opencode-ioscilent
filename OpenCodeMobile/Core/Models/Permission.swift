//
//  Permission.swift
//  OpenCodeMobile
//

import Foundation

struct PermissionRequest: Codable, Identifiable, Hashable {
    var id: String
    var sessionID: String
    var action: String
    var resources: [String]
    var save: [String]?
    var message: String?
    var metadata: JSONObject?

    enum Decision: String {
        case once
        case always
        case reject
    }

    /// 权限动作在 UI 上的短标题，例如 `edit` → 编辑文件。
    var title: String {
        switch action {
        case "edit": return "修改文件"
        case "write": return "写入文件"
        case "read": return "读取文件"
        case "bash", "shell": return "执行命令"
        case "webfetch", "websearch": return "访问网络"
        case "mcp": return "调用 MCP 工具"
        default:
            return action.replacingOccurrences(of: "_", with: " ")
        }
    }

    var commandPreview: String? {
        metadata?.firstString(["command", "cmd"])
    }
}

struct PermissionListResponse: Codable {
    var data: [PermissionRequest]
}
