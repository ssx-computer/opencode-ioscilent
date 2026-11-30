//
//  MarkdownView.swift
//  OpenCodeMobile
//
//  行内语法用 AttributedString 拼装：粗体、斜体、行内代码、链接。
//  行内代码不做底色，保持 opencode 终端里「绿色等宽」的处理。
//

import SwiftUI

enum InlineMarkdown {
    static func render(
        _ text: String,
        size: CGFloat,
        theme: ThemeManager,
        palette: Palette,
        weight: Font.Weight = .regular,
        color: Color? = nil,
        bold: Bool = false,
        italic: Bool = false
    ) -> AttributedString {
        parse(
            text,
            size: size,
            theme: theme,
            palette: palette,
            weight: weight,
            color: color ?? palette.text,
            bold: bold,
            italic: italic
        )
    }

    private static func parse(
        _ text: String,
        size: CGFloat,
        theme: ThemeManager,
        palette: Palette,
        weight: Font.Weight,
        color: Color,
        bold: Bool,
        italic: Bool
    ) -> AttributedString {
        var output = AttributedString()
        var plain = ""

        func currentFont(mono: Bool = false) -> Font {
            let effectiveWeight: Font.Weight = bold ? .semibold : weight
            let base = mono ? theme.mono(size * 0.94, effectiveWeight) : theme.ui(size, effectiveWeight)
            return italic ? base.italic() : base
        }

        func flush() {
            guard !plain.isEmpty else { return }
            var piece = AttributedString(plain)
            piece.font = currentFont()
            piece.foregroundColor = color
            output.append(piece)
            plain = ""
        }

        var index = text.startIndex
        while index < text.endIndex {
            let rest = text[index...]

            // 行内代码
            if rest.hasPrefix("`") {
                let afterTick = rest.index(after: rest.startIndex)
                if afterTick < rest.endIndex, let close = rest[afterTick...].firstIndex(of: "`") {
                    flush()
                    let code = String(rest[afterTick..<close])
                    var piece = AttributedString(code)
                    piece.font = currentFont(mono: true)
                    piece.foregroundColor = palette.syntaxString
                    output.append(piece)
                    index = text.index(after: close)
                    continue
                }
            }

            // 粗体
            if rest.hasPrefix("**") || rest.hasPrefix("__") {
                let delimiter = String(rest.prefix(2))
                let start = rest.index(rest.startIndex, offsetBy: 2)
                if start < rest.endIndex, let range = rest.range(of: delimiter, range: start..<rest.endIndex) {
                    flush()
                    let inner = String(rest[start..<range.lowerBound])
                    output.append(parse(
                        inner, size: size, theme: theme, palette: palette,
                        weight: weight, color: color, bold: true, italic: italic
                    ))
                    index = range.upperBound
                    continue
                }
            }

            // 斜体
            if rest.hasPrefix("*") || rest.hasPrefix("_") {
                let delimiter = String(rest.prefix(1))
                let start = rest.index(after: rest.startIndex)
                if start < rest.endIndex, let range = rest.range(of: delimiter, range: start..<rest.endIndex) {
                    flush()
                    let inner = String(rest[start..<range.lowerBound])
                    output.append(parse(
                        inner, size: size, theme: theme, palette: palette,
                        weight: weight, color: color, bold: bold, italic: true
                    ))
                    index = range.upperBound
                    continue
                }
            }

            // 链接 [label](url)
            if rest.hasPrefix("["), let closeBracket = rest.firstIndex(of: "]") {
                let parenIndex = rest.index(after: closeBracket)
                if parenIndex < rest.endIndex, rest[parenIndex] == "(",
                   let closeParen = rest[parenIndex...].firstIndex(of: ")") {
                    let label = String(rest[rest.index(after: rest.startIndex)..<closeBracket])
                    let urlText = String(rest[rest.index(after: parenIndex)..<closeParen])
                    if let url = URL(string: urlText), !label.isEmpty {
                        flush()
                        var piece = AttributedString(label)
                        piece.font = currentFont()
                        piece.foregroundColor = palette.interactive
                        piece.link = url
                        output.append(piece)
                        index = text.index(after: closeParen)
                        continue
                    }
                }
            }

            // 删除线：降级为弱化文本
            if rest.hasPrefix("~~"), let close = rest.range(of: "~~", range: rest.index(rest.startIndex, offsetBy: 2)..<rest.endIndex) {
                flush()
                let inner = String(rest[rest.index(rest.startIndex, offsetBy: 2)..<close.lowerBound])
                var piece = AttributedString(inner)
                piece.font = currentFont()
                piece.foregroundColor = palette.muted
                output.append(piece)
                index = close.upperBound
                continue
            }

            plain.append(rest[rest.startIndex])
            index = text.index(after: index)
        }

        flush()
        return output
    }
}

