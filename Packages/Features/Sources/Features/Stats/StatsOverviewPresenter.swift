import Foundation
import Core
import DesignSystem
import Insights
import Widgets

/// Період огляду «Статистики» нових дизайнів (WAT-74): тиждень і місяць — по днях, рік — середнє за день місяця.
enum StatsOverviewPeriod: Int, CaseIterable, Identifiable {
    case week, month, year

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .week: return "Тиждень"
        case .month: return "Місяць"
        case .year: return "Рік"
        }
    }

    var chartMode: VolumeChartMode {
        switch self {
        case .week: return .days7
        case .month: return .days30
        case .year: return .months12
        }
    }
}

/// Велике число періоду й графік під ним.
struct StatsOverview: Equatable {
    let amount: String
    let unit: String
    let caption: String
    let bars: [WTThinBar]
    let maxValue: Double
    let goalValue: Double
    let accessibilityLabel: String
}

/// «Статистика» нових дизайнів — чисті функції «звіт → що малювати й якими словами», як `DayDialPresenter`.
enum StatsOverviewPresenter {
    // MARK: - Огляд періоду

    /// Середнє — лише за завершені дні з порціями: сьогоднішній день ще триває й тягнув би середнє вниз щоранку,
    /// а дні до встановлення — нулями. Рік — середнє місячних середніх за активний день.
    static func overview(_ report: VolumeChartReport, period: StatsOverviewPeriod, unit: VolumeUnit) -> StatsOverview {
        let bars = report.bars.enumerated().map { index, bar in
            WTThinBar(id: bar.key, label: label(bar, index: index, count: report.bars.count, period: period),
                      value: Double(bar.ml), isMet: bar.goalMet, isToday: index == report.bars.count - 1)
        }
        let average: Int
        let caption: String
        switch period {
        case .week, .month:
            let finished = report.bars.dropLast().filter { $0.ml > 0 }
            average = finished.isEmpty ? 0 : finished.reduce(0) { $0 + $1.ml } / finished.count
            let met = finished.filter(\.goalMet).count
            caption = finished.isEmpty
                ? "у середньому за день · завершених днів ще немає"
                : "у середньому за день · норма \(Plural.days(met)) із \(finished.count)"
        case .year:
            let active = report.bars.filter { $0.ml > 0 }
            average = active.isEmpty ? 0 : active.reduce(0) { $0 + $1.ml } / active.count
            caption = "у середньому за день · за \(active.count) \(Plural.uk(active.count, one: "місяць", few: "місяці", many: "місяців"))"
        }
        let amount = DayDialPresenter.number(average, unit)
        let unitTitle = DayDialPresenter.unitTitle(unit)
        return StatsOverview(
            amount: amount, unit: unitTitle, caption: caption, bars: bars,
            maxValue: Double(report.maxValue), goalValue: Double(report.goalMl),
            accessibilityLabel: "\(amount) \(unitTitle) \(caption)"
        )
    }

    /// Тиждень — дні тижня; місяць — число кожного сьомого дня від сьогодні, щоб сьогодні було підписане завжди;
    /// рік — місяці.
    private static func label(_ bar: VolumeBar, index: Int, count: Int, period: StatsOverviewPeriod) -> String? {
        switch period {
        case .week: return bar.label
        case .year: return String(bar.label.prefix(1))
        case .month:
            guard (count - 1 - index) % 7 == 0 else { return nil }
            return "\(DayKey(rawValue: bar.key).day)"
        }
    }

    // MARK: - Рівномірність

