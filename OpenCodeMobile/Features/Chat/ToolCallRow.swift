//
//  ToolCallRow.swift
//  OpenCodeMobile
//
//  一次工具调用就是一张可展开的卡片：标题行给出「做了什么」，
//  展开后是输入、差异与输出。运行中的调用保留骨架，完成后收敛为一行。
//

import SwiftUI

enum ToolPresentation {
    static func icon(for name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("read") { return "doc.text" }
        if lower.contains("edit") || lower.contains("write") || lower.contains("patch") { return "square.and.pencil" }
        if lower.contains("bash") || lower.contains("shell") || lower.contains("exec") { return "terminal" }
        if lower.contains("grep") || lower.contains("search") { return "magnifyingglass" }
        if lower.contains("glob") || lower.contains("list") || lower.contains("ls") { return "folder" }
        if lower.contains("fetch") || lower.contains("web") { return "globe" }
        if lower.contains("task") || lower.contains("agent") || lower.contains("subagent") { return "arrow.triangle.branch" }
        if lower.contains("todo") { return "checklist" }
        if lower.contains("skill") { return "sparkles" }
        if lower.contains("question") { return "questionmark.bubble" }
        return "wrench.and.screwdriver"
    }

    static func subtitle(name: String, input: JSONObject) -> String {
        let lower = name.lowercased()
        if lower.contains("bash") || lower.contains("shell") || lower.contains("exec") {
            return input.firstString(["command", "cmd"]) ?? ""
        }
        if lower.contains("grep") {
            let pattern = input.firstString(["pattern", "query"]) ?? ""
            let path = input.firstString(["path", "include", "filePath"]) ?? ""
            return path.isEmpty ? pattern : "\(pattern)  ·  \(path)"
        }
        if lower.contains("glob") || lower.contains("read") || lower.contains("edit")
            || lower.contains("write") || lower.contains("patch") {
            return input.firstString(["filePath", "path", "filename", "file", "url", "target"]) ?? ""
        }
        if lower.contains("fetch") {
            return input.firstString(["url", "query"]) ?? ""
        }
        if lower.contains("task") {
            return input.firstString(["description", "prompt", "agent"]) ?? ""
        }
        if let first = input.firstString(["description", "query", "pattern", "name", "command"]) {
            return first
        }
        if let key = input.keys.sorted().first, let value = input[key]?.stringValue, !value.isEmpty {
            return value
        }
        return ""
    }

    static func duration(part: ToolPart) -> String? {
        guard let created = part.time?.created, let completed = part.time?.completed else { return nil }
        let ms = completed - created
        if ms < 1000 { return "\(Int(ms))ms" }
        return String(format: "%.1fs", ms / 1000)
    }
}

