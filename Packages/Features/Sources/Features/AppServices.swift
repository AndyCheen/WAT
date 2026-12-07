import Foundation
import SwiftData
import Core
import Persistence
import Metrics
import Hydration
import Gamification
import Insights
import Notifications
import Widgets
import DesignSystem

/// Композиційний корінь: збирає репозиторії та сервіси й тримає їх разом.
/// Застосунок-таргет лишається тонким — уся збірка тут.
@MainActor
@Observable
public final class AppServices {
    public let container: ModelContainer
    public let clock: Clock
    public let calendar: CalendarService

    public let profiles: ProfileRepository
    public let dayLogs: DayLogRepository
    public let metrics: MetricsService
    public let hydration: HydrationService
    public let gamification: GamificationService
    public let insights: InsightsService
    public let notifications: NotificationService
    /// Прогрес читання «Знань» (SPEC-LEARN §6).
    public let learn: LearnStore
    /// Куди веде тап по сповіщенню — читають `RootView` і `HomeScreen`.
    public let router = AppRouter()

    /// Змінюється, коли дані застаріли не через дію на екрані: повернення з фону, нова доба,
    /// зміна поясу, дія зі сповіщення у фоні. Екрани слухають його й перечитують знімки —
    /// власні дії вони й так перечитують самі, з анімацією.
    public internal(set) var epoch: Int = 0

    /// Відкриття застосунку — холодний старт чи повернення з фону. На відміну від `epoch`, не змінюється
    /// від півночі чи дії зі сповіщення у фоні: пропозиція графіка (WAT-41) — лише на відкритті.
    public private(set) var activation: Int = 0

    /// Вікно відкриття досягнень (WAT-60, SPEC-ACHIEVEMENTS §8): показує `RootView` поверх усього. Ставить і
    /// знімає `AppServices+Achievements` — `presentCelebrations` / `dismissCelebration`.
    public internal(set) var celebration: Celebration?
    /// Що зараз не можна перекривати вікном: онбординг, шторка, звіт, історія «Знань»… (§8.5).
    @ObservationIgnored var celebrationPauses: Set<CelebrationPause> = []
    /// Показ, що чекає кінця паузи, — з контекстом і рівнем дії, яка його попросила.
    @ObservationIgnored var deferredCelebration: (context: Celebration.Context, level: Int?)?

    /// Дизайн застосунку (WAT-70) — вибір режиму розробника. `RootView` перебудовує на зміну все дерево, знімок
    /// віджетів несе його в розширення. Міняє лише `setDesign(_:)`.
    public internal(set) var design: WTDesign = DeveloperSettings.design

    /// Застосунок на екрані. Порція з дії сповіщення, поки його немає, — «поза застосунком»:
    /// розблокування від неї ніхто не побачить, тож потрібне відлуння (SPEC-NOTIFICATIONS §12.1).
    public private(set) var isForeground = false

    /// День останнього повного перерахунку гейміфікації — щоб не ганяти його на кожне
    /// повернення з фону, а лише коли настала нова доба.
    private var lastRefreshedDay: DayKey?

    /// Куди писати знімок для віджетів і хто перезавантажує таймлайни (WAT-30). За замовчуванням — нікуди:
    /// App Group і WidgetKit передає лише застосунок, у тестах — тимчасовий файл.
    @ObservationIgnored let widgetStore: WidgetSnapshotStore
    @ObservationIgnored let widgetReloader: (any WidgetReloading)?
    /// Розгорнутий вибір «Інше» у віджетах (`WidgetCustomPicker`): у застосунку — лише щоб порція його згорнула
    /// й DEBUG-галерея його показала.
    @ObservationIgnored let widgetPicker: WidgetCustomPicker
    /// Останній опублікований знімок: без змін таймлайни не перезавантажуються, а «Запас води» тягнеться
    /// від нього без стрибків (`HydrationReserve.make`).
    @ObservationIgnored var publishedWidgetSnapshot: WidgetSnapshot?
    /// Порція з віджета, яку ще можна скасувати (SPEC-WIDGETS §4.1).
    @ObservationIgnored var lastWidgetAction: WidgetSnapshot.LastAction?
    /// Скільки дій з віджета ще не дійшли до кінця хвоста: поки не нуль, новий знімок пишеться, а таймлайни
    /// чекають (`AppServices.perform(_:)`).
    @ObservationIgnored var widgetReloadHolds = 0
    /// Знімок змінився, а таймлайни ще не перезавантажено.
    @ObservationIgnored var widgetReloadPending = false

