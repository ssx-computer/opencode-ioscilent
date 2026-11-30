//
//  FileDiff.swift
//  OpenCodeMobile
//

import Foundation

struct FileDiff: Codable, Identifiable, Hashable {
    var file: String
    var patch: String
    var additions: Int
    var deletions: Int
    var status: String
    var more: Bool?

    var id: String { file }

    var fileName: String {
        file.split(separator: "/").last.map(String.init) ?? file
    }

    var directory: String {
        let parts = file.split(separator: "/")
        guard parts.count > 1 else { return "" }
        return parts.dropLast().joined(separator: "/")
    }

    var isBinary: Bool { patch.isEmpty }
}

struct DiffResponse: Codable {
    var data: [FileDiff]
}

// MARK: - 补丁解析

struct DiffLine: Identifiable, Hashable {
    enum Kind: String {
        case added
        case removed
        case context
        case hunk
    }

    let id = UUID()
    let kind: Kind
    let text: String
    let oldNumber: Int?
    let newNumber: Int?
}

enum UnifiedDiff {
    /// 把 unified diff 拆成带行号的行，供差异视图渲染。
    static func parse(_ patch: String) -> [DiffLine] {
        var lines: [DiffLine] = []
        var oldLine = 0
        var newLine = 0

        for raw in patch.components(separatedBy: "\n") {
            if raw.hasPrefix("@@") {
                let numbers = hunkNumbers(raw)
                oldLine = numbers.0
                newLine = numbers.1
                lines.append(DiffLine(kind: .hunk, text: raw, oldNumber: nil, newNumber: nil))
                continue
            }
            if raw.hasPrefix("+++") || raw.hasPrefix("---") || raw.hasPrefix("diff ") || raw.hasPrefix("index ") {
                continue
            }
            if raw.hasPrefix("+") {
                lines.append(DiffLine(kind: .added, text: String(raw.dropFirst()), oldNumber: nil, newNumber: newLine))
                newLine += 1
            } else if raw.hasPrefix("-") {
                lines.append(DiffLine(kind: .removed, text: String(raw.dropFirst()), oldNumber: oldLine, newNumber: nil))
                oldLine += 1
            } else if raw.hasPrefix(" ") || raw.isEmpty {
                let text = raw.isEmpty ? "" : String(raw.dropFirst())
                lines.append(DiffLine(kind: .context, text: text, oldNumber: oldLine, newNumber: newLine))
                oldLine += 1
                newLine += 1
            } else {
                lines.append(DiffLine(kind: .context, text: raw, oldNumber: nil, newNumber: nil))
            }
        }
        return lines
    }

    private static func hunkNumbers(_ header: String) -> (Int, Int) {
        // @@ -12,7 +12,9 @@
        let parts = header.split(separator: " ")
        var oldStart = 1
        var newStart = 1
        for part in parts {
            if part.hasPrefix("-") {
                let value = part.dropFirst().split(separator: ",").first.map(String.init) ?? "1"
                oldStart = Int(value) ?? 1
            } else if part.hasPrefix("+") {
                let value = part.dropFirst().split(separator: ",").first.map(String.init) ?? "1"
                newStart = Int(value) ?? 1
            }
        }
        return (oldStart, newStart)
    }
}
