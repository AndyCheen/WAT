import SwiftUI
import Core
import Persistence
import DesignSystem

public enum AppRoute: Hashable {
    case progress
    /// 3f з уже відкритим вікном «Шлях рівнів» — тост рівня з вибором чи 🎁 (SPEC-PRIZES §16.6).
    case levelRoad
    case achievements
    case prizes
    case stats
    /// «Календар» нових дизайнів (WAT-74): місяць кільцями й картка дня — замість шторки серії.
    case calendar
    /// Екран «Налаштування» (WAT-15).
    case settings
    /// «Кнопки порцій» з «Налаштувань» (WAT-45).
    case portionButtons
    /// Екран «Призи» з уже відкритою карткою — тап по порятунку серії веде в картку
    /// заморозки, бо заморожувати можна лише з неї (SPEC-NOTIFICATIONS §12.1).
    case prizeCard(String)
    /// Екран «Сповіщення» (§15.1).
    case notifications
    /// DEBUG: «План сповіщень» — заплановане з часами (§16.11).
    case notificationPlan
    /// Звіт-історія (§11.3). Кілька періодів — злите «Підсумки тижня й місяця» грає їх підряд.
    case report([ReportPeriod])
    /// DEBUG: усі віджети в системних розмірах — для e2e й перевірки без домашнього екрана (WAT-30).
    case widgetGallery
    /// «Знання» — бібліотека історій (SPEC-LEARN §3).
    case learn
    /// Одна історія — з бібліотеки чи контекстного входу; `slide` — `--start-screen learn:<id>:<слайд>`.
    case learnStory(String, slide: Int? = nil)
    /// DEBUG: «Режим розробника» з «Налаштувань» і його сторінки (WAT-68).
    case developer(DeveloperPage)

    /// Бібліотека й історії — щоб кнопка «Що з цим робити» прибирала їх зі стека (`RootView.navigate`).
    var isLearn: Bool {
        switch self {
        case .learn, .learnStory: return true
        default: return false
        }
    }
}

/// Вкладка нижньої панелі нових дизайнів (WAT-72, карта макетів `Design/Styles`). У поточному дизайні вкладок
/// немає: «Прогрес», «Статистика» й «Знання» — екрани стека.
enum AppTab: String, CaseIterable {
    case today, stats, progress, learn

    var icon: WTLineIconName {
        switch self {
        case .today: return .drop
        case .stats: return .chart
        case .progress: return .medal
        case .learn: return .book
        }
    }

    var title: String {
        switch self {
        case .today: return "Сьогодні"
        case .stats: return "Статистика"
        case .progress: return "Прогрес"
        case .learn: return "Знання"
        }
    }

    /// Маршрут, який у нових дизайнах — вкладка, а не екран стека.
    init?(route: AppRoute) {
        switch route {
        case .stats: self = .stats
        case .progress: self = .progress
        case .learn: self = .learn
        default: return nil
        }
    }
}

/// Кореневий екран: стек навігації 1a → 3f → 2e, 1a → 3f → «Призи», 1a → 4a (PLAN.md §8).
public struct RootView: View {
    @State private var services: AppServices
    @State private var path: [AppRoute] = []
    /// Обрана вкладка нижньої панелі — лише в нових дизайнах (`WTDesign.hasTabBar`).
    @State private var tab: AppTab = .today
    /// Вкладка відкрила вікно поверх себе — панель ховається (`WTTabBarHiddenKey`).
    @State private var tabBarHidden = false
    @State private var themeMode: ThemeMode
    @State private var hapticsEnabled: Bool
    /// Онбординг поверх усього (WAT-56): на першому запуску — сам, повторно — з «Налаштувань».
    @State private var onboarding: OnboardingModel?
    private let onboardingOnLaunch: OnboardingMode?

    /// - Parameter onboarding: відкрити онбординг одразу — перший запуск (`AppServices.shouldOpenOnboarding`)
    ///   чи прапорець `--start-screen onboarding` для e2e.
    public init(services: AppServices, initialRoute: AppRoute? = nil, onboarding: OnboardingMode? = nil) {
        _services = State(initialValue: services)
        _themeMode = State(initialValue: services.profile.themeMode)
        _hapticsEnabled = State(initialValue: services.profile.hapticsEnabled)
        let (tab, path) = Self.split(initialRoute.map { [$0] } ?? [], tabs: services.design.hasTabBar)
        _tab = State(initialValue: tab ?? .today)
        _path = State(initialValue: path)
        onboardingOnLaunch = onboarding
    }

