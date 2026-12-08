import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Дизайн застосунку (WAT-70): той самий застосунок у кількох стилях — щоб порівняти їх у живому користуванні на тих
/// самих даних. Перемикач — у «Режимі розробника» (`DeveloperSettings.design`).
///
/// Новий дизайн — рядок тут і його тони в `tones`: палітра теми (`WTTheme.make`), фіксовані кольори (`WTColor`), шрифт
/// (`WTFont`), тіні й радіуси беруть значення звідси, тож в'юшки про дизайни не знають.
public enum WTDesign: String, CaseIterable, Codable, Sendable {
    /// Поточний — макети `WaterTracker.html`.
    case classic
    /// «Монохромний мінімалізм» — `Design/Styles/Monochrome.html`: нейтральний інтерфейс, синій — лише вода.
    case monochrome
    /// «Графіт» — `Design/Styles/Graphite.html`: жодного кольору, усе — чорнило.
    case graphite
    /// «Графіт · синій» — `Design/Styles/GraphiteBlue.html`: сірі «Графіту», але вода синя.
    case graphiteBlue

    public var title: String {
        switch self {
        case .classic: return "Поточний"
        case .monochrome: return "Монохром"
        case .graphite: return "Графіт"
        case .graphiteBlue: return "Графіт · синій"
        }
    }

    public var subtitle: String {
        switch self {
        case .classic: return "Блакитний, Nunito, емодзі"
        case .monochrome: return "Нейтральний, синій — лише вода"
        case .graphite: return "Без кольору, усе — чорнило"
        case .graphiteBlue: return "Сірий, вода — синя"
        }
    }

    /// Дизайн, яким малюється дерево зараз. Глобальний, а не в `Environment`: фіксовані кольори (`WTColor`), шрифти
    /// (`WTFont`) і тіні — статичні, їх кличуть сотні місць, і протягувати туди середовище означало б переписати все.
    /// Ставить його корінь до побудови дерева (`AppServices.design`, у віджеті — `SnapshotTimeline`), а зміну дерево
    /// бачить через `.id(design)` на корені — перебудову з нуля.
    nonisolated(unsafe) public static var active: WTDesign = .classic

    /// Тони нового дизайну; `nil` — поточний, у якого свої значення в `WTTheme.light` / `.dark` і `WTColor`.
    var tones: (light: WTDesignTones, dark: WTDesignTones)? {
        switch self {
        case .classic: return nil
        case .monochrome: return (.monochromeLight, .monochromeDark)
        case .graphite: return (.graphiteLight, .graphiteDark)
        case .graphiteBlue: return (.graphiteBlueLight, .graphiteBlueDark)
        }
    }

    /// Нові дизайни — нижня панель із чотирьох вкладок замість кнопок у шапці головного (WAT-72).
    public var hasTabBar: Bool { self != .classic }

    /// Нові дизайни — один шрифт на текст і цифри (Manrope), у «Графітах» — ще моноширинні надрядки.
    var usesManrope: Bool { self != .classic }
}

/// Токени макета однієї теми — імена як у CSS макетів (`--bg`, `--surface`…), щоб значення переносились без
/// перерахунку.
struct WTDesignTones: Equatable, Sendable {
    let bg: Color
    let surface: Color
    /// `--surface-inverse` — темна картка на світлому й навпаки.
    let inverse: Color
    let text: Color
    let textSecondary: Color
    let textOnInverse: Color
    let border: Color
    /// `--border-strong` «Графіту»; у «Монохромі» його немає — проміжний між межею й другорядним текстом.
    let borderStrong: Color
    /// Вода, ціль, «закрито». У «Графіті» — те саме чорнило, що й текст.
    let accent: Color
    let accentSoft: Color
    let textOnAccent: Color
    /// Тло на весь екран під білим текстом — вікно відкриття, обкладинки історій. Темне в обох темах: на світлому
    /// акценті темної теми білий текст не читався б.
    let deep: Color
    /// Тінь картки — лише світлий «Монохром» (`--shadow`), решта пласкі.
    let cardShadow: Color

