//
//  Theme.swift
//  OpenCodeMobile
//
//  opencode 视觉体系的移动端移植：色板直接取自
//  packages/tui/src/theme/assets/opencode.json（v2.4.1），
//  排版与圆角取自 packages/ui/src/styles/theme.css。
//

import SwiftUI

// MARK: - 外观模式

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system
    case dark
    case light

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "跟随系统"
        case .dark: return "深色"
        case .light: return "浅色"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .dark: return .dark
        case .light: return .light
        }
    }
}

// MARK: - 色板

/// 一套完整的 opencode 色彩令牌。深色是产品的默认形态。
struct Palette {
    let isDark: Bool

    // 表面
    let background: Color      // darkStep1 / lightStep1
    let panel: Color           // darkStep2：侧栏、输入区
    let element: Color         // darkStep3：卡片、chip
    let elementRaised: Color   // darkStep4：悬浮层
    let border: Color          // 细分割线
    let borderStrong: Color    // darkStep7：控件描边
    let borderActive: Color    // darkStep8：聚焦

    // 文本
    let text: Color            // darkStep12
    let muted: Color           // darkStep11
    let faint: Color           // darkStep8 / 占位符
    let inverseText: Color

    // 语义
    let accent: Color          // primary：#fab283 桃色
    let accentSoft: Color
    let interactive: Color     // secondary：#5c9cf5
    let reasoning: Color       // accent：#9d7cd8
    let success: Color
    let warning: Color
    let error: Color
    let info: Color

    // 差异
    let diffAdded: Color
    let diffRemoved: Color
    let diffAddedBg: Color
    let diffRemovedBg: Color
    let diffContext: Color

    // 语法
    let syntaxKeyword: Color
    let syntaxString: Color
    let syntaxNumber: Color
    let syntaxComment: Color
    let syntaxFunction: Color
    let syntaxType: Color
    let syntaxOperator: Color
    let syntaxPunctuation: Color

    static let dark = Palette(
        isDark: true,
        background: Color(hex: 0x0A0A0A),
        panel: Color(hex: 0x141414),
        element: Color(hex: 0x1E1E1E),
        elementRaised: Color(hex: 0x282828),
        border: Color(hex: 0x242424),
        borderStrong: Color(hex: 0x3C3C3C),
        borderActive: Color(hex: 0x484848),
        text: Color(hex: 0xEEEEEE),
        muted: Color(hex: 0x808080),
        faint: Color(hex: 0x606060),
        inverseText: Color(hex: 0x0A0A0A),
        accent: Color(hex: 0xFAB283),
        accentSoft: Color(hex: 0xFAB283).opacity(0.14),
        interactive: Color(hex: 0x5C9CF5),
        reasoning: Color(hex: 0x9D7CD8),
        success: Color(hex: 0x7FD88F),
        warning: Color(hex: 0xF5A742),
        error: Color(hex: 0xE06C75),
        info: Color(hex: 0x56B6C2),
        diffAdded: Color(hex: 0x4FD6BE),
        diffRemoved: Color(hex: 0xE06C75),
        diffAddedBg: Color(hex: 0x142A28),
        diffRemovedBg: Color(hex: 0x2C1B1E),
        diffContext: Color(hex: 0x828BB8),
        syntaxKeyword: Color(hex: 0x9D7CD8),
        syntaxString: Color(hex: 0x7FD88F),
        syntaxNumber: Color(hex: 0xF5A742),
        syntaxComment: Color(hex: 0x6E6E6E),
        syntaxFunction: Color(hex: 0xFAB283),
        syntaxType: Color(hex: 0xE5C07B),
        syntaxOperator: Color(hex: 0x56B6C2),
        syntaxPunctuation: Color(hex: 0xC8C8C8)
    )

