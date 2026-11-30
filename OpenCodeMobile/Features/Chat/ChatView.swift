//
//  ChatView.swift
//  OpenCodeMobile
//

import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    @StateObject private var store: ChatStore
    private let initialSession: Session

    @State private var showDiff = false
    @State private var showRename = false
    @State private var confirmDelete = false
    @State private var forked: Session?
    @State private var busyAction = false

    init(session: Session, client: APIClient, hub: EventHub) {
        self.initialSession = session
        _store = StateObject(wrappedValue: ChatStore(sessionID: session.id, client: client, hub: hub))
    }

    var body: some View {
        VStack(spacing: 0) {
            if !app.streamConnected {
                offlineStrip
            }
            TranscriptView(store: store)
        }
        .background(palette.background.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            ComposerView(store: store)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) { header }
            ToolbarItem(placement: .navigationBarTrailing) { menu }
        }
        .background(
            Group {
                if let session = forked, let client = app.client {
                    NavigationLink(
                        isActive: Binding(
                            get: { forked != nil },
                            set: { if !$0 { forked = nil } }
                        ),
                        destination: {
                            ChatView(session: session, client: client, hub: app.hub)
                        },
                        label: { EmptyView() }
                    )
                }
            }
            .hidden()
        )
        .sheet(isPresented: $showDiff) {
            SessionDiffSheet(loader: { try await store.diff() })
                .environmentObject(theme)
                .paletteEnvironment(palette)
        }
        .sheet(isPresented: $showRename) {
            RenameSheet(initialTitle: store.session?.title ?? initialSession.title ?? "") { title in
                Task { await store.rename(title) }
            }
            .environmentObject(theme)
            .paletteEnvironment(palette)
        }
        .confirmationDialog("删除这个会话？", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("删除", role: .destructive) { deleteSession() }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会话记录会从服务器上移除，且无法恢复。")
        }
        .task {
            await store.start()
        }
        .onDisappear {
            store.stop()
        }
        .onChange(of: store.errorMessage) { message in
            if let message, !message.isEmpty {
                app.toast.show(message, kind: .error)
            }
        }
    }

    // MARK: 头部

    private var header: some View {
        VStack(spacing: 1) {
            Text(store.session?.displayTitle ?? initialSession.displayTitle)
                .font(theme.ui(13.5, .semibold))
                .foregroundColor(palette.text)
                .lineLimit(1)
                .truncationMode(.tail)

            HStack(spacing: 4) {
                StatusDot(color: statusColor, pulsing: store.isBusy, size: 4)
                Text(statusText)
                    .font(theme.mono(8.5))
                    .foregroundColor(palette.faint)
                if let cost = store.session?.costText, !cost.isEmpty {
                    Text("·")
                        .font(theme.mono(8))
                        .foregroundColor(palette.faint)
                    Text(cost)
                        .font(theme.mono(8.5))
                        .foregroundColor(palette.faint)
                }
            }
        }
        .frame(maxWidth: 240)
    }

    private var statusColor: Color {
        switch store.status {
        case .busy: return palette.accent
        case .retry: return palette.warning
        case .idle: return palette.success.opacity(0.8)
        }
    }

    private var statusText: String {
        switch store.status {
        case .busy: return "working"
        case .retry(let attempt, _, _): return "retry \(attempt)"
        case .idle: return "idle"
        }
    }

    // MARK: 菜单

    private var menu: some View {
        Menu {
            Button {
                showDiff = true
            } label: {
                Label("查看变更", systemImage: "plus.forwardslash.minus")
            }

            Button {
                showRename = true
            } label: {
                Label("重命名", systemImage: "pencil")
            }

            Button {
                fork()
            } label: {
                Label("分叉会话", systemImage: "arrow.triangle.branch")
            }

            Button {
                Task { await store.compact() }
            } label: {
                Label("压缩上下文", systemImage: "arrow.down.right.and.arrow.up.left")
            }

            Divider()

            Button {
                UIPasteboard.general.string = store.sessionID
                app.toast.show("已复制会话 ID")
            } label: {
                Label("复制会话 ID", systemImage: "document.on.document")
            }

            Button {
                archive()
            } label: {
                Label("归档", systemImage: "archivebox")
            }

            Divider()

            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Label("删除会话", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(palette.text)
                .frame(width: 30, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(palette.element)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                )
        }
    }

    // MARK: 断线提示

    private var offlineStrip: some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 9, weight: .medium))
            Text("实时连接中断，正在重连…")
                .font(theme.mono(9))
            Spacer(minLength: 0)
        }
        .foregroundColor(palette.warning)
        .padding(.horizontal, 14)
        .padding(.vertical, 5)
        .background(palette.warning.opacity(0.08))
        .overlay(Hairline(), alignment: .bottom)
    }

    // MARK: 操作

    private func fork() {
        guard !busyAction else { return }
        busyAction = true
        Task {
            let session = await store.fork()
            await MainActor.run {
                busyAction = false
                if let session {
                    forked = session
                }
            }
        }
    }

    private func archive() {
        guard !busyAction else { return }
        busyAction = true
        Task {
            do {
                try await store.api.updateSession(store.sessionID, archived: true)
                await MainActor.run {
                    app.toast.show("已归档", kind: .success)
                    presentationMode.wrappedValue.dismiss()
                }
            } catch {
                await MainActor.run {
                    app.toast.show(error.localizedDescription, kind: .error)
                }
            }
            await MainActor.run { busyAction = false }
        }
    }

    private func deleteSession() {
        Task {
            do {
                try await store.api.deleteSession(store.sessionID)
                await MainActor.run {
                    app.toast.show("会话已删除", kind: .success)
                    presentationMode.wrappedValue.dismiss()
                }
            } catch {
                await MainActor.run {
                    app.toast.show(error.localizedDescription, kind: .error)
                }
            }
        }
    }
}