    static let monochromeLight = WTDesignTones(
        bg: Color(hex: "#F4F6F8"), surface: Color(hex: "#FFFFFF"), inverse: Color(hex: "#1C2229"),
        text: Color(hex: "#1C2229"), textSecondary: Color(hex: "#66717C"), textOnInverse: Color(hex: "#FFFFFF"),
        border: Color(hex: "#E3E8ED"), borderStrong: Color(hex: "#B4BDC6"),
        accent: Color(hex: "#136CD2"), accentSoft: Color(hex: "#E3F0FF"), textOnAccent: Color(hex: "#FFFFFF"),
        deep: Color(hex: "#136CD2"), cardShadow: Color.black.opacity(0.06)
    )
    static let monochromeDark = WTDesignTones(
        bg: Color(hex: "#0F1418"), surface: Color(hex: "#182027"), inverse: Color(hex: "#F2F5F7"),
        text: Color(hex: "#F2F5F7"), textSecondary: Color(hex: "#8C98A4"), textOnInverse: Color(hex: "#1C2229"),
        border: Color(hex: "#26313A"), borderStrong: Color(hex: "#4A5662"),
        accent: Color(hex: "#4DA6FF"), accentSoft: Color(hex: "#13324F"), textOnAccent: Color(hex: "#0F1418"),
        deep: Color(hex: "#136CD2"), cardShadow: .clear
    )
    static let graphiteLight = WTDesignTones(
        bg: Color(hex: "#EBEBEB"), surface: Color(hex: "#F6F6F6"), inverse: Color(hex: "#161616"),
        text: Color(hex: "#161616"), textSecondary: Color(hex: "#5C5C5C"), textOnInverse: Color(hex: "#F6F6F6"),
        border: Color(hex: "#D4D4D4"), borderStrong: Color(hex: "#A3A3A3"),
        accent: Color(hex: "#161616"), accentSoft: Color(hex: "#DCDCDC"), textOnAccent: Color(hex: "#F6F6F6"),
        deep: Color(hex: "#161616"), cardShadow: .clear
    )
    static let graphiteDark = WTDesignTones(
        bg: Color(hex: "#121212"), surface: Color(hex: "#1C1C1C"), inverse: Color(hex: "#EDEDED"),
        text: Color(hex: "#EDEDED"), textSecondary: Color(hex: "#9C9C9C"), textOnInverse: Color(hex: "#121212"),
        border: Color(hex: "#2E2E2E"), borderStrong: Color(hex: "#5E5E5E"),
        accent: Color(hex: "#EDEDED"), accentSoft: Color(hex: "#2A2A2A"), textOnAccent: Color(hex: "#121212"),
        deep: Color(hex: "#2A2A2A"), cardShadow: .clear
    )
    /// Сірі «Графіту», вода — сині «Монохрому» (світлий — із поправкою AA: білий на кнопці 5,1 : 1).
    static let graphiteBlueLight = WTDesignTones(
        bg: Color(hex: "#EBEBEB"), surface: Color(hex: "#F6F6F6"), inverse: Color(hex: "#161616"),
        text: Color(hex: "#161616"), textSecondary: Color(hex: "#5C5C5C"), textOnInverse: Color(hex: "#F6F6F6"),
        border: Color(hex: "#D4D4D4"), borderStrong: Color(hex: "#A3A3A3"),
        accent: Color(hex: "#136CD2"), accentSoft: Color(hex: "#DCDCDC"), textOnAccent: Color(hex: "#FFFFFF"),
        deep: Color(hex: "#136CD2"), cardShadow: .clear
    )
    static let graphiteBlueDark = WTDesignTones(
        bg: Color(hex: "#121212"), surface: Color(hex: "#1C1C1C"), inverse: Color(hex: "#EDEDED"),
        text: Color(hex: "#EDEDED"), textSecondary: Color(hex: "#9C9C9C"), textOnInverse: Color(hex: "#121212"),
        border: Color(hex: "#2E2E2E"), borderStrong: Color(hex: "#5E5E5E"),
        accent: Color(hex: "#4DA6FF"), accentSoft: Color(hex: "#2A2A2A"), textOnAccent: Color(hex: "#121212"),
        deep: Color(hex: "#136CD2"), cardShadow: .clear
    )
}

extension WTDesign {
    /// Колір, що сам іде за світлою / темною темою: для статичних `WTColor`, які не бачать `wtTheme`. Тема в
    /// застосунку примусова через `preferredColorScheme`, тож риси вікна й вибір людини збігаються.
    func adaptive(_ pick: (WTDesignTones) -> Color) -> Color? {
        guard let tones else { return nil }
        let light = pick(tones.light), dark = pick(tones.dark)
        #if canImport(UIKit)
        let lightUI = UIColor(light), darkUI = UIColor(dark)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? darkUI : lightUI })
        #else
        return light
        #endif
    }
}

public extension WTTheme {
    /// Палітра дизайну в світлій чи темній темі. Поточний — `light` / `dark`, як і раніше.
    static func make(_ design: WTDesign, dark: Bool) -> WTTheme {
        guard let tones = design.tones else { return dark ? .dark : .light }
        let t = dark ? tones.dark : tones.light
        // Градієнтів у нових дизайнах немає (SPEC макетів, «Що свідомо прибрано»): обидві зупинки кільця — вода.
        return WTTheme(
            isDark: dark, screen: t.bg, card: t.surface, sheet: t.surface, chip: t.accentSoft, button: t.accentSoft,
            textPrimary: t.text, textMuted: t.textSecondary, textButton: t.text, accent: t.accent, line: t.border,
            track: t.accentSoft, dotOff: t.border, deleteBg: t.accentSoft, ringStart: t.accent, ringEnd: t.accent,
            design: design, onAccent: t.textOnAccent, inverse: t.inverse, onInverse: t.textOnInverse,
            deep: t.deep, lineStrong: t.borderStrong
        )
    }
}
