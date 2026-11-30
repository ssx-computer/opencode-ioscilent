//
//  ConnectView.swift
//  OpenCodeMobile
//
//  首次启动与断线重连共用的一页。密码存钥匙串，地址/目录存偏好。
//

import SwiftUI

struct ConnectView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette

    @State private var name: String = ""
    @State private var address: String = ""
    @State private var password: String = ""
    @State private var directory: String = ""
    @State private var showPassword = false
    @State private var showHelp = false
    @State private var isConnecting = false
    @State private var errorText: String?
    @State private var prefilled = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                formCard
                if let errorText {
                    errorBanner(errorText)
                }
                connectButton
                savedServers
                helpSection
                footer
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 40)
            .frame(maxWidth: 560, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear(perform: prefill)
    }

    // MARK: 头部

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Wordmark(size: 20)
                Text("MOBILE")
                    .font(theme.monoUpper(9, .semibold))
                    .tracking(1.4)
                    .foregroundColor(palette.accent)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .strokeBorder(palette.accent.opacity(0.4), lineWidth: Metrics.hairline)
                    )
            }
            Text("把你的 coding agent\n装进口袋里。")
                .font(theme.ui(26, .bold))
                .foregroundColor(palette.text)
                .lineSpacing(2)
            Text("连接正在运行的 opencode server，即可在手机上查看会话、审批工具调用，并继续追问。")
                .font(theme.ui(13.5))
                .foregroundColor(palette.muted)
                .lineSpacing(3)
        }
    }

    // MARK: 表单

    private var formCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            field(label: "服务器地址", hint: "http://192.168.1.8:4096") {
                TextField("192.168.1.8:4096", text: $address)
                    .keyboardType(.URL)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .font(theme.mono(13.5))
                    .foregroundColor(palette.text)
            }

            Hairline()

            field(label: "密码", hint: "OPENCODE_SERVER_PASSWORD") {
                HStack(spacing: 8) {
                    Group {
                        if showPassword {
                            TextField("可留空", text: $password)
                        } else {
                            SecureField("可留空", text: $password)
                        }
                    }
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .font(theme.mono(13.5))
                    .foregroundColor(palette.text)

                    Button {
                        showPassword.toggle()
                    } label: {
                        Image(systemName: showPassword ? "eye.slash" : "eye")
                            .font(.system(size: 12, weight: .regular))
                            .foregroundColor(palette.faint)
                    }
                    .buttonStyle(PressableStyle())
                }
            }

            Hairline()

            field(label: "工作目录", hint: "留空则使用服务端默认目录") {
                TextField("/Users/you/project", text: $directory)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .font(theme.mono(13.5))
                    .foregroundColor(palette.text)
            }

            Hairline()

            field(label: "备注名称", hint: "便于在设备间区分") {
                TextField("公司的 Mac Studio", text: $name)
                    .font(theme.ui(13.5))
                    .foregroundColor(palette.text)
            }
        }
        .card(radius: Metrics.radiusLarge, fill: palette.panel)
        .opacity(isConnecting ? 0.7 : 1)
        .disabled(isConnecting)
    }

    private func field<Content: View>(
        label: String,
        hint: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Eyebrow(text: label, size: 9.5)
            content()
                .frame(height: 24)
            Text(hint)
                .font(theme.mono(9.5))
                .foregroundColor(palette.faint)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: 操作

    private var connectButton: some View {
        FilledButton(
            title: isConnecting ? "正在连接…" : "连接服务器",
            icon: isConnecting ? nil : "arrow.right",
            enabled: !isConnecting && !address.trimmingCharacters(in: .whitespaces).isEmpty
        ) {
            connect()
        }
    }

    private func errorBanner(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(palette.error)
                .padding(.top, 2)
            Text(text)
                .font(theme.ui(12.5))
                .foregroundColor(palette.error)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.error.opacity(0.1))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.error.opacity(0.25), lineWidth: Metrics.hairline)
        )
    }

    // MARK: 已保存

    @ViewBuilder
    private var savedServers: some View {
        if !app.servers.servers.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Eyebrow(text: "已保存的服务器")
                VStack(spacing: 0) {
                    ForEach(app.servers.servers) { server in
                        Button {
                            fill(with: server)
                            connect(server: server)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "server.rack")
                                    .font(.system(size: 12))
                                    .foregroundColor(server.id == app.servers.activeID ? palette.accent : palette.muted)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(server.displayName)
                                        .font(theme.ui(13.5, .medium))
                                        .foregroundColor(palette.text)
                                    Text(server.hostLabel + (server.directory.isEmpty ? "" : " · " + server.directory))
                                        .font(theme.mono(10))
                                        .foregroundColor(palette.faint)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }
                                Spacer(minLength: 6)
                                if server.id == app.servers.activeID {
                                    Text("上次使用")
                                        .font(theme.mono(9))
                                        .foregroundColor(palette.accent)
                                }
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundColor(palette.faint)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressableStyle(scale: 0.995))

                        if server.id != app.servers.servers.last?.id {
                            Hairline(inset: 12)
                        }
                    }
                }
                .card(radius: Metrics.radius, fill: palette.panel)
            }
            .contextMenu {
                ForEach(app.servers.servers) { server in
                    Button(role: .destructive) {
                        app.forget(server)
                    } label: {
                        Label("移除 \(server.displayName)", systemImage: "trash")
                    }
                }
            }
        }
    }

    // MARK: 帮助

    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) { showHelp.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: showHelp ? "chevron.down" : "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                    Text("如何启动 opencode server")
                        .font(theme.ui(12.5, .medium))
                }
                .foregroundColor(palette.muted)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableStyle())

            if showHelp {
                VStack(alignment: .leading, spacing: 10) {
                    helpStep("1", "在电脑上启动带密码的 HTTP 服务，默认端口 4096。")
                    CodeBlockView(
                        language: "bash",
                        code: """
                        export OPENCODE_SERVER_PASSWORD=your-secret
                        opencode serve --hostname 0.0.0.0 --port 4096
                        """
                    )
                    helpStep("2", "手机与电脑连同一个 Wi-Fi，填入电脑的局域网地址。")
                    helpStep("3", "如果跨网络使用，建议套一层 Tailscale 或反向代理，并启用 HTTPS。")
                }
                .padding(.top, 2)
            }
        }
    }

    private func helpStep(_ index: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(index)
                .font(theme.mono(9.5, .semibold))
                .foregroundColor(palette.accent)
                .frame(width: 14, height: 14)
                .overlay(
                    Circle().strokeBorder(palette.accent.opacity(0.4), lineWidth: Metrics.hairline)
                )
            Text(text)
                .font(theme.ui(12))
                .foregroundColor(palette.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var footer: some View {
        HStack(spacing: 6) {
            Text("OpenCode Mobile")
                .font(theme.mono(9.5))
            Text("·").font(theme.mono(9.5))
            Text("兼容 opencode 2.x")
                .font(theme.mono(9.5))
            Spacer()
            Text("iOS 15+")
                .font(theme.mono(9.5))
        }
        .foregroundColor(palette.faint)
        .padding(.top, 6)
    }

    // MARK: 行为

    private func prefill() {
        guard !prefilled else { return }
        prefilled = true
        if let server = app.activeServer ?? app.servers.active {
            fill(with: server)
        }
        if let error = app.connectionError {
            errorText = error
        }
    }

    private func fill(with server: ServerConfig) {
        name = server.name
        address = server.baseURL
        directory = server.directory
        password = app.servers.password(for: server)
    }

    private func connect(server: ServerConfig? = nil) {
        guard let normalized = ServerConfig.normalize(address) else {
            errorText = "请输入形如 192.168.1.8:4096 的地址"
            return
        }
        Keyboard.dismiss()
        isConnecting = true
        errorText = nil

        let config = server ?? ServerConfig(
            id: UUID(),
            name: name,
            baseURL: normalized,
            directory: directory.trimmingCharacters(in: .whitespaces)
        )
        var candidate = config
        candidate.baseURL = normalized
        candidate.name = name
        candidate.directory = directory.trimmingCharacters(in: .whitespaces)

        Task {
            let ok = await app.connect(server: candidate, password: password, persist: true)
            await MainActor.run {
                isConnecting = false
                if !ok {
                    errorText = app.connectionError
                    theme.notify(.error)
                }
            }
        }
    }
}