    public var body: some View {
        WTThemedContainer(mode: themeMode, design: services.design, hapticsEnabled: hapticsEnabled) {
            NavigationStack(path: $path) {
                Group {
                    if services.design.hasTabBar { tabRoot } else { home }
                }
                .wtHideNavigationBar()
                .navigationDestination(for: AppRoute.self) { route in
                    destination(route).wtHideNavigationBar()
                }
            }
            // Зміна дизайну (WAT-70) — перебудова з нуля: статичні кольори й шрифти не відстежуються, тож інакше
            // старим лишилось би все, що не читає `wtTheme`. Стек `path` живе в `RootView` і переживає перебудову.
            .id(services.design)
            // Усередині контейнера: тема (`wtTheme`) діє лише на його вміст.
            .overlay {
                if let onboarding {
                    OnboardingScreen(model: onboarding)
                        .transition(.move(edge: .bottom))
                        .zIndex(1)
                }
            }
            // Над усім — і над стеком, і над шторками, і над онбордингом (поки він відкритий, вікно чекає).
            .overlay { celebrationOverlay }
        }
        .onAppear {
            if let mode = onboardingOnLaunch, onboarding == nil { openOnboarding(mode, animated: false) }
        }
        .onChange(of: onboarding == nil, initial: true) { _, closed in
            if closed { services.endCelebrationPause(.onboarding) } else { services.beginCelebrationPause(.onboarding) }
        }
        // Тап по сповіщенню, зокрема той, що запустив застосунок: `initial` — бо при холодному
        // старті маршрут з'являється раніше за перший кадр.
        .onChange(of: services.router.pendingPath, initial: true) {
            if let route = services.router.takePath() {
                let (next, rest) = Self.split(route, tabs: services.design.hasTabBar)
                if let next { tab = next } else if services.design.hasTabBar, route.isEmpty { tab = .today }
                path = rest
            }
        }
        // «Як риба у воді» (SPEC-ACHIEVEMENTS-CATALOG §4.10): кожен відкритий екран — раз назавжди.
        .onChange(of: path, initial: true) { recordScreen() }
        .onChange(of: tab) { recordScreen() }
        // Перемкнули дизайн у режимі розробника: «Режим розробника» лишається відкритим, а корінь стека — той, що
        // мав би бути в новому дизайні (вкладка «Сьогодні» чи головний без вкладок).
        .onChange(of: services.design) { tab = .today }
    }

    private func recordScreen() {
        let screen = path.isEmpty && services.design.hasTabBar ? Self.screen(forTab: tab) : Self.screen(for: path.last)
        if let screen { services.record(.screenOpened(screen)) }
    }

    // MARK: - Вкладки (WAT-72)

    private var home: some View {
        HomeScreen(
            services: services,
            onOpenSettings: { path.append(.settings) },
            onOpenProgress: { open(.progress) },
            onOpenLevelRoad: { path.append(.levelRoad) },
            onOpenStats: { open(.stats) },
            onOpenCalendar: { path.append(.calendar) },
            onOpenPrize: { path.append(.prizeCard($0)) },
            onOpenLearn: { story in
                if let story { path.append(.learnStory(story)) } else { open(.learn) }
            },
            // Поки відкритий онбординг, пропозиція графіка чекає — головний під ним не «чистий».
            isOnTop: { path.isEmpty && tab == .today && onboarding == nil },
            showsLearnButton: !services.design.hasTabBar
        )
    }

    /// Корінь стека в нових дизайнах: вкладка й нижня панель над нею. Екрани зі стека (досягнення, звіт,
    /// налаштування) лягають поверх — панелі на них немає, як у макетах.
    private var tabRoot: some View {
        ZStack {
            switch tab {
            case .today: home
            case .stats:
                StatsScreen(services: services, onBack: nil, onOpenReport: { path.append(.report($0)) },
                            onOpenCalendar: { path.append(.calendar) })
            case .progress:
                ProgressScreen(
                    services: services,
                    opensLevelRoad: false,
                    onBack: nil,
                    onOpenAllAchievements: { path.append(.achievements) },
                    onOpenAllPrizes: { path.append(.prizes) },
                    onOpenLearn: { path.append(.learnStory($0)) },
                    onOpenCalendar: { path.append(.calendar) }
                )
            case .learn:
                LearnScreen(services: services, onBack: nil, onOpen: { path.append(.learnStory($0)) })
            }
        }
        // Під панеллю — запас, щоб останній рядок прокрутки не ховався за нею. Поки панель схована, запасу немає:
        // вікна вкладки («Склянка», «Шлях рівнів») тримають кнопку дії біля низу екрана.
        .safeAreaPadding(.bottom, tabBarHidden ? 0 : WTTabBar.contentInset)
        .onPreferenceChange(WTTabBarHiddenKey.self) { tabBarHidden = $0 }
        .overlay(alignment: .bottom) {
            if !tabBarHidden { tabBar }
        }
    }

