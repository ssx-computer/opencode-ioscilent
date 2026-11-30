//
//  ComposerView.swift
//  OpenCodeMobile
//

import SwiftUI

struct ComposerView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette

    @ObservedObject var store: ChatStore

    @State private var draft = ""
    @State private var attachments: [ComposerAttachment] = []
    @State private var editorHeight: CGFloat = 40
    @State private var showModelPicker = false
    @State private var showAgentPicker = false
    @State private var showPhotoPicker = false
    @State private var showFilePicker = false
    @State private var showPermissionList = false
    @State private var attachmentError: String?

    var body: some View {
        VStack(spacing: 0) {
            Hairline()

            if let request = store.permissions.first {
                PermissionBanner(
                    request: request,
                    count: store.permissions.count,
                    onReply: { decision in
                        Task { await store.reply(request, decision: decision) }
                    },
                    onOpenList: { showPermissionList = true }
                )
                .padding(.top, 8)
            }

            if !attachments.isEmpty {
                attachmentStrip
            }

            if !slashMatches.isEmpty {
                slashStrip
            }

            inputArea

            actionBar
        }
        .background(palette.panel)
        .sheet(isPresented: $showModelPicker) {
            ModelPickerView(
                models: app.models,
                current: store.session?.model,
                onSelect: { model in
                    Task { await store.setModel(model) }
                }
            )
            .environmentObject(theme)
            .paletteEnvironment(palette)
        }
        .sheet(isPresented: $showAgentPicker) {
            AgentPickerView(
                agents: app.visibleAgents,
                current: store.session?.agent,
                onSelect: { agent in
                    Task { await store.setAgent(agent) }
                }
            )
            .environmentObject(theme)
            .paletteEnvironment(palette)
        }
        .sheet(isPresented: $showPhotoPicker) {
            PhotoPicker { image in
                if let attachment = AttachmentBuilder.image(image) {
                    attachments.append(attachment)
                } else {
                    attachmentError = "图片过大，无法附加"
                }
            }
        }
        .sheet(isPresented: $showFilePicker) {
            FilePicker { url in
                if let attachment = AttachmentBuilder.file(url) {
                    attachments.append(attachment)
                } else {
                    attachmentError = "文件超过 18MB 或无法读取"
                }
            }
        }
        .sheet(isPresented: $showPermissionList) {
            PermissionSheet(requests: store.permissions) { request, decision in
                Task { await store.reply(request, decision: decision) }
            }
            .environmentObject(theme)
            .paletteEnvironment(palette)
        }
    }

    // MARK: 附件

    private var attachmentStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(attachments) { attachment in
                    ZStack(alignment: .topTrailing) {
                        Group {
                            if let image = attachment.preview {
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            } else {
                                VStack(spacing: 2) {
                                    Image(systemName: "doc")
                                        .font(.system(size: 12))
                                    Text(attachment.name)
                                        .font(theme.mono(7.5))
                                        .lineLimit(1)
                                        .frame(width: 46)
                                }
                                .foregroundColor(palette.muted)
                            }
                        }
                        .frame(width: 48, height: 48)
                        .background(palette.element)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                        )

                        Button {
                            attachments.removeAll { $0.id == attachment.id }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundColor(palette.text)
                                .background(Circle().fill(palette.background))
                        }
                        .offset(x: 5, y: -5)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 2)
        }
    }

    // MARK: 斜杠命令

    private var slashMatches: [SlashCommand] {
        guard draft.hasPrefix("/"), !draft.contains(" ") else { return [] }
        let query = String(draft.dropFirst()).lowercased()
        let matches = app.commands.filter { query.isEmpty || $0.name.lowercased().hasPrefix(query) }
        return Array(matches.prefix(6))
    }

    private var slashStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(slashMatches) { command in
                    Button {
                        draft = "/" + command.name + " "
                        theme.impact()
                    } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("/" + command.name)
                                .font(theme.mono(10.5, .medium))
                                .foregroundColor(palette.text)
                            if let description = command.description, !description.isEmpty {
                                Text(description)
                                    .font(theme.mono(8.5))
                                    .foregroundColor(palette.faint)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(palette.element)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                        )
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
        }
    }

    // MARK: 输入

    private var inputArea: some View {
        ZStack(alignment: .topLeading) {
            if draft.isEmpty {
                Text("向 opencode 提问，或输入 / 调用命令")
                    .font(theme.ui(15))
                    .foregroundColor(palette.faint)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .allowsHitTesting(false)
            }

            GrowingTextView(
                text: $draft,
                height: $editorHeight,
                minHeight: 40,
                maxHeight: 144,
                fontSize: 15.5,
                textColor: UIColor(palette.text),
                tintColor: UIColor(palette.accent)
            )
            .frame(height: editorHeight)
        }
        .padding(.horizontal, 4)
        .padding(.top, 4)
    }

    // MARK: 操作栏

    private var actionBar: some View {
        HStack(spacing: 6) {
            Menu {
                Button {
                    showPhotoPicker = true
                } label: {
                    Label("照片", systemImage: "photo")
                }
                Button {
                    showFilePicker = true
                } label: {
                    Label("文件", systemImage: "doc")
                }
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(palette.muted)
                    .frame(width: 28, height: 28)
                    .contentShape(Rectangle())
            }

            chip(
                icon: "person.crop.circle",
                text: app.agent(for: store.session?.agent)?.name ?? store.session?.agent ?? "agent"
            ) {
                showAgentPicker = true
            }

            chip(icon: "cpu", text: modelLabel) {
                showModelPicker = true
            }

            Spacer(minLength: 2)

            if store.isBusy {
                Button {
                    theme.impact(.medium)
                    Task { await store.interrupt() }
                } label: {
                    Image(systemName: "stop.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(palette.error)
                        .frame(width: 30, height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(palette.element)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(palette.error.opacity(0.35), lineWidth: Metrics.hairline)
                        )
                }
                .buttonStyle(PressableStyle())
            } else {
                Button {
                    send()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(canSend ? palette.inverseText : palette.faint)
                        .frame(width: 30, height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(canSend ? palette.accent : palette.element)
                        )
                }
                .buttonStyle(PressableStyle())
                .disabled(!canSend)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 2)
        .padding(.bottom, 9)
        .overlay(alignment: .top) {
            if let error = attachmentError {
                Text(error)
                    .font(theme.mono(9))
                    .foregroundColor(palette.error)
                    .padding(.top, 4)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) {
                            attachmentError = nil
                        }
                    }
            }
        }
    }

    private func chip(icon: String, text: String, action: @escaping () -> Void) -> some View {
        Button {
            theme.impact()
            action()
        } label: {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .medium))
                Text(text)
                    .font(theme.mono(9.5))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .foregroundColor(palette.muted)
            .padding(.horizontal, 7)
            .frame(height: 26)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(palette.element.opacity(0.8))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(palette.border, lineWidth: Metrics.hairline)
            )
        }
        .buttonStyle(PressableStyle())
    }

    private var modelLabel: String {
        guard let ref = store.session?.model else { return "模型" }
        if let model = app.model(for: ref) { return model.name }
        return ref.id
    }

    private var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !attachments.isEmpty
    }

    // MARK: 发送

    private func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty || !attachments.isEmpty else { return }

        // 斜杠命令：交给 /command 接口，而不是作为普通 prompt。
        if text.hasPrefix("/") {
            let body = text.dropFirst()
            let parts = body.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
            let name = String(parts.first ?? "")
            if app.commands.contains(where: { $0.name == name }) {
                let arguments = parts.count > 1 ? String(parts[1]) : ""
                Task {
                    let ok = await store.runCommand(name: name, arguments: arguments)
                    if ok { clearDraft() }
                }
                return
            }
        }

        let files = attachments.map { $0.promptInput() }
        Task {
            let ok = await store.send(text: text, files: files)
            await MainActor.run {
                if ok {
                    clearDraft()
                } else if let error = store.errorMessage {
                    app.toast.show(error, kind: .error)
                }
            }
        }
    }

    private func clearDraft() {
        withAnimation(.easeOut(duration: 0.12)) {
            draft = ""
            attachments = []
            editorHeight = 40
        }
    }
}
