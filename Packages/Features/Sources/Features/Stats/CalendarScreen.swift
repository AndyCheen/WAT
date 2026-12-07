import SwiftUI
import Observation
import Core
import DesignSystem
import Insights

/// Що показує календар нових дизайнів — чиста функція місяця, без бази.
enum CalendarPresenter {
    struct DayCard: Equatable {
        let title: String
        let tag: String?
        let tagIcon: WTLineIconName?
        let amount: String
        let unit: String
        let caption: String
        let lines: [WTEvennessLine]
    }

    /// «Листопад»; не цього року — «Листопад 2025».
    static func title(_ month: MonthKey, currentYear: Int) -> String {
        let name = ReportFormat.monthName(month.month)
        return month.year == currentYear ? name : "\(name) \(month.year)"
    }

    /// «Норма 21 з 28 днів · серія 12»: лише завершені дні місяця — сьогоднішній ще триває. Без живої серії — без
    /// «серія 0».
    static func subtitle(_ report: CalendarMonthReport, streak: Int) -> String {
        guard report.hasData else { return "Тут ще немає даних за цей місяць" }
        let finished = report.days.filter { !$0.isBlank && !$0.isFuture && !$0.isToday }
        let met = finished.filter(\.goalMet).count
        // «з 21 дня», «з 28 днів»: після «з» — родовий.
        let word = finished.count % 10 == 1 && finished.count % 100 != 11 ? "дня" : "днів"
        return "Норма \(met) з \(finished.count) \(word)" + (streak > 0 ? " · серія \(streak)" : "")
    }

    static func days(_ report: CalendarMonthReport, frozen: Set<DayKey>, selected: DayKey?) -> [WTRingDay] {
        report.days.enumerated().map { index, day in
            guard let key = day.dayKey, let number = day.number else {
                return WTRingDay(id: "blank.\(index)", number: nil, fraction: 0, isMet: false, isToday: false,
                                 isFuture: false, isFrozen: false, isSelected: false)
            }
            let isFrozen = frozen.contains(key)
            let state = isFrozen ? "заморожено" : day.goalMet ? "норму закрито"
                : day.isFuture ? "" : "\(day.completionPct) % норми"
            return WTRingDay(
                id: key.rawValue, number: number, fraction: day.intensity, isMet: day.goalMet,
                isToday: day.isToday, isFuture: day.isFuture, isFrozen: isFrozen && !day.goalMet,
                isSelected: key == selected,
                accessibilityLabel: "\(number) \(ReportFormat.monthGenitive(key.month))" + (state.isEmpty ? "" : ", \(state)")
            )
        }
    }

    static func dayCard(_ day: CalendarDay, key: DayKey, evenness: EvennessReport, isFrozen: Bool,
                        unit: VolumeUnit, format: TimeFormat) -> DayCard {
        let caption: String
        if day.goalMet {
            caption = "норму закрито"
        } else if day.isToday {
            caption = "сьогодні, день триває"
        } else if isFrozen {
            caption = "заморожено — серія ціла"
        } else {
            caption = "\(day.completionPct) % норми"
        }
        let tag: (String, WTLineIconName)? = day.goalMet ? ("норма", .check) : isFrozen ? ("заморозка", .snow) : nil
        return DayCard(
            title: ReportFormat.dayTitle(key), tag: tag?.0, tagIcon: tag?.1,
            amount: DayDialPresenter.number(evenness.totalMl, unit), unit: DayDialPresenter.unitTitle(unit),
            caption: caption, lines: StatsOverviewPresenter.dayEvenness(evenness, format: format)
        )
    }
}

@MainActor
@Observable
final class CalendarModel {
    private let services: AppServices
    var monthOffset = 0
    /// Типово — сьогодні: картка під місяцем одразу каже, як іде день.
    var selectedDay: DayKey?

    init(services: AppServices) {
        self.services = services
        self.selectedDay = services.calendar.today
    }

    private var insights: InsightsService {
        _ = services.epoch
        return services.insights
    }

    var month: MonthKey { services.calendar.monthKey(offsetMonths: monthOffset, from: services.calendar.currentMonth) }
    var report: CalendarMonthReport { insights.calendar(month: month) }
    var title: String { CalendarPresenter.title(month, currentYear: services.calendar.currentMonth.year) }
    var subtitle: String { CalendarPresenter.subtitle(report, streak: services.liveStreakDays) }

    var days: [WTRingDay] {
        CalendarPresenter.days(report, frozen: services.gamification.frozenDays(), selected: selectedDay)
    }

