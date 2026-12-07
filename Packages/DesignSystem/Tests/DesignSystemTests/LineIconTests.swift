import XCTest
import SwiftUI
@testable import DesignSystem

/// Лінійні значки нових дизайнів (WAT-72): розбір шляхів SVG макета й таблиця «емодзі → значок».
final class LineIconTests: XCTestCase {
    /// Кожен значок макета розбирається в непорожній шлях у межах сітки 24 — інакше рядок з макета переписано з
    /// помилкою, і значок мовчки зникне чи вилізе з рамки.
    @MainActor
    func testEveryIconParsesInsideTheGrid() {
        let grid = CGRect(x: 0, y: 0, width: 24, height: 24).insetBy(dx: -0.5, dy: -0.5)
        for name in WTLineIconName.allCases {
            let shapes = WTLineIconCache.shapes(for: name)
            let bounds = shapes.stroke.boundingRect
            XCTAssertFalse(shapes.stroke.isEmpty, "\(name)")
            XCTAssertTrue(grid.contains(bounds), "\(name): \(bounds)")
        }
    }

    /// Дуга перекладається в криві, а не в пряму: крапля «M12 2.8 … a6.6 6.6 0 0 1-13.2 0 …» має дно на y = 20.7.
    func testArcIsDrawnAsCurve() {
        let drop = SVGPath.path("M12 2.8c3.7 4.3 6.6 7.7 6.6 11.3a6.6 6.6 0 0 1-13.2 0c0-3.6 2.9-7 6.6-11.3Z")
        let bounds = drop.boundingRect
        XCTAssertEqual(bounds.maxY, 14.1 + 6.6, accuracy: 0.05)
        XCTAssertEqual(bounds.minX, 5.4, accuracy: 0.05)
        XCTAssertEqual(bounds.maxX, 18.6, accuracy: 0.05)
    }

    /// Відносні команди, H / V, S і Q / T — ті, що трапляються в значках макетів.
    func testRelativeAndShorthandCommands() {
        let box = SVGPath.path("M2 2h10v10H2Z").boundingRect
        XCTAssertEqual(box, CGRect(x: 2, y: 2, width: 10, height: 10))
        // «Хвилі»: q з t-продовженнями йдуть до x = 21.5.
        let waves = SVGPath.path("M2.5 7.5q2.4-2 4.75 0t4.75 0 4.75 0 4.75 0").boundingRect
        XCTAssertEqual(waves.maxX, 21.5, accuracy: 0.01)
        XCTAssertLessThan(waves.minY, 7.5)
    }

    func testBrokenDataDoesNotHang() {
        XCTAssertNotNil(SVGPath.path("M1 1 L x 2 ,, 3Z q"))
    }

    /// Варіант-селектор U+FE0F у каталогах стоїть не всюди: «☀️» і «☀» — той самий значок.
    func testGlyphIgnoresVariationSelector() {
        XCTAssertEqual(WTGlyph.icon(for: "☀️"), .sun)
        XCTAssertEqual(WTGlyph.icon(for: "☀"), .sun)
        XCTAssertEqual(WTGlyph.icon(for: "🛡️"), .snow)
    }

    /// Призи й шлях рівнів — як у макетах: заморозка — сніжинка, буст — блискавка, скриня — подарунок.
    func testPrizeGlyphsFollowMockups() {
        XCTAssertEqual(WTGlyph.icon(for: "🧊"), .snow)
        XCTAssertEqual(WTGlyph.icon(for: "⚡"), .zap)
        XCTAssertEqual(WTGlyph.icon(for: "🌟"), .spark)
        XCTAssertEqual(WTGlyph.icon(for: "🎁"), .gift)
        XCTAssertEqual(WTGlyph.icon(for: "🧸"), .star, "невідоме — зірка, не порожнеча")
    }

    /// Великий значок (скриня в «Таємному призі») не стає товстим маркером, дрібний — не тоншає за 1,5 pt.
    func testGlyphStrokeStaysReadable() {
        let small: CGFloat = 24, large: CGFloat = 180
        XCTAssertEqual(WTGlyph.lineWidth(frame: small) * small / 24, 1.5, accuracy: 0.01)
        XCTAssertEqual(WTGlyph.lineWidth(frame: large) * large / 24, 3.5, accuracy: 0.01)
    }
}
