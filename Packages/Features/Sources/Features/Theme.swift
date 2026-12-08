import SwiftUI
import Persistence
import DesignSystem

/// Застосовує тему й налаштування відгуку з профілю до всього дерева.
public struct WTThemedContainer<Content: View>: View {
    @Environment(\.colorScheme) private var systemScheme
    private let mode: ThemeMode
    private let design: WTDesign
    private let hapticsEnabled: Bool
    private let content: Content

    /// - Parameter design: дизайн застосунку (WAT-70); статичні кольори й шрифти беруть його з `WTDesign.active`,
    ///   тож той має бути вже поставлений (`AppServices.design`).
    public init(mode: ThemeMode, design: WTDesign = .classic, hapticsEnabled: Bool = true,
                @ViewBuilder content: () -> Content) {
        self.mode = mode
        self.design = design
        self.hapticsEnabled = hapticsEnabled
        self.content = content()
    }

    private var theme: WTTheme {
        switch mode {
        case .light: return .make(design, dark: false)
        case .dark: return .make(design, dark: true)
        case .system: return .make(design, dark: systemScheme == .dark)
        }
    }

    public var body: some View {
        content
            .environment(\.wtTheme, theme)
            // Вимикач гаптики живе тут, тож окремі екрани про налаштування не знають.
            .environment(\.wtHapticsEnabled, hapticsEnabled)
            .background(theme.screen.ignoresSafeArea())
            // Зерно паперу «Графітів» (WAT-76) — над усім деревом, зокрема над `WTSheet` і вікнами-оверлеями:
            // прокрутка його не зсуває, на дотики й доступність не впливає. Тема — явно: оверлей стоїть поза
            // `.environment` вище.
            .overlay { WTPaperGrain().environment(\.wtTheme, theme) }
            .preferredColorScheme(mode == .system ? nil : (mode == .dark ? .dark : .light))
            .wtTypeSizeLimit()
    }
}
