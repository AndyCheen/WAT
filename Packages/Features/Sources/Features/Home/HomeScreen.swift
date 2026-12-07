import SwiftUI
import Core
import Persistence
import DesignSystem
import Gamification

/// Макет 1a — головний екран.
public struct HomeScreen: View {
    @Environment(\.wtTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: HomeViewModel
    private let services: AppServices
    private let onOpenSettings: () -> Void
    private let onOpenProgress: () -> Void
    private let onOpenLevelRoad: () -> Void
    private let onOpenStats: () -> Void
    /// Календар нових дизайнів — екран, а не шторка серії (WAT-74); `nil` — шторка.
    private let onOpenCalendar: (() -> Void)?
    private let onOpenPrize: (String) -> Void
    /// `nil` — бібліотека «Знань», інакше одразу історія (контекстний вхід з календаря серії).
    private let onOpenLearn: (String?) -> Void
    /// Головний — верхній екран стека. Пропозиція графіка не з'являється під іншим екраном (WAT-41).
    private let isOnTop: () -> Bool
    /// Кнопка-книжка «Знань» у шапці. У нових дизайнах «Знання» — вкладка нижньої панелі (WAT-72).
    private let showsLearnButton: Bool

    public init(
        services: AppServices,
        onOpenSettings: @escaping () -> Void,
        onOpenProgress: @escaping () -> Void,
        onOpenLevelRoad: @escaping () -> Void = {},
        onOpenStats: @escaping () -> Void,
        onOpenCalendar: (() -> Void)? = nil,
        onOpenPrize: @escaping (String) -> Void = { _ in },
        onOpenLearn: @escaping (String?) -> Void = { _ in },
        isOnTop: @escaping () -> Bool = { true },
        showsLearnButton: Bool = true
    ) {
        self.services = services
        _model = State(initialValue: HomeViewModel(services: services))
        self.onOpenSettings = onOpenSettings
        self.onOpenProgress = onOpenProgress
        self.onOpenLevelRoad = onOpenLevelRoad
        self.onOpenCalendar = onOpenCalendar
        self.onOpenStats = onOpenStats
        self.onOpenPrize = onOpenPrize
        self.onOpenLearn = onOpenLearn
        self.isOnTop = isOnTop
        self.showsLearnButton = showsLearnButton
    }

    public var body: some View {
        ZStack {
            theme.screen.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                Group {
                    if theme.design == .classic {
                        VStack(alignment: .leading, spacing: 0) {
                            header
                            ring
                            quickAdd
                            tasks
                            history
                        }
                        .padding(.horizontal, WTSpacing.screenSideHome)
                    } else {
                        today
                    }
                }
                .wtScreenTopPadding()
                .padding(.bottom, WTSpacing.screenBottom)
                .wtNoTopOverscroll()
            }
            // Bounce лише коли контент реально не влазить — інакше короткий екран
            // (як цей, коли історія порожня) можна відтягнути й відпустити на порожньому місці.
            .scrollBounceBehavior(.basedOnSize)
            // Клавіатура поля «Інше» (WAT-50) піднімає лише шторку: головний під димкою не має смикатися.
            .ignoresSafeArea(.keyboard)

            toast

            sheets

            if let item = model.achievementDetail {
                AchievementDetailModal(item: item, onClose: { model.dismissAchievement() })
            }
        }
        .wtHidesTabBar(model.sheet != nil || model.achievementDetail != nil)
        .onAppear {
            model.onOpenPrize = onOpenPrize
            model.onOpenLevelRoad = onOpenLevelRoad
            model.reload()
        }
        // Під іншим екраном таймер тоста стоїть, а тост тримав би вікно відкриття (`CelebrationPause.homeToast`).
        .onDisappear { model.dismissToastSilently() }
        .onChange(of: model.epoch) { model.reload() }
        .onChange(of: services.celebration == nil) { _, closed in
            if closed { model.celebrationDidClose() }
        }
        // Тап по сповіщенню просить шторку «Інше» з типовою порцією чи картку досягнення.
        .onChange(of: services.router.pendingHomeIntent, initial: true) {
            if let intent = services.router.takeHomeIntent() { model.apply(intent) }
        }
        // Пропозиція графіка — на відкритті застосунку, коли тап по сповіщенню вже встиг дійти (WAT-41).
        .task(id: services.activation) {
            try? await Task.sleep(for: HomeViewModel.scheduleOfferDelay)
            guard !Task.isCancelled else { return }
            model.offerScheduleIfNeeded(activation: services.activation, isHomeOnTop: isOnTop())
        }
        // Одне джерело правди для вібрації на всі дії екрана.
        .wtFeedback(trigger: model.pulse) { pulse in
            switch pulse?.kind {
            case .added: return .add
            case .goalReached: return .goalReached
            case .levelUp: return .levelUp
            case .questDone: return .questDone
            // Вікно відкриття вібрує саме, у мить появи: дві вібрації на одну дію — шум.
            case .celebration: return nil
            case .gift: return .achievement
            case .removed: return .remove
            case .capped: return .tap
            case nil: return nil
            }
        }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack {
            WTCircleButton(size: 42, action: onOpenSettings) {
                WTIcons.gear(color: theme.accent)
            }
            .accessibilityIdentifier("home.settings")

            // «Знання» (SPEC-LEARN §3.1): крапка — до першого відкриття й для історій з оновлення.
            if showsLearnButton {
                WTCircleButton(size: 42, action: { onOpenLearn(nil) }) {
                    WTIcons.book(color: theme.accent)
                }
                .overlay(alignment: .topTrailing) {
                    if model.hasLearnNews { WTNewDot().offset(x: 1, y: -1) }
                }
                .accessibilityLabel("Знання")
                .accessibilityValue(model.hasLearnNews ? "є нове" : "")
                .accessibilityIdentifier("home.learn")
            }

            Spacer()

            HStack(spacing: 12) {
                Button { model.present(.calendar) } label: {
                    Group {
                        switch model.streakIndicator {
                        case .streak(let days):
                            WTStreakDrop(count: days, numberColor: theme.textPrimary)
                        case .dots(let dots):
                            HStack(spacing: 4) {
                                ForEach(Array(dots.enumerated()), id: \.offset) { _, done in
                                    Circle()
                                        .fill(done ? theme.accent : theme.dotOff)
                                        .frame(width: 10, height: 10)
                                }
                            }
                        }
                    }
                    // Крапки — 10 pt: без прозорого поля в них важко влучити.
                    .frame(height: 44)
                    .contentShape(Rectangle())
                    .animation(WTAnimation.fade, value: model.streakIndicator)
                }
                .buttonStyle(WTPressStyle(scale: 0.94))
                .accessibilityIdentifier("home.weekDots")

                Button(action: onOpenProgress) {
                    WTLevelDrop(
                        level: model.level.level,
                        color: theme.accent,
                        ink: theme.onAccent,
                        hasBadge: model.hasNewAchievements,
                        badgeBorder: theme.screen
                    )
                }
                .buttonStyle(WTPressStyle())
                // Крапка «нове» — і для VoiceOver: відсвятковане вікном її не запалює (WAT-60, SPEC-ACHIEVEMENTS §8.3).
                .accessibilityValue(model.hasNewAchievements ? "є нове" : "")
                .accessibilityIdentifier("home.level")
            }
        }
        .padding(.bottom, 22)
    }

