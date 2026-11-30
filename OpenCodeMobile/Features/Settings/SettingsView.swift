//
//  SettingsView.swift
//  OpenCodeMobile
//

import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    @State private var showServerEditor = false
    @State private var showDisconnectConfirm = false
    @State private var refreshing = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    connectionSection
                    appearanceSection
                    behaviorSection
                    aboutSection
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14, .semibold))
                        .foregroundColor(palette.accent)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .sheet(isPresented: $showServerEditor) {
            if let server = app.activeServer {
                ServerEditorView(server: server)
                    .environmentObject(app)
                    .environmentObject(theme)
                    .paletteEnvironment(palette)
            }
        }
        .confirmationDialog("断开当前服务器？", isPresented: $showDisconnectConfirm, titleVisibility: .visible) {
            Button("断开并切换", role: .destructive) {
                app.disconnect()
                presentationMode.wrappedValue.dismiss()
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("会话仍在服务器上运行，重新连接后可以继续。")
        }
    }

    // MARK: 连接

    private var connectionSection: some View {
        section(title: "连接") {
            VStack(alignment: .leading, spacing: 0) {
                if let server = app.activeServer {
                    HStack(spacing: 10) {
                        StatusDot(color: app.streamConnected ? palette.success : palette.warning, pulsing: app.streamConnected)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(server.displayName)
                                .font(theme.ui(14, .semibold))
                                .foregroundColor(palette.text)
                            Text(server.baseURL)
                                .font(theme.mono(10.5))
                                .foregroundColor(palette.muted)
                        }
                        Spacer()
                        if let info = app.serverInfo {
                            Text("v\(info.version)")
                                .font(theme.mono(9.5))
                                .foregroundColor(palette.faint)
                        }
                    }
                    .padding(13)

                    Hairline()

                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                            .font(.system(size: 10))
                            .foregroundColor(palette.faint)
                        Text(server.directory.isEmpty ? "服务端默认目录" : server.directory)
                            .font(theme.mono(10.5))
                            .foregroundColor(palette.muted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button("编辑") { showServerEditor = true }
                            .font(theme.ui(11.5, .medium))
                            .foregroundColor(palette.accent)
                    }
                    .padding(.horizontal, 13)
                    .padding(.vertical, 10)

                    Hairline()

                    HStack(spacing: 10) {
                        smallAction("重新连接", icon: "arrow.clockwise") {
                            Task { await app.retry() }
                        }
                        smallAction("切换服务器", icon: "rectangle.2.swap") {
                            showDisconnectConfirm = true
                        }
                        smallAction(refreshing ? "同步中" : "刷新目录", icon: "arrow.triangle.2.circlepath") {
                            guard !refreshing else { return }
                            refreshing = true
                            Task {
                                await app.refreshCatalog()
                                await MainActor.run {
                                    refreshing = false
                                    app.toast.show("模型与 Agent 已更新", kind: .success)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 8)
                } else {
                    Text("尚未连接")
                        .font(theme.ui(13))
                        .foregroundColor(palette.muted)
                        .padding(14)
                }
            }
            .card(radius: Metrics.radiusLarge, fill: palette.panel)
        }
    }

    private func smallAction(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                Text(title)
                    .font(theme.ui(10.5, .medium))
            }
            .foregroundColor(palette.text)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(palette.element)
            )
        }
        .buttonStyle(PressableStyle())
    }

    // MARK: 外观

    private var appearanceSection: some View {
        section(title: "外观") {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 9) {
                    rowLabel("主题", detail: "深色是 opencode 的默认形态")
                    HStack(spacing: 6) {
                        ForEach(AppearanceMode.allCases) { mode in
                            Button {
                                withAnimation(.easeOut(duration: 0.15)) { theme.mode = mode }
                                theme.impact()
                            } label: {
                                Text(mode.label)
                                    .font(theme.ui(12, theme.mode == mode ? .semibold : .regular))
                                    .foregroundColor(theme.mode == mode ? palette.inverseText : palette.muted)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 32)
                                    .background(
                                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                                            .fill(theme.mode == mode ? palette.accent : palette.element)
                                    )
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                .padding(13)

                Hairline()

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        rowLabel("正文字号", detail: nil)
                        Spacer()
                        Text(String(format: "%.0f%%", theme.fontScale * 100))
                            .font(theme.mono(10.5))
                            .foregroundColor(palette.muted)
                    }
                    Slider(value: $theme.fontScale, in: 0.85...1.3, step: 0.05)
                        .accentColor(palette.accent)
                    Text("预览：opencode 会把每一次工具调用都摊开给你看。")
                        .font(theme.ui(15 * CGFloat(theme.fontScale) - 1))
                        .foregroundColor(palette.muted)
                        .lineLimit(2)
                }
                .padding(13)

                Hairline()
                toggleRow("展开模型思考", detail: "进入会话时默认展示 reasoning", isOn: $theme.showReasoning)
                Hairline()
                toggleRow("展开工具详情", detail: "默认展开每次工具调用的输出", isOn: $theme.expandTools)
                Hairline()
                toggleRow("触感反馈", detail: "发送、审批、切换时轻微震动", isOn: $theme.haptics)
            }
            .card(radius: Metrics.radiusLarge, fill: palette.panel)
        }
    }

    // MARK: 行为

    private var behaviorSection: some View {
        section(title: "服务端") {
            VStack(alignment: .leading, spacing: 0) {
                infoRow("模型", value: "\(app.models.count)")
                Hairline()
                infoRow("Agent", value: "\(app.visibleAgents.count)")
                Hairline()
                infoRow("斜杠命令", value: "\(app.commands.count)")
                Hairline()
                infoRow("实时事件", value: app.streamConnected ? "已连接" : "未连接", accent: app.streamConnected)
            }
            .card(radius: Metrics.radiusLarge, fill: palette.panel)
        }
    }

    private var aboutSection: some View {
        section(title: "关于") {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Wordmark(size: 15)
                        Text("非官方 iOS 客户端")
                            .font(theme.mono(9.5))
                            .foregroundColor(palette.faint)
                    }
                    Spacer()
                    Text(appVersion)
                        .font(theme.mono(10.5))
                        .foregroundColor(palette.muted)
                }
                .padding(13)

                Hairline()

                VStack(alignment: .leading, spacing: 8) {
                    Text("界面与配色遵循 opencode 的终端美学：近黑表面、桃色主色、等宽标签，以及尽量少的装饰。")
                        .font(theme.ui(12))
                        .foregroundColor(palette.muted)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)

                    Link(destination: URL(string: "https://github.com/sst/opencode")!) {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .font(.system(size: 10, weight: .medium))
                            Text("github.com/sst/opencode")
                                .font(theme.mono(10.5))
                        }
                        .foregroundColor(palette.interactive)
                    }
                }
                .padding(13)
            }
            .card(radius: Metrics.radiusLarge, fill: palette.panel)
        }
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    // MARK: 组件

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Eyebrow(text: title)
            content()
        }
    }

    private func rowLabel(_ title: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(theme.ui(13.5, .medium))
                .foregroundColor(palette.text)
            if let detail {
                Text(detail)
                    .font(theme.ui(11))
                    .foregroundColor(palette.faint)
            }
        }
    }

    private func toggleRow(_ title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 10) {
            rowLabel(title, detail: detail)
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(SwitchToggleStyle(tint: palette.accent))
                .labelsHidden()
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
    }

    private func infoRow(_ title: String, value: String, accent: Bool = false) -> some View {
        HStack {
            Text(title)
                .font(theme.ui(13))
                .foregroundColor(palette.muted)
            Spacer()
            Text(value)
                .font(theme.mono(11, .medium))
                .foregroundColor(accent ? palette.success : palette.text)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
    }
}

