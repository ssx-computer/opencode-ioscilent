//
//  AssistantRow.swift
//  OpenCodeMobile
//

import SwiftUI

struct AssistantRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let message: AssistantMessage
    var liveText: String?
    var liveReasoning: String?
    var isStreaming: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            header

            ForEach(message.content.indices, id: \.self) { index in
                partView(message.content[index])
            }

            if let liveReasoning, !liveReasoning.isEmpty {
                ReasoningBlock(text: liveReasoning, isLive: true)
            }

            if let liveText, !liveText.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    MarkdownView(text: liveText, size: 15.5)
                    StreamingCaret()
                }
            } else if isStreaming && message.content.isEmpty {
                TypingIndicator()
            }

            if let error = message.error {
                errorBanner(error)
            }

            if let retry = message.retry, message.error == nil {
                retryBanner(retry)
            }

            footer
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 头部

    private var header: some View {
        HStack(spacing: 6) {
            Text(">")
                .font(theme.mono(10.5, .bold))
                .foregroundColor(palette.accent.opacity(0.9))
            Text("opencode")
                .font(theme.mono(10.5, .medium))
                .foregroundColor(palette.muted)
            if let model = message.model {
                Text("·").font(theme.mono(9)).foregroundColor(palette.faint)
                Text(shortModel(model))
                    .font(theme.mono(9.5))
                    .foregroundColor(palette.faint)
                    .lineLimit(1)
            }
            if let agent = message.agent, agent != "build" {
                Text("·").font(theme.mono(9)).foregroundColor(palette.faint)
                Text(agent)
                    .font(theme.mono(9.5))
                    .foregroundColor(palette.faint)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            Text(RelativeTime.clock(Date(timeIntervalSince1970: message.time.created / 1000)))
                .font(theme.mono(9))
                .foregroundColor(palette.faint.opacity(0.8))
        }
    }

    private func shortModel(_ model: ModelRef) -> String {
        var text = model.id
        if text.count > 34 { text = String(text.suffix(34)) }
        if let variant = model.variant, !variant.isEmpty {
            text += ":" + variant
        }
        return text
    }

    // MARK: 片段

    @ViewBuilder
    private func partView(_ part: ContentPart) -> some View {
        switch part {
        case .text(let text):
            if !text.isEmpty {
                MarkdownView(text: text, size: 15.5)
            }
        case .reasoning(let text, let completed):
            if !text.isEmpty {
                ReasoningBlock(text: text, isLive: !completed)
            }
        case .tool(let tool):
            ToolCallRow(part: tool)
        case .unknown:
            EmptyView()
        }
    }

    // MARK: 状态

    private func errorBanner(_ error: SessionErrorInfo) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 10, weight: .semibold))
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.type.replacingOccurrences(of: "_", with: " "))
                    .font(theme.mono(9.5, .semibold))
                Text(error.message)
                    .font(theme.ui(12))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundColor(palette.error)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(palette.error.opacity(0.09))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(palette.error.opacity(0.25), lineWidth: Metrics.hairline)
        )
    }

    private func retryBanner(_ retry: AssistantMessage.Retry) -> some View {
        HStack(spacing: 7) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: palette.warning))
                .scaleEffect(0.55)
            Text("第 \(retry.attempt) 次重试")
                .font(theme.mono(9.5))
                .foregroundColor(palette.warning)
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var footer: some View {
        if let tokens = message.tokens, tokens.total > 0 {
            HStack(spacing: 6) {
                Text("\(format(tokens.input)) in")
                Text("·")
                Text("\(format(tokens.output)) out")
                if tokens.reasoning > 0 {
                    Text("·")
                    Text("\(format(tokens.reasoning)) think")
                }
                if let cost = message.cost, cost > 0 {
                    Text("·")
                    Text(cost < 0.01 ? String(format: "$%.4f", cost) : String(format: "$%.2f", cost))
                }
                Spacer(minLength: 0)
            }
            .font(theme.mono(8.5))
            .foregroundColor(palette.faint.opacity(0.85))
        }
    }

    private func format(_ value: Double) -> String {
        if value >= 1000 {
            return String(format: "%.1fk", value / 1000)
        }
        return String(Int(value))
    }
}

// MARK: - 思考

struct ReasoningBlock: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let text: String
    var isLive: Bool = false

    @State private var toggled: Bool? = nil

    private var expanded: Bool { toggled ?? theme.showReasoning }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { toggled = !expanded }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: isLive ? "ellipsis" : "sparkles")
                        .font(.system(size: 9, weight: .medium))
                    Text(isLive ? "思考中" : "思考过程")
                        .font(theme.mono(9.5, .medium))
                    if !isLive {
                        Text("\(text.count) 字")
                            .font(theme.mono(8.5))
                            .foregroundColor(palette.faint)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                }
                .foregroundColor(palette.reasoning)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())

            if expanded {
                HStack(alignment: .top, spacing: 8) {
                    Rectangle()
                        .fill(palette.reasoning.opacity(0.35))
                        .frame(width: 1.5)
                    MarkdownView(text: text, size: 13, muted: true)
                }
                .padding(.leading, 2)
                .transition(.opacity)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(palette.reasoning.opacity(0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(palette.reasoning.opacity(0.16), lineWidth: Metrics.hairline)
        )
    }
}

// MARK: - 生成中

struct StreamingCaret: View {
    @Environment(\.palette) private var palette
    @State private var visible = true

    var body: some View {
        Rectangle()
            .fill(palette.accent)
            .frame(width: 6.5, height: 14)
            .opacity(visible ? 1 : 0.15)
            .onAppear {
                withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                    visible = false
                }
            }
    }
}

struct TypingIndicator: View {
    @Environment(\.palette) private var palette
    @State private var animate = false

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(palette.muted)
                    .frame(width: 4, height: 4)
                    .opacity(animate ? 0.85 : 0.25)
                    .animation(
                        .easeInOut(duration: 0.55)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.16),
                        value: animate
                    )
            }
        }
        .padding(.vertical, 4)
        .onAppear { animate = true }
    }
}