    // MARK: - Кільце

    private var ring: some View {
        VStack(spacing: 10) {
            Button(action: onOpenStats) {
                ZStack {
                    WTProgressRing(progress: model.day.progressFraction)
                    VStack(spacing: 6) {
                        Text(model.pctLabel)
                            .font(WTFont.number(64, .semibold))
                            .foregroundStyle(theme.textPrimary)
                            // Значення змінюється миттєво, морфляться лише гліфи —
                            // без «підрахунку вгору», інакше e2e читали б проміжні числа.
                            .contentTransition(.numericText(value: Double(model.day.completionPct)))
                            .animation(WTAnimation.fade, value: model.day.completionPct)
                            .accessibilityIdentifier("home.percent")
                        Text(model.volumeLabel)
                            .font(WTFont.text(17, .bold))
                            .foregroundStyle(theme.textMuted)
                            .accessibilityIdentifier("home.volume")
                    }
                }
            }
            .buttonStyle(WTPressStyle(scale: 0.98, opacity: 0.85))

            // Стеля 120 % працює з першого дня, але користувач ніколи не бачив,
            // чому відсоток перестав рости.
            if let note = model.cappedNote {
                Text(note)
                    .font(WTFont.text(13, .bold))
                    .foregroundStyle(theme.textMuted)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
                    .accessibilityIdentifier("home.cappedNote")
            }

            // Капсула частини доби (WAT-40). З приміткою про стелю не зустрічається: стеля —
            // лише після закритої норми, а тоді капсули вже немає. `TimelineView` лише будить
            // екран щохвилини, час модель бере з `Clock`.
            TimelineView(.everyMinute) { _ in
                if let line = model.dayPartLine() {
                    WTDayPartPill(line.content, accessibilityLabel: line.accessibilityLabel)
                        .transition(.opacity)
                        .accessibilityIdentifier("home.dayPart")
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 14)
        .padding(.bottom, 24)
    }

    // MARK: - Швидке додавання

    private var quickAdd: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            // За позицією, а не значенням: дві однакові кнопки — вибір людини (WAT-45), а однакові
            // ідентифікатори в одному `LazyVGrid` злили б комірки.
            ForEach(Array(model.quickAmounts.enumerated()), id: \.offset) { _, amount in
                WTQuickButton(Self.amountTitle(amount, model.volumeUnit)) { model.add(amount) }
                    .accessibilityIdentifier("home.add.\(amount)")
            }
            WTQuickButton("Інше", isAccent: true) { model.openCustom() }
                .accessibilityIdentifier("home.add.custom")
        }
        .padding(.bottom, 28)
    }

