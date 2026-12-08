import SwiftUI

public extension Color {
    /// `Color(hex: "#5aa9f0")` — щоб значення з макета переносились без перерахунку.
    init(hex: String) {
        var string = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if string.hasPrefix("#") { string.removeFirst() }
        var value: UInt64 = 0
        Scanner(string: string).scanHexInt64(&value)
        let r, g, b, a: Double
        switch string.count {
        case 8:
            r = Double((value >> 24) & 0xFF) / 255
            g = Double((value >> 16) & 0xFF) / 255
            b = Double((value >> 8) & 0xFF) / 255
            a = Double(value & 0xFF) / 255
        default:
            r = Double((value >> 16) & 0xFF) / 255
            g = Double((value >> 8) & 0xFF) / 255
            b = Double(value & 0xFF) / 255
            a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}

/// Семантична палітра. Значення — точна витяжка з макетів (див. DESIGN-TOKENS.md §2.1).
public struct WTTheme: Equatable, Sendable {
    public let isDark: Bool
    public let screen: Color
    public let card: Color
    public let sheet: Color
    public let chip: Color
    public let button: Color
    public let textPrimary: Color
    public let textMuted: Color
    public let textButton: Color
    public let accent: Color
    public let line: Color
    public let track: Color
    public let dotOff: Color
    public let deleteBg: Color
    public let ringStart: Color
    public let ringEnd: Color
    /// Дизайн, чия це палітра (WAT-70). Поля нижче — те, чого поточному дизайну не бракувало: у ньому текст на
    /// акценті завжди білий, а «інверсної» картки й темного тла під білим текстом не було.
    public var design: WTDesign = .classic
    /// Текст і значки на заливці `accent` — на світлому акценті темної теми «Графіту» білий не читався б.
    public var onAccent: Color = .white
    /// Інверсна картка: темна на світлому екрані й навпаки.
    public var inverse: Color? = nil
    public var onInverse: Color? = nil
    /// Тло під білим текстом на весь екран — вікно відкриття, обкладинки історій; `nil` — поточний дизайн із його
    /// градієнтами (`waterDeep`).
    public var deep: Color? = nil
    /// `--border-strong` «Графітів» — обведення кнопок і доріжка циферблата (WAT-76); `nil` — звичайна `line`.
    public var lineStrong: Color? = nil

    public static let light = WTTheme(
        isDark: false,
        screen: Color(hex: "#f7fbff"),
        card: Color(hex: "#ffffff"),
        sheet: Color(hex: "#ffffff"),
        chip: Color(hex: "#eaf4ff"),
        button: Color(hex: "#eaf4ff"),
        textPrimary: Color(hex: "#1f4a72"),
        textMuted: Color(hex: "#8aa1bd"),
        textButton: Color(hex: "#3d8fd6"),
        accent: Color(hex: "#5aa9f0"),
        line: Color(hex: "#1f4a72").opacity(0.10),
        track: Color(hex: "#e4f0fb"),
        dotOff: Color(hex: "#dce8f3"),
        deleteBg: Color(hex: "#fdecec"),
        ringStart: Color(hex: "#bfe3ff"),
        ringEnd: Color(hex: "#6bb6f2")
    )

    public static let dark = WTTheme(
        isDark: true,
        screen: Color(hex: "#0c1524"),
        card: Color(hex: "#161f33"),
        sheet: Color(hex: "#131e30"),
        chip: Color(hex: "#17233a"),
        button: Color(hex: "#17233a"),
        textPrimary: Color(hex: "#eaf2ff"),
        textMuted: Color(hex: "#8ba0bd"),
        textButton: Color(hex: "#bcd8ff"),
        accent: Color(hex: "#7cc4ff"),
        line: Color.white.opacity(0.08),
        track: Color.white.opacity(0.08),
        dotOff: Color.white.opacity(0.14),
        deleteBg: Color(hex: "#e5484d").opacity(0.16),
        ringStart: Color(hex: "#8fd0ff"),
        ringEnd: Color(hex: "#3b6ef5")
    )
}

public extension WTTheme {
    /// Тоновані віджети iOS 18 (WAT-30). Система перефарбовує все в білий і колір відтінку, лишаючи тільки
    /// прозорість: світла плашка й синій текст на ній ставали однаково білими, а доріжка кільця — суцільною
    /// білою смугою. Тут розрізняє лише прозорість — плашки й доріжки напівпрозорі, текст суцільний.
    static let tinted = WTTheme(
        isDark: true,
        screen: .clear,
        card: .clear,
        sheet: .clear,
        chip: Color.white.opacity(0.16),
        button: Color.white.opacity(0.16),
        textPrimary: .white,
        textMuted: Color.white.opacity(0.6),
        textButton: .white,
        accent: .white,
        line: Color.white.opacity(0.15),
        track: Color.white.opacity(0.18),
        dotOff: Color.white.opacity(0.2),
        deleteBg: Color.white.opacity(0.16),
        ringStart: .white,
        ringEnd: .white
    )

    /// Фон кола відкритого досягнення. `goldIconBg` — фіксований світлий колір, на темному
    /// екрані він «світиться», тож у темній темі беремо `chip` (SPEC-ACHIEVEMENTS §11).
    /// Похідне поле замість `if theme.isDark` у кожній вʼюсі.
    var unlockedIconBg: Color { isDark ? chip : WTColor.goldIconBg }

    /// Фон кола закритого досягнення — та сама причина, що й в `unlockedIconBg`.
    var lockedIconBg: Color { isDark ? dotOff : WTColor.neutralLocked }

    /// Фон іконки призу. `WTColor.prizeIconBg` фіксовано світлий і «світився» в темній
    /// темі (SPEC-PRIZES §12) — у вʼюсах лише через це поле.
    var prizeIconBg: Color { isDark ? chip : WTColor.prizeIconBg }
}

/// Кольори, які не залежать від теми (DESIGN-TOKENS.md §2.2).
public enum WTColor {
    // Статичні, але йдуть за дизайном (WAT-70): у нових дизайнах помаранчевого й зеленого немає — серія, буст і
    // «виконано» стають чорнилом, а сірі — сірими дизайну. `WTDesign.adaptive` сам вибирає світлий чи темний тон.
    public static var orange: Color { ink ?? Color(hex: "#ff8a3d") }
    public static var success: Color { ink ?? Color(hex: "#3fb56f") }
    public static var successText: Color { ink ?? Color(hex: "#3ea86b") }
    public static let danger = Color(hex: "#e5484d")
    public static var warnBg: Color { designed(\.accentSoft) ?? Color(hex: "#fdf1da") }
    public static var warnText: Color { ink ?? Color(hex: "#a97a1f") }
    public static var prizeIconBg: Color { designed(\.accentSoft) ?? Color(hex: "#ffe9c8") }
    public static var goldIconBg: Color { designed(\.accentSoft) ?? Color(hex: "#fff2e2") }
    public static var textSecondary: Color { designed(\.textSecondary) ?? Color(hex: "#3d4d66") }
    public static var textTertiary: Color { designed(\.textSecondary) ?? Color(hex: "#5c7291") }
    public static var textQuaternary: Color { designed(\.borderStrong) ?? Color(hex: "#b7c3d4") }
    public static var neutralTrack: Color { designed(\.border) ?? Color(hex: "#eef2f7") }
    public static var neutralEmpty: Color { designed(\.border) ?? Color(hex: "#e4e8ee") }
    public static var neutralFuture: Color { designed(\.bg) ?? Color(hex: "#f2f4f7") }
    public static var neutralLocked: Color { designed(\.border) ?? Color(hex: "#e6e8eb") }
    public static var neutralDisabled: Color { designed(\.border) ?? Color(hex: "#d7dee8") }
    public static var futureText: Color { designed(\.borderStrong) ?? Color(hex: "#c3cddb") }
    public static let scrim = Color(hex: "#081020").opacity(0.35)
    public static let modalScrim = Color(hex: "#0f2038").opacity(0.45)
    /// Текст і галочки на заливці `orange` / `success`: у поточному — білий, у нових дизайнах заливка стала
    /// чорнилом, і на світлому чорнилі темної теми білий не читався б.
    public static var onInk: Color { designed(\.textOnInverse) ?? .white }
    /// Нічне небо віджетів (рішення від 13.10.2026, SPEC-WIDGETS §7) — однакове у світлій і темній темі:
    /// це ніч, а не тема.
    public static let nightSkyTop = Color(hex: "#24489e")
    public static let nightSkyBottom = Color(hex: "#0f1f45")
    public static let moon = Color(hex: "#e3f6ff")

    /// Колір води для календаря й теплокарти — без теми, тож теж через дизайн.
    static var water: Color { designed(\.accent) ?? Color(hex: "#5aa9f0") }
    /// Текст на насиченій воді календаря: у «Графіті» темної теми вода світла.
    static var onWater: Color { designed(\.textOnAccent) ?? .white }

    private static var ink: Color? { designed(\.text) }

    private static func designed(_ tone: KeyPath<WTDesignTones, Color>) -> Color? {
        WTDesign.active.adaptive { $0[keyPath: tone] }
    }

    /// Заливка комірки календаря за відсотком норми (макет 4a).
    public static func calendarFill(pct: Int) -> Color {
        guard pct > 0 else { return neutralEmpty }
        let intensity = min(1, Double(pct) / 100)
        return water.opacity(0.25 + intensity * 0.75)
    }

    /// 5 рівнів теплокарти «Коли ти пʼєш».
    public static func heatmapFill(level: Int) -> Color {
        switch level {
        case 1: return water.opacity(0.28)
        case 2: return water.opacity(0.52)
        case 3: return water.opacity(0.76)
        case 4: return water
        default: return neutralTrack
        }
    }
}

/// Радіуси, відступи й тіні з макетів (DESIGN-TOKENS.md §3).
public enum WTRadius {
    public static let chip: CGFloat = 12
    /// Чип «+N» XP у рядку завдання (SPEC-QUESTS §9.1).
    public static let chipSmall: CGFloat = 8
    public static let control: CGFloat = 14
    /// Кнопки нових дизайнів — пігулки (`.btn` макетів, `border-radius: 999px`); заокруглення більше за пів
    /// висоти SwiftUI сам обрізає до пігулки.
    public static var button: CGFloat { WTDesign.active == .classic ? 18 : pill }
    public static var primaryButton: CGFloat { WTDesign.active == .classic ? 20 : pill }
    public static let tile: CGFloat = 20
    public static let panel: CGFloat = 22
    public static let card: CGFloat = 24
    public static let sheet: CGFloat = 32
    public static let pill: CGFloat = 999
}

public enum WTSpacing {
    public static let screenTop: CGFloat = 64
    public static let screenBottom: CGFloat = 44
    public static let screenSide: CGFloat = 24
    public static let screenSideHome: CGFloat = 26
    public static let cardPaddingV: CGFloat = 20
    public static let cardPaddingH: CGFloat = 18
    public static let cardGap: CGFloat = 18
    /// Нижня панель нових дизайнів (WAT-72): поля з боків (`.tabbar{left:24px;right:24px}`) і зазор між нею
    /// й останнім рядком прокрутки.
    public static let tabBarSide: CGFloat = 24
    public static let tabBarGap: CGFloat = 12
    /// «Сьогодні» нових дизайнів (WAT-73): `.sp8` між шапкою й циферблатом, `.sp32` між блоками, `.sp12` під
    /// заголовком секції; тост — `top:58px` від верху кадру, тобто трохи нижче безпечної зони.
    public static let todayGap: CGFloat = 8
    public static let todayBlock: CGFloat = 32
    public static let todaySectionGap: CGFloat = 12
    public static let toastTop: CGFloat = 4
    /// «Статистика», «Прогрес» і «Календар» нових дизайнів (WAT-74): `.sp16` між сусідніми блоками, `.sp24` — між
    /// групами, `.sp32` — перед секцією з заголовком (`todayBlock`).
    public static let overviewGap: CGFloat = 16
    public static let overviewBlock: CGFloat = 24
    /// Неактивна кнопка (крайній місяць календаря).
    public static let disabledOpacity: Double = 0.35
    /// Пігулка головної дії (`.btn` макетів, WAT-75) і кругла кнопка (`.fab`).
    public static let pillHeight: CGFloat = 56
    public static let fab: CGFloat = 64
    /// Відступ заголовка секції налаштувань (`.gt` макетів: 28 зверху, 10 до групи).
    public static let groupTitleTop: CGFloat = 28
    public static let groupTitleBottom: CGFloat = 10
    /// Рядок групи (`.li` макетів): не нижчий за 60.
    public static let listRow: CGFloat = 60
    /// Малий чип у рядку (`.chip.sm` макетів).
    public static let chipSmall: CGFloat = 34
}

public struct WTShadow {
    public let color: Color
    public let radius: CGFloat
    public let x: CGFloat
    public let y: CGFloat

    /// Картки нових дизайнів пласкі; лише світлий «Монохром» має легку тінь (`--shadow` макета).
    public static var card: WTShadow {
        let color = WTDesign.active.adaptive(\.cardShadow) ?? Color(hex: "#1e3c78").opacity(0.06)
        return WTShadow(color: color, radius: 12, x: 0, y: 8)
    }
    public static let sheet = WTShadow(color: Color(hex: "#081020").opacity(0.15), radius: 20, x: 0, y: -12)
    public static let modal = WTShadow(color: Color(hex: "#142850").opacity(0.25), radius: 25, x: 0, y: 20)
    public static let knob = WTShadow(color: Color.black.opacity(0.25), radius: 1.5, x: 0, y: 1)
}

public extension View {
    func wtShadow(_ shadow: WTShadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}

public enum WTAnimation {
    /// `sheetUp .32s cubic-bezier(.22,1,.36,1)`
    public static let sheet = Animation.spring(response: 0.42, dampingFraction: 0.86)
    /// заповнення кільця, .75s
    public static let ring = Animation.spring(response: 0.75, dampingFraction: 0.9)
    public static let toggle = Animation.easeInOut(duration: 0.2)
    public static let fade = Animation.easeInOut(duration: 0.2)
    /// просідання кнопки під пальцем — коротке й пружне, інакше відчувається як лаг
    public static let press = Animation.spring(response: 0.22, dampingFraction: 0.7)
    /// поява й зникнення тоста
    public static let toast = Animation.spring(response: 0.38, dampingFraction: 0.82)
    /// Скільки виконаний рядок завдання святкує, перш ніж згорнутися в «Виконані · N» (SPEC-QUESTS §9.2).
    public static let celebrationHold: Duration = .milliseconds(1500)
    /// Згортання рядка після свята — як `max-height .35s` у макеті Design/Quests.html.
    public static let collapse = Animation.easeInOut(duration: 0.35)
    /// Поява картки несподіваного — `slidein .45s cubic-bezier(.22,1.3,.36,1)`: легкий перехльост донизу.
    public static let slideIn = Animation.spring(response: 0.45, dampingFraction: 0.72)
}

private struct WTThemeKey: EnvironmentKey {
    static let defaultValue = WTTheme.light
}

public extension EnvironmentValues {
    var wtTheme: WTTheme {
        get { self[WTThemeKey.self] }
        set { self[WTThemeKey.self] = newValue }
    }
}
