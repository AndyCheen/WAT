import XCTest
import Core
@testable import Widgets

/// Тексти віджетів нових дизайнів (WAT-75): число «Склянки», рядок рівня, екран блокування й рядки «Прогресу».
final class WidgetDesignedTests: XCTestCase {
    private typealias Quest = WidgetSnapshot.Quest

    func testNextLevelLine() {
        XCTAssertEqual(WidgetPresenter.nextLevelLine(.init(level: 7, xpIntoLevel: 120, xpForNextLevel: 200)), "до 8-го — 80")
    }

    /// Одиниця — окремо від числа: у віджеті вона дрібніша й іншим кольором.
    func testBigVolume() {
        XCTAssertTrue(WidgetPresenter.bigVolume(750, unit: .milliliters) == ("750", "мл"))
        XCTAssertTrue(WidgetPresenter.bigVolume(1000, unit: .milliliters) == ("1", "л"))
        XCTAssertTrue(WidgetPresenter.bigVolume(1250, unit: .milliliters) == ("1.25", "л"))
        XCTAssertTrue(WidgetPresenter.bigVolume(1000, unit: .usFluidOunces) == ("34", VolumeUnit.ounceSymbol))
    }

    private func part(_ kind: WidgetPresenter.Part.Kind, value: String = "350", unit: String? = "мл",
                      headline: String = "ранок закрито", deadline: Int? = nil) -> WidgetPresenter.Part {
        WidgetPresenter.Part(kind: kind, caption: "", value: value, unit: unit, headline: headline, fraction: 0,
                             footnote: "", xp: nil, deadlineMinute: deadline)
    }

    func testLockLine() {
        XCTAssertEqual(WidgetPresenter.lockLine(part(.pending, deadline: 17 * 60), format: .hours24), "До 17:00 — ще 350 мл")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.pending), format: .hours24), "Ще 350 мл")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.wholeDay, value: "1.2", unit: "л"), format: .hours24), "Ще 1.2 л")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.closed), format: .hours24), "ранок закрито")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.goalMet), format: .hours24), "Норму закрито")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.beforeWake, value: "08:00", unit: nil), format: .hours24), "Підйом о 08:00")
        XCTAssertEqual(WidgetPresenter.lockLine(part(.afterSleep, value: "85%", unit: nil), format: .hours24), "85% норми")
    }

    // MARK: - Рядки «Прогресу»

    private static let half = Quest(title: "Половина до 14:00", progressLabel: "ще 50 мл", fraction: 0.95, isDone: false,
                                    expiresAt: Fixture.date(14, 0))
    private static let glasses = Quest(title: "5 склянок від 150 мл", progressLabel: "4/5", fraction: 0.8, isDone: false)
    private static let week = Quest(title: "Норма 5 днів", progressLabel: "2/5 дн.", fraction: 0.4, isDone: false)

    private func rows(daily: [Quest], weekly: [Quest] = [week],
                      surprise: WidgetSnapshot.Surprise? = nil) -> [WidgetPresenter.DesignedQuest] {
        var snapshot = Fixture.snapshot()
        snapshot.dailyQuests = daily
        snapshot.weeklyQuests = weekly
        snapshot.surprise = surprise
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = Fixture.zone
        return WidgetPresenter.designedQuests(snapshot, at: Fixture.date(13, 25), calendar: calendar, format: .hours24)
    }

    func testDailyThenWeekly() {
        XCTAssertEqual(rows(daily: [Self.half, Self.glasses]).map(\.title),
                       ["Половина до 14:00", "5 склянок від 150 мл", "Норма 5 днів"])
        XCTAssertEqual(rows(daily: [Self.half]).last?.detail, "2/5 дн.")
    }

    /// Несподіване — першим; щоденне поступається місцем, тижневе лишається останнім.
    func testSurpriseFirstAndWeeklyKept() {
        let surprise = WidgetSnapshot.Surprise(title: "Склянка зараз", visibleFrom: Fixture.date(13, 0),
                                               expiresAt: Fixture.date(14, 30), isDone: false)
        let result = rows(daily: [Self.half, Self.glasses], surprise: surprise)
        XCTAssertEqual(result.map(\.title), ["Склянка зараз", "Половина до 14:00", "Норма 5 днів"])
        XCTAssertEqual(result.first?.detail, "до 14:30")
    }

    func testAllDoneAndFromMonday() {
        var done = Self.half
        done.isDone = true
        let result = rows(daily: [done], weekly: [])
        XCTAssertEqual(result, [.init(title: WidgetPresenter.questsAllDone, detail: nil, isDone: true)])
        XCTAssertTrue(rows(daily: [], weekly: []).isEmpty)
    }
}

extension WidgetDesignedTests {
    /// Місця менше, ніж рядків, — обрізаються щоденні, тижневе лишається останнім.
    func testTrimKeepsWeeklyLast() {
        var snapshot = Fixture.snapshot()
        snapshot.dailyQuests = [
            WidgetSnapshot.Quest(title: "А", progressLabel: "1/2", fraction: 0.5, isDone: false),
            WidgetSnapshot.Quest(title: "Б", progressLabel: "1/2", fraction: 0.5, isDone: false)
        ]
        snapshot.weeklyQuests = [WidgetSnapshot.Quest(title: "Тиждень", progressLabel: "2/5 дн.", fraction: 0.4, isDone: false)]
        let rows = WidgetPresenter.designedQuests(snapshot, at: Fixture.date(13, 25), calendar: Calendar(identifier: .gregorian),
                                                  format: .hours24, limit: 2)
        XCTAssertEqual(rows.map(\.title), ["А", "Тиждень"])
    }
}
