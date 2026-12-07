import XCTest
import Core
import Persistence
import Notifications
import DesignSystem
@testable import Insights
@testable import Gamification
@testable import Features

/// «Статистика», «Календар» і «Прогрес» нових дизайнів (WAT-74): числа й слова з презентерів.
@MainActor
final class StatsProgressDesignTests: XCTestCase {
    // MARK: - Огляд періоду

    private func week(_ values: [Int], goal: Int = 2000) -> VolumeChartReport {
        let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"]
        let bars = values.enumerated().map { index, ml in
            VolumeBar(label: days[index], ml: ml, goalMl: goal, key: "2026-11-\(String(format: "%02d", 16 + index))")
        }
        return VolumeChartReport(bars: bars, goalMl: goal, maxValue: max(values.max() ?? 0, goal))
    }

    /// Макет: 2 090 мл у середньому, «норма 6 днів із 6» — сьогоднішній день ще триває й у середнє не йде.
    func testWeekAverageSkipsToday() {
        let overview = StatsOverviewPresenter.overview(
            week([2100, 2050, 2200, 2000, 2150, 2040, 1000]), period: .week, unit: .milliliters)
        XCTAssertEqual(overview.amount, "2\u{00A0}090")
        XCTAssertEqual(overview.unit, "мл")
        XCTAssertEqual(overview.caption, "у середньому за день · норма 6 днів із 6")
        XCTAssertEqual(overview.bars.map(\.isMet), [true, true, true, true, true, true, false])
        XCTAssertEqual(overview.bars.last?.isToday, true)
        XCTAssertEqual(overview.bars.first?.label, "Пн")
    }

    /// Дні до встановлення — нулі, у середнє не йдуть.
    func testEmptyDaysDoNotDragAverage() {
        let overview = StatsOverviewPresenter.overview(week([0, 0, 0, 0, 1800, 2000, 300]), period: .week,
                                                       unit: .milliliters)
        XCTAssertEqual(overview.amount, "1\u{00A0}900")
        XCTAssertEqual(overview.caption, "у середньому за день · норма 1 день із 2")
    }

    func testNoFinishedDays() {
        let overview = StatsOverviewPresenter.overview(week([0, 0, 0, 0, 0, 0, 500]), period: .week, unit: .milliliters)
        XCTAssertEqual(overview.amount, "0")
        XCTAssertEqual(overview.caption, "у середньому за день · завершених днів ще немає")
    }

    /// Місяць — 30 днів; підписано кожен сьомий від сьогодні, тож сьогодні підписане завжди.
    func testMonthLabelsEverySeventhFromToday() {
        let bars = (0..<30).map { index in
            VolumeBar(label: "", ml: 2000, goalMl: 2000,
                      key: index < 1 ? "2026-10-31" : "2026-11-\(String(format: "%02d", index))")
        }
        let overview = StatsOverviewPresenter.overview(VolumeChartReport(bars: bars, goalMl: 2000, maxValue: 2000),
                                                       period: .month, unit: .milliliters)
        XCTAssertEqual(overview.bars.compactMap(\.label), ["1", "8", "15", "22", "29"])
    }

    func testYearAveragesActiveMonths() {
        let bars = [0, 0, 1500, 2100].enumerated().map { index, ml in
            VolumeBar(label: ["Січ", "Лют", "Бер", "Кві"][index], ml: ml, goalMl: 2000, key: "m\(index)")
        }
        let overview = StatsOverviewPresenter.overview(VolumeChartReport(bars: bars, goalMl: 2000, maxValue: 2100),
                                                       period: .year, unit: .milliliters)
        XCTAssertEqual(overview.amount, "1\u{00A0}800")
        XCTAssertEqual(overview.caption, "у середньому за день · за 2 місяці")
        XCTAssertEqual(overview.bars.map(\.label), ["С", "Л", "Б", "К"])
    }

    // MARK: - Рівномірність

    private func evenness(_ drunk: [Int], rhythm: Bool = true) -> EvennessReport {
        let blocks = [(480, 720, 750), (720, 1020, 670), (1020, 1380, 580)]
        let rows = zip(blocks, drunk).map { block, ml in
            EvennessRow(parts: [block.0 == 480 ? .morning : block.0 == 720 ? .afternoon : .evening],
                        fromMinute: block.0, toMinute: block.1, ml: ml, targetMl: block.2,
                        fraction: min(1, Double(ml) / Double(block.2)))
        }
        return EvennessReport(score: 0, rows: rows, totalMl: drunk.reduce(0, +), dayRhythmEnabled: rhythm)
    }