struct ToolCallRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let part: ToolPart

    @State private var toggled: Bool? = nil

    private var expanded: Bool {
        toggled ?? (part.state.isFailed || theme.expandTools)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header

            if expanded {
                Hairline()
                bodyContent
                    .transition(.opacity)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.isDark ? palette.panel : palette.element.opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(
                    part.state.isFailed ? palette.error.opacity(0.4) : palette.border,
                    lineWidth: Metrics.hairline
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous))
    }

    // MARK: 标题

    private var header: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { toggled = !expanded }
        } label: {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(palette.element)
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                    Image(systemName: ToolPresentation.icon(for: part.name))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(iconColor)
                }
                .frame(width: 24, height: 24)

                VStack(alignment: .leading, spacing: 1) {
                    Text(part.name)
                        .font(theme.mono(11, .medium))
                        .foregroundColor(palette.text)
                        .lineLimit(1)
                    let subtitle = ToolPresentation.subtitle(name: part.name, input: part.state.input)
                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(theme.mono(9.5))
                            .foregroundColor(palette.faint)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }

                Spacer(minLength: 6)

                statusView

                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(palette.faint)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle(scale: 0.995))
    }

    private var iconColor: Color {
        if part.state.isFailed { return palette.error }
        if part.state.isRunning { return palette.accent }
        return palette.muted
    }

    @ViewBuilder
    private var statusView: some View {
        if part.state.isRunning {
            HStack(spacing: 5) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: palette.accent))
                    .scaleEffect(0.5)
                Text("运行中")
                    .font(theme.mono(8.5))
                    .foregroundColor(palette.accent)
            }
        } else if part.state.isFailed {
            Text("失败")
                .font(theme.mono(8.5, .medium))
                .foregroundColor(palette.error)
        } else if let duration = ToolPresentation.duration(part: part) {
            Text(duration)
                .font(theme.mono(8.5))
                .foregroundColor(palette.faint)
        } else {
            Image(systemName: "checkmark")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundColor(palette.success.opacity(0.8))
        }
    }

    // MARK: 内容

    @ViewBuilder
    private var bodyContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let error = part.state.errorMessage {
                Text(error)
                    .font(theme.mono(10))
                    .foregroundColor(palette.error)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if isTodoTool && !todoItems.isEmpty {
                todoList
            } else {
                if let diff = diffText, !diff.isEmpty {
                    DiffBlockView(patch: diff)
                        .frame(maxHeight: 320)
                }

                let output = part.state.outputText
                if !output.isEmpty {
                    sectionLabel("输出")
                    outputView(output)
                }

                let input = part.state.input
                if !input.isEmpty && output.isEmpty && diffText == nil {
                    sectionLabel("参数")
                    inputView(input)
                } else if !input.isEmpty && (diffText != nil || !output.isEmpty) {
                    disclosureInput(input)
                }
            }
        }
    }

    private var diffText: String? {
        let metadata = part.state.metadata
        if let value = metadata["diff"]?.stringValue, !value.isEmpty { return value }
        if let value = metadata["patch"]?.stringValue, !value.isEmpty { return value }
        if let value = part.state.input["diff"]?.stringValue, !value.isEmpty { return value }
        return nil
    }

    private var isTodoTool: Bool { part.name.lowercased().contains("todo") }

    private var todoItems: [AnyJSON] {
        part.state.input["todos"]?.arrayValue ?? []
    }

    private var todoList: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(todoItems.indices, id: \.self) { index in
                let item = todoItems[index]
                let content = item["content"]?.stringValue ?? item["text"]?.stringValue ?? ""
                let status = item["status"]?.stringValue ?? "pending"
                HStack(alignment: .top, spacing: 7) {
                    Image(systemName: todoIcon(status))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(todoColor(status))
                        .padding(.top, 1)
                    Text(content)
                        .font(theme.ui(12))
                        .foregroundColor(status == "completed" ? palette.muted : palette.text)
                        .strikethrough(status == "completed", color: palette.faint)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(10)
    }

    private func todoIcon(_ status: String) -> String {
        switch status {
        case "completed": return "checkmark.circle.fill"
        case "in_progress": return "circle.dotted"
        default: return "circle"
        }
    }

    private func todoColor(_ status: String) -> Color {
        switch status {
        case "completed": return palette.success
        case "in_progress": return palette.accent
        default: return palette.faint
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(theme.mono(8.5, .medium))
            .tracking(0.8)
            .foregroundColor(palette.faint)
            .padding(.horizontal, 10)
            .padding(.top, 9)
            .padding(.bottom, 4)
    }

    private func outputView(_ text: String) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(trim(text))
                .font(theme.mono(10.5))
                .foregroundColor(palette.muted)
                .textSelection(.enabled)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
        }
        .frame(maxHeight: 340)
        .contextMenu {
            Button {
                UIPasteboard.general.string = text
            } label: {
                Label("复制输出", systemImage: "doc.on.doc")
            }
        }
    }

    private func inputView(_ input: JSONObject) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Text(trim(input.prettyPrinted))
                .font(theme.mono(10))
                .foregroundColor(palette.faint)
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
        }
        .frame(maxHeight: 220)
    }

    private func disclosureInput(_ input: JSONObject) -> some View {
        DisclosureGroup {
            inputView(input)
        } label: {
            Text("参数")
                .font(theme.mono(8.5, .medium))
                .foregroundColor(palette.faint)
        }
        .accentColor(palette.faint)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
    }

    private func trim(_ text: String) -> String {
        if text.count > 6000 {
            return String(text.prefix(6000)) + "\n… 输出已截断"
        }
        return text
    }
}
