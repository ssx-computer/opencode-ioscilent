//
//  MessageRows.swift
//  OpenCodeMobile
//
//  用户输入、系统提示、Shell、压缩标记、结束标记。
//

import SwiftUI

// MARK: - 用户

struct UserMessageRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let message: UserMessage

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Rectangle()
                .fill(palette.accent.opacity(0.75))
                .frame(width: 2)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Eyebrow(text: "你", color: palette.accent, size: 9)
                    Text(RelativeTime.clock(Date(timeIntervalSince1970: message.time.created / 1000)))
                        .font(theme.mono(9))
                        .foregroundColor(palette.faint)
                    Spacer(minLength: 0)
                }

                MarkdownView(text: message.text, size: 15)

                if !message.files.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(message.files, id: \.self) { file in
                            HStack(spacing: 4) {
                                Image(systemName: file.isImage ? "photo" : "doc")
                                    .font(.system(size: 9, weight: .medium))
                                Text(file.displayName)
                                    .font(theme.mono(9.5))
                                    .lineLimit(1)
                            }
                            .foregroundColor(palette.muted)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 4, style: .continuous)
                                    .fill(palette.background.opacity(0.5))
                            )
                        }
                    }
                }
            }
            .padding(.leading, 11)
            .padding(.trailing, 12)
            .padding(.vertical, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.element)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
        )
        .clipShape(RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous))
    }
}

// MARK: - 正在发送

struct PendingPromptRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let prompt: PendingPrompt

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            Rectangle()
                .fill(palette.accent.opacity(0.4))
                .frame(width: 2)

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Eyebrow(text: "发送中", color: palette.accent, size: 9)
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: palette.faint))
                        .scaleEffect(0.55)
                    Spacer(minLength: 0)
                }
                MarkdownView(text: prompt.text, size: 15, muted: true)
                if !prompt.attachments.isEmpty {
                    Text(prompt.attachments.joined(separator: " · "))
                        .font(theme.mono(9.5))
                        .foregroundColor(palette.faint)
                }
            }
            .padding(.leading, 11)
            .padding(.trailing, 12)
            .padding(.vertical, 10)
        }
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.element.opacity(0.55))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
        )
        .clipShape(RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous))
    }
}

// MARK: - 系统提示

struct SystemRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let message: SystemMessage

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Rectangle()
                .fill(palette.borderStrong)
                .frame(width: 1)
            VStack(alignment: .leading, spacing: 3) {
                Eyebrow(text: "system", size: 8.5)
                Text(message.description ?? "上下文已更新")
                    .font(theme.ui(12))
                    .foregroundColor(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Shell

struct ShellMessageRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let message: ShellMessage

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 7) {
                Text("$")
                    .font(theme.mono(11, .bold))
                    .foregroundColor(palette.success)
                Text(message.command)
                    .font(theme.mono(11))
                    .foregroundColor(palette.text)
                    .lineLimit(2)
                Spacer(minLength: 6)
                if let exit = message.exit {
                    Text("exit \(exit)")
                        .font(theme.mono(9))
                        .foregroundColor(exit == 0 ? palette.faint : palette.error)
                } else if message.status == "running" {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: palette.faint))
                        .scaleEffect(0.55)
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 8)

            if let output = message.output?.output, !output.isEmpty {
                Hairline()
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(output)
                        .font(theme.mono(10.5))
                        .foregroundColor(palette.muted)
                        .fixedSize(horizontal: true, vertical: false)
                        .textSelection(.enabled)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                }
                .frame(maxHeight: 220)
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
        .clipShape(RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous))
    }
}

// MARK: - 上下文压缩

struct CompactionRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager
    @State private var expanded = false

    let message: CompactionMessage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(palette.reasoning)
                    Text(statusText)
                        .font(theme.mono(10.5, .medium))
                        .foregroundColor(palette.muted)
                    Spacer(minLength: 0)
                    if message.summary != nil {
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundColor(palette.faint)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())

            if expanded, let summary = message.summary, !summary.isEmpty {
                MarkdownView(text: summary, size: 13, muted: true)
                    .padding(.leading, 17)
            }
            if case .failed = statusKind, let error = message.error {
                Text(error.message)
                    .font(theme.mono(10))
                    .foregroundColor(palette.error)
                    .padding(.leading, 17)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.reasoning.opacity(0.07))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.reasoning.opacity(0.2), lineWidth: Metrics.hairline)
        )
    }

    private enum StatusKind {
        case running, completed, failed
    }

    private var statusKind: StatusKind {
        switch message.status {
        case "running": return .running
        case "failed": return .failed
        default: return .completed
        }
    }

    private var statusText: String {
        switch statusKind {
        case .running: return "正在压缩上下文…"
        case .failed: return "上下文压缩失败"
        case .completed:
            return message.reason == "manual" ? "上下文已压缩" : "自动压缩了上下文"
        }
    }
}

// MARK: - 结束标记

struct IdleRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let message: IdleMessage

    var body: some View {
        Group {
            if message.outcome == "succeeded" {
                EmptyView()
            } else {
                HStack(spacing: 7) {
                    Image(systemName: message.outcome == "interrupted" ? "stop.circle" : "exclamationmark.circle")
                        .font(.system(size: 10, weight: .medium))
                    Text(message.error?.message ?? (message.outcome == "interrupted" ? "已中断本轮生成" : "本轮生成失败"))
                        .font(theme.mono(10))
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .foregroundColor(message.outcome == "interrupted" ? palette.warning : palette.error)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill((message.outcome == "interrupted" ? palette.warning : palette.error).opacity(0.08))
                )
            }
        }
    }
}

// MARK: - 合成消息

struct SyntheticRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager
    @State private var expanded = false

    let message: SyntheticMessage

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { expanded.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "text.badge.plus")
                        .font(.system(size: 9))
                    Text(message.description ?? "系统注入的上下文")
                        .font(theme.mono(9.5))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                }
                .foregroundColor(palette.faint)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())

            if expanded {
                Text(message.text)
                    .font(theme.mono(10))
                    .foregroundColor(palette.muted)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(palette.element.opacity(0.5))
        )
    }
}