    /// `notificationCenter` за замовчуванням — у пам'яті: справжній `UNUserNotificationCenter`
    /// у процесі SPM-тестів падає, тож його передає лише застосунок.
    /// - Parameter xpRules: баланс XP — застосунок збирає його з `Config/Balance.xcconfig` (SPEC-PRIZES §16.13).
    /// - Parameter widgetStore: знімок для віджетів — застосунок передає файл у App Group (SPEC-WIDGETS §9.1).
    public init(
        container: ModelContainer,
        clock: Clock = SystemClock(),
        notificationCenter: NotificationCenterProtocol? = nil,
        bubbleSoundAvailable: Bool = false,
        xpRules: XPRules = .default,
        widgetStore: WidgetSnapshotStore = WidgetSnapshotStore(url: nil),
        widgetReloader: (any WidgetReloading)? = nil,
        widgetPicker: WidgetCustomPicker? = nil
    ) {
        self.container = container
        self.widgetStore = widgetStore
        self.widgetReloader = widgetReloader
        // Свій набір налаштувань на екземпляр: стан вибору з одного тесту не має протікати в інший.
        self.widgetPicker = widgetPicker ?? WidgetCustomPicker(defaults: UserDefaults(suiteName: UUID().uuidString) ?? .standard)
        self.clock = clock
        let context = container.mainContext
        let calendar = CalendarService(clock: clock)
        self.calendar = calendar

        let profiles = ProfileRepository(context: context)
        let dayLogs = DayLogRepository(context: context)
        let metrics = MetricsService(store: MetricStore(context: context), calendar: calendar)

        self.profiles = profiles
        self.dayLogs = dayLogs
        self.metrics = metrics
        self.learn = LearnStore(context: context)
        self.hydration = HydrationService(
            dayLogs: dayLogs, profiles: profiles, metrics: metrics, calendar: calendar
        )
        self.gamification = GamificationService(
            store: GamificationStore(context: context), dayLogs: dayLogs,
            profiles: profiles, metrics: metrics, calendar: calendar, rules: xpRules
        )
        self.insights = InsightsService(
            dayLogs: dayLogs, profiles: profiles, metrics: metrics, calendar: calendar
        )
        self.notifications = NotificationService(
            store: NotificationStore(context: context), profiles: profiles, metrics: metrics,
            calendar: calendar, center: notificationCenter ?? InMemoryNotificationCenter(),
            bubbleSoundAvailable: bubbleSoundAvailable
        )
        // Досягнення «Увімкни сповіщення» рахуються, лише коли система дозволила (SPEC-ACHIEVEMENTS-CATALOG §4.4).
        let notifications = self.notifications
        gamification.notificationsAuthorized = { notifications.authorization == .authorized }
        // «Норма без нагадувань» — лише тим, кому нагадування справді приходять (SPEC-QUESTS §3.1).
        gamification.remindersActive = {
            notifications.authorization == .authorized && profiles.profile().notificationsEnabled
                && notifications.settings.remindersEnabled
        }
        // Несподівані (SPEC-QUESTS §6.2–6.3): сигнали з `Insights` і тихі періоди — звідси, бо `Gamification` не бачить
        // ні того, ні іншого. Без кешу: пікер кличе їх лише раз на день — у першу дію, коли видає щоденні.
        let insights = self.insights
        gamification.surpriseSignals = {
            let yesterday = calendar.dayKey(offsetDays: -1, from: calendar.today)
            return SurpriseSignals(
                weakPartKey: insights.weakDayPart(days: calendar.recentDays(14, endingAt: yesterday))?.key,
                weakWeekday: insights.weakWeekday(days: calendar.recentDays(ReportRules.weakWeekdayDays,
                                                                            endingAt: yesterday))?.index
            )
        }
        gamification.quietMinutes = { day in
            notifications.preferences().quietWindows.flatMap { $0.minutes(onWeekday: day.weekdayIndex) }
        }
    }

