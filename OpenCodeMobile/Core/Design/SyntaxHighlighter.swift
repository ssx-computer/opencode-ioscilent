//
//  SyntaxHighlighter.swift
//  OpenCodeMobile
//
//  轻量正则高亮。做法是把命中的区间收集起来排序，再顺序切片拼装
//  AttributedString——避免在 AttributedString 索引上做任何转换。
//

import SwiftUI

enum SyntaxHighlighter {
    private struct Rule {
        let pattern: String
        let color: (Palette) -> Color
    }

    static func highlight(
        _ code: String,
        language: String?,
        palette: Palette,
        theme: ThemeManager,
        size: CGFloat
    ) -> AttributedString {
        var base = AttributedString(code)
        base.font = theme.mono(size)
        base.foregroundColor = palette.syntaxPunctuation

        guard code.count < 24_000 else { return base }

        let lang = normalize(language)
        let ns = code as NSString
        var spans: [(NSRange, Color)] = []
        var claimed: [NSRange] = []

        func apply(_ rule: Rule) {
            guard let regex = try? NSRegularExpression(pattern: rule.pattern, options: [.anchorsMatchLines]) else { return }
            let matches = regex.matches(in: code, options: [], range: NSRange(location: 0, length: ns.length))
            for match in matches where match.range.length > 0 {
                let range = match.range
                let overlaps = claimed.contains { NSIntersectionRange($0, range).length > 0 }
                guard !overlaps else { continue }
                claimed.append(range)
                spans.append((range, rule.color(palette)))
            }
        }

        for rule in rules(for: lang) {
            apply(rule)
        }

        guard !spans.isEmpty else { return base }

        spans.sort { $0.0.location < $1.0.location }
        var output = AttributedString()
        var cursor = 0

        for (range, color) in spans {
            if range.location > cursor {
                output.append(piece(ns.substring(with: NSRange(location: cursor, length: range.location - cursor)), color: palette.syntaxPunctuation, theme: theme, size: size))
            }
            output.append(piece(ns.substring(with: range), color: color, theme: theme, size: size))
            cursor = range.location + range.length
        }
        if cursor < ns.length {
            output.append(piece(ns.substring(with: NSRange(location: cursor, length: ns.length - cursor)), color: palette.syntaxPunctuation, theme: theme, size: size))
        }
        return output
    }

    private static func piece(_ text: String, color: Color, theme: ThemeManager, size: CGFloat) -> AttributedString {
        var value = AttributedString(text)
        value.font = theme.mono(size)
        value.foregroundColor = color
        return value
    }

    private static func normalize(_ language: String?) -> String {
        let raw = (language ?? "").lowercased()
        switch raw {
        case "js", "jsx", "javascript": return "js"
        case "ts", "tsx", "typescript": return "ts"
        case "py", "python3": return "python"
        case "sh", "zsh", "shell", "console": return "bash"
        case "yml": return "yaml"
        case "rs": return "rust"
        case "kt": return "kotlin"
        case "md", "markdown": return "markdown"
        default: return raw
        }
    }

    private static func rules(for language: String) -> [Rule] {
        var rules: [Rule] = []

        // 注释
        switch language {
        case "python", "bash", "yaml", "ruby", "toml", "makefile":
            rules.append(Rule(pattern: "(?m)^\\s*#.*$", color: { $0.syntaxComment }))
        case "sql":
            rules.append(Rule(pattern: "(?m)--.*$", color: { $0.syntaxComment }))
        case "html", "xml":
            rules.append(Rule(pattern: "<!--[\\s\\S]*?-->", color: { $0.syntaxComment }))
        default:
            rules.append(Rule(pattern: "//.*$", color: { $0.syntaxComment }))
            rules.append(Rule(pattern: "/\\*[\\s\\S]*?\\*/", color: { $0.syntaxComment }))
        }

        // 字符串
        rules.append(Rule(pattern: "\"(?:[^\"\\\\\\n]|\\\\.)*\"", color: { $0.syntaxString }))
        rules.append(Rule(pattern: "'(?:[^'\\\\\\n]|\\\\.)*'", color: { $0.syntaxString }))
        if language == "js" || language == "ts" {
            rules.append(Rule(pattern: "`(?:[^`\\\\]|\\\\.)*`", color: { $0.syntaxString }))
        }

        // 数字
        rules.append(Rule(pattern: "\\b0x[0-9a-fA-F]+\\b|\\b\\d+(?:\\.\\d+)?(?:[eE][+-]?\\d+)?\\b", color: { $0.syntaxNumber }))

        // 关键字
        let keywords = keywordList(for: language)
        if !keywords.isEmpty {
            let pattern = "\\b(?:" + keywords.joined(separator: "|") + ")\\b"
            rules.append(Rule(pattern: pattern, color: { $0.syntaxKeyword }))
        }

        // 类型
        rules.append(Rule(pattern: "\\b[A-Z][A-Za-z0-9_]*\\b", color: { $0.syntaxType }))

        // 函数调用
        rules.append(Rule(pattern: "\\b[a-zA-Z_][A-Za-z0-9_]*(?=\\s*\\()", color: { $0.syntaxFunction }))

        return rules
    }