    var dayCard: CalendarPresenter.DayCard? {
        guard let key = selectedDay, let day = report.days.first(where: { $0.dayKey == key }) else { return nil }
        return CalendarPresenter.dayCard(
            day, key: key, evenness: insights.evenness(for: key),
            isFrozen: services.gamification.frozenDays().contains(key),
            unit: services.profile.volumeUnit, format: services.profile.timeFormat
        )
    }

    /// Далі за сьогодні й за місяць встановлення не гортаємо — як календар поточного дизайну.
    func shiftMonth(_ delta: Int) {
        let candidate = monthOffset + delta
        guard candidate <= 0 else { return }
        if delta < 0, !report.canGoBack { return }
        monthOffset = candidate
        let today = services.calendar.today
        selectedDay = services.calendar.monthKey(of: today) == month ? today : nil
    }

    func select(_ day: WTRingDay) {
        guard let key = report.days.first(where: { $0.id == day.id })?.dayKey else { return }
        selectedDay = key
        if key < services.calendar.today { services.record(.pastDayOpened) }
    }
}

/// «Календар» нових дизайнів (WAT-74, `#stats` макетів) — замість шторки серії: кожен день — кільце, сьогодні —
/// інверсне коло, під місяцем — картка обраного дня. Вхід — пігулка серії на «Сьогодні», рядки «Календар» на
/// «Статистиці» й серії на «Прогресі».
struct CalendarScreen: View {
    @Environment(\.wtTheme) private var theme
    @State private var model: CalendarModel
    private let onBack: () -> Void
    private let onOpenLearn: () -> Void

    init(services: AppServices, onBack: @escaping () -> Void, onOpenLearn: @escaping () -> Void) {
        _model = State(initialValue: CalendarModel(services: services))
        self.onBack = onBack
        self.onOpenLearn = onOpenLearn
    }

    var body: some View {
        ZStack {
            theme.screen.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 0) {
                    nav
                    WTTabTitle(model.title)
                        .padding(.top, WTSpacing.todayGap)
                        .accessibilityIdentifier("calendar.title")
                    Text(model.subtitle)
                        .font(WTFont.text(15, .regular))
                        .foregroundStyle(theme.textMuted)
                        .padding(.top, WTSpacing.todayGap)
                        .accessibilityIdentifier("calendar.subtitle")
                    WTRingCalendar(weekdays: CalendarService.weekdayLabels, days: model.days,
                                   identifierPrefix: "calendar.day", onSelect: { model.select($0) })
                        .padding(.top, WTSpacing.overviewBlock)
                    WTRingLegend()
                        .padding(.top, WTSpacing.overviewGap)
                    if let card = model.dayCard {
                        WTDayCard(title: card.title, tag: card.tag, tagIcon: card.tagIcon, amount: card.amount,
                                  unit: card.unit, caption: card.caption, lines: card.lines,
                                  threshold: GoalBlock.reachShare)
                            .padding(.top, WTSpacing.overviewBlock)
                            .accessibilityIdentifier("calendar.dayCard")
                    }
                    WTLearnLink("Як працює серія й заморозка", identifier: "calendar.learn", action: onOpenLearn)
                        .padding(.top, WTSpacing.overviewBlock)
                }
                .padding(.horizontal, WTSpacing.screenSide)
                .wtScreenTopPadding()
                .padding(.bottom, WTSpacing.screenBottom)
                .wtNoTopOverscroll()
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .animation(WTAnimation.fade, value: model.selectedDay)
    }

    private var nav: some View {
        HStack(spacing: WTSpacing.todayGap) {
            WTOutlineIconButton(.arrowBack, action: onBack)
                .accessibilityLabel("Назад")
                .accessibilityIdentifier("calendar.back")
            Spacer()
            WTOutlineIconButton(.chevronLeft) { model.shiftMonth(-1) }
                .disabled(!model.report.canGoBack)
                .opacity(model.report.canGoBack ? 1 : WTSpacing.disabledOpacity)
                .accessibilityLabel("Попередній місяць")
                .accessibilityIdentifier("calendar.previous")
            WTOutlineIconButton(.chevronRight) { model.shiftMonth(1) }
                .disabled(!model.report.canGoForward)
                .opacity(model.report.canGoForward ? 1 : WTSpacing.disabledOpacity)
                .accessibilityLabel("Наступний місяць")
                .accessibilityIdentifier("calendar.next")
        }
    }
}
