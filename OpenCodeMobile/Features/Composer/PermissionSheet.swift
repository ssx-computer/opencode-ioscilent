//
//  PermissionSheet.swift
//  OpenCodeMobile
//
//  agent 触发需要审批的动作时（写文件、跑命令…），
//  在输入框上方给出一次性的审批条；多条请求时进入列表逐条处理。
//

import SwiftUI

struct PermissionBanner: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette

    let request: PermissionRequest
    var count: Int
    var onReply: (PermissionRequest.Decision) -> Void
    var onOpenList: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(palette.warning)
                Text(request.title)
                    .font(theme.mono(10.5, .semibold))
                    .foregroundColor(palette.text)
                if count > 1 {
                    Text("+\(count - 1)")
                        .font(theme.mono(9))
                        .foregroundColor(palette.faint)
                }
                Spacer(minLength: 4)
                Button("查看全部") { onOpenList() }
                    .font(theme.mono(9.5))
                    .foregroundColor(palette.interactive)
                Button {
                    onReply(.reject)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(palette.faint)
                        .padding(4)
                }
                .buttonStyle(PressableStyle())
            }
            .padding(.horizontal, 12)
            .padding(.top, 9)
            .padding(.bottom, 6)

            if let command = request.commandPreview {
                Text(command)
                    .font(theme.mono(10))
                    .foregroundColor(palette.muted)
                    .lineLimit(2)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 7)
            } else if let first = request.resources.first {
                Text(first)
                    .font(theme.mono(10))
                    .foregroundColor(palette.muted)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 7)
            }

            HStack(spacing: 6) {
                action("拒绝", tint: palette.text, filled: false) { onReply(.reject) }
                action("总是允许", tint: palette.text, filled: false) { onReply(.always) }
                action("允许一次", tint: palette.inverseText, filled: true) { onReply(.once) }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 9)
        }
        .background(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .fill(palette.isDark ? Color(hex: 0x1A1712) : Color(hex: 0xFFF8EE))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                .strokeBorder(palette.warning.opacity(0.3), lineWidth: Metrics.hairline)
        )
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }

    private func action(_ title: String, tint: Color, filled: Bool, perform: @escaping () -> Void) -> some View {
        Button {
            theme.impact(.medium)
            perform()
        } label: {
            Text(title)
                .font(theme.ui(11.5, .medium))
                .foregroundColor(tint)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(filled ? palette.warning : palette.element)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(filled ? Color.clear : palette.borderStrong, lineWidth: Metrics.hairline)
                )
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - 全部请求

struct PermissionSheet: View {
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.palette) private var palette
    @Environment(\.presentationMode) private var presentationMode

    let requests: [PermissionRequest]
    var onReply: (PermissionRequest, PermissionRequest.Decision) -> Void

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(requests) { request in
                        card(request)
                    }
                    if requests.isEmpty {
                        EmptyStateView(icon: "checkmark.shield", title: "没有待审批的请求", message: "agent 需要更高权限时会出现在这里。")
                    }
                }
                .padding(14)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("待审批")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { presentationMode.wrappedValue.dismiss() }
                        .font(theme.ui(14, .semibold))
                        .foregroundColor(palette.accent)
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    private func card(_ request: PermissionRequest) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: "lock.shield")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(palette.warning)
                Text(request.title)
                    .font(theme.ui(13.5, .semibold))
                    .foregroundColor(palette.text)
                Spacer()
                Text(request.action)
                    .font(theme.mono(9))
                    .foregroundColor(palette.faint)
            }

            if let message = request.message, !message.isEmpty {
                Text(message)
                    .font(theme.ui(12))
                    .foregroundColor(palette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !request.resources.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(request.resources.prefix(5), id: \.self) { resource in
                        Text(resource)
                            .font(theme.mono(10))
                            .foregroundColor(palette.muted)
                            .lineLimit(2)
                            .truncationMode(.middle)
                    }
                    if request.resources.count > 5 {
                        Text("… 另有 \(request.resources.count - 5) 项")
                            .font(theme.mono(9))
                            .foregroundColor(palette.faint)
                    }
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(palette.isDark ? Color(hex: 0x101010) : palette.element)
                )
            }

            HStack(spacing: 6) {
                small("拒绝", destructive: true) { reply(request, .reject) }
                small("总是允许", destructive: false) { reply(request, .always) }
                small("允许一次", destructive: false, emphasized: true) { reply(request, .once) }
            }
        }
        .padding(12)
        .card(radius: Metrics.radius, fill: palette.panel)
    }

    private func small(
        _ title: String,
        destructive: Bool,
        emphasized: Bool = false,
        perform: @escaping () -> Void
    ) -> some View {
        Button {
            theme.impact(.medium)
            perform()
        } label: {
            Text(title)
                .font(theme.ui(11.5, .medium))
                .foregroundColor(emphasized ? palette.inverseText : (destructive ? palette.error : palette.text))
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(emphasized ? palette.warning : palette.element)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(emphasized ? Color.clear : palette.borderStrong, lineWidth: Metrics.hairline)
                )
        }
        .buttonStyle(PressableStyle())
    }

    private func reply(_ request: PermissionRequest, _ decision: PermissionRequest.Decision) {
        onReply(request, decision)
    }
}