    /// Макет: «✓ 750», «ще 350» до межі 90 % поточної частини (вгору до 50), «ціль 580» попереду.
    func testEvennessLinesFollowTime() {
        let lines = StatsOverviewPresenter.evenness(evenness([750, 300, 0]), minute: 14 * 60 + 10,
                                                    unit: .milliliters, format: .hours24)
        XCTAssertEqual(lines.map(\.phase), [.past, .current, .future])
        XCTAssertEqual(lines.map(\.value), ["✓ 750", "ще 350", "ціль 580"])
        XCTAssertEqual(lines.map(\.caption), ["до 12:00", "до 17:00", "до 23:00"])
        XCTAssertEqual(lines.map(\.showsGap), [false, true, false])
        // ⌈670 × 0.9⌉ = 603 − 300 = 303 → вгору до 50.
        XCTAssertEqual(GoalBlock.reachedMl(target: 670), 603)
    }

    func testPastMissedBlockShowsShare() {
        let lines = StatsOverviewPresenter.evenness(evenness([300, 0, 0]), minute: 13 * 60, unit: .milliliters,
                                                    format: .hours24)
        XCTAssertEqual(lines[0].value, "300 / 750")
        XCTAssertFalse(lines[0].isEmphasized)
    }

    func testRhythmOffShowsOnlyDrunk() {
        let lines = StatsOverviewPresenter.evenness(evenness([300, 0, 0], rhythm: false), minute: 13 * 60,
                                                    unit: .milliliters, format: .hours24)
        XCTAssertEqual(lines.map(\.value), ["300 мл", "0 мл", "0 мл"])
        XCTAssertTrue(lines.allSatisfy { !$0.showsGap })
        XCTAssertTrue(StatsOverviewPresenter.dayEvenness(evenness([300, 0, 0], rhythm: false), format: .hours24).isEmpty)
    }

    func testDayEvennessPercentOrCheck() {
        let lines = StatsOverviewPresenter.dayEvenness(evenness([750, 335, 0]), format: .hours24)
        XCTAssertEqual(lines.map(\.value), ["✓", "50 %", "0 %"])
    }

    // MARK: - Теплокарта

    func testHeatFourLevelsAndEveryOtherHour() {
        XCTAssertEqual((0...4).map(StatsOverviewPresenter.heatLevel), [0, 1, 2, 2, 3])
        let report = HeatmapReport(hours: [6, 8, 10], rows: [[
            HeatmapCell(weekdayIndex: 0, hourBucket: 6, ml: 0, level: 0),
            HeatmapCell(weekdayIndex: 0, hourBucket: 8, ml: 100, level: 4),
            HeatmapCell(weekdayIndex: 0, hourBucket: 10, ml: 50, level: 1)
        ]], subtitle: "", daysCounted: 1)
        let heat = StatsOverviewPresenter.heat(report)
        XCTAssertEqual(heat.columns, ["06", "", "10"])
        XCTAssertEqual(heat.rows.first?.label, "Пн")
        XCTAssertEqual(heat.rows.first?.levels, [0, 3, 1])
    }

    // MARK: - Календар

    private func day(_ number: Int, pct: Int, today: Bool = false, future: Bool = false) -> CalendarDay {
        CalendarDay(dayKey: DayKey(rawValue: "2026-11-\(String(format: "%02d", number))"), number: number,
                    completionPct: pct, goalMet: pct >= 100, isToday: today, isFuture: future, hasData: pct > 0)
    }

    func testCalendarSubtitleCountsFinishedDays() {
        let report = CalendarMonthReport(
            month: MonthKey(year: 2026, month: 11), title: "",
            days: [.blank(index: 0), day(1, pct: 100), day(2, pct: 40), day(3, pct: 100), day(4, pct: 30, today: true),
                   day(5, pct: 0, future: true)],
            hasData: true, canGoBack: false, canGoForward: false
        )
        XCTAssertEqual(CalendarPresenter.subtitle(report, streak: 1), "Норма 2 з 3 днів · серія 1")
        XCTAssertEqual(CalendarPresenter.subtitle(report, streak: 0), "Норма 2 з 3 днів")
        XCTAssertEqual(CalendarPresenter.title(MonthKey(year: 2026, month: 11), currentYear: 2026), "Листопад")
        XCTAssertEqual(CalendarPresenter.title(MonthKey(year: 2025, month: 11), currentYear: 2026), "Листопад 2025")

        let frozen: Set<DayKey> = [DayKey(rawValue: "2026-11-02")]
        let days = CalendarPresenter.days(report, frozen: frozen, selected: DayKey(rawValue: "2026-11-03"))
        XCTAssertNil(days[0].number)
        XCTAssertEqual(days.map(\.isFrozen), [false, false, true, false, false, false])
        XCTAssertEqual(days.map(\.isSelected), [false, false, false, true, false, false])
        XCTAssertEqual(days[2].accessibilityLabel, "2 листопада, заморожено")
        XCTAssertEqual(Set(days.map(\.id)).count, days.count, "однакові ідентифікатори зливають комірки сітки")
    }

