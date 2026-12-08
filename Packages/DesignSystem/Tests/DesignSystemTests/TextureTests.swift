import XCTest
import SwiftUI
@testable import DesignSystem

/// Фактура «Графіту» (WAT-76): що в якому дизайні замість кольору, і зерно паперу.
final class TextureTests: XCTestCase {
    /// Фактура — лише в «Графітах»: «Поточний» і «Монохром» мають лишитись без змін.
    func testTextureOnlyInGraphites() {
        XCTAssertEqual(WTDesign.allCases.filter(\.isTextured), [.graphite, .graphiteBlue])
        XCTAssertFalse(WTTheme.light.isTextured)
        XCTAssertTrue(WTTheme.make(.graphite, dark: true).isTextured)
    }

    /// Пом'якшення «синього» (2 і 3 макета): вузькі смуги — суцільним синім, мітки — не моноширинні.
    func testBlueSoftenings() {
        XCTAssertTrue(WTDesign.graphite.hatchesNarrow)
        XCTAssertFalse(WTDesign.graphiteBlue.hatchesNarrow)
        XCTAssertTrue(WTDesign.graphite.monoTags)
        XCTAssertFalse(WTDesign.graphiteBlue.monoTags)
    }

    /// Прозорість зерна — `.frame::after` макетів: у «синьому» 0,5, у його темній темі 0,22; без фактури — нуль.
    func testGrainOpacity() {
        XCTAssertEqual(WTDesign.graphite.grainOpacity(dark: false), 1)
        XCTAssertEqual(WTDesign.graphite.grainOpacity(dark: true), 1)
        XCTAssertEqual(WTDesign.graphiteBlue.grainOpacity(dark: false), 0.5)
        XCTAssertEqual(WTDesign.graphiteBlue.grainOpacity(dark: true), 0.22)
        XCTAssertEqual(WTDesign.classic.grainOpacity(dark: false), 0)
        XCTAssertEqual(WTDesign.monochrome.grainOpacity(dark: true), 0)
    }

    /// Сильніша межа — з `--border-strong` нових дизайнів; у поточного її немає, і обведення лишаються звичайною лінією.
    func testStrongLine() {
        XCTAssertNil(WTTheme.light.lineStrong)
        XCTAssertEqual(WTTheme.light.lineStrongColor, WTTheme.light.line)
        for design in WTDesign.allCases where design != .classic {
            XCTAssertNotNil(WTTheme.make(design, dark: false).lineStrong, "\(design)")
            XCTAssertNotNil(WTTheme.make(design, dark: true).lineStrong, "\(design)")
        }
    }

    /// Вода на інверсній картці: у «Графіті» вода — чорнило, тож на темній картці вона кольору тексту картки.
    func testInverseWater() {
        let graphite = WTTheme.make(.graphite, dark: false)
        XCTAssertEqual(graphite.inverseWater, graphite.onInverseColor)
        let blue = WTTheme.make(.graphiteBlue, dark: false)
        XCTAssertEqual(blue.inverseWater, blue.accent)
    }

    /// Моноширинна велика «З» схожа на «3»: у «Графітах» лічильник надрядка — «N/M», в інших дизайнах — як був.
    func testOverlineCounterInMono() {
        XCTAssertEqual(WTOverline.display("Продовжити · 1 з 7", design: .graphite), "ПРОДОВЖИТИ · 1/7")
        XCTAssertEqual(WTOverline.display("Твердження 2 з 5", design: .graphiteBlue), "ТВЕРДЖЕННЯ 2/5")
        XCTAssertEqual(WTOverline.display("Продовжити · 1 з 7", design: .monochrome), "ПРОДОВЖИТИ · 1 З 7")
        XCTAssertEqual(WTOverline.display("Вода з лимоном", design: .graphite), "ВОДА З ЛИМОНОМ",
                       "«з» між словами — не лічильник")
    }

    /// Плитка зерна — 240 пікселів і та сама на кожен запуск: генератор із зерном, як у макеті.
    func testGrainTileIsStable() throws {
        let tile = try XCTUnwrap(WTGrainTile.image)
        XCTAssertEqual(tile.width, WTGrainTile.pixels)
        XCTAssertEqual(tile.height, WTGrainTile.pixels)
        let again = try XCTUnwrap(WTGrainTile.make())
        XCTAssertEqual(bytes(tile), bytes(again))
        // Темних цяток ≈ 22 %, світлих ≈ 14 %: решта — прозора, інакше «папір» став би сірою плівкою.
        let alpha = bytes(tile).enumerated().filter { $0.offset % 4 == 3 }.map(\.element)
        let visible = Double(alpha.filter { $0 > 0 }.count) / Double(alpha.count)
        XCTAssertEqual(visible, 0.36, accuracy: 0.05)
    }

    private func bytes(_ image: CGImage) -> [UInt8] {
        guard let data = image.dataProvider?.data else { return [] }
        return Array(UnsafeBufferPointer(start: CFDataGetBytePtr(data), count: CFDataGetLength(data)))
    }
}
