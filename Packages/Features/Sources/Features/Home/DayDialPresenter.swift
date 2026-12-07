import Foundation
import Core
import DesignSystem
import Widgets

/// Що малює циферблат доби нових дизайнів (WAT-73): дуги, підписи, крапка «зараз» і тексти в центрі.
struct DayDial: Equatable {
    let arcs: [WTDialArc]
    let ticks: [WTDialTick]
    let now: Double?
    let amount: String
    let unit: String
    let caption: String
    let line: String?
    let legend: [WTDialLegendItem]
    let accessibilityLabel: String
}

/// Циферблат доби — чиста функція «день → що малювати», як `DayPartPresenter` для капсули.
///
/// Коло — доба від підйому до відбою, дуга — ціль частини доби (ті самі `GoalBlock`, що в чекпоінта, XP і звіту),
/// заливка — випите в ній за часом порцій. У центрі — скільки ще до межі **поточної** частини тими самими числами,
/// що в капсули й чекпоінта: до ⌈90 %⌉ цілі, вгору до 50 мл.
enum DayDialPresenter {
    struct Input {
        let curve: PaceCurve?
        let portions: [TimedPortion]
        let minute: Int
        let totalMl: Int
        let goalMl: Int
        let completionPct: Int
        let goalMet: Bool
        /// «Ритм дня» вимкнено (WAT-42) — одна дуга на всю добу, без частин.
        let dayRhythm: Bool
        let unit: VolumeUnit
        let format: TimeFormat
    }

    static let goalClosed = "Норму закрито ✓"

    static func make(_ input: Input) -> DayDial {
        let wake = input.curve?.wakeMinutes ?? 0
        let span = max(1, (input.curve?.sleepMinutes ?? 24 * 60) - wake)
        let position = { (minute: Int) in Double(minute - wake) / Double(span) }
        let blocks = input.dayRhythm ? (input.curve?.goalBlocks() ?? []) : []

        let arcs: [WTDialArc]
        let ticks: [WTDialTick]
        if blocks.isEmpty {
            let fill = input.goalMl > 0 ? Double(input.totalMl) / Double(input.goalMl) : 0
            arcs = [WTDialArc(start: 0, end: 1, fill: fill)]
            ticks = input.curve.map { [WTDialTick(position: 0, label: input.format.clock($0.wakeMinutes))] } ?? []
        } else {
            arcs = blocks.map { block in
                let drunk = block.drunkMl(of: input.portions)
                let fill = block.targetMl > 0 ? Double(drunk) / Double(block.targetMl) : 1
                return WTDialArc(start: position(block.fromMinute), end: position(block.toMinute), fill: fill)
            }
            ticks = blocks.map { WTDialTick(position: position($0.fromMinute), label: input.format.clock($0.fromMinute)) }
        }

        let inDay = input.curve.map { input.minute >= $0.wakeMinutes && input.minute <= $0.sleepMinutes } ?? false
        let legend = blocks.map { block in
            WTDialLegendItem(title: title(block), isActive: input.minute >= block.fromMinute,
                             isClosed: block.isReached(by: input.portions))
        }
        let line = line(input, blocks: blocks)
        let caption = "із \(number(input.goalMl, input.unit)) · \(input.completionPct) %"

        return DayDial(
            arcs: arcs, ticks: ticks, now: inDay ? position(input.minute) : nil,
            amount: number(input.totalMl, input.unit), unit: unitTitle(input.unit), caption: caption, line: line,
            legend: legend,
            accessibilityLabel: "Випито \(input.unit.label(input.totalMl)) із \(input.unit.label(input.goalMl)), "
                + "\(input.completionPct) %" + (line.map { ". \($0)" } ?? "")
        )
    }

    /// Рядок у центрі. До підйому — про першу частину: ранкова склянка до підйому їй і зараховується.
    private static func line(_ input: Input, blocks: [GoalBlock]) -> String? {
        if input.goalMet { return goalClosed }
        let current = blocks.first { input.minute < $0.toMinute }
        guard let current else {
            // Без частин доби чи після відбою — до норми.
            return "ще \(left(input.goalMl - input.totalMl, input.unit)) до норми"
        }
        let drunk = current.drunkMl(of: input.portions)
        if GoalBlock.isReached(drunkMl: drunk, targetMl: current.targetMl) { return "\(title(current)) закрито ✓" }
        let deadline = DayPartPresenter.clock(current.toMinute, input.format)
        return "ще \(left(current.reachedMl - drunk, input.unit)) до \(deadline)"
    }

    /// Назва частини — за першою частиною блоку: «Ранок», а не «Ранок і полудень» — під циферблатом три слова.
    static func title(_ block: GoalBlock) -> String { block.parts.first?.title ?? "" }

    /// «ще 350 мл», «ще 1.5 л» — вгору до 50, як у капсули й чекпоінта; в унціях — вгору до цілої.
    private static func left(_ ml: Int, _ unit: VolumeUnit) -> String {
        let ml = max(0, ml)
        return unit.isMetric
            ? DayPartPresenter.volume(DayPartPresenter.roundedUp(ml))
            : "\(unit.unitsRoundedUp(ml)) \(VolumeUnit.ounceSymbol)"
    }

    /// Велике число без одиниці: «1 000» — з нерозривним пробілом тисяч, як у макеті; в унціях — цілі унції.
    static func number(_ ml: Int, _ unit: VolumeUnit) -> String {
        let value = unit.units(ml)
        guard value >= 1000 else { return "\(value)" }
        return "\(value / 1000)\u{00A0}" + String(format: "%03d", value % 1000)
    }

    static func unitTitle(_ unit: VolumeUnit) -> String { unit.isMetric ? "мл" : VolumeUnit.ounceSymbol }
}
