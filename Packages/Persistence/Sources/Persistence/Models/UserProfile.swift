import Foundation
import SwiftData
import Core

/// Єдиний рядок з налаштуваннями користувача.
@Model
public final class UserProfile {
    public var createdAt: Date = Date()
    public var genderRaw: Int = Gender.unspecified.rawValue
    public var birthYear: Int?
    public var weightKg: Double?
    public var activityRaw: Int = ActivityLevel.medium.rawValue
    public var climateRaw: Int = ClimateLevel.moderate.rawValue
    public var volumeUnitRaw: Int = 0
    public var massUnitRaw: Int = 0
    public var themeModeRaw: Int = ThemeMode.system.rawValue
    /// `TimeFormat` (WAT-56): 24 чи 12 годин. Поруч з одиницями об'єму й ваги — це та сама «система вимірювання».
    public var timeFormatRaw: Int = TimeFormat.hours24.rawValue
    /// `BodyCondition` — надбавка до норми; має сенс лише при `gender == .female` (SPEC-ONBOARDING §3.1).
    public var bodyConditionRaw: Int = BodyCondition.none.rawValue
    /// `OnboardingState`. Замінив `onboardingCompleted`, який ніде не виставлявся: пропущений онбординг
    /// теж не має відкриватися сам, але й пройденим не є.
    public var onboardingStateRaw: Int = OnboardingState.notShown.rawValue
    public var hapticsEnabled: Bool = true
    public var soundEnabled: Bool = true
    /// Головний вимикач сповіщень (SPEC-NOTIFICATIONS §15.1).
    public var notificationsEnabled: Bool = true
    public var localeIdentifier: String = "uk"

    // Режим дня — у профілі, а не в налаштуваннях сповіщень: з нього ж рахується крива
    // темпу, і згодом його питатиме онбординг (SPEC-NOTIFICATIONS §15.1, §21).
    // Хвилини від 00:00; відбій не пізніше 24:00 — доба застосунку закінчується опівночі (§16.6).
    public var wakeMinutes: Int = 8 * 60
    public var sleepMinutes: Int = 22 * 60
    public var weekendScheduleEnabled: Bool = false
    public var weekendWakeMinutes: Int = 9 * 60
    public var weekendSleepMinutes: Int = 23 * 60
    /// «Моя склянка» — об'єм для дії «+склянка» й ранкової склянки (§7.1, п. 5).
    public var glassMl: Int = 250
    /// Чи вже відповіли на «Скільки в твоїй склянці?» (§7.1, п. 5): вікно «Склянка» питає
    /// один раз. Зміна склянки на екрані «Сповіщення» — теж відповідь.
    public var glassConfirmed: Bool = false
    /// Останній об'єм, доданий через шторку «Інше» (WAT-45): з нього вона й відкривається —
    /// нестандартні порції в людей зазвичай ті самі. `nil` — шторкою ще не користувались.
    public var lastCustomAmountMl: Int?
    /// Обраний чип порції на головному нових дизайнів (WAT-73): позиція серед кнопок головного, а не обʼєм — дублі
    /// кнопок дозволені (WAT-45). `nil` — ще не обирали.
    public var selectedPortionIndex: Int?

    /// «Ритм дня» (WAT-42, SPEC-NOTIFICATIONS §28): вимкнено — режим «просто норма за день», без цілей
    /// частин доби в чекпоінтах, XP, завданнях, звітах і на головному. Тут, а не в `NotificationSettings`:
    /// перемикач стосується гри й звітів, а не лише сповіщень.
    public var dayRhythmEnabled: Bool = true

    // Пропозиція змінити графік (WAT-41, SPEC-NOTIFICATIONS §27): коли вікно показали востаннє, чим
    // закінчилось і наскільки великий був зсув — для правила «Ні — не питати 60 днів, якщо зсув не виріс».
    // Показ одразу пишеться як «закрили без відповіді»: застосунок могли вбити з відкритим вікном.
    public var scheduleOfferShownAt: Date?
    public var scheduleOfferOutcomeRaw: Int = ScheduleOfferOutcome.none.rawValue
    public var scheduleOfferShiftMinutes: Int = 0

