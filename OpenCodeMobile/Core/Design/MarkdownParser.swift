//
//  MarkdownParser.swift
//  OpenCodeMobile
//
//  够用的块级 Markdown 解析：标题、段落、围栏代码、列表、引用、表格、分隔线。
//  模型输出里出现频率最高的语法都在这里，其余按段落降级显示。
//

import Foundation

struct MarkdownBlock: Identifiable {
    enum Kind {
        case heading(level: Int, text: String)
        case paragraph(String)
        case code(language: String?, content: String)
        case bullets([ListItem])
        case ordered([ListItem])
        case quote(String)
        case rule
        case table(header: [String], rows: [[String]])
    }

    struct ListItem: Identifiable {
        let id = UUID()
        let text: String
        let level: Int
        let number: Int?
    }

    let id: Int
    let kind: Kind
}

enum MarkdownParser {
    static func parse(_ text: String) -> [MarkdownBlock] {
        var blocks: [MarkdownBlock] = []
        let normalized = text.replacingOccurrences(of: "\r\n", with: "\n")
        let lines = normalized.components(separatedBy: "\n")
        var index = 0
        var blockID = 0

        func append(_ kind: MarkdownBlock.Kind) {
            blocks.append(MarkdownBlock(id: blockID, kind: kind))
            blockID += 1
        }

        while index < lines.count {
            let raw = lines[index]
            let line = raw.trimmingCharacters(in: .whitespaces)

            if line.isEmpty {
                index += 1
                continue
            }

            // 围栏代码
            if let fence = fenceMarker(line) {
                var content: [String] = []
                index += 1
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    if candidate.hasPrefix(fence.marker) && candidate.count >= 3 {
                        index += 1
                        break
                    }
                    content.append(lines[index])
                    index += 1
                }
                append(.code(language: fence.language, content: content.joined(separator: "\n")))
                continue
            }

            // 标题
            if let heading = parseHeading(line) {
                append(.heading(level: heading.level, text: heading.text))
                index += 1
                continue
            }

            // 分隔线
            if isRule(line) {
                append(.rule)
                index += 1
                continue
            }

            // 表格
            if line.contains("|"), index + 1 < lines.count, isTableSeparator(lines[index + 1]) {
                let header = splitRow(line)
                var rows: [[String]] = []
                index += 2
                while index < lines.count {
                    let row = lines[index].trimmingCharacters(in: .whitespaces)
                    guard row.contains("|"), !row.isEmpty else { break }
                    if isRule(row) { break }
                    rows.append(splitRow(row))
                    index += 1
                }
                append(.table(header: header, rows: rows))
                continue
            }

            // 引用
            if line.hasPrefix(">") {
                var quoted: [String] = []
                while index < lines.count {
                    let candidate = lines[index].trimmingCharacters(in: .whitespaces)
                    guard candidate.hasPrefix(">") else { break }
                    var content = String(candidate.dropFirst())
                    if content.hasPrefix(" ") { content.removeFirst() }
                    quoted.append(content)
                    index += 1
                }
                append(.quote(quoted.joined(separator: "\n")))
                continue
            }

            // 无序列表
            if bulletLevel(raw) != nil {
                var items: [MarkdownBlock.ListItem] = []
                while index < lines.count, let level = bulletLevel(lines[index]) {
                    let content = stripBullet(lines[index])
                    items.append(.init(text: content, level: level, number: nil))
                    index += 1
                    // 允许列表项下的续行（缩进且不是新块）
                    while index < lines.count {
                        let next = lines[index]
                        if next.trimmingCharacters(in: .whitespaces).isEmpty { break }
                        if bulletLevel(next) != nil || orderedNumber(next) != nil { break }
                        if next.hasPrefix("  ") || next.hasPrefix("\t") {
                            let extra = next.trimmingCharacters(in: .whitespaces)
                            if let last = items.popLast() {
                                items.append(.init(text: last.text + " " + extra, level: last.level, number: nil))
                            }
                            index += 1
                        } else {
                            break
                        }
                    }
                }
                append(.bullets(items))
                continue
            }

            // 有序列表
            if orderedNumber(raw) != nil {
                var items: [MarkdownBlock.ListItem] = []
                while index < lines.count, let number = orderedNumber(lines[index]) {
                    let content = stripOrdered(lines[index])
                    items.append(.init(text: content, level: 0, number: number))
                    index += 1
                }
                append(.ordered(items))
                continue
            }

            // 段落
            var paragraph: [String] = []
            while index < lines.count {
                let candidate = lines[index]
                let trimmed = candidate.trimmingCharacters(in: .whitespaces)
                if trimmed.isEmpty { break }
                if fenceMarker(trimmed) != nil || parseHeading(trimmed) != nil || isRule(trimmed) { break }
                if trimmed.hasPrefix(">") || bulletLevel(candidate) != nil || orderedNumber(candidate) != nil { break }
                if trimmed.contains("|"), index + 1 < lines.count, isTableSeparator(lines[index + 1]) { break }
                paragraph.append(trimmed)
                index += 1
            }
            if !paragraph.isEmpty {
                append(.paragraph(paragraph.joined(separator: "\n")))
            }
        }

