//
//  CodeBlockView.swift
//  OpenCodeMobile
//

import SwiftUI

struct CodeBlockView: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let language: String?
    let code: String

    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Eyebrow(text: displayLanguage)
                Spacer(minLength: 8)
                Button(action: copy) {
                    HStack(spacing: 4) {
                        Image(systemName: copied ? "checkmark" : "doc.on.doc")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(copied ? "已复制" : "复制")
                            .font(theme.mono(10))
                    }
                    .foregroundColor(copied ? palette.success : palette.muted)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.leading, 11)
            .padding(.trailing, 6)
            .padding(.vertical, 6)

            Hairline()

            ScrollView(.horizontal, showsIndicators: false) {
                Text(SyntaxHighlighter.highlight(
                    code,
                    language: language,
                    palette: palette,
                    theme: theme,
                    size: 12.5
                ))
                .textSelection(.enabled)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.isDark ? Color(hex: 0x101010) : palette.element.opacity(0.6))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
        )
    }

    private var displayLanguage: String {
        guard let language, !language.isEmpty else { return "code" }
        return language
    }

    private func copy() {
        UIPasteboard.general.string = code
        theme.impact()
        withAnimation(.easeOut(duration: 0.15)) { copied = true }
        Task {
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.15)) { copied = false }
            }
        }
    }
}
