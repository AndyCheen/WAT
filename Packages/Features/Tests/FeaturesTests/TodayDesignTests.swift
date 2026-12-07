import XCTest
import SwiftData
import Core
import Persistence
import Notifications
@testable import Features

/// «Сьогодні» нових дизайнів (WAT-73): циферблат доби й чипи порцій з однією кнопкою.
@MainActor
final class TodayDesignTests: XCTestCase {
    // MARK: - Циферблат

    /// День макета: підйом 07:30, відбій 23:00, норма 2 000. Частини доби — ті самі `GoalBlock`, що в чекпоінта.
    private let schedule = DaySchedule(wakeMinutes: 7 * 60 + 30, sleepMinutes: 23 * 60)

    private func input(_ portions: [(String, Int)], at time: String, goalMet: Bool = false, dayRhythm: Bool = true,
                       unit: VolumeUnit = .milliliters) -> DayDialPresenter.Input {
        let timed = portions.map { TimedPortion(minute: Self.minute($0.0), ml: $0.1) }
        let total = timed.reduce(0) { $0 + $1.ml }
        return .init(curve: schedule.curve(goalMl: 2000), portions: timed, minute: Self.minute(time), totalMl: total,
                     goalMl: 2000, completionPct: total * 100 / 2000, goalMet: goalMet, dayRhythm: dayRhythm,
                     unit: unit, format: .hours24)
    }

    private static func minute(_ time: String) -> Int {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        return parts[0] * 60 + parts[1]
    }

    func testDialFollowsGoalBlocks() {
        let dial = DayDialPresenter.make(input([("08:10", 250), ("11:05", 500), ("13:20", 250)], at: "14:10"))
        let blocks = schedule.curve(goalMl: 2000).goalBlocks()

        XCTAssertEqual(dial.arcs.count, blocks.count, "дуга — на кожну ціль частини доби")
        XCTAssertEqual(dial.arcs.first?.start, 0)
        XCTAssertEqual(dial.arcs.last?.end ?? 0, 1, accuracy: 1e-9)
        XCTAssertEqual(dial.ticks.map(\.label), blocks.map { TimeFormat.hours24.clock($0.fromMinute) })
        XCTAssertEqual(dial.ticks.first?.label, "07:30")
        XCTAssertEqual(dial.now ?? 0, Double(14 * 60 + 10 - 450) / Double(23 * 60 - 450), accuracy: 1e-9)

        XCTAssertEqual(dial.amount, "1\u{00A0}000")
        XCTAssertEqual(dial.unit, "мл")
        XCTAssertEqual(dial.caption, "із 2\u{00A0}000 · 50 %")
        XCTAssertEqual(dial.legend.map(\.title), ["Ранок", "День", "Вечір"])
        XCTAssertEqual(dial.legend.map(\.isActive), [true, true, false])
    }

    /// «ще N мл до …» — до ⌈90 %⌉ цілі поточної частини, вгору до 50, як у капсули й чекпоінта.
    func testLineCountsToCurrentBlockLikeCheckpoint() throws {
        let day = schedule.curve(goalMl: 2000).goalBlocks()[1]
        let dial = DayDialPresenter.make(input([("13:20", 250)], at: "14:10"))
        let left = Int((Double(day.reachedMl - 250) / 50).rounded(.up)) * 50
        XCTAssertEqual(dial.line, "ще \(VolumeUnit.milliliters.label(left)) до \(TimeFormat.hours24.clock(day.toMinute))")

        let closed = DayDialPresenter.make(input([("13:20", day.reachedMl)], at: "14:10"))
        XCTAssertEqual(closed.line, "День закрито ✓")
        XCTAssertEqual(closed.legend[1].isClosed, true)
    }

    func testGoalMetWinsOverParts() {
        let dial = DayDialPresenter.make(input([("09:00", 2000)], at: "10:00", goalMet: true))
        XCTAssertEqual(dial.line, DayDialPresenter.goalClosed)
    }

    /// До підйому крапки немає, а рядок — про першу частину: ранкова склянка до підйому їй і зараховується.
    func testBeforeWakeTalksAboutFirstBlock() {
        let dial = DayDialPresenter.make(input([], at: "06:00"))
        XCTAssertNil(dial.now)
        XCTAssertEqual(dial.legend.map(\.isActive), [false, false, false])
        XCTAssertTrue(dial.line?.hasPrefix("ще ") == true)
        XCTAssertTrue(dial.line?.hasSuffix("до 12:00") == true, dial.line ?? "")
    }

    func testAfterSleepCountsToGoal() {
        let dial = DayDialPresenter.make(input([("12:00", 1200)], at: "23:30"))
        XCTAssertNil(dial.now)
        XCTAssertEqual(dial.line, "ще 800 мл до норми")
    }

    /// «Просто норма за день» (WAT-42): одна дуга на всю добу, без частин і підписів під циферблатом.
    func testDayRhythmOffIsOneArc() {
        let dial = DayDialPresenter.make(input([("09:00", 500)], at: "10:00", dayRhythm: false))
        XCTAssertEqual(dial.arcs, [.init(start: 0, end: 1, fill: 0.25)])
        XCTAssertTrue(dial.legend.isEmpty)
        XCTAssertEqual(dial.line, "ще 1.5 л до норми", "від літра — літрами, як у капсули")
    }

    func testOuncesShowWholeOunces() {
        let dial = DayDialPresenter.make(input([("09:00", 500)], at: "10:00", unit: .usFluidOunces))
        XCTAssertEqual(dial.amount, "17")
        XCTAssertEqual(dial.unit, "унц.")
        XCTAssertEqual(dial.caption, "із 68 · 25 %")
        XCTAssertTrue(dial.line?.contains("унц.") == true)
    }

    // MARK: - Чипи порцій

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

    /// Типово — середня кнопка; вибір лише запамʼятовується, порцію додає кнопка «Додати».
    func testChipSelectsAndButtonAdds() {
        let services = makeServices()
        let model = HomeViewModel(services: services)
        XCTAssertEqual(model.quickAmounts, [200, 500, 1000])
        XCTAssertEqual(model.selectedPortionMl, 500)

        model.selectPortion(at: 0)
        XCTAssertEqual(model.day.totalMl, 0, "чип порції не додає")
        model.addSelected()
        XCTAssertEqual(model.day.totalMl, 200)

        XCTAssertEqual(HomeViewModel(services: services).selectedPortionMl, 200, "вибір живе між відкриттями")
    }

    /// Кнопок поменшало — вибір не вилітає за край.
    func testSelectionClampsToButtons() {
        let services = makeServices()
        HomeViewModel(services: services).selectPortion(at: 2)
        services.profile.selectedPortionIndex = 7
        XCTAssertEqual(HomeViewModel(services: services).selectedPortionMl, 1000)
        HomeViewModel(services: services).selectPortion(at: 9)
        XCTAssertEqual(services.profile.selectedPortionIndex, 7, "позиція поза кнопками не пишеться")
    }
}