    static let light = Palette(
        isDark: false,
        background: Color(hex: 0xFFFFFF),
        panel: Color(hex: 0xFAFAFA),
        element: Color(hex: 0xF5F5F5),
        elementRaised: Color(hex: 0xEBEBEB),
        border: Color(hex: 0xE8E4E0),
        borderStrong: Color(hex: 0xD4D0CC),
        borderActive: Color(hex: 0xB8B2AC),
        text: Color(hex: 0x1A1A1A),
        muted: Color(hex: 0x7A7370),
        faint: Color(hex: 0x9E9793),
        inverseText: Color(hex: 0xFFFFFF),
        accent: Color(hex: 0xB4622A),
        accentSoft: Color(hex: 0xB4622A).opacity(0.10),
        interactive: Color(hex: 0x3B7DD8),
        reasoning: Color(hex: 0x7B5BB6),
        success: Color(hex: 0x3D9A57),
        warning: Color(hex: 0xB0851F),
        error: Color(hex: 0xD1383D),
        info: Color(hex: 0x318795),
        diffAdded: Color(hex: 0x1E725C),
        diffRemoved: Color(hex: 0xC53B53),
        diffAddedBg: Color(hex: 0xE6F2EC),
        diffRemovedBg: Color(hex: 0xFAE8EA),
        diffContext: Color(hex: 0x7086B5),
        syntaxKeyword: Color(hex: 0x7B5BB6),
        syntaxString: Color(hex: 0x3D9A57),
        syntaxNumber: Color(hex: 0xB4622A),
        syntaxComment: Color(hex: 0x9E9793),
        syntaxFunction: Color(hex: 0xB4622A),
        syntaxType: Color(hex: 0x8A6A12),
        syntaxOperator: Color(hex: 0x318795),
        syntaxPunctuation: Color(hex: 0x4A4A4A)
    )
}

// MARK: - 尺寸

enum Metrics {
    static let radiusSmall: CGFloat = 4
    static let radius: CGFloat = 8
    static let radiusLarge: CGFloat = 12
    static let gutter: CGFloat = 16
    static let hairline: CGFloat = 1 / UIScreen.main.scale
}

// MARK: - 主题管理器

/// 全局主题。视图通过 @EnvironmentObject 读取，修改后立即生效。
final class ThemeManager: ObservableObject {
    @Published var mode: AppearanceMode {
        didSet { defaults.set(mode.rawValue, forKey: Keys.mode) }
    }
    /// 正文缩放，0.85 ... 1.3
    @Published var fontScale: Double {
        didSet { defaults.set(fontScale, forKey: Keys.fontScale) }
    }
    /// 是否展开模型的思考内容
    @Published var showReasoning: Bool {
        didSet { defaults.set(showReasoning, forKey: Keys.showReasoning) }
    }
    /// 是否展开工具调用详情
    @Published var expandTools: Bool {
        didSet { defaults.set(expandTools, forKey: Keys.expandTools) }
    }
    @Published var haptics: Bool {
        didSet { defaults.set(haptics, forKey: Keys.haptics) }
    }

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let mode = "theme.mode"
        static let fontScale = "theme.fontScale"
        static let showReasoning = "theme.showReasoning"
        static let expandTools = "theme.expandTools"
        static let haptics = "theme.haptics"
    }

    init() {
        let storedMode = defaults.string(forKey: Keys.mode).flatMap(AppearanceMode.init(rawValue:)) ?? .dark
        mode = storedMode
        let storedScale = defaults.object(forKey: Keys.fontScale) as? Double ?? 1
        fontScale = min(max(storedScale, 0.85), 1.3)
        showReasoning = defaults.object(forKey: Keys.showReasoning) as? Bool ?? true
        expandTools = defaults.object(forKey: Keys.expandTools) as? Bool ?? false
        haptics = defaults.object(forKey: Keys.haptics) as? Bool ?? true
    }

    func palette(for scheme: ColorScheme) -> Palette {
        switch mode {
        case .dark: return .dark
        case .light: return .light
        case .system: return scheme == .dark ? .dark : .light
        }
    }

    var preferredScheme: ColorScheme? { mode.colorScheme }

    func scale(_ size: CGFloat) -> CGFloat { size * CGFloat(fontScale) }

    func ui(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: scale(size), weight: weight, design: .default)
    }

    func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: scale(size), weight: weight, design: .monospaced)
    }

    func monoUpper(_ size: CGFloat = 10, _ weight: Font.Weight = .medium) -> Font {
        .system(size: scale(size), weight: weight, design: .monospaced)
    }

    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard haptics else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard haptics else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

// MARK: - 可注入的色板

private struct PaletteKey: EnvironmentKey {
    static let defaultValue: Palette = .dark
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension View {
    /// 在根视图注入当前色板，子视图用 `@Environment(\.palette)` 读取，
    /// 比让每个视图都持有 ThemeManager 更轻。
    func paletteEnvironment(_ palette: Palette) -> some View {
        environment(\.palette, palette)
    }
}

// MARK: - 颜色工具

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }

    init(uiHex hex: UInt32, alpha: CGFloat = 1) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(UIColor(red: r, green: g, blue: b, alpha: alpha))
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
