import XCTest
import Gamification
@testable import DesignSystem
@testable import Features

/// Будова нових дизайнів (WAT-72): вкладки замість екранів стека й лінійні значки замість емодзі.
final class DesignStructureTests: XCTestCase {
    /// Кожне досягнення й кожен приз має свій лінійний значок: нове емодзі в каталозі без рядка в `WTGlyph` дало б
    /// у нових дизайнах запасну зірку — тест нагадує додати значок.
    func testEveryCatalogEmojiHasLineIcon() {
        let emojis = AchievementCatalog.all.map(\.emoji) + RewardCatalog.all.map(\.emoji)
        let missing = Set(emojis.filter { WTGlyph.known($0) == nil })
        XCTAssertTrue(missing.isEmpty, "без значка: \(missing.sorted().joined(separator: " "))")
    }

    /// Вкладки — лише в нових дизайнах; поточний лишається з кнопками в шапці.
    func testOnlyNewDesignsHaveTabBar() {
        XCTAssertFalse(WTDesign.classic.hasTabBar)
        XCTAssertTrue(WTDesign.allCases.filter { $0 != .classic }.allSatisfy(\.hasTabBar))
    }

    /// Перехід зі сповіщення, віджета чи `--start-screen`: перший маршрут-вкладка стає вкладкою, решта — стеком.
    func testRoutesSplitIntoTabAndStack() {
        let (tab, rest) = RootView.split([.stats, .report([])], tabs: true)
        XCTAssertEqual(tab, .stats)
        XCTAssertEqual(rest, [.report([])])

        XCTAssertEqual(RootView.split([.progress], tabs: true).0, .progress)
        XCTAssertEqual(RootView.split([.learn], tabs: true).0, .learn)

        // «Шлях рівнів» і досягнення — екрани поверх вкладки «Сьогодні», як і раніше.
        let (none, stack) = RootView.split([.levelRoad], tabs: true)
        XCTAssertNil(none)
        XCTAssertEqual(stack, [.levelRoad])
    }

    func testClassicKeepsStack() {
        let (tab, rest) = RootView.split([.stats], tabs: false)
        XCTAssertNil(tab)
        XCTAssertEqual(rest, [.stats])
    }
}
