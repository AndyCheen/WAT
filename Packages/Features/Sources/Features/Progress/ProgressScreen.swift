import SwiftUI
import Core
import DesignSystem
import Gamification

/// Макет 3f — рівень, нагороди, завдання, призи, досягнення.
public struct ProgressScreen: View {
    @Environment(\.wtTheme) private var theme
    @State private var model: ProgressViewModel
    /// `nil` — екран є вкладкою нижньої панелі (WAT-72), кнопки «назад» немає.
    private let onBack: (() -> Void)?
    private let onOpenAllAchievements: () -> Void
    private let onOpenAllPrizes: () -> Void
    private let onOpenLearn: (String) -> Void
    private let onOpenCalendar: () -> Void

    /// - Parameter opensLevelRoad: одразу з вікном «Шлях рівнів» — тост рівня з вибором чи 🎁 і
    ///   `--start-screen level-road`.
    public init(
        services: AppServices,
        opensLevelRoad: Bool = false,
        onBack: (() -> Void)?,
        onOpenAllAchievements: @escaping () -> Void,
        onOpenAllPrizes: @escaping () -> Void,
        onOpenLearn: @escaping (String) -> Void = { _ in },
        onOpenCalendar: @escaping () -> Void = {}
    ) {
        _model = State(initialValue: ProgressViewModel(services: services, opensLevelRoad: opensLevelRoad))
        self.onBack = onBack
        self.onOpenAllAchievements = onOpenAllAchievements
        self.onOpenAllPrizes = onOpenAllPrizes
        self.onOpenLearn = onOpenLearn
        self.onOpenCalendar = onOpenCalendar
    }

    public var body: some View {
        ZStack {
            theme.screen.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                Group {
                    if theme.design == .classic {
                        VStack(alignment: .leading, spacing: 0) {
                            if let onBack {
                                HStack {
                                    WTCircleButton(size: 38, action: onBack) {
                                        WTIcons.chevronLeft(color: theme.accent)
                                    }
                                    .accessibilityIdentifier("progress.back")
                                    Spacer()
                                }
                                .padding(.bottom, 20)
                            }

                            // Завдань на 3f немає (WAT-35, SPEC-QUESTS §1): вони — лише на головному. 3f — довга гра.
                            levelBlock
                            nextRewardBlock
                            prizesBlock
                            achievementsBlock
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

            // «Шлях рівнів» — вікно на весь екран, а не шторка: виїжджає знизу цілком (SPEC-PRIZES §16.5).
            if model.showLevelRoad, let road = model.levelRoad {
                LevelRoadScreen(model: road, onClose: { model.closeLevelRoad() }, onOpenLearn: onOpenLearn)
                    .zIndex(11)
                    .transition(.move(edge: .bottom))
            }
            if let item = model.selectedAchievement {
                AchievementDetailModal(item: item, onClose: { model.selectAchievement(nil) })
            }
            if let selection = model.prizes.selected {
                PrizeDetailModal(model: model.prizes, selection: selection)
            }
        }
        .wtHidesTabBar(model.showLevelRoad || model.selectedAchievement != nil || model.prizes.selected != nil)
        .onAppear { model.reload() }
        .onChange(of: model.epoch) { model.reload() }
        .wtFeedback(trigger: model.selectedAchievement?.key) { $0 == nil ? nil : .tap }
        .wtFeedback(trigger: model.prizes.selected?.id) { $0 == nil ? nil : .tap }
        .wtFeedback(trigger: model.prizes.feedback) { $0?.feedback }
    }

    // MARK: - Нові дизайни (WAT-74)

    /// `#progress` макетів: рівень — інверсна картка нагорі, буст на ній; серія й шлях рівнів — рядками, призи —
    /// плитками, досягнення — рядом значків. Кожне веде на свій екран.
    private var overview: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                if let onBack {
                    WTOutlineIconButton(.arrowBack, action: onBack)
                        .accessibilityLabel("Назад")
                        .accessibilityIdentifier("progress.back")
                }
                WTTabTitle("Прогрес")
            }

            Button { model.openLevelRoad() } label: {
                WTLevelCard(
                    level: model.level.level, fraction: model.level.fraction,
                    xpCaption: ProgressOverviewPresenter.xpCaption(model.level),
                    nextCaption: ProgressOverviewPresenter.nextCaption(model.level),
                    boost: model.boostTag, isWaiting: model.pendingReward != nil
                )
            }
            .buttonStyle(WTPressStyle(scale: 0.98))
            .padding(.top, WTSpacing.overviewGap)
            .accessibilityLabel("Рівень \(model.level.level), \(ProgressOverviewPresenter.xpCaption(model.level))")
            .accessibilityValue(levelAccessibilityValue)
            .accessibilityHint("Шлях рівнів")
            .accessibilityIdentifier("progress.level")

            WTGroup {
                WTListRow(ProgressOverviewPresenter.streakTitle(model.streakDays),
                          subtitle: ProgressOverviewPresenter.streakSubtitle(longest: model.longestStreak),
                          leading: .circle(.drop), action: onOpenCalendar)
                    .accessibilityIdentifier("progress.streak")
                WTListRow("Шлях рівнів", subtitle: ProgressOverviewPresenter.roadSubtitle(model.road),
                          leading: .circle(.flag), tag: ProgressOverviewPresenter.roadTag(model.road),
                          showsDivider: false) { model.openLevelRoad() }
                    .accessibilityIdentifier("progress.nextReward")
            }
            .padding(.top, WTSpacing.overviewGap)

            prizeTiles
                .padding(.top, WTSpacing.todayBlock)

            badgeRow
                .padding(.top, WTSpacing.todayBlock)
        }
    }