    func testCalendarDayCardCaptions() {
        let report = evenness([750, 335, 0])
        let met = CalendarPresenter.dayCard(day(27, pct: 105), key: DayKey(rawValue: "2026-11-27"), evenness: report,
                                            isFrozen: false, unit: .milliliters, format: .hours24)
        XCTAssertEqual(met.title, "Пт, 27 листопада")
        XCTAssertEqual(met.tag, "норма")
        XCTAssertEqual(met.caption, "норму закрито")
        XCTAssertEqual(met.amount, "1\u{00A0}085")

        let frozen = CalendarPresenter.dayCard(day(22, pct: 55), key: DayKey(rawValue: "2026-11-22"), evenness: report,
                                               isFrozen: true, unit: .milliliters, format: .hours24)
        XCTAssertEqual(frozen.tag, "заморозка")
        XCTAssertEqual(frozen.caption, "заморожено — серія ціла")

        let today = CalendarPresenter.dayCard(day(29, pct: 40, today: true), key: DayKey(rawValue: "2026-11-29"),
                                              evenness: report, isFrozen: false, unit: .milliliters, format: .hours24)
        XCTAssertNil(today.tag)
        XCTAssertEqual(today.caption, "сьогодні, день триває")
    }

    // MARK: - Прогрес

    func testLevelCaptions() {
        let level = LevelProgress(level: 7, totalXp: 2000, xpIntoLevel: 340, xpForNextLevel: 500)
        XCTAssertEqual(ProgressOverviewPresenter.xpCaption(level), "340 / 500 XP")
        XCTAssertEqual(ProgressOverviewPresenter.nextCaption(level), "до 8-го — 160")
    }

    func testStreakTexts() {
        XCTAssertEqual(ProgressOverviewPresenter.streakTitle(12), "12 днів поспіль")
        XCTAssertEqual(ProgressOverviewPresenter.streakTitle(1), "1 день поспіль")
        XCTAssertEqual(ProgressOverviewPresenter.streakTitle(0), "Серія ще попереду")
        XCTAssertEqual(ProgressOverviewPresenter.streakSubtitle(longest: 21), "Рекорд — 21 · календар")
    }

    // MARK: - Наскрізно

    private func makeServices() -> AppServices {
        var parts = DateComponents()
        parts.year = 2026; parts.month = 10; parts.day = 1; parts.hour = 10
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Kyiv")!
        let services = AppServices(container: Database.makeInMemoryContainer(),
                                   clock: FixedClock(now: calendar.date(from: parts)!),
                                   notificationCenter: InMemoryNotificationCenter())
        services.bootstrap()
        return services
    }

    /// «Місяць» — справжні 30 днів по днях, а вкладки поточного дизайну лишаються трьома.
    func testMonthModeIsThirtyDays() {
        let services = makeServices()
        XCTAssertEqual(services.insights.volumeChart(mode: .days30).bars.count, 30)
        XCTAssertEqual(VolumeChartMode.classic, [.days7, .weeks8, .months12])
    }

    /// Перший день: досягнення відкрито першою порцією, значок — серед вітрини; прогрес — «N з M».
    func testProgressBadgesAfterFirstPortion() {
        let services = makeServices()
        HomeViewModel(services: services).add(250)
        let model = ProgressViewModel(services: services)
        XCTAssertFalse(model.badges.isEmpty)
        XCTAssertTrue(model.badges.first?.isUnlocked == true, "першим — щойно відкрите")
        XCTAssertLessThanOrEqual(model.badges.count, 4)
        XCTAssertTrue(model.achievementCount.hasPrefix("\(model.achievements.tally.unlocked) з "))
        XCTAssertEqual(model.streakDays, services.liveStreakDays)
    }
}
