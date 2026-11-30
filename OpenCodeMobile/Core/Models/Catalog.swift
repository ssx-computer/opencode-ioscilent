//
//  Catalog.swift
//  OpenCodeMobile
//
//  模型、Agent、斜杠命令、服务信息：都是只读目录数据。
//

import Foundation

struct ModelVariant: Codable, Hashable, Identifiable {
    var id: String
}

struct ModelLimit: Codable, Hashable {
    var context: Int
    var output: Int
}

struct ModelInfo: Codable, Identifiable, Hashable {
    var id: String
    var modelID: String
    var providerID: String
    var name: String
    var variants: [ModelVariant]?
    var limit: ModelLimit?
    var enabled: Bool?
    var status: String?

    var isEnabled: Bool { enabled ?? true }
    var variantIDs: [String] { (variants ?? []).map(\.id) }
    var ref: ModelRef { ModelRef(id: modelID, providerID: providerID, variant: nil) }

    var providerLabel: String {
        providerID.replacingOccurrences(of: "-", with: " ")
    }
}

struct AgentInfo: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var description: String?
    var mode: String?
    var hidden: Bool?
    var color: String?
    var model: ModelRef?

    var isVisible: Bool { !(hidden ?? false) && mode != "subagent" }
}

struct SlashCommand: Codable, Identifiable, Hashable {
    var name: String
    var description: String?

    var id: String { name }
}

struct CommandListResponse: Codable {
    var data: [SlashCommand]
}

struct ModelListResponse: Codable {
    var data: [ModelInfo]
}

struct AgentListResponse: Codable {
    var data: [AgentInfo]
}

struct ServerInfo: Codable {
    var version: String
    var pid: Int?
    var hostname: String?
    var urls: [String]?
}
