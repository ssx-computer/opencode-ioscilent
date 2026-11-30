//
//  SessionListView.swift
//  OpenCodeMobile
//

import SwiftUI

struct SessionListView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette

    @ObservedObject var store: SessionListStore

    @State private var showSettings = false
    @State private var openSession: Session?
    @State private var createdSession: Session?
    @State private var renaming: Session?
    @State private var deleting: Session?
    @State private var creating = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                searchBar
                filterBar
                content
            }
            .background(palette.background.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { brandBar }
                ToolbarItem(placement: .navigationBarTrailing) {
                    HStack(spacing: 2) {
                        IconButton(systemName: "plus", tint: palette.text, size: 14) {
                            createSession()
                        }
                        IconButton(systemName: "gearshape", size: 14) {
                            showSettings = true
                        }
                    }
                }
            }
            .background(
                Group {
                    if let session = openSession, let client = app.client {
                        NavigationLink(
                            isActive: Binding(
                                get: { openSession != nil },
                                set: { if !$0 { openSession = nil } }
                            ),
                            destination: {
                                ChatView(session: session, client: client, hub: app.hub)
                            },
                            label: { EmptyView() }
                        )
                    }
                    if let session = createdSession, let client = app.client {
                        NavigationLink(
                            isActive: Binding(
                                get: { createdSession != nil },
                                set: { if !$0 { createdSession = nil } }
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
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(app)
                .environmentObject(theme)
                .paletteEnvironment(palette)
        }
        .sheet(item: $renaming) { session in
            RenameSheet(
                initialTitle: session.title ?? "",
                onSave: { title in
                    Task { await store.rename(session, title: title) }
                }
            )
            .environmentObject(theme)
            .paletteEnvironment(palette)
        }
        .confirmationDialog(
            "删除这个会话？",
            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let session = deleting {
                    Task { await store.delete(session) }
                }
                deleting = nil
            }
            Button("取消", role: .cancel) { deleting = nil }
        } message: {
            Text("会话记录会从服务器上移除，且无法恢复。")
        }
        .onAppear {
            // List 的底层背景需要清掉，否则会盖住自定义的 palette.background。
            UITableView.appearance().backgroundColor = .clear
        }
        .task {
            await store.loadIfNeeded()
        }
        .onChange(of: store.searchText) { _ in
            store.scheduleSearch()
        }
    }

    // MARK: 顶部

    private var brandBar: some View {
        HStack(spacing: 6) {
            Wordmark(size: 14, showPrompt: true)
            Circle()
                .fill(connectionColor)
                .frame(width: 4, height: 4)
            Text(app.serverInfo.map { "v\($0.version)" } ?? app.activeServer?.hostLabel ?? "")
                .font(theme.mono(8.5))
                .foregroundColor(palette.faint)
        }
    }

    private var connectionColor: Color {
        if app.streamConnected { return palette.success }
        if case .failed = app.phase { return palette.error }
        return palette.warning
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 12, weight: .regular))
                .foregroundColor(palette.faint)

            TextField("搜索会话", text: $store.searchText)
                .font(theme.ui(13.5))
                .foregroundColor(palette.text)
                .autocapitalization(.none)
                .disableAutocorrection(true)

            if !store.searchText.isEmpty {
                Button {
                    store.searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 12))
                        .foregroundColor(palette.faint)
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.horizontal, 11)
        .frame(height: 36)
        .card(radius: Metrics.radius, fill: palette.panel)
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var filterBar: some View {
        HStack(spacing: 8) {
            filterPill(title: "最近", active: !store.showArchived) {
                store.showArchived = false
            }
            filterPill(title: "归档", active: store.showArchived) {
                store.showArchived = true
            }

            Spacer()

            if store.isLoading {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: palette.faint))
                    .scaleEffect(0.6)
            } else {
                Text("\(store.sessions.count) 个会话")
                    .font(theme.mono(9.5))
                    .foregroundColor(palette.faint)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private func filterPill(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.15)) { action() }
        } label: {
            Text(title)
                .font(theme.ui(12, active ? .semibold : .regular))
                .foregroundColor(active ? palette.text : palette.muted)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(active ? palette.element : Color.clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(active ? palette.border : Color.clear, lineWidth: Metrics.hairline)
                )
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: 列表

    @ViewBuilder
    private var content: some View {
        if store.isEmpty {
            VStack {
                Spacer()
                if store.showArchived {
                    EmptyStateView(
                        icon: "archivebox",
                        title: "没有归档会话",
                        message: "归档的会话会出现在这里，方便随时翻回旧上下文。"
                    )
                } else {
                    EmptyStateView(
                        icon: "terminal",
                        title: "还没有会话",
                        message: "新建一个会话，向你的 agent 提第一个问题。",
                        actionTitle: "新建会话"
                    ) {
                        createSession()
                    }
                }
                Spacer()
            }
        } else {
            List {
                ForEach(SessionGrouping.groups(store.sessions)) { group in
                    Section(header: sectionHeader(group.title)) {
                        ForEach(group.sessions) { session in
                            Button {
                                openSession = session
                            } label: {
                                SessionRow(
                                    session: session,
                                    running: store.running.contains(session.id) || session.isRunning,
                                    showSeparator: session.id != group.sessions.last?.id
                                )
                            }
                            .buttonStyle(PressableStyle(scale: 0.995))
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    deleting = session
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                                Button {
                                    Task { await store.setArchived(session, archived: !session.isArchived) }
                                } label: {
                                    Label(session.isArchived ? "恢复" : "归档",
                                          systemImage: session.isArchived ? "tray.and.arrow.up" : "archivebox")
                                }
                                .tint(palette.reasoning)
                            }
                            .contextMenu {
                                Button {
                                    renaming = session
                                } label: {
                                    Label("重命名", systemImage: "pencil")
                                }
                                Button {
                                    UIPasteboard.general.string = session.id
                                    app.toast.show("已复制会话 ID")
                                } label: {
                                    Label("复制会话 ID", systemImage: "document.on.document")
                                }
                                Button {
                                    Task { await store.setArchived(session, archived: !session.isArchived) }
                                } label: {
                                    Label(session.isArchived ? "恢复到最近" : "归档",
                                          systemImage: session.isArchived ? "tray.and.arrow.up" : "archivebox")
                                }
                                Divider()
                                Button(role: .destructive) {
                                    deleting = session
                                } label: {
                                    Label("删除", systemImage: "trash")
                                }
                            }
                            .onAppear {
                                Task { await store.loadMore(current: session) }
                            }
                        }
                    }
                }

                if store.isLoadingMore {
                    HStack {
                        Spacer()
                        LoadingRow(text: "加载更多")
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }
            }
            .listStyle(.plain)
            .refreshable {
                await store.load(reset: true)
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack(spacing: 8) {
            Eyebrow(text: title, size: 9.5)
            Hairline()
        }
        .padding(.top, 10)
        .padding(.bottom, 2)
        .padding(.horizontal, 15)
        .background(palette.background)
        .listRowInsets(EdgeInsets())
    }

    // MARK: 行为

    private func createSession() {
        guard !creating else { return }
        creating = true
        theme.impact()
        Task {
            let session = await store.createSession()
            await MainActor.run {
                creating = false
                if let session {
                    createdSession = session
                } else if let error = store.errorMessage {
                    app.toast.show(error, kind: .error)
                }
            }
        }
    }
}

// MARK: - 重命名

struct RenameSheet: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    @State var text: String
    var onSave: (String) -> Void

    init(initialTitle: String, onSave: @escaping (String) -> Void) {
        _text = State(initialValue: initialTitle)
        self.onSave = onSave
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Eyebrow(text: "重命名会话")
                Spacer()
                Button {
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(palette.muted)
                }
                .buttonStyle(PressableStyle())
            }

            TextField("会话标题", text: $text)
                .font(theme.ui(15))
                .foregroundColor(palette.text)
                .padding(12)
                .card(radius: Metrics.radius, fill: palette.panel)

            HStack(spacing: 10) {
                Button {
                    presentationMode.wrappedValue.dismiss()
                } label: {
                    Text("取消")
                        .font(theme.ui(14, .medium))
                        .foregroundColor(palette.muted)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .overlay(
                            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                        )
                }
                .buttonStyle(PressableStyle())

                FilledButton(title: "保存", enabled: !text.trimmingCharacters(in: .whitespaces).isEmpty) {
                    onSave(text.trimmingCharacters(in: .whitespaces))
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
        .padding(18)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(palette.background.ignoresSafeArea())
    }
}