        return blocks
    }

    // MARK: 辅助

    private static func fenceMarker(_ line: String) -> (marker: String, language: String?)? {
        if line.hasPrefix("```") {
            let info = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            return ("```", info.isEmpty ? nil : info.split(separator: " ").first.map(String.init))
        }
        if line.hasPrefix("~~~") {
            let info = String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            return ("~~~", info.isEmpty ? nil : info)
        }
        return nil
    }

    private static func parseHeading(_ line: String) -> (level: Int, text: String)? {
        var level = 0
        var rest = Substring(line)
        while rest.hasPrefix("#") && level < 6 {
            level += 1
            rest = rest.dropFirst()
        }
        guard level > 0, rest.hasPrefix(" ") else { return nil }
        let text = rest.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        return (level, text)
    }

    private static func isRule(_ line: String) -> Bool {
        let stripped = line.replacingOccurrences(of: " ", with: "")
        guard stripped.count >= 3 else { return false }
        let chars = Set(stripped)
        return chars == ["-"] || chars == ["*"] || chars == ["_"]
    }

    private static func bulletLevel(_ raw: String) -> Int? {
        var indent = 0
        var index = raw.startIndex
        while index < raw.endIndex, raw[index] == " " {
            indent += 1
            index = raw.index(after: index)
        }
        if index < raw.endIndex, raw[index] == "\t" { indent += 2 }
        let rest = raw[index...]
        guard rest.count > 2 else { return nil }
        guard rest.hasPrefix("- ") || rest.hasPrefix("* ") || rest.hasPrefix("+ ") else { return nil }
        return indent / 2
    }

    private static func stripBullet(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("- ") || text.hasPrefix("* ") || text.hasPrefix("+ ") {
            text = String(text.dropFirst(2))
        }
        return text
    }

    private static func orderedNumber(_ raw: String) -> Int? {
        let text = raw.trimmingCharacters(in: .whitespaces)
        guard let dot = text.firstIndex(where: { $0 == "." || $0 == ")" }) else { return nil }
        let numberPart = text[text.startIndex..<dot]
        guard !numberPart.isEmpty, numberPart.count <= 3, numberPart.allSatisfy(\.isNumber) else { return nil }
        let after = text.index(after: dot)
        guard after < text.endIndex, text[after] == " " else { return nil }
        return Int(numberPart)
    }

    private static func stripOrdered(_ raw: String) -> String {
        let text = raw.trimmingCharacters(in: .whitespaces)
        guard let dot = text.firstIndex(where: { $0 == "." || $0 == ")" }) else { return text }
        return String(text[text.index(after: dot)...]).trimmingCharacters(in: .whitespaces)
    }

    private static func isTableSeparator(_ line: String) -> Bool {
        let text = line.trimmingCharacters(in: .whitespaces)
        guard text.contains("-") else { return false }
        let allowed = Set("|-: ")
        return text.allSatisfy { allowed.contains($0) }
    }

    private static func splitRow(_ line: String) -> [String] {
        var text = line.trimmingCharacters(in: .whitespaces)
        if text.hasPrefix("|") { text.removeFirst() }
        if text.hasSuffix("|") { text.removeLast() }
        return text.split(separator: "|", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }
}