    /// Відкрите раніше — відсвятковане (WAT-60, SPEC-ACHIEVEMENTS §8.5): ставить `AppServices.bootstrap()` на першому
    /// запуску версії з вікном відкриття, інакше оновлення показало б вікно на десятки сторінок.
    public var celebrationsSince: Date?
    /// Найвищий рівень, який уже святкували тостом чи рядком у вікні: рівень, знятий відкатом порції й досягнутий
    /// знову, удруге не святкується.
    public var highestCelebratedLevel: Int = 0

    /// «Несподівані завдання» на екрані «Сповіщення» (SPEC-QUESTS §9.5): 0 — вимкнено, 1 чи 2 на тиждень. Тут, а не в
    /// `NotificationSettings`: несподіване живе й без сповіщень — на головному й у віджеті.
    public var surpriseQuestsPerWeek: Int = 2

    public init(createdAt: Date = Date()) {
        self.createdAt = createdAt
    }

    public var gender: Gender {
        get { Gender(rawValue: genderRaw) ?? .unspecified }
        set { genderRaw = newValue.rawValue }
    }

    public var activity: ActivityLevel {
        get { ActivityLevel(rawValue: activityRaw) ?? .medium }
        set { activityRaw = newValue.rawValue }
    }

    public var massUnit: MassUnit {
        get { MassUnit(rawValue: massUnitRaw) ?? .kilograms }
        set { massUnitRaw = newValue.rawValue }
    }

    public var timeFormat: TimeFormat {
        get { TimeFormat(rawValue: timeFormatRaw) ?? .hours24 }
        set { timeFormatRaw = newValue.rawValue }
    }

    public var bodyCondition: BodyCondition {
        get { BodyCondition(rawValue: bodyConditionRaw) ?? .none }
        set { bodyConditionRaw = newValue.rawValue }
    }

    public var onboardingState: OnboardingState {
        get { OnboardingState(rawValue: onboardingStateRaw) ?? .notShown }
        set { onboardingStateRaw = newValue.rawValue }
    }

    public var climate: ClimateLevel {
        get { ClimateLevel(rawValue: climateRaw) ?? .moderate }
        set { climateRaw = newValue.rawValue }
    }

    /// Система об'єму (WAT-46). Змінювати — через `HydrationService.setVolumeUnit(_:)`: він же
    /// переводить кнопки порцій на сітку нової системи.
    public var volumeUnit: VolumeUnit {
        get { VolumeUnit(rawValue: volumeUnitRaw) ?? .milliliters }
        set { volumeUnitRaw = newValue.rawValue }
    }

    public var themeMode: ThemeMode {
        get { ThemeMode(rawValue: themeModeRaw) ?? .system }
        set { themeModeRaw = newValue.rawValue }
    }

    public var scheduleOfferOutcome: ScheduleOfferOutcome {
        get { ScheduleOfferOutcome(rawValue: scheduleOfferOutcomeRaw) ?? .none }
        set { scheduleOfferOutcomeRaw = newValue.rawValue }
    }

    /// Розклад тижня одним значенням — для пропозиції графіка й її застосування.
    public var weekSchedule: WeekSchedule {
        get {
            WeekSchedule(
                weekday: DaySchedule(wakeMinutes: wakeMinutes, sleepMinutes: sleepMinutes),
                weekendEnabled: weekendScheduleEnabled,
                weekend: DaySchedule(wakeMinutes: weekendWakeMinutes, sleepMinutes: weekendSleepMinutes)
            )
        }
        set {
            wakeMinutes = newValue.weekday.wakeMinutes
            sleepMinutes = newValue.weekday.sleepMinutes
            weekendScheduleEnabled = newValue.weekendEnabled
            weekendWakeMinutes = newValue.weekend.wakeMinutes
            weekendSleepMinutes = newValue.weekend.sleepMinutes
        }
    }

    /// Розклад дня: у суботу й неділю — окремий, якщо його увімкнено.
    public func schedule(isWeekend: Bool) -> DaySchedule {
        weekSchedule.schedule(isWeekend: isWeekend)
    }

    /// Розклад конкретного дня: знімок із запису дня, а для днів без нього — поточний профіль.
    /// Єдиний шлях для XP частин доби, звіту й графіків, інакше вони розійдуться на старих днях.
    public func schedule(for log: DayLog?, isWeekend: Bool) -> DaySchedule {
        log?.scheduleSnapshot ?? schedule(isWeekend: isWeekend)
    }

    public static let glassRange = 100...500
    public static let glassStep = 25
}