    private var prizeTiles: some View {
        let stacks = model.prizes.inventory.ready
        return VStack(alignment: .leading, spacing: WTSpacing.todaySectionGap) {
            sectionHeader("Призи", action: "Усі", identifier: "progress.allPrizes", onTap: onOpenAllPrizes)
            if stacks.isEmpty {
                Text("Поки порожньо — перший приз дасть шлях рівнів")
                    .font(WTFont.text(15, .regular))
                    .foregroundStyle(theme.textMuted)
                    .accessibilityIdentifier("progress.prizes.empty")
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: WTSpacing.todaySectionGap), count: 2),
                          spacing: WTSpacing.todaySectionGap) {
                    ForEach(stacks) { stack in
                        WTPrizeTile(emoji: stack.oldest.emoji, title: stack.oldest.title, count: stack.count,
                                    isNew: stack.isNew) { model.prizes.select(.stack(stack)) }
                            .accessibilityIdentifier("progress.prizes.row.\(stack.key)")
                    }
                }
            }
        }
    }

    private var badgeRow: some View {
        VStack(alignment: .leading, spacing: WTSpacing.overviewGap) {
            sectionHeader("Досягнення", action: model.achievementCount, identifier: "progress.allAchievements",
                          onTap: onOpenAllAchievements)
            let badges = model.badges
            if badges.isEmpty {
                Text("Перший запис води відкриє першу нагороду")
                    .font(WTFont.text(15, .regular))
                    .foregroundStyle(theme.textMuted)
                    .accessibilityIdentifier("progress.achievements.hint")
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(badges.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { Spacer(minLength: 0) }
                        Button { model.selectAchievement(item) } label: {
                            WTBadgeCircle(emoji: item.emoji, isUnlocked: item.isUnlocked, fraction: item.fraction,
                                          isNew: item.isNew)
                        }
                        .buttonStyle(WTPressStyle())
                        .accessibilityLabel(item.title)
                        .accessibilityValue(item.progressAccessibilityValue)
                        .accessibilityIdentifier("progress.achievements.badge.\(item.key)")
                    }
                    if badges.count < 4 { Spacer(minLength: 0) }
                }
            }
        }
    }

    /// Заголовок секції з дією праворуч: «Призи · Усі», «Досягнення · 23 з 102».
    private func sectionHeader(_ title: String, action: String, identifier: String,
                               onTap: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(WTFont.text(20, .semibold))
                .foregroundStyle(theme.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: WTSpacing.todayGap)
            Button(action: onTap) {
                Text(action)
                    .font(WTFont.text(12, .regular))
                    .foregroundStyle(theme.textMuted)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(WTPressStyle())
            .accessibilityIdentifier(identifier)
        }
    }

    // MARK: - Рівень

    private var levelBlock: some View {
        Button { model.openLevelRoad() } label: {
            VStack(spacing: 10) {
                WTLevelDonut(
                    level: model.level.level, fraction: model.level.fraction,
                    boostBadge: model.prizes.inventory.active.first.map(PrizePresenter.boostBadge),
                    isNew: model.pendingReward != nil
                )
                Text(model.xpLabel)
                    .font(WTFont.text(13, .bold))
                    .foregroundStyle(theme.textMuted)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(WTPressStyle(scale: 0.97))
        .padding(.bottom, 22)
        .accessibilityValue(levelAccessibilityValue)
        .accessibilityHint("Шлях рівнів")
        .accessibilityIdentifier("progress.level")
    }

    private var levelAccessibilityValue: String {
        [
            model.prizes.inventory.active.first.map { "Діє \($0.title.lowercased())" },
            model.pendingReward.map { _ in "Чекає приз" }
        ].compactMap { $0 }.joined(separator: ", ")
    }

    /// Найближча нагорода, а поки вибір чи 🎁 чекають — заклик до них (SPEC-PRIZES §16.6).
    @ViewBuilder
    private var nextRewardBlock: some View {
        if let pending = model.pendingReward, let reward = pending.reward {
            let call = LevelRoadPresenter.pendingCall(reward)
            rewardBlock(
                label: LevelRoadPresenter.pendingLabel(level: pending.level), labelColor: WTColor.orange,
                icon: call.icon, title: call.title, subtitle: call.subtitle, isCallToAction: true
            )
        } else if let next = model.road.nextReward, let reward = next.reward {
            let ahead = LevelRoadPresenter.upcoming(reward)
            rewardBlock(
                label: LevelRoadPresenter.nextLabel(level: next.level), labelColor: nil,
                icon: ahead.icon, title: ahead.title, subtitle: ahead.subtitle, isCallToAction: false
            )
        }
    }

    private func rewardBlock(
        label: String, labelColor: Color?, icon: WTRoadIcon, title: String, subtitle: String, isCallToAction: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            WTSectionLabel(label, color: labelColor)
                .padding(.bottom, 12)
            WTNextRewardRow(icon: icon, title: title, subtitle: subtitle, isCallToAction: isCallToAction) {
                model.openLevelRoad()
            }
            .accessibilityIdentifier("progress.nextReward")
        }
        .padding(.bottom, 22)
    }

    // MARK: - Призи

    /// Лише отримані й не використані (SPEC-PRIZES §4): діючий буст — статусом у заголовку,
    /// готові — стосами. Без жодного призу блоку немає зовсім, разом із заголовком:
    /// про майбутні вже розповідає «НАГОРОДА НА РІВНІ N».
    @ViewBuilder
    private var prizesBlock: some View {
        let inventory = model.prizes.inventory
        if !inventory.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                // Лічильника в заголовку немає: зі стосами число рядків ≠ числу призів,
                // і поруч із «×2» він читався б як третє число про одне.
                HStack(spacing: 10) {
                    WTSectionLabel("ПРИЗИ")
                    if let active = inventory.active.first {
                        activePrizePill(active)
                    }
                    Spacer(minLength: 8)
                    WTSectionAction("Всі", action: onOpenAllPrizes)
                        .accessibilityIdentifier("progress.allPrizes")
                }
                .padding(.bottom, inventory.ready.isEmpty ? 0 : 8)

                PrizeStackRows(model: model.prizes, identifierPrefix: "progress.prizes.row")
            }
            .padding(.bottom, 22)
        }
    }

    private func activePrizePill(_ prize: RewardSnapshot) -> some View {
        TimelineView(.periodic(from: model.prizes.now, by: 60)) { _ in
            let now = model.prizes.now
            let presenter = model.prizes.presenter
            WTPrizeStatusPill(
                label: presenter.pillLabel(prize),
                remaining: PrizePresenter.shortDuration(prize.remaining(at: now)),
                accessibilityLabel: presenter.activeAccessibilityLabel(prize),
                accessibilityValue: presenter.activeAccessibilityValue(prize, at: now),
                identifier: "progress.prizes.active",
                onTap: { model.prizes.select(.active(prize)) }
            )
        }
    }

    // MARK: - Досягнення

    /// Вітрина, а не звіт: ні лічильника «N/M», ні підказки «найближче», ні досягнень
    /// з нульовим прогресом — усе це живе на 2e, куди веде «Всі» (SPEC-ACHIEVEMENTS §4).
    private var achievementsBlock: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                WTSectionLabel("ДОСЯГНЕННЯ", size: 15)
                Spacer()
                // «Всі» лишається навіть при порожній вітрині — це єдиний вхід на 2e.
                WTSectionAction("Всі", action: onOpenAllAchievements)
                    .accessibilityIdentifier("progress.allAchievements")
            }
            .padding(.bottom, 14)

            if model.achievementShowcase.isEmpty {
                Text("Перший запис води відкриє першу нагороду")
                    .font(WTFont.text(13, .bold))
                    .foregroundStyle(theme.textMuted)
                    .accessibilityIdentifier("progress.achievements.hint")
            } else {
                // Неповний другий ряд добивається по лівому краю — `LazyVGrid` так і робить.
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 14) {
                    ForEach(model.achievementShowcase) { item in
                        WTAchievementBadge(
                            emoji: item.emoji,
                            title: item.title,
                            isUnlocked: item.isUnlocked,
                            isNew: item.isNew,
                            fraction: item.fraction,
                            accessibilityValue: item.progressAccessibilityValue,
                            onTap: { model.selectAchievement(item) }
                        )
                        .accessibilityIdentifier("progress.achievements.badge.\(item.key)")
                    }
                }
            }
        }
    }
}