    /// Рядки «Рівномірності» за день: «✓ 750» — закрито, «ще 350» — поточна частина (до 90 % цілі, вгору до 50, як
    /// у циферблата й капсули), «ціль 670» — ще попереду, «500 / 670» — минула незакрита. `minute` — `nil` для
    /// минулого дня: там усе вже минуло. Без «Ритму дня» — лише випите, без цілей (§28).
    static func evenness(_ report: EvennessReport, minute: Int?, unit: VolumeUnit,
                         format: TimeFormat) -> [WTEvennessLine] {
        report.rows.map { row in
            let phase: WTEvennessLine.Phase
            if let minute, minute < row.fromMinute {
                phase = .future
            } else if let minute, minute < row.toMinute {
                phase = .current
            } else {
                phase = .past
            }
            let caption = "до \(DayPartPresenter.clock(row.toMinute, format))"
            guard report.dayRhythmEnabled else {
                return WTEvennessLine(id: row.id, title: row.label, caption: caption, fill: row.fraction, phase: phase,
                                      value: unit.portion(row.ml), isEmphasized: false, showsGap: false)
            }
            let value: String
            let emphasized: Bool
            if row.isReached {
                value = "✓ \(unit.number(row.ml))"
                emphasized = true
            } else if phase == .current {
                value = "ще \(left(GoalBlock.reachedMl(target: row.targetMl) - row.ml, unit))"
                emphasized = true
            } else if phase == .future {
                value = "ціль \(unit.number(row.targetMl))"
                emphasized = false
            } else {
                value = "\(unit.number(row.ml)) / \(unit.number(row.targetMl))"
                emphasized = false
            }
            return WTEvennessLine(id: row.id, title: row.label, caption: caption, fill: row.fraction, phase: phase,
                                  value: value, isEmphasized: emphasized, showsGap: phase == .current && !row.isReached)
        }
    }

    /// Рядки дня в календарі: закрито — «✓», ні — відсоток цілі.
    static func dayEvenness(_ report: EvennessReport, format: TimeFormat) -> [WTEvennessLine] {
        guard report.dayRhythmEnabled else { return [] }
        return report.rows.map { row in
            WTEvennessLine(id: row.id, title: row.label, caption: "до \(DayPartPresenter.clock(row.toMinute, format))",
                           fill: row.fraction, phase: .past,
                           value: row.isReached ? "✓" : "\(Int((row.fraction * 100).rounded())) %",
                           isEmphasized: row.isReached, showsGap: false)
        }
    }

    /// «350» — без одиниці, вгору до 50; в унціях — вгору до цілої.
    private static func left(_ ml: Int, _ unit: VolumeUnit) -> String {
        let ml = max(0, ml)
        return unit.isMetric ? "\(DayPartPresenter.roundedUp(ml))" : "\(unit.unitsRoundedUp(ml))"
    }

    // MARK: - Теплокарта

    /// Чотири рівні одного синього замість пʼяти: найсвітліший і наступний за ним у макеті не розрізнити.
    /// Підписано кожну другу годину — дев'ять підписів не влазять у ряд.
    static func heat(_ report: HeatmapReport) -> (columns: [String], rows: [WTHeatRow]) {
        let columns = report.hours.enumerated().map { index, hour in
            index.isMultiple(of: 2) ? String(format: "%02d", hour) : ""
        }
        let rows = report.rows.enumerated().map { index, cells in
            WTHeatRow(id: index, label: CalendarService.weekdayLabels[min(6, index)],
                      levels: cells.map { heatLevel($0.level) })
        }
        return (columns, rows)
    }

    static func heatLevel(_ level: Int) -> Int {
        switch level {
        case ...0: return 0
        case 1: return 1
        case 2, 3: return 2
        default: return 3
        }
    }

    // MARK: - Звіти

    struct ReportRow: Equatable {
        let title: String
        let subtitle: String
        let icon: WTLineIconName
    }

    /// «Звіт за тиждень · 16–22 листопада», «Звіт за жовтень · 31 день · 58,9 л».
    static func reportRow(_ link: StatsViewModel.ReportLink, calendar: CalendarService, unit: VolumeUnit) -> ReportRow {
        let volume = ReportFormat.volume(link.totalMl, unit)
        switch link.period {
        case .day(let day):
            return ReportRow(title: "Звіт за вчора", subtitle: "\(ReportFormat.dayTitle(day)) · \(volume)", icon: .drop)
        case .week(let start):
            let end = calendar.dayKey(offsetDays: 6, from: start)
            let range = start.month == end.month
                ? "\(start.day)–\(end.day) \(ReportFormat.monthGenitive(end.month))"
                : "\(start.day) \(ReportFormat.monthGenitive(start.month)) – \(end.day) \(ReportFormat.monthGenitive(end.month))"
            return ReportRow(title: "Звіт за тиждень", subtitle: range, icon: .calendarCheck)
        case .month(let month):
            return ReportRow(title: "Звіт за \(ReportFormat.monthName(month.month).lowercased())",
                             subtitle: "\(Plural.days(link.activeDays)) · \(volume)", icon: .calendar)
        }
    }
}
