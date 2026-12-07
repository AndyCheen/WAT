import SwiftUI

/// Пункт нижньої панелі: значок і підпис для VoiceOver (у макеті підписів під значками немає).
public struct WTTabItem: Identifiable, Equatable {
    public let id: String
    public let icon: WTLineIconName
    public let title: String
    /// Крапка «нове» — як була на кнопці-книжці «Знань».
    public let hasNews: Bool

    public init(id: String, icon: WTLineIconName, title: String, hasNews: Bool = false) {
        self.id = id
        self.icon = icon
        self.title = title
        self.hasNews = hasNews
    }
}

/// Нижня панель нових дизайнів (WAT-72, `.tabbar` макетів): плаваюча капсула над індикатором дому, обрана вкладка —
/// залитий значок кольору тексту, решта — контур другорядного.
public struct WTTabBar: View {
    @Environment(\.wtTheme) private var theme
    private let items: [WTTabItem]
    private let selection: String
    private let onSelect: (String) -> Void

    /// Висота й відступ від низу екрана — `.tabbar{height:64px;bottom:28px}`.
    public static let height: CGFloat = 64
    public static let bottomOffset: CGFloat = 28
    /// Скільки вмісту екрана ховається під панеллю понад системну безпечну зону — щоб останній рядок прокрутки
    /// не лягав під неї. Безпечна зона знизу (34) уже включає частину відступу.
    public static let contentInset: CGFloat = height + bottomOffset - 34 + WTSpacing.tabBarGap

    public init(items: [WTTabItem], selection: String, onSelect: @escaping (String) -> Void) {
        self.items = items
        self.selection = selection
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(items) { item in
                let isOn = item.id == selection
                Button { onSelect(item.id) } label: {
                    WTLineIcon(item.icon, size: 24, color: isOn ? theme.textPrimary : theme.textMuted, filled: isOn)
                        .overlay(alignment: .topTrailing) {
                            if item.hasNews { WTNewDot().offset(x: 4, y: -2) }
                        }
                        .frame(width: 56, height: 48)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WTPressStyle(scale: 0.9))
                .frame(maxWidth: .infinity)
                .accessibilityLabel(item.title)
                .accessibilityValue(item.hasNews ? "є нове" : "")
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("tab.\(item.id)")
            }
        }
        .frame(height: Self.height)
        .background(theme.card, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.line, lineWidth: 1))
        .wtShadow(.card)
        .padding(.horizontal, WTSpacing.tabBarSide)
    }
}

/// Екран вкладки просить сховати нижню панель, поки поверх нього відкрите вікно чи сторінка (шторка «Інше»,
/// «Шлях рівнів»): панель лежить над вкладкою, і без цього лягла б на кнопку дії вікна.
public struct WTTabBarHiddenKey: PreferenceKey {
    public static let defaultValue = false
    public static func reduce(value: inout Bool, nextValue: () -> Bool) { value = value || nextValue() }
}

public extension View {
    func wtHidesTabBar(_ hidden: Bool) -> some View {
        preference(key: WTTabBarHiddenKey.self, value: hidden)
    }
}