    /// Перший запуск: профіль, норма, пресети, підписка гейміфікації й сповіщень.
    /// Системного запиту дозволу тут немає — запит без контексту найчастіше відхиляють (§16.5).
    public func bootstrap() {
        // До першої в'юшки: статичні кольори й шрифти (`WTColor`, `WTFont`) читають дизайн звідси.
        WTDesign.active = design
        _ = profiles.profile()
        if profiles.goalRevisions().isEmpty {
            profiles.setGoal(2000, source: .onboarding, effectiveFrom: calendar.today, at: calendar.now)
        }
        PresetPlace.allCases.forEach { _ = profiles.quickAddPresets($0) }
        // Перший запуск версії з вікном відкриття: усе відкрите раніше — відсвятковане (SPEC-ACHIEVEMENTS §8.5).
        // До стартового перерахунку: відкрите ним з історії (нові умови) — вже після цієї дати й отримає одне вікно.
        let isFirstCelebrationRun = profile.celebrationsSince == nil
        if isFirstCelebrationRun {
            profile.celebrationsSince = calendar.now
            profiles.save()
        }
        gamification.bootstrap()
        if isFirstCelebrationRun {
            profile.highestCelebratedLevel = gamification.levelProgress().level
            profiles.save()
        }
        presentCelebrations(context: .whileAway)
        notifications.bootstrap()
        notifications.contextProvider = { [unowned self] in self.makeNotificationContext() }
        publishedWidgetSnapshot = widgetStore.read()
        notifications.onRescheduled = { [unowned self] plan in self.publishWidgetSnapshot(plan: plan) }
        lastRefreshedDay = calendar.today
        metrics.record(MetricEvent(name: .appOpened, value: 1, occurredAt: calendar.now))
        touch()
    }

    /// Дія користувача завершена (порція, undo, норма, налаштування, приз) — один раз на дію,
    /// як і `metrics.commit()`. Перепланування сповіщень іде асинхронно, після дії (§16.3).
    public func touch() {
        if isForeground { notifications.recordInteraction(at: calendar.now) }
        notifications.setNeedsReschedule()
    }

    /// Застосунок повернувся з фону (`scenePhase == .active`).
    ///
    /// Без цього застосунок, лишений відкритим на ніч, показував учорашній день: доба
    /// перераховувалась лише після дії користувача. Відкриття застосунку ще й обнуляє
    /// лічильник проігнорованих нагадувань (SPEC-NOTIFICATIONS §6.2, «Скидання»).
    public func handleBecameActive() {
        isForeground = true
        activation &+= 1
        refreshIfNewDay()
        notifications.recordInteraction(at: calendar.now)
        epoch &+= 1
        notifications.setNeedsReschedule()
        // Порції з віджета, сповіщення й «Команд», завершений учорашній день — «Поки тебе не було» (§8.5).
        presentCelebrations(context: .whileAway)
    }

    /// Застосунок іде у фон — план має бути актуальним до того, як iOS його призупинить:
    /// відкладене перепланування після останньої порції інакше не встигло б.
    public func handleEnteredBackground() async {
        isForeground = false
        await notifications.rescheduleNow()
    }

    /// Північ, зміна поясу чи системного часу, поки застосунок відкритий.
    public func handleTimeChange() {
        refreshIfNewDay()
        epoch &+= 1
        notifications.setNeedsReschedule()
        presentCelebrations(context: .whileAway)
    }

    /// Нова доба — нові щоденні завдання й перерахована серія. Свій `commit()`: це окрема
    /// подія, не частина дії користувача.
    private func refreshIfNewDay() {
        let today = calendar.today
        guard today != lastRefreshedDay else { return }
        lastRefreshedDay = today
        // Нова доба завершила вчорашній день: «В яблучко», «Влучність», «Рівна крива» — вікном на відкритті.
        gamification.refresh(at: calendar.now)
        metrics.commit()
    }

    public var profile: UserProfile { profiles.profile() }
}