    private var tabBar: some View {
            WTTabBar(
                items: AppTab.allCases.map {
                    WTTabItem(id: $0.rawValue, icon: $0.icon, title: $0.title, hasNews: hasNews($0))
                },
                selection: tab.rawValue,
                onSelect: { id in
                    guard let next = AppTab(rawValue: id), next != tab else { return }
                    tab = next
                }
            )
            .padding(.bottom, WTTabBar.bottomOffset)
            .ignoresSafeArea(edges: .bottom)
            .transition(.opacity)
    }

    /// Крапка «нове» на вкладці — те, що в поточному дизайні горіло на книжці й на краплі рівня в шапці головного
    /// (WAT-73: у шапці «Сьогодні» нових дизайнів рівня немає). На відкритій вкладці не горить.
    private func hasNews(_ item: AppTab) -> Bool {
        guard item != tab else { return false }
        switch item {
        case .learn: return services.hasLearnNews
        case .progress: return services.gamification.hasUnseenAchievements
        case .today, .stats: return false
        }
    }

    /// Вкладка, якщо дизайн їх має, інакше — екран стека.
    private func open(_ route: AppRoute) {
        if services.design.hasTabBar, let next = AppTab(route: route) {
            path = []
            tab = next
        } else {
            path.append(route)
        }
    }

    /// Стек з маршрутів сповіщення, віджета чи `--start-screen`: у нових дизайнах перший маршрут-вкладка стає
    /// вкладкою, решта — стеком над нею (`progress` → вкладка «Прогрес», `[stats, report]` → «Статистика» і звіт).
    static func split(_ routes: [AppRoute], tabs: Bool) -> (AppTab?, [AppRoute]) {
        guard tabs, let first = routes.first, let tab = AppTab(route: first) else { return (nil, routes) }
        return (tab, Array(routes.dropFirst()))
    }

    private static func screen(forTab tab: AppTab) -> AppScreen {
        switch tab {
        case .today: return .home
        case .stats: return .stats
        case .progress: return .progress
        case .learn: return .learn
        }
    }

    // MARK: - Вікно відкриття (WAT-60)

    /// Вікно відкриття досягнень — над будь-яким екраном (SPEC-ACHIEVEMENTS §8). `id` — кожне вікно програє
    /// свою появу заново.
    @ViewBuilder
    private var celebrationOverlay: some View {
        if let celebration = services.celebration {
            WTCelebration(
                pages: celebration.pages,
                level: celebration.level,
                finishTitle: celebration.finishTitle,
                laterTitle: celebration.laterTitle,
                appearDelay: celebration.appearDelay,
                onFinish: { withAnimation(WTAnimation.fade) { services.dismissCelebration() } },
                onLater: { withAnimation(WTAnimation.fade) { services.dismissCelebration(later: true) } }
            )
            .id(celebration.id)
            .transition(.opacity)
            .zIndex(2)
        }
    }

    private static func screen(for route: AppRoute?) -> AppScreen? {
        switch route {
        case nil: return .home
        case .progress?: return .progress
        case .levelRoad?: return .levelRoad
        case .achievements?: return .achievements
        case .prizes?, .prizeCard?: return .prizes
        case .stats?, .calendar?: return .stats
        case .settings?: return .settings
        case .portionButtons?: return .portionButtons
        case .notifications?: return .notifications
        case .report?: return .report
        case .learn?, .learnStory?: return .learn
        case .notificationPlan?, .widgetGallery?, .developer?: return nil
        }
    }