// MARK: - 块级渲染

struct MarkdownView: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let text: String
    var size: CGFloat = 15.5
    var muted: Bool = false

    private let blocks: [MarkdownBlock]

    init(text: String, size: CGFloat = 15.5, muted: Bool = false) {
        self.text = text
        self.size = size
        self.muted = muted
        self.blocks = MarkdownParser.parse(text)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(blocks) { block in
                blockView(block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func blockView(_ block: MarkdownBlock) -> some View {
        switch block.kind {
        case .heading(let level, let text):
            Text(InlineMarkdown.render(
                text,
                size: headingSize(level),
                theme: theme,
                palette: palette,
                weight: level <= 2 ? .bold : .semibold,
                bold: true
            ))
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, level == 1 ? 8 : 4)

        case .paragraph(let text):
            Text(InlineMarkdown.render(
                text,
                size: size,
                theme: theme,
                palette: palette,
                color: muted ? palette.muted : palette.text
            ))
            .lineSpacing(3.5)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)

        case .code(let language, let content):
            CodeBlockView(language: language, code: content)

        case .bullets(let items):
            VStack(alignment: .leading, spacing: 5) {
                ForEach(items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•")
                            .font(theme.mono(size * 0.9, .semibold))
                            .foregroundColor(palette.accent)
                        Text(InlineMarkdown.render(
                            item.text, size: size, theme: theme, palette: palette,
                            color: muted ? palette.muted : palette.text
                        ))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.leading, CGFloat(item.level) * 14)
                }
            }

        case .ordered(let items):
            VStack(alignment: .leading, spacing: 5) {
                ForEach(items) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(item.number ?? 1).")
                            .font(theme.mono(size * 0.85))
                            .foregroundColor(palette.muted)
                            .frame(minWidth: 18, alignment: .trailing)
                        Text(InlineMarkdown.render(
                            item.text, size: size, theme: theme, palette: palette,
                            color: muted ? palette.muted : palette.text
                        ))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                Rectangle()
                    .fill(palette.accent.opacity(0.6))
                    .frame(width: 2)
                Text(InlineMarkdown.render(
                    text, size: size, theme: theme, palette: palette, color: palette.muted
                ))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
            }
            .fixedSize(horizontal: false, vertical: true)

        case .rule:
            Hairline().padding(.vertical, 4)

        case .table(let header, let rows):
            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 0) {
                        ForEach(header.indices, id: \.self) { column in
                            Text(InlineMarkdown.render(
                                header[column], size: size - 1.5, theme: theme, palette: palette,
                                weight: .semibold, color: palette.text, bold: true
                            ))
                            .frame(minWidth: 96, maxWidth: 220, alignment: .leading)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                        }
                    }
                    .background(palette.element)
                    Hairline()
                    ForEach(rows.indices, id: \.self) { rowIndex in
                        HStack(spacing: 0) {
                            ForEach(rows[rowIndex].indices, id: \.self) { column in
                                Text(InlineMarkdown.render(
                                    rows[rowIndex][column], size: size - 1.5, theme: theme, palette: palette
                                ))
                                .frame(minWidth: 96, maxWidth: 220, alignment: .leading)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                            }
                        }
                        Hairline()
                    }
                }
            }
            .card(radius: 6, fill: palette.panel)
        }
    }

    private func headingSize(_ level: Int) -> CGFloat {
        switch level {
        case 1: return size + 6
        case 2: return size + 3.5
        case 3: return size + 1.5
        default: return size
        }
    }
}
