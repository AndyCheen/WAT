import SwiftUI
import Core
import Persistence
import DesignSystem
import Insights

/// Макет 4a — «Норма води»: рівномірність, обʼєм по днях, календар, деталі дня,
/// типова доба, теплокарта часу, калькулятор норми.
public struct StatsScreen: View {
    @Environment(\.wtTheme) private var theme
    @State private var model: StatsViewModel
    /// `nil` — екран є вкладкою нижньої панелі (WAT-72), кнопки «назад» немає.
    private let onBack: (() -> Void)?
    private let onOpenReport: ([ReportPeriod]) -> Void
    private let onOpenCalendar: () -> Void

    /// - Parameter onOpenCalendar: «Календар» нових дизайнів — окремий екран замість картки (WAT-74).
    public init(services: AppServices, onBack: (() -> Void)?, onOpenReport: @escaping ([ReportPeriod]) -> Void = { _ in },
                onOpenCalendar: @escaping () -> Void = {}) {
        _model = State(initialValue: StatsViewModel(services: services))
        self.onBack = onBack
        self.onOpenReport = onOpenReport
        self.onOpenCalendar = onOpenCalendar
    }

    public var body: some View {
        ZStack {
            theme.screen.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                Group {
                    if theme.design == .classic {
                        VStack(alignment: .leading, spacing: WTSpacing.cardGap) {
                            header
                            evennessCard
                            volumeCard
                            calendarCard
                            if let detail = model.dayDetail { dayDetailCard(detail) }
                            periodSwitch
                            typicalDayCard
                            heatmapCard
                            if !model.reportLinks.isEmpty { reportsCard }
                        }
                    } else {
                        overview
                    }
                }
                .wtScreenTopPadding()
                .padding(.horizontal, WTSpacing.screenSide)
                .padding(.bottom, WTSpacing.screenBottom)
                .wtNoTopOverscroll()
            }
            // Bounce лише коли контент реально не влазить.
            .scrollBounceBehavior(.basedOnSize)

            if model.showTypicalInfo { typicalInfoModal.zIndex(11) }
        }
        .wtHidesTabBar(model.showTypicalInfo)
    }

    // MARK: - Нові дизайни (WAT-74)

    /// `#stats` макетів: рівномірність за сьогодні першою, далі одне велике число періоду й тонкі бари, звіти рядками,
    /// «Коли ти пʼєш» і вхід у календар. «Типової доби» в макетах немає — вона лишається в поточному дизайні.
    private var overview: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let onBack {
                    WTOutlineIconButton(.arrowBack, action: onBack)
                        .accessibilityLabel("Назад")
                        .accessibilityIdentifier("stats.back")
                }
                WTTabTitle("Статистика")
            }
            TimelineView(.everyMinute) { _ in
                WTEvennessCard(title: "Рівномірність", detail: "сьогодні", lines: model.evennessLines,
                               threshold: GoalBlock.reachShare)
            }
            .padding(.top, WTSpacing.overviewGap)
            .accessibilityIdentifier("stats.evenness")

            WTAmountChips(
                options: StatsOverviewPeriod.allCases.map { WTOption(id: "\($0.rawValue)", title: $0.title) },
                selection: "\(model.overviewPeriod.rawValue)",
                identifierPrefix: "stats.period",
                alignment: .leading,
                onSelect: { id in
                    withAnimation(WTAnimation.fade) {
                        model.overviewPeriod = Int(id).flatMap(StatsOverviewPeriod.init(rawValue:)) ?? .week
                    }
                }
            )
            .padding(.top, WTSpacing.overviewBlock)

            volumeOverview(model.overview)
                .padding(.top, WTSpacing.overviewBlock)

            if !model.reportRows.isEmpty {
                WTGroup {
                    let rows = model.reportRows
                    ForEach(Array(rows.enumerated()), id: \.element.link.id) { index, item in
                        WTListRow(item.row.title, subtitle: item.row.subtitle, leading: .thumb(item.row.icon),
                                  showsDivider: index < rows.count - 1) { onOpenReport([item.link.period]) }
                            .accessibilityIdentifier("stats.report.\(item.link.period.kind.rawValue)")
                    }
                }
                .padding(.top, WTSpacing.overviewBlock)
            }

            heatOverview
                .padding(.top, WTSpacing.overviewGap)

            WTGroup {
                WTListRow("Календар", subtitle: model.calendarSubtitle, leading: .circle(.calendar),
                          showsDivider: false, action: onOpenCalendar)
                    .accessibilityIdentifier("stats.calendar")
            }
            .padding(.top, WTSpacing.overviewGap)
        }
    }

    private func volumeOverview(_ overview: StatsOverview) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: WTSpacing.todayGap) {
                Text(overview.amount)
                    .font(WTFont.number(48, .bold))
                    .foregroundStyle(theme.textPrimary)
                    .contentTransition(.numericText())
                Text(overview.unit)
                    .font(WTFont.text(16, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
            Text(overview.caption)
                .font(WTFont.text(15, .regular))
                .foregroundStyle(theme.textMuted)
                .padding(.top, 6)
            WTThinBarChart(bars: overview.bars, maxValue: overview.maxValue, goalValue: overview.goalValue,
                           accessibilityLabel: overview.accessibilityLabel)
                .padding(.top, WTSpacing.overviewGap)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("stats.volume")
    }

    private var heatOverview: some View {
        let heat = model.heat
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Коли ти пʼєш").font(WTFont.text(16, .semibold)).foregroundStyle(theme.textPrimary)
                Spacer(minLength: WTSpacing.todayGap)
                Text("30 днів").font(WTFont.text(12, .regular)).foregroundStyle(theme.textMuted)
            }
            WTHeatGrid(columns: heat.columns, rows: heat.rows)
                .padding(.top, WTSpacing.overviewGap)
        }
        .wtCardSurface()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("stats.heatmap")
    }

    // MARK: - Поточний дизайн

    private var header: some View {
        HStack {
            if let onBack {
                WTCircleButton(size: 38, action: onBack) {
                    WTIcons.chevronLeft(color: theme.accent)
                }
                .accessibilityIdentifier("stats.back")
            } else {
                Color.clear.frame(width: 38, height: 38)
            }
            Spacer()
            Text("Норма води")
                .font(WTFont.display(20, .semibold))
                .foregroundStyle(theme.textPrimary)
            Spacer()
            // Симетричний відступ: у макеті 4a праворуч порожньо.
            // Розрахунок норми поки не показуємо — норма змінюється в налаштуваннях.
            Color.clear.frame(width: 38, height: 38)
        }
        .padding(.bottom, 2)
    }

    // MARK: - Рівномірність

    private var evennessCard: some View {
        WTCard {
            let report = model.evenness
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Рівномірність за день")
                        .font(WTFont.display(16, .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Text("\(report.score) / 100")
                        .font(WTFont.text(13, .heavy))
                        .foregroundStyle(WTColor.warnText)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(WTColor.warnBg, in: Capsule())
                }
                .padding(.bottom, 18)

                VStack(spacing: 14) {
                    ForEach(report.rows) { row in
                        WTEvennessRowView(label: row.label, hours: row.hoursLabel(model.timeFormat), fraction: row.fraction) {
                            evennessValue(row, rhythm: report.dayRhythmEnabled)
                        }
                    }
                }
            }
        }
    }

    /// Як рядки «Ритму дня» у великому віджеті: «500 / 689», закрито — «✓ 750»; без ритму — «N мл».
    @ViewBuilder
    private func evennessValue(_ row: EvennessRow, rhythm: Bool) -> some View {
        if rhythm && row.isReached {
            WTDonePill(text: model.volumeUnit.number(row.ml))
                .accessibilityIdentifier("stats.evenness.done.\(row.id)")
        } else {
            Text(rhythm ? "\(model.volumeUnit.number(row.ml)) / \(model.volumeUnit.number(row.targetMl))"
                        : model.volumeUnit.portion(row.ml))
                .font(WTFont.text(12, .bold))
                .foregroundStyle(theme.textMuted)
        }
    }

    // MARK: - Звіти (WAT-67)

    private var reportsCard: some View {
        WTCard {
            VStack(alignment: .leading, spacing: 0) {
                Text("Звіти")
                    .font(WTFont.display(16, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.bottom, 4)
                ForEach(Array(model.reportLinks.enumerated()), id: \.element.id) { index, link in
                    if index > 0 { WTDivider() }
                    WTNavigationRow(link.title) { onOpenReport([link.period]) }
                        .accessibilityIdentifier("stats.report.\(link.period.kind.rawValue)")
                }
            }
        }
    }

    // MARK: - Обʼєм по днях

    private var volumeCard: some View {
        WTCard {
            let report = model.volumeChart
            VStack(alignment: .leading, spacing: 0) {
                // Три вкладки («Рік», WAT-67) поруч із заголовком переносили його на два рядки — перемикач під ним.
                Text("Обʼєм по днях")
                    .font(WTFont.display(16, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.bottom, 12)
                WTSegmentedTabs(
                    titles: VolumeChartMode.classic.map(\.title),
                    selection: VolumeChartMode.classic.firstIndex(of: model.chartMode) ?? 0,
                    onSelect: { model.chartMode = VolumeChartMode.classic.indices.contains($0) ? VolumeChartMode.classic[$0] : .days7 }
                )
                .padding(.bottom, 16)

                WTBarChart(
                    bars: report.bars.map {
                        WTBar(id: $0.key, label: $0.label, value: Double($0.ml))
                    },
                    maxValue: Double(report.maxValue),
                    goalValue: Double(report.goalMl)
                )
                .padding(.bottom, 14)

                WTLegend(items: [(.dashed(theme.textMuted), "Ціль \(model.goalLabel)")])
            }
        }
    }

    // MARK: - Календар

    private var calendarCard: some View {
        WTCard {
            let report = model.calendarReport
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Календар пиття")
                        .font(WTFont.display(16, .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    HStack(spacing: 8) {
                        monthArrow(systemName: "chevron.left", enabled: report.canGoBack) {
                            model.shiftMonth(-1)
                        }
                        Text(report.title)
                            .font(WTFont.text(13, .bold))
                            .foregroundStyle(theme.textMuted)
                            .frame(minWidth: 104)
                        monthArrow(systemName: "chevron.right", enabled: report.canGoForward) {
                            model.shiftMonth(1)
                        }
                    }
                }
                .padding(.bottom, 16)

                if report.hasData {
                    WTCalendarHeatmap(
                        cells: report.days.map { CalendarCellMapper.cell($0, selected: model.selectedDay) },
                        onSelect: { cell in
                            guard let number = cell.number else { return }
                            model.select(day: DayKey(rawValue: String(format: "%@-%02d", report.month.rawValue, number)))
                        }
                    )
                    .padding(.bottom, 16)

                    WTCalendarLegend()
                        .padding(.bottom, 12)

                    HStack(spacing: 8) {
                        ZStack(alignment: .bottomTrailing) {
                            Circle().fill(theme.accent.opacity(0.85)).frame(width: 16, height: 16)
                            ZStack {
                                Circle().fill(WTColor.success)
                                WTIcons.check(color: WTColor.onInk, size: 6)
                            }
                            .frame(width: 10, height: 10)
                            .overlay(Circle().stroke(theme.card, lineWidth: 1.5))
                            .offset(x: 3, y: 3)
                        }
                        Text("= ціль виконана (100%+ норми)")
                            .font(WTFont.text(11, .bold))
                            .foregroundStyle(theme.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(spacing: 8) {
                        Text("🗓️").font(.system(size: 26))
                        Text("Тут ще немає даних за цей місяць")
                            .font(WTFont.text(13, .bold))
                            .foregroundStyle(WTColor.textQuaternary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 34)
                }
            }
        }
    }

    private func monthArrow(systemName: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(enabled ? theme.accent : WTColor.neutralDisabled)
                .frame(width: 26, height: 26)
                .background(enabled ? theme.chip : Color.clear, in: Circle())
        }
        .buttonStyle(WTPressStyle())
        .disabled(!enabled)
    }

    // MARK: - Деталі дня

    private func dayDetailCard(_ detail: DayDetailReport) -> some View {
        WTCard {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("Рівномірність за день")
                        .font(WTFont.display(16, .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    WTCircleButton(size: 26, action: { model.select(day: nil) }) {
                        WTIcons.close(color: theme.accent)
                    }
                }
                .padding(.bottom, 4)

                Text("\(detail.title) · \(model.volumeUnit.format(detail.totalMl) { _ in "\(detail.litersLabel) л" }) · \(detail.completionPct)% від норми")
                    .font(WTFont.text(12, .bold))
                    .foregroundStyle(theme.textMuted)
                    .padding(.bottom, 16)

                WTBarChart(
                    bars: detail.rhythm.map {
                        WTBar(id: "\($0.id)", label: $0.label, value: Double($0.ml), topLabel: model.volumeUnit.number($0.ml))
                    },
                    maxValue: Double(max(detail.rhythm.map(\.ml).max() ?? 1, 1)),
                    height: 110,
                    barMaxWidth: 30
                )

                Text("Історія внесень")
                    .font(WTFont.display(16, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.top, 22)
                    .padding(.bottom, 14)

                if detail.hasEntries {
                    ForEach(Array(detail.entries.enumerated()), id: \.element.id) { index, entry in
                        WTHistoryStaticRow(
                            amountLabel: model.volumeUnit.portion(entry.amountMl),
                            timeLabel: entry.timeLabel,
                            isLast: index == detail.entries.count - 1
                        )
                    }
                } else {
                    Text("Немає внесень за цей день")
                        .font(WTFont.text(13, .bold))
                        .foregroundStyle(WTColor.textQuaternary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
            }
        }
    }

    // MARK: - Період

    private var periodSwitch: some View {
        WTSegmentedTabs(
            titles: StatsPeriod.allCases.map(\.title),
            selection: model.period.rawValue,
            onSelect: { model.period = StatsPeriod(rawValue: $0) ?? .week7 }
        )
    }

    // MARK: - Типова доба

    private var typicalDayCard: some View {
        WTCard {
            let report = model.typicalDay
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Text("Типова доба — медіана і розкид")
                        .font(WTFont.display(16, .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Button { model.present(\.showTypicalInfo) } label: {
                        Text("i")
                            .font(WTFont.display(12, .bold))
                            .foregroundStyle(theme.accent)
                            .frame(width: 18, height: 18)
                            .background(theme.chip, in: Circle())
                    }
                    .buttonStyle(WTPressStyle())
                }
                .padding(.bottom, 16)

                if report.rows.isEmpty {
                    Text("Замало даних — графік зʼявиться після кількох днів обліку")
                        .font(WTFont.text(13, .bold))
                        .foregroundStyle(theme.textMuted)
                        .padding(.vertical, 12)
                } else {
                    VStack(spacing: 18) {
                        ForEach(report.rows) { row in
                            WTMedianSpreadRow(
                                label: row.label,
                                percentLabel: row.percentLabel,
                                median: row.median,
                                low: row.low,
                                high: row.high,
                                ideal: row.ideal
                            )
                        }
                    }
                    .padding(.bottom, 18)

                    WTLegend(items: [
                        (.square(theme.accent), "медіана"),
                        (.bar(Color(hex: "#2D5493")), "розкид"),
                        (.tick(WTColor.textTertiary), "ціль")
                    ])
                    .frame(maxWidth: .infinity)
                }
            }
        }
    }

    // MARK: - Теплокарта

    private var heatmapCard: some View {
        WTCard {
            let report = model.heatmap
            VStack(alignment: .leading, spacing: 0) {
                Text("Коли ти пʼєш")
                    .font(WTFont.display(16, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .padding(.bottom, 4)
                Text(report.subtitle)
                    .font(WTFont.text(12, .bold))
                    .foregroundStyle(theme.textMuted)
                    .padding(.bottom, 16)

                WTWeekHourHeatmap(
                    hours: report.hours,
                    levels: report.rows.map { $0.map(\.level) }
                )
            }
        }
    }

    private var typicalInfoModal: some View {
        WTModal(maxWidth: 320, onDismiss: { model.dismiss(\.showTypicalInfo) }) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Про графік")
                        .font(WTFont.display(17, .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Spacer()
                    Button { model.dismiss(\.showTypicalInfo) } label: {
                        Text("×")
                            .font(.system(size: 14, weight: .heavy))
                            .foregroundStyle(WTColor.textTertiary)
                            .frame(width: 28, height: 28)
                            .background(WTColor.neutralTrack, in: Circle())
                    }
                    .buttonStyle(WTPressStyle())
                }

                Text("Графік показує, як зазвичай розподіляється вода протягом дня за обраний період.")
                    .font(WTFont.text(13, .medium))
                    .foregroundStyle(WTColor.textTertiary)

                VStack(alignment: .leading, spacing: 10) {
                    infoLine("Медіана", "типова частка на цей період.")
                    infoLine("Розкид", "наскільки по-різному минали дні. Чим ширше — тим менш стабільна звичка.")
                    infoLine("Ціль", "скільки мало припадати на цей період за твоїм режимом дня. Поза активними годинами цілі немає.")
                }
                .padding(14)
                .background(Color(hex: "#f6f9fd"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func infoLine(_ term: String, _ text: String) -> some View {
        (Text(term).font(WTFont.text(13, .bold)).foregroundColor(theme.textPrimary)
            + Text(" — \(text)").font(WTFont.text(13, .medium)).foregroundColor(WTColor.textSecondary))
            .fixedSize(horizontal: false, vertical: true)
    }
}