// MARK: - 服务器编辑

struct ServerEditorView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    let server: ServerConfig

    @State private var name: String = ""
    @State private var address: String = ""
    @State private var directory: String = ""
    @State private var password: String = ""
    @State private var loaded = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(spacing: 0) {
                        field("名称") {
                            TextField("服务器名称", text: $name)
                        }
                        Hairline()
                        field("地址") {
                            TextField("http://host:4096", text: $address)
                                .keyboardType(.URL)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                        Hairline()
                        field("工作目录") {
                            TextField("/Users/you/project", text: $directory)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                        Hairline()
                        field("密码") {
                            SecureField("OPENCODE_SERVER_PASSWORD", text: $password)
                                .autocapitalization(.none)
                                .disableAutocorrection(true)
                        }
                    }
                    .card(radius: Metrics.radiusLarge, fill: palette.panel)

                    Text("修改地址或密码后会立即重新连接；工作目录决定新会话默认落在哪个项目。")
                        .font(theme.ui(11.5))
                        .foregroundColor(palette.faint)
                        .lineSpacing(2)

                    FilledButton(title: "保存并重新连接") {
                        save()
                    }
                }
                .padding(16)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("服务器")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("取消") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14))
                        .foregroundColor(palette.muted)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            guard !loaded else { return }
            loaded = true
            name = server.name
            address = server.baseURL
            directory = server.directory
            password = app.servers.password(for: server)
        }
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Eyebrow(text: label, size: 9.5)
            content()
                .font(theme.mono(13))
                .foregroundColor(palette.text)
                .frame(height: 24)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func save() {
        guard let normalized = ServerConfig.normalize(address) else {
            app.toast.show("地址格式不正确", kind: .error)
            return
        }
        var updated = server
        updated.name = name
        updated.baseURL = normalized
        updated.directory = directory.trimmingCharacters(in: .whitespaces)
        app.servers.update(updated, password: password)
        presentationMode.wrappedValue.dismiss()

        Task {
            await app.connect(server: updated, password: password, persist: false)
        }
    }
}
