//
//  Components.swift
//  OpenCodeMobile
//
//  opencode 的界面语言：细边框、近黑表面、等宽小标签、几乎不使用阴影。
//

import SwiftUI

// MARK: - 分割线

struct Hairline: View {
    @Environment(\.palette) private var palette
    var color: Color? = nil
    var inset: CGFloat = 0

    var body: some View {
        Rectangle()
            .fill(color ?? palette.border)
            .frame(height: Metrics.hairline)
            .padding(.leading, inset)
    }
}

// MARK: - 等宽小标签

struct Eyebrow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let text: String
    var color: Color?
    var size: CGFloat = 10

    var body: some View {
        Text(text.uppercased())
            .font(theme.monoUpper(size, .medium))
            .tracking(0.9)
            .foregroundColor(color ?? palette.muted)
            .lineLimit(1)
    }
}

// MARK: - 状态点

struct StatusDot: View {
    var color: Color
    var pulsing: Bool = false
    var size: CGFloat = 6

    @State private var dim = false

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .opacity(dim ? 0.3 : 1)
            .onAppear {
                guard pulsing else { return }
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    dim = true
                }
            }
    }
}

// MARK: - 图标按钮

struct IconButton: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let systemName: String
    var tint: Color?
    var size: CGFloat = 17
    var padding: CGFloat = 8
    var action: () -> Void

    var body: some View {
        Button(action: {
            theme.impact()
            action()
        }) {
            Image(systemName: systemName)
                .font(.system(size: size, weight: .medium))
                .foregroundColor(tint ?? palette.muted)
                .frame(width: size + padding * 2, height: size + padding * 2)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
    }
}

// MARK: - 按压反馈

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.94

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - 卡片

struct CardSurface: ViewModifier {
    @Environment(\.palette) private var palette
    var radius: CGFloat = Metrics.radius
    var fill: Color?
    var stroke: Color?

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill ?? palette.element)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(stroke ?? palette.border, lineWidth: Metrics.hairline)
            )
    }
}

extension View {
    func card(radius: CGFloat = Metrics.radius, fill: Color? = nil, stroke: Color? = nil) -> some View {
        modifier(CardSurface(radius: radius, fill: fill, stroke: stroke))
    }
}

// MARK: - 主按钮

struct FilledButton: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let title: String
    var icon: String? = nil
    var enabled: Bool = true
    var filled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: {
            guard enabled else { return }
            theme.impact(.medium)
            action()
        }) {
            HStack(spacing: 7) {
                if let icon {
                    Image(systemName: icon).font(.system(size: 12, weight: .semibold))
                }
                Text(title).font(theme.ui(14, .semibold))
            }
            .foregroundColor(filled ? palette.inverseText : palette.text)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                    .fill(filled ? palette.accent : palette.element)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                    .strokeBorder(filled ? Color.clear : palette.borderStrong, lineWidth: Metrics.hairline)
            )
            .opacity(enabled ? 1 : 0.4)
        }
        .buttonStyle(PressableStyle(scale: 0.985))
        .disabled(!enabled)
    }
}

// MARK: - 空状态

struct EmptyStateView: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    let icon: String
    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.element)
                    .frame(width: 52, height: 52)
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(palette.border, lineWidth: Metrics.hairline)
                    .frame(width: 52, height: 52)
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .regular))
                    .foregroundColor(palette.muted)
            }
            VStack(spacing: 6) {
                Text(title)
                    .font(theme.ui(15, .semibold))
                    .foregroundColor(palette.text)
                Text(message)
                    .font(theme.ui(13))
                    .foregroundColor(palette.muted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(theme.ui(13, .medium))
                        .foregroundColor(palette.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(palette.borderStrong, lineWidth: Metrics.hairline)
                        )
                }
                .buttonStyle(PressableStyle())
            }
        }
        .padding(.horizontal, 36)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - 加载行

struct LoadingRow: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager
    var text: String = "加载中"

    var body: some View {
        HStack(spacing: 8) {
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle(tint: palette.muted))
                .scaleEffect(0.75)
            Text(text)
                .font(theme.mono(11))
                .foregroundColor(palette.muted)
        }
    }
}

// MARK: - Toast

final class ToastCenter: ObservableObject {
    enum Kind {
        case info, success, error
    }

    struct Toast: Identifiable {
        let id = UUID()
        let text: String
        let kind: Kind
    }

    @Published private(set) var current: Toast?
    private var dismissTask: Task<Void, Never>?

    func show(_ text: String, kind: Kind = .info) {
        dismissTask?.cancel()
        withAnimation(.easeOut(duration: 0.18)) {
            current = Toast(text: text, kind: kind)
        }
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_400_000_000)
            guard !Task.isCancelled, let center = self else { return }
            await MainActor.run {
                withAnimation(.easeIn(duration: 0.2)) { center.current = nil }
            }
        }
    }
}

struct ToastOverlay: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager
    @ObservedObject var center: ToastCenter

    var body: some View {
        VStack {
            if let toast = center.current {
                HStack(spacing: 8) {
                    Image(systemName: iconName(toast.kind))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(color(toast.kind))
                    Text(toast.text)
                        .font(theme.ui(13, .medium))
                        .foregroundColor(palette.text)
                        .lineLimit(3)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                        .fill(palette.elementRaised)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: Metrics.radius, style: .continuous)
                        .strokeBorder(palette.borderStrong, lineWidth: Metrics.hairline)
                )
                .shadow(color: Color.black.opacity(0.25), radius: 18, x: 0, y: 8)
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 20)
        .animation(.easeOut(duration: 0.2), value: center.current?.id)
        .allowsHitTesting(false)
    }

    private func iconName(_ kind: ToastCenter.Kind) -> String {
        switch kind {
        case .info: return "info.circle"
        case .success: return "checkmark.circle"
        case .error: return "exclamationmark.triangle"
        }
    }

    private func color(_ kind: ToastCenter.Kind) -> Color {
        switch kind {
        case .info: return palette.info
        case .success: return palette.success
        case .error: return palette.error
        }
    }
}

// MARK: - 工具

enum Keyboard {
    static func dismiss() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil
        )
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// MARK: - 导航栏外观

enum NavigationAppearance {
    /// SwiftUI 在 iOS 15 上没有 toolbarBackground，只能落到 UIKit 外观上。
    static func apply(_ palette: Palette) {
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(palette.background)
        appearance.shadowColor = UIColor(palette.border)
        appearance.titleTextAttributes = [
            .foregroundColor: UIColor(palette.text),
            .font: UIFont.systemFont(ofSize: 15, weight: .semibold)
        ]
        appearance.largeTitleTextAttributes = [
            .foregroundColor: UIColor(palette.text),
            .font: UIFont.systemFont(ofSize: 26, weight: .bold)
        ]

        let nav = UINavigationBar.appearance()
        nav.standardAppearance = appearance
        nav.compactAppearance = appearance
        if #available(iOS 15.0, *) {
            nav.scrollEdgeAppearance = appearance
        }
        nav.tintColor = UIColor(palette.text)
    }
}
