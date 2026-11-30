//
//  RootView.swift
//  OpenCodeMobile
//

import SwiftUI

struct RootView: View {
    @EnvironmentObject private var app: AppModel
    @EnvironmentObject private var theme: ThemeManager
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let palette = theme.palette(for: colorScheme)

        ZStack {
            palette.background.ignoresSafeArea()

            switch app.phase {
            case .online:
                if let store = app.sessionList {
                    SessionListView(store: store)
                } else {
                    ConnectingView()
                }
            case .connecting:
                ConnectingView()
            case .offline, .failed, .unauthorized:
                ConnectView()
            }
        }
        .paletteEnvironment(palette)
        .preferredColorScheme(theme.preferredScheme)
        .overlay(ToastOverlay(center: app.toast))
        .onAppear {
            NavigationAppearance.apply(palette)
        }
        .onChange(of: theme.mode) { _ in
            NavigationAppearance.apply(theme.palette(for: colorScheme))
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                app.resumeStream()
            case .background:
                app.pauseStream()
            default:
                break
            }
        }
        .task {
            await app.bootstrap()
        }
    }
}

// MARK: - 连接中

struct ConnectingView: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    var body: some View {
        VStack(spacing: 16) {
            Wordmark(size: 22)
            HStack(spacing: 7) {
                StatusDot(color: palette.accent, pulsing: true, size: 5)
                Text("正在连接服务器")
                    .font(theme.mono(11))
                    .foregroundColor(palette.muted)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - 品牌字标

struct Wordmark: View {
    @Environment(\.palette) private var palette
    @EnvironmentObject private var theme: ThemeManager

    var size: CGFloat = 17
    var showPrompt: Bool = true

    var body: some View {
        HStack(spacing: 5) {
            if showPrompt {
                Text(">")
                    .font(theme.mono(size, .bold))
                    .foregroundColor(palette.accent)
            }
            Text("opencode")
                .font(theme.mono(size, .medium))
                .tracking(-0.4)
                .foregroundColor(palette.text)
        }
    }
}