    private static func keywordList(for language: String) -> [String] {
        switch language {
        case "swift":
            return ["func", "let", "var", "if", "else", "guard", "return", "struct", "class", "enum", "protocol",
                    "extension", "import", "for", "in", "while", "switch", "case", "default", "public", "private",
                    "internal", "static", "final", "self", "init", "deinit", "throw", "throws", "try", "catch",
                    "async", "await", "actor", "some", "any", "where", "nil", "true", "false", "typealias", "mutating"]
        case "ts", "js":
            return ["const", "let", "var", "function", "return", "if", "else", "for", "while", "class", "extends",
                    "new", "import", "export", "default", "from", "async", "await", "try", "catch", "throw",
                    "interface", "type", "enum", "implements", "public", "private", "readonly", "static", "this",
                    "null", "undefined", "true", "false", "typeof", "instanceof", "switch", "case", "break", "of", "in"]
        case "python":
            return ["def", "class", "return", "if", "elif", "else", "for", "while", "import", "from", "as", "with",
                    "try", "except", "finally", "raise", "lambda", "yield", "async", "await", "pass", "None", "True",
                    "False", "and", "or", "not", "in", "is", "global", "nonlocal", "assert"]
        case "go":
            return ["func", "package", "import", "var", "const", "type", "struct", "interface", "return", "if",
                    "else", "for", "range", "switch", "case", "default", "go", "defer", "chan", "map", "select",
                    "nil", "true", "false", "break", "continue", "fallthrough"]
        case "rust":
            return ["fn", "let", "mut", "pub", "struct", "enum", "impl", "trait", "use", "mod", "match", "if",
                    "else", "for", "while", "loop", "return", "self", "Self", "async", "await", "move", "dyn",
                    "where", "unsafe", "const", "static", "true", "false", "None", "Some", "Ok", "Err"]
        case "java", "kotlin":
            return ["fun", "val", "var", "class", "interface", "object", "public", "private", "protected",
                    "static", "final", "void", "int", "long", "double", "boolean", "return", "if", "else", "for",
                    "while", "new", "import", "package", "try", "catch", "throw", "null", "true", "false", "when"]
        case "bash":
            return ["if", "then", "else", "elif", "fi", "for", "while", "do", "done", "case", "esac", "function",
                    "return", "export", "local", "source", "echo", "cd", "set", "unset", "in"]
        case "json":
            return ["true", "false", "null"]
        case "yaml":
            return ["true", "false", "null", "yes", "no"]
        case "sql":
            return ["select", "from", "where", "insert", "into", "values", "update", "set", "delete", "create",
                    "table", "alter", "drop", "join", "left", "right", "inner", "outer", "on", "group", "by",
                    "order", "having", "limit", "offset", "and", "or", "not", "null", "as", "distinct"]
        case "css", "scss":
            return ["import", "media", "keyframes", "important", "from", "to"]
        case "html", "xml":
            return ["html", "head", "body", "div", "span", "script", "style", "class", "id"]
        default:
            return ["if", "else", "return", "for", "while", "class", "function", "const", "var", "let", "new",
                    "true", "false", "null", "import", "export", "try", "catch", "throw", "public", "private"]
        }
    }
}