    @ViewBuilder
    private func destination(_ route: AppRoute) -> some View {
        switch route {
        case .progress, .levelRoad:
            ProgressScreen(
                services: services,
                opensLevelRoad: route == .levelRoad,
                onBack: { path.removeLast() },
                onOpenAllAchievements: { path.append(.achievements) },
                onOpenAllPrizes: { path.append(.prizes) },
                onOpenLearn: { path.append(.learnStory($0)) },
                onOpenCalendar: { path.append(.calendar) }
            )
        case .achievements:
            AchievementsScreen(services: services, onBack: { path.removeLast() })
        case .prizes:
            PrizesScreen(services: services, onBack: { path.removeLast() }, onOpenLearn: { path.append(.learnStory($0)) })
        case .stats:
            StatsScreen(services: services, onBack: { path.removeLast() }, onOpenReport: { path.append(.report($0)) },
                        onOpenCalendar: { path.append(.calendar) })
        case .calendar:
            CalendarScreen(services: services, onBack: { path.removeLast() },
                           onOpenLearn: { path.append(.learnStory("app.streak")) })
        case .prizeCard(let key):
            PrizesScreen(services: services, onBack: { path.removeLast() }, focusKey: key,
                         onOpenLearn: { path.append(.learnStory($0)) })
        case .settings:
            SettingsScreen(
                services: services,
                themeMode: $themeMode,
                hapticsEnabled: $hapticsEnabled,
                onBack: { path.removeLast() },
                onOpenNotifications: { path.append(.notifications) },
                onOpenPortionButtons: { path.append(.portionButtons) },
                onOpenLearn: { path.append(.learnStory($0)) },
                onOpenOnboarding: { openOnboarding(.revisit) },
                onOpenDeveloper: { path.append(.developer(.hub)) }
            )
        case .portionButtons:
            PortionButtonsScreen(services: services, onBack: { path.removeLast() })
        case .notifications:
            NotificationsScreen(
                services: services,
                onBack: { path.removeLast() },
                onOpenPlan: { path.append(.notificationPlan) }
            )
        case .notificationPlan:
            NotificationPlanScreen(services: services, onBack: { path.removeLast() })
        case .report(let periods):
            ReportScreen(services: services, periods: periods, onClose: { path.removeLast() })
        case .widgetGallery:
            WidgetGalleryScreen(services: services, onBack: { path.removeLast() })
        case .learn:
            LearnScreen(services: services, onBack: { path.removeLast() }, onOpen: { path.append(.learnStory($0)) })
        case let .learnStory(id, slide):
            LearnStoryScreen(services: services, storyId: id, startSlide: slide, onClose: { path.removeLast() },
                             onNavigate: navigate)
        case .developer(let page):
            developer(page)
        }
    }

    @ViewBuilder
    private func developer(_ page: DeveloperPage) -> some View {
        switch page {
        case .hub:
            DeveloperScreen(services: services, onBack: { path.removeLast() }, onOpen: { path.append($0) },
                            onOpenOnboarding: { openOnboarding(.firstRun) })
        case .day:
            DeveloperDayScreen(services: services, onBack: { path.removeLast() })
        case .achievements:
            DeveloperAchievementsScreen(services: services, onBack: { path.removeLast() })
        case .quests:
            DeveloperQuestsScreen(services: services, onBack: { path.removeLast() })
        }
    }

    // MARK: - Онбординг

    private func openOnboarding(_ mode: OnboardingMode, animated: Bool = true) {
        let model = OnboardingModel(services: services, mode: mode) { exit in closeOnboarding(exit) }
        if animated {
            withAnimation(WTAnimation.sheet) { onboarding = model }
        } else {
            onboarding = model
        }
    }

    /// «Як користуватися» на фініші веде в історію «Перші кроки» (SPEC-LEARN §3.2) — уже під закритим онбордингом.
    private func closeOnboarding(_ exit: OnboardingModel.Exit) {
        withAnimation(WTAnimation.sheet) { onboarding = nil }
        if exit == .learn { path.append(.learnStory(Self.firstStepsStory)) }
    }

    static let firstStepsStory = "app.start"

    /// «Що з цим робити» в історії «Знань»: історія дочитана, тож «назад» з екрана дії веде не в неї, а туди,
    /// звідки людина прийшла в «Знання».
    private func navigate(_ destination: LearnDestination) {
        while path.last?.isLearn == true { path.removeLast() }
        let route: AppRoute?
        switch destination {
        case .home:
            path = []
            tab = .today
            route = nil
        case .customAmount:
            path = []
            tab = .today
            services.router.open(.customAmount(ml: services.hydration.customAmountStart()))
            route = nil
        case .stats:
            // У нових дизайнах «Статистика» — вкладка: історію закрили вище, лишається перемкнути.
            if services.design.hasTabBar {
                path = []
                tab = .stats
                return
            }
            route = .stats
        case .settings: route = .settings
        case .portionButtons: route = .portionButtons
        case .notifications: route = .notifications
        case .levelRoad: route = .levelRoad
        case .prizes: route = .prizes
        case .story(let id): route = .learnStory(id)
        }
        // Прийшли зі «Шляху рівнів» чи «Призів» — повернутися туди, а не відкрити вдруге.
        if let route, path.last != route { path.append(route) }
    }
}
