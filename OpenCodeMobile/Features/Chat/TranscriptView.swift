//
//  TranscriptView.swift
//  OpenCodeMobile
//

import SwiftUI

struct TranscriptView: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette

    @ObservedObject var store: ChatStore

    @State private var autoScroll = true

    private let bottomID = "transcript.bottom"

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    if store.hasOlder {
                        Button {
                            Task { await store.loadOlder() }
                        } label: {
                            HStack(spacing: 6) {
                                if store.isLoadingOlder {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: palette.faint))
                                        .scaleEffect(0.5)
                                }
                                Text("加载更早的消息")
                                    .font(theme.mono(9.5))
                            }
                            .foregroundColor(palette.muted)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                        }
                        .buttonStyle(PressableStyle())
                    }

                    if store.messages.isEmpty && !store.isLoading {
                        welcome
                    }

                    ForEach(store.messages) { message in
                        messageView(message)
                    }

                    if let pending = store.pendingPrompt {
                        PendingPromptRow(prompt: pending)
                    }

                    if store.isBusy && store.streamingMessageID == nil {
                        HStack {
                            TypingIndicator()
                            Spacer(minLength: 0)
                        }
                    }

                    Color.clear
                        .frame(height: 1)
                        .id(bottomID)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)
            }
            .simultaneousGesture(
                DragGesture().onChanged { _ in
                    autoScroll = false
                }
            )
            .onChange(of: store.messages.count) { _ in scroll(proxy) }
            .onChange(of: store.liveText) { _ in scroll(proxy) }
            .onChange(of: store.liveReasoning) { _ in scroll(proxy) }
            .onChange(of: store.isBusy) { _ in scroll(proxy) }
            .onChange(of: store.isLoading) { loading in
                if !loading {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        proxy.scrollTo(bottomID, anchor: .bottom)
                    }
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if !autoScroll {
                    Button {
                        autoScroll = true
                        withAnimation(.easeOut(duration: 0.2)) {
                            proxy.scrollTo(bottomID, anchor: .bottom)
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.down")
                                .font(.system(size: 9, weight: .semibold))
                            Text("最新")
                                .font(theme.mono(9))
                        }
                        .foregroundColor(palette.text)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            Capsule().fill(palette.elementRaised)
                        )
                        .overlay(
                            Capsule().strokeBorder(palette.borderStrong, lineWidth: Metrics.hairline)
                        )
                    }
                    .buttonStyle(PressableStyle())
                    .padding(.trailing, 14)
                    .padding(.bottom, 10)
                }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                    proxy.scrollTo(bottomID, anchor: .bottom)
                }
            }
        }
    }

    // MARK: 行

    @ViewBuilder
    private func messageView(_ message: ChatMessage) -> some View {
        switch message {
        case .user(let user):
            UserMessageRow(message: user)
        case .assistant(let assistant):
            AssistantRow(
                message: assistant,
                liveText: store.liveText[assistant.id],
                liveReasoning: store.liveReasoning[assistant.id],
                isStreaming: store.isBusy && store.streamingMessageID == assistant.id
            )
        case .system(let system):
            SystemRow(message: system)
        case .shell(let shell):
            ShellMessageRow(message: shell)
        case .compaction(let compaction):
            CompactionRow(message: compaction)
        case .idle(let idle):
            IdleRow(message: idle)
        case .synthetic(let synthetic):
            SyntheticRow(message: synthetic)
        case .notice:
            EmptyView()
        }
    }

    // MARK: 空状态

    private var welcome: some View {
        VStack(alignment: .leading, spacing: 16) {
            Wordmark(size: 18)
            Text("向 agent 描述你要做的事。\n它会读写文件、运行命令，并把每一步摊开给你看。")
                .font(theme.ui(15))
                .foregroundColor(palette.muted)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 7) {
                hint("解释一下这个仓库的目录结构")
                hint("找出上周引入的性能回退")
                hint("给登录模块补一组测试")
            }
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 40)
    }

    private func hint(_ text: String) -> some View {
        HStack(spacing: 8) {
            Text("›")
                .font(theme.mono(12, .semibold))
                .foregroundColor(palette.accent.opacity(0.8))
            Text(text)
                .font(theme.ui(13))
                .foregroundColor(palette.faint)
        }
    }

    // MARK: 滚动

    private func scroll(_ proxy: ScrollViewProxy) {
        guard autoScroll else { return }
        DispatchQueue.main.async {
            withAnimation(.easeOut(duration: 0.12)) {
                proxy.scrollTo(bottomID, anchor: .bottom)
            }
        }
    }
}
