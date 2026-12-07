import XCTest
import SwiftUI
@testable import DesignSystem

/// Дизайни застосунку (WAT-70): палітри — з токенів макетів, поточний — без змін, статичні кольори й шрифти йдуть
/// за вибраним дизайном.
final class DesignTests: XCTestCase {
    override func tearDown() {
        WTDesign.active = .classic
        super.tearDown()
    }

    private func hex(_ color: Color) -> String {
        var environment = EnvironmentValues()
        environment.colorScheme = .light
        let resolved = color.resolve(in: environment)
        func byte(_ value: Float) -> String { String(format: "%02X", Int((Double(value) * 255).rounded())) }
        return "#" + byte(resolved.red) + byte(resolved.green) + byte(resolved.blue)
    }

    /// На рядки дизайну стоїть вибір людини в `UserDefaults` і поле знімка віджетів — перейменування скинуло б його.
    func testRawValuesAreStable() {
        XCTAssertEqual(WTDesign.allCases.map(\.rawValue), ["classic", "monochrome", "graphite", "graphiteBlue"])
    }

    func testClassicPaletteIsTheCurrentOne() {
        XCTAssertEqual(WTTheme.make(.classic, dark: false), .light)
        XCTAssertEqual(WTTheme.make(.classic, dark: true), .dark)
        XCTAssertNil(WTTheme.light.deep, "у поточного свої градієнти — `waterDeep` рахується як раніше")
    }

    func testPalettesComeFromMockupTokens() {
        let mono = WTTheme.make(.monochrome, dark: false)
        XCTAssertEqual(hex(mono.screen), "#F4F6F8")
        XCTAssertEqual(hex(mono.card), "#FFFFFF")
        XCTAssertEqual(hex(mono.textPrimary), "#1C2229")
        XCTAssertEqual(hex(mono.textMuted), "#66717C")
        XCTAssertEqual(hex(mono.accent), "#136CD2")

        let graphiteDark = WTTheme.make(.graphite, dark: true)
        XCTAssertEqual(hex(graphiteDark.screen), "#121212")
        XCTAssertEqual(hex(graphiteDark.accent), "#EDEDED", "у «Графіті» вода — те саме чорнило")
        XCTAssertEqual(hex(graphiteDark.onAccent), "#121212", "білий на світлому чорнилі не читався б")

        let blue = WTTheme.make(.graphiteBlue, dark: false)
        XCTAssertEqual(hex(blue.screen), "#EBEBEB", "сірі — з «Графіту»")
        XCTAssertEqual(hex(blue.accent), "#136CD2", "вода — синя")
    }

    func testNewDesignsHaveNoGradients() {
        for design in WTDesign.allCases where design != .classic {
            for dark in [false, true] {
                let theme = WTTheme.make(design, dark: dark)
                XCTAssertEqual(theme.ringStart, theme.ringEnd, "\(design) — кільце без градієнта")
                XCTAssertNotNil(theme.deep, "\(design) — суцільне тло під білим текстом")
                XCTAssertEqual(theme.design, design)
            }
        }
    }

    /// Помаранчевий серії й зелений «виконано» в нових дизайнах — чорнило (макети, «Що свідомо прибрано»).
    func testFixedColorsFollowTheDesign() {
        XCTAssertEqual(hex(WTColor.orange), "#FF8A3D")
        WTDesign.active = .graphite
        XCTAssertEqual(hex(WTColor.orange), "#161616")
        XCTAssertEqual(hex(WTColor.success), "#161616")
        WTDesign.active = .monochrome
        XCTAssertEqual(hex(WTColor.heatmapFill(level: 4)), "#136CD2", "теплокарта — колір води дизайну")
    }

    func testFontsAndButtonsFollowTheDesign() {
        XCTAssertEqual(WTFont.Family.text.resolved, .text)
        XCTAssertEqual(WTRadius.primaryButton, 20)
        WTDesign.active = .graphiteBlue
        XCTAssertEqual(WTFont.Family.text.resolved, .manrope)
        XCTAssertEqual(WTFont.Family.number.resolved, .manrope)
        XCTAssertEqual(WTRadius.primaryButton, WTRadius.pill, "кнопки нових дизайнів — пігулки")
    }
}