    /// Підпис кнопки порції — один для головного й екрана «Кнопки порцій» (WAT-45): до 1 л — мілілітри,
    /// далі літри з тими знаками, що потрібні, — «1 л», «1.05 л», «1.5 л». Не «0.5 л» з макета 1a:
    /// з одним знаком після коми крок 50 мл двічі показував те саме число.
    /// В унціях — «8 унц.» (WAT-46).
    static func amountTitle(_ ml: Int, _ unit: VolumeUnit = .milliliters) -> String { unit.label(ml) }

    // MARK: - Завдання

    /// Варіант A «Розділи» (SPEC-QUESTS §9.1). `TimelineView` лише будить екран щохвилини: рядок із минулим
    /// дедлайном зникає й без дії, а час модель бере з `Clock`. Поява й кінець несподіваного — теж на межі
    /// хвилини (`assignedAt` і `expiresAt` цілі хвилини), тож окремого розкладу картці не треба.
    private var tasks: some View {
        TimelineView(.everyMinute) { _ in
            let block = model.questBlock()
            if !block.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        WTSectionLabel(QuestPresenter.blockLabel, size: 15)
                        Spacer(minLength: 8)
                        // Ховати нема чого, доки жодне завдання не виконане.
                        if block.completedCount > 0 {
                            WTSectionAction(
                                QuestPresenter.completedToggle(count: block.completedCount,
                                                               showing: model.showCompletedQuests),
                                action: { model.toggleCompletedQuests() }
                            )
                            .accessibilityIdentifier("home.tasks.toggleCompleted")
                        }
                    }
                    // Без нижнього відступу: підпис секції під ним і так має 14 — як у макеті, де відступи схлопуються.

                    if let surprise = block.surprise {
                        surpriseCard(surprise)
                            .padding(.top, 10)
                            .transition(WTSurpriseCard.appearance(reduceMotion: reduceMotion))
                    }
                    if let today = block.today {
                        sectionLabel(QuestPresenter.todayLabel, id: "home.tasks.today")
                        section(today, emptyId: "home.tasks.allDailyDone")
                    }
                    if let week = block.week {
                        sectionLabel(QuestPresenter.weekLabel, detail: block.weekDaysLeft.map(QuestPresenter.weekDaysLeft),
                                     id: "home.tasks.week")
                        section(week, emptyId: model.questBoard.weekly.isEmpty
                                ? "home.tasks.weeklyStartsMonday" : "home.tasks.weekClosed")
                    }
                }
                .padding(.bottom, 22)
                .animation(WTAnimation.slideIn, value: block.surprise?.id)
            }
        }
    }

    private func surpriseCard(_ quest: QuestSnapshot) -> some View {
        WTSurpriseCard(
            kind: QuestPresenter.surpriseKind(quest), title: model.questTitle(quest), detail: model.surpriseDetail(quest),
            reward: QuestPresenter.surpriseReward(xp: model.questXp(quest)), now: model.now, deadline: quest.deadline,
            isDone: quest.isDone, accessibilityLabel: model.surpriseAccessibilityLabel(quest),
            identifier: "quest.surprise", timerIdentifier: "quest.surprise.timer"
        )
        .wtCelebrationHold(model.isCelebrating(quest)) { model.finishQuestCelebration(quest.id) }
    }

    /// «СЬОГОДНІ», «ЦЬОГО ТИЖНЯ · ЩЕ 5 ДН.» — одним `Text`: ідентифікатор на `HStack` перекрив би дочірні.
    private func sectionLabel(_ title: String, detail: String? = nil, id: String) -> some View {
        (Text(title).foregroundStyle(theme.accent)
            + Text(detail.map { " " + $0 } ?? "").foregroundStyle(theme.textMuted))
            .font(WTFont.text(12, .heavy))
            .tracking(0.3)
            .padding(.top, 14)
            .padding(.bottom, 4)
            .accessibilityIdentifier(id)
    }

    @ViewBuilder
    private func section(_ section: QuestBlock.Section, emptyId: String) -> some View {
        ForEach(section.rows) { quest in
            WTTaskRow(
                title: model.questTitle(quest), progress: model.questProgress(quest), isDone: quest.isDone,
                fraction: quest.fraction, xp: model.questXp(quest), isCelebrating: model.isCelebrating(quest),
                accessibilityLabel: model.questAccessibilityLabel(quest)
            )
            .wtCelebrationHold(model.isCelebrating(quest)) { model.finishQuestCelebration(quest.id) }
            .transition(.opacity)
            .accessibilityIdentifier("quest.row.\(quest.key)")
        }
        if let empty = section.empty {
            Text(empty)
                .font(WTFont.text(14, .bold))
                .foregroundStyle(theme.textMuted)
                .padding(.vertical, 8)
                .transition(.opacity)
                .accessibilityIdentifier(emptyId)
        }
    }

    // MARK: - Історія

    private var history: some View {
        VStack(alignment: .leading, spacing: 0) {
            WTSectionLabel("ІСТОРІЯ", size: 15)
                .padding(.bottom, 16)

            if model.history.isEmpty {
                Text("Сьогодні ще немає записів")
                    .font(WTFont.text(14, .bold))
                    .foregroundStyle(theme.textMuted)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(model.history.enumerated()), id: \.element.id) { index, item in
                    WTHistoryRow(
                        amountLabel: model.volumeUnit.portion(item.amountMl),
                        timeLabel: item.timeLabel,
                        isLast: index == model.history.count - 1,
                        isOpen: model.openHistoryId == item.id,
                        onTap: { withAnimation(WTAnimation.fade) { model.toggleHistory(id: item.id) } },
                        onDelete: { model.remove(id: item.id) }
                    )
                }
            }
        }
        .accessibilityIdentifier("home.history")
    }

    // MARK: - «Сьогодні» нових дизайнів (WAT-73)

    /// Секція `#today` макетів: шапка з датою, серією й шестернею, циферблат доби, чипи порцій з однією кнопкою;
    /// нижче під прокруткою — несподіване, завдання й порції дня.
    private var today: some View {
        VStack(alignment: .leading, spacing: 0) {
            todayHeader
            dial
                .padding(.top, WTSpacing.todayGap)
            portionPicker
                .padding(.top, WTSpacing.todayBlock)
            todayTasks
            portions
        }
        .padding(.horizontal, WTSpacing.screenSide)
    }

    private var todayHeader: some View {
        HStack(spacing: 8) {
            Text(model.dateTitle)
                .font(WTFont.text(12, .regular))
                .foregroundStyle(theme.textMuted)
                .accessibilityIdentifier("home.date")
            Spacer(minLength: 8)
            // Серія — пігулка; тап — календар, як крапки чи крапля в поточному дизайні.
            Button {
                if let onOpenCalendar { onOpenCalendar() } else { model.present(.calendar) }
            } label: {
                WTStreakDrop(count: model.streakDays, numberColor: theme.textPrimary)
                    .frame(height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(WTPressStyle(scale: 0.94))
            .accessibilityLabel("Серія: \(ReportFormat.daysWord(model.streakDays, withNumber: true))")
            .accessibilityIdentifier("home.weekDots")
            WTOutlineIconButton(.gear, action: onOpenSettings)
                .accessibilityLabel("Налаштування")
                .accessibilityIdentifier("home.settings")
        }
    }

    /// Циферблат будить `TimelineView` щохвилини — крапка «зараз» і «ще N мл до …» рухаються й без дії.
    private var dial: some View {
        TimelineView(.everyMinute) { _ in
            let dial = model.dayDial()
            VStack(spacing: 10) {
                Button(action: onOpenStats) {
                    WTDayDial(arcs: dial.arcs, ticks: dial.ticks, now: dial.now, amount: dial.amount, unit: dial.unit,
                              caption: dial.caption, line: dial.line, legend: dial.legend)
                }
                .buttonStyle(WTPressStyle(scale: 0.98, opacity: 0.85))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(dial.accessibilityLabel)
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("home.dial")

                if let note = model.cappedNote {
                    Text(note)
                        .font(WTFont.text(12, .regular))
                        .foregroundStyle(theme.textMuted)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("home.cappedNote")
                }
            }
        }
    }

    /// Чипи й одна кнопка: чип лише обирає обʼєм (і він запамʼятовується), додає — кнопка. «Інше» — окремий екран.
    private var portionPicker: some View {
        VStack(spacing: 12) {
            WTAmountChips(
                options: model.quickAmounts.enumerated().map { WTOption(id: "\($0.offset)", title: chipTitle($0.element)) }
                    + [WTOption(id: Self.customChip, title: "Інше")],
                selection: "\(model.selectedPortionIndex)",
                identifierPrefix: "home.portion"
            ) { id in
                if id == Self.customChip { model.openCustom() } else if let index = Int(id) { model.selectPortion(at: index) }
            }
            WTWideButton(model.selectedPortionMl.map { "Додати \(model.volumeUnit.label($0))" } ?? "Додати воду") {
                model.addSelected()
            }
            .accessibilityIdentifier("home.add.selected")
        }
    }

    private static let customChip = "custom"

    /// «250» без одиниці, як у макеті: одиниця — на кнопці «Додати 250 мл». Від літра й в унціях — з одиницею,
    /// інакше «1.5» читалось би як півтора мілілітра.
    private func chipTitle(_ ml: Int) -> String {
        model.volumeUnit.isMetric && ml < 1000 ? "\(ml)" : model.volumeUnit.label(ml)
    }

    private var todayTasks: some View {
        TimelineView(.everyMinute) { _ in
            let block = model.questBlock(showCompleted: true)
            VStack(alignment: .leading, spacing: 0) {
                if let surprise = block.surprise {
                    surpriseCard(surprise)
                        .padding(.top, WTSpacing.todayBlock)
                        .transition(WTSurpriseCard.appearance(reduceMotion: reduceMotion))
                }
                if let today = block.today {
                    let done = today.rows.filter(\.isDone).count
                    WTSectionTitle(QuestPresenter.tasksTitle,
                                   detail: today.rows.isEmpty ? nil : QuestPresenter.doneOf(done, today.rows.count))
                        .padding(.top, WTSpacing.todayBlock)
                        .padding(.bottom, WTSpacing.todaySectionGap)
                        .accessibilityIdentifier("home.tasks.today")
                    questGroup(today, emptyId: "home.tasks.allDailyDone")
                }
                if let week = block.week {
                    WTSectionTitle(QuestPresenter.weekTitle,
                                   detail: block.weekDaysLeft.map(QuestPresenter.weekDaysLeftDetail))
                        .padding(.top, WTSpacing.todayGap * 3)
                        .padding(.bottom, WTSpacing.todaySectionGap)
                        .accessibilityIdentifier("home.tasks.week")
                    questGroup(week, emptyId: model.questBoard.weekly.isEmpty
                               ? "home.tasks.weeklyStartsMonday" : "home.tasks.weekClosed")
                }
            }
            .animation(WTAnimation.slideIn, value: block.surprise?.id)
        }
    }

    private func questGroup(_ section: QuestBlock.Section, emptyId: String) -> some View {
        WTGroup {
            ForEach(Array(section.rows.enumerated()), id: \.element.id) { index, quest in
                WTQuestLine(
                    title: model.questTitle(quest), detail: model.questProgress(quest), isDone: quest.isDone,
                    xp: model.questXp(quest), showsDivider: index < section.rows.count - 1 || section.empty != nil,
                    isCelebrating: model.isCelebrating(quest), accessibilityLabel: model.questAccessibilityLabel(quest)
                )
                .wtCelebrationHold(model.isCelebrating(quest)) { model.finishQuestCelebration(quest.id) }
                .accessibilityIdentifier("quest.row.\(quest.key)")
            }
            if let empty = section.empty {
                Text(empty)
                    .font(WTFont.text(14, .regular))
                    .foregroundStyle(theme.textMuted)
                    .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
                    .accessibilityIdentifier(emptyId)
            }
        }
    }

    @ViewBuilder
    private var portions: some View {
        if !model.history.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                WTSectionTitle("Порції", detail: "\(model.history.count)")
                    .padding(.bottom, WTSpacing.todaySectionGap)
                WTGroup {
                    ForEach(Array(model.history.enumerated()), id: \.element.id) { index, item in
                        WTPortionLine(
                            time: item.timeLabel, amount: model.volumeUnit.portion(item.amountMl),
                            isOpen: model.openHistoryId == item.id, showsDivider: index < model.history.count - 1,
                            onTap: { withAnimation(WTAnimation.fade) { model.toggleHistory(id: item.id) } },
                            onDelete: { model.remove(id: item.id) }
                        )
                    }
                }
                Text("Тапни порцію, щоб видалити")
                    .font(WTFont.text(12, .regular))
                    .foregroundStyle(theme.textMuted)
                    .padding(.top, 10)
                    .padding(.horizontal, 4)
            }
            .padding(.top, WTSpacing.todayBlock)
            .accessibilityIdentifier("home.history")
        }
    }

    // MARK: - Тост

    @ViewBuilder
    private var toast: some View {
        if let toast = model.toast {
            // У нових дизайнах — угорі (`.toast{top:58px}` макета): унизу нижня панель і кнопка «Додати».
            let onTop = theme.design != .classic
            VStack {
                if !onTop { Spacer() }
                WTToast(
                    toast.message,
                    actionTitle: toast.actionTitle,
                    onAction: toast.actionTitle == nil ? nil : { model.performToastAction() },
                    onDismiss: { model.dismissToast() }
                )
                // Два видалення поспіль дають однаковий текст — без `id` таймер
                // автозникнення успадкувався б від попереднього тоста.
                .id(toast.id)
                .padding(.bottom, onTop ? 0 : 28)
                .padding(.top, onTop ? WTSpacing.toastTop : 0)
                if onTop { Spacer() }
            }
            .zIndex(8)
            .transition(.move(edge: onTop ? .top : .bottom).combined(with: .opacity))
        }
    }

    // MARK: - Шторки

    @ViewBuilder
    private var sheets: some View {
        // «Склянка» й «Графік дня» — вікна на весь екран, а не шторки: виїжджають знизу цілком (§7.1, §27).
        if model.sheet == .glass {
            GlassScreen(model: model)
                .zIndex(11)
                .transition(.move(edge: .bottom))
        } else if model.sheet == .schedule {
            ScheduleScreen(model: model)
                .zIndex(11)
                .transition(.move(edge: .bottom))
        } else if model.sheet == .reminderHelp {
            ReminderHelpScreen(model: model)
                .zIndex(11)
                .transition(.move(edge: .bottom))
        } else if let sheet = model.sheet {
            Group {
                switch sheet {
                case .custom:
                    CustomAmountSheet(model: model)
                case .calendar:
                    StreakCalendarSheet(model: model, onOpenLearn: { onOpenLearn("app.streak") })
                case .stats:
                    WeekStatsSheet(model: model)
                case .permission:
                    NotificationPermissionSheet(model: model)
                case .glass, .schedule, .reminderHelp:
                    EmptyView()
                }
            }
            .zIndex(10)
            .transition(.opacity)
        }
    }
}
