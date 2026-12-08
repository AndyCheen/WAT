import Foundation
import Core
import Persistence
import Metrics

/// Облік випитого: додавання й видалення порцій, перерахунок дня, публікація метрик.
///
/// Сервіс нічого не знає про XP, завдання чи досягнення — вони підписані на `MetricsService`.
@MainActor
public final class HydrationService {
    private let dayLogs: DayLogRepositoryProtocol
    private let profiles: ProfileRepositoryProtocol
    private let metrics: MetricsService
    private let calendar: CalendarService

    public init(
        dayLogs: DayLogRepositoryProtocol,
        profiles: ProfileRepositoryProtocol,
        metrics: MetricsService,
        calendar: CalendarService
    ) {
        self.dayLogs = dayLogs
        self.profiles = profiles
        self.metrics = metrics
        self.calendar = calendar
    }

    // MARK: - Читання

    public func snapshot(for day: DayKey) -> DaySnapshot {
        let goal = profiles.currentGoalMl(on: day)
        guard let log = dayLogs.existingDayLog(for: day) else {
            return .empty(dayKey: day, goalMl: goal)
        }
        return Self.snapshot(from: log)
    }

    public func todaySnapshot() -> DaySnapshot { snapshot(for: calendar.today) }

    /// Перший день, у який норму було закрито. `nil`, якщо такого ще не було.
    ///
    /// Якір для рядка крапок на головному (WAT-11). Саме перший **закритий** день,
    /// а не перший день з даними: інакше в того, хто в перший день пив, але норми не
    /// добрав, серія починалася б з порожньої крапки.
    public func firstGoalMetDay() -> DayKey? { dayLogs.firstGoalMetDayKey() }

    /// Час порції — у форматі людини (WAT-58): «07:30» / «7:30 дп».
    public func intakes(for day: DayKey) -> [IntakeSnapshot] {
        let format = profile.timeFormat
        return dayLogs.activeIntakes(for: day).map { intake in
            IntakeSnapshot(
                id: intake.id,
                amountMl: intake.amountMl,
                createdAt: intake.createdAt,
                timeLabel: format.clock(calendar.minuteOfDay(intake.createdAt))
            )
        }
    }

    // MARK: - Додавання

    /// Додає порцію в поточну добу. «Заднім числом» додавати не можна (ТЗ §4.1).
    @discardableResult
    public func addIntake(amountMl: Int, source: IntakeSource = .app, at date: Date? = nil) -> IntakeResult? {
        let now = date ?? calendar.now
        guard Intake.isValid(amountMl) else {
            AppLog.hydration.error("Недопустимий обʼєм порції: \(amountMl)")
            return nil
        }

        let day = calendar.dayKey(for: now)
        let goal = profiles.currentGoalMl(on: day)
        let log = dayLogs.dayLog(for: day, goalMl: goal, timeZoneId: calendar.calendar.timeZone.identifier)
        // Норму могли змінити протягом дня — поточний день підлаштовується (ТЗ §14).
        log.goalMlSnapshot = goal
        log.scheduleSnapshot = todaySchedule(day)

        let wasGoalMet = log.goalMet
        let intake = Intake(amountMl: amountMl, createdAt: now, source: source)
        dayLogs.insert(intake, into: log)
        recompute(log)
        dayLogs.save()

        publishIntakeMetrics(intake: intake, at: now)
        let goalJustReached = !wasGoalMet && log.goalMet
        if goalJustReached {
            publishGoalMet(day: day, at: now, pct: log.completionPct)
        }
        metrics.commit()

        return IntakeResult(
            intakeId: intake.id,
            day: Self.snapshot(from: log),
            goalJustReached: goalJustReached,
            cappedAmountMl: log.isCapped ? log.totalMl - log.capMl : 0
        )
    }

    // MARK: - Видалення (undo)

    /// Мʼяке видалення порції з повним відкотом усіх похідних метрик.
    @discardableResult
    public func removeIntake(id: UUID, at date: Date? = nil) -> DaySnapshot? {
        let now = date ?? calendar.now
        guard let intake = dayLogs.intake(id: id), !intake.isDeleted, let log = intake.dayLog else { return nil }

        intake.deletedAt = now
        recompute(log)
        dayLogs.save()

        metrics.revert(sourceRef: intake.id, at: now)
        metrics.record(
            MetricEvent(name: .intakeRemoved, value: Double(intake.amountMl), occurredAt: now)
        )

        // Якщо після видалення норма дня більше не виконана — знімаємо і подію «ціль дня».
        let day = DayKey(rawValue: log.dayKey)
        if !log.goalMet {
            metrics.revert(sourceRef: Self.goalMetRef(day), at: now)
        }
        metrics.commit()

        return Self.snapshot(from: log)
    }

    /// Повертає раніше зняту порцію разом з усіма похідними нарахуваннями.
    ///
    /// Дзеркало `removeIntake`. Події публікуються **тим самим кодом**, що й при
    /// додаванні, тому XP, квести й досягнення відновлюються без окремої гілки
    /// в гейміфікації. Ідемпотентність `MetricsService` цьому не заважає: перевірка
    /// дублікатів дивиться лише на невідкочені події, а всі вони позначені `revertedAt`.
    @discardableResult
    public func restoreIntake(id: UUID, at date: Date? = nil) -> DaySnapshot? {
        let now = date ?? calendar.now
        guard let intake = dayLogs.intake(id: id), intake.isDeleted, let log = intake.dayLog else { return nil }

        let wasGoalMet = log.goalMet
        intake.deletedAt = nil
        recompute(log)
        dayLogs.save()

        // Час — оригінальний, а не поточний: інакше порція переїхала б в іншу частину
        // доби, а після опівночі — ще й в інший день.
        publishIntakeMetrics(intake: intake, at: intake.createdAt)
        if !wasGoalMet, log.goalMet {
            publishGoalMet(day: DayKey(rawValue: log.dayKey), at: intake.createdAt, pct: log.completionPct)
        }
        metrics.record(
            MetricEvent(name: .intakeRestored, value: Double(intake.amountMl), occurredAt: now)
        )
        metrics.commit()

        return Self.snapshot(from: log)
    }

    // MARK: - Норма

    public func currentGoal(on day: DayKey? = nil) -> Int {
        profiles.currentGoalMl(on: day ?? calendar.today)
    }

    /// Крок норми на екрані «Налаштування»: 100 мл або 4 унц. (`VolumeSteps.goal`).
    @discardableResult
    public func stepGoal(up: Bool) -> DaySnapshot {
        let unit = profile.volumeUnit
        return setGoal(unit.stepped(currentGoal(), up: up, grid: VolumeSteps.goal(unit)))
    }

    /// Встановлює нову норму з поточного дня і підлаштовує сьогоднішній день.
    @discardableResult
    public func setGoal(_ ml: Int, source: GoalSource = .manual, at date: Date? = nil) -> DaySnapshot {
        let now = date ?? calendar.now
        let day = calendar.dayKey(for: now)
        profiles.setGoal(ml, source: source, effectiveFrom: day, at: now)

        let goal = profiles.currentGoalMl(on: day)
        if let log = dayLogs.existingDayLog(for: day) {
            log.goalMlSnapshot = goal
            recompute(log)
            dayLogs.save()
            return Self.snapshot(from: log)
        }
        return .empty(dayKey: day, goalMl: goal)
    }

    /// Норма одного дня, зокрема минулого, — лише режим розробника (WAT-68): серія, звіти й завдання на дні з іншою
    /// нормою. Ревізія на сам день і, якщо наступний уже настав і власної ревізії не має, — ревізія з колишньою нормою
    /// на наступний: інакше нова норма потекла б на всі дні до сьогодні. Норму закрито чи знято — так само подія
    /// `day.goalMet` чи її відкат, як від порції.
    @discardableResult
    public func setGoal(_ ml: Int, on day: DayKey, at date: Date? = nil) -> DaySnapshot {
        let now = date ?? calendar.now
        let next = calendar.dayKey(offsetDays: 1, from: day)
        if next <= calendar.dayKey(for: now),
           !profiles.goalRevisions().contains(where: { $0.effectiveFromKey == next.rawValue }) {
            profiles.setGoal(profiles.currentGoalMl(on: next), source: .manual, effectiveFrom: next, at: now)
        }
        profiles.setGoal(ml, source: .manual, effectiveFrom: day, at: now)

        let goal = profiles.currentGoalMl(on: day)
        guard let log = dayLogs.existingDayLog(for: day) else { return .empty(dayKey: day, goalMl: goal) }
        let wasGoalMet = log.goalMet
        log.goalMlSnapshot = goal
        recompute(log)
        dayLogs.save()
        if log.goalMet != wasGoalMet {
            if log.goalMet {
                publishGoalMet(day: day, at: log.lastIntakeAt ?? now, pct: log.completionPct)
            } else {
                metrics.revert(sourceRef: Self.goalMetRef(day), at: now)
            }
            metrics.commit()
        }
        return Self.snapshot(from: log)
    }

    // MARK: - Розклад дня

    /// Записує поточний підйом і відбій у запис сьогоднішнього дня — після зміни розкладу.
    /// Минулі дні не чіпаються, як і з нормою: їхні цілі частин доби вже оцінені й з XP (WAT-39).
    public func scheduleDidChange(at date: Date? = nil) {
        let day = calendar.dayKey(for: date ?? calendar.now)
        guard let log = dayLogs.existingDayLog(for: day) else { return }
        log.scheduleSnapshot = todaySchedule(day)
        dayLogs.save()
    }

    /// Розклад дня зі знімка в записі дня, а без запису — з профілю: той самий шлях, що в XP
    /// частин доби, інакше рядок на головному розійшовся б із нарахованим XP (WAT-40).
    public func schedule(for day: DayKey) -> DaySchedule {
        profile.schedule(for: dayLogs.existingDayLog(for: day), isWeekend: calendar.isWeekend(day))
    }

    private func todaySchedule(_ day: DayKey) -> DaySchedule {
        profile.schedule(isWeekend: calendar.isWeekend(day))
    }

    /// Живий об'єкт SwiftData, як у `GamificationService`: зайва вибірка на кожну порцію
    /// коштувала б на шляху, який міряє `PerformanceTests`.
    private lazy var profile: UserProfile = profiles.profile()

    public func calculateGoal(inputs: GoalInputs, formula: GoalFormula = GoalFormulaRegistry.current) -> Int {
        formula.dailyGoalMl(for: inputs, currentYear: calendar.calendar.component(.year, from: calendar.now))
    }

    // MARK: - Пресети

    public func quickAddAmounts(_ place: PresetPlace = .home) -> [Int] {
        profiles.quickAddPresets(place).filter(\.enabled).sorted { $0.order < $1.order }.map(\.amountMl)
    }

    /// Крок кнопки на екрані «Кнопки порцій» (WAT-45). Повертає нові значення місця.
    @discardableResult
    public func stepPreset(_ place: PresetPlace, at index: Int, up: Bool) -> [Int] {
        let presets = profiles.quickAddPresets(place).sorted { $0.order < $1.order }
        guard presets.indices.contains(index) else { return presets.map(\.amountMl) }
        // Дублі дозволені: перескок зайнятого значення виглядав як баг і заважав переставляти кнопки.
        let next = PresetRules.stepped(presets[index].amountMl, up: up, unit: profile.volumeUnit)
        if next != presets[index].amountMl { profiles.updatePreset(presets[index], amountMl: next) }
        return quickAddAmounts(place)
    }

    public func resetPresets(_ place: PresetPlace) {
        profiles.resetPresets(place)
    }

    // MARK: - Обрана порція (WAT-73)

    /// Який чип порції обрано на головному нових дизайнів. Звідти кнопка «Додати» бере обʼєм, тож вибір
    /// запамʼятовується між запусками. Типово — середня кнопка: з 200 · 250 · 500 це звична склянка.
    public func selectedPortionIndex() -> Int {
        let count = quickAddAmounts().count
        guard count > 0 else { return 0 }
        return profile.selectedPortionIndex.map { min(max(0, $0), count - 1) } ?? count / 2
    }

    public func selectPortion(at index: Int) {
        guard profile.selectedPortionIndex != index else { return }
        profile.selectedPortionIndex = index
        profiles.save()
    }

    // MARK: - Шторка «Інше» (WAT-45)

    /// З чого відкривається шторка: останній доданий через неї об'єм, а вперше — 300 мл.
    public func customAmountStart() -> Int {
        profile.lastCustomAmountMl.map(Intake.clamp) ?? PresetRules.firstCustomAmountMl
    }

    public func steppedCustomAmount(_ ml: Int, up: Bool) -> Int {
        let unit = profile.volumeUnit
        return Intake.clamp(unit.stepped(ml, up: up, grid: VolumeSteps.custom(unit)))
    }

    public func rememberCustomAmount(_ ml: Int) {
        profile.lastCustomAmountMl = Intake.clamp(ml)
        profiles.save()
    }

    // MARK: - Система об'єму (WAT-46)

    public var volumeUnit: VolumeUnit { profile.volumeUnit }

    /// Перемикає систему й переводить кнопки порцій: ті, що стоять на типових старої системи, стають
    /// типовими нової (8 · 16 · 32 унц., а не «7 · 17 · 34»); змінені вручну — на найближчий вузол нової
    /// сітки. Так само «останній об'єм Інше». Норма, склянка й нараховане не чіпаються — лише показ.
    public func setVolumeUnit(_ unit: VolumeUnit) {
        let old = profile.volumeUnit
        guard unit != old else { return }
        profile.volumeUnit = unit
        for place in PresetPlace.allCases {
            let presets = profiles.quickAddPresets(place).sorted { $0.order < $1.order }
            let amounts = presets.map(\.amountMl)
            let target = amounts == place.defaults(for: old)
                ? place.defaults(for: unit)
                : amounts.map { Intake.clamp(unit.snapped($0, grid: VolumeSteps.preset(unit))) }
            for (preset, amount) in zip(presets, target) where preset.amountMl != amount {
                profiles.updatePreset(preset, amountMl: amount)
            }
        }
        if let last = profile.lastCustomAmountMl {
            profile.lastCustomAmountMl = Intake.clamp(unit.snapped(last, grid: VolumeSteps.custom(unit)))
        }
        profiles.save()
    }

    // MARK: - Внутрішнє

    /// Перерахунок денного агрегату з активних порцій. Єдине місце, де живе стеля 120 %.
    private func recompute(_ log: DayLog) {
        let active = (log.intakes ?? []).filter { !$0.isDeleted }
        let total = active.reduce(0) { $0 + $1.amountMl }

        var parts = [0, 0, 0, 0, 0]
        for intake in active {
            let part = DayPart.from(hour: calendar.hour(of: intake.createdAt))
            parts[part.rawValue] += intake.amountMl
        }

        log.totalMl = total
        log.countedMl = min(total, log.capMl)
        log.entriesCount = active.count
        log.partTotals = parts
        log.firstIntakeAt = active.map(\.createdAt).min()
        log.lastIntakeAt = active.map(\.createdAt).max()
    }

    private func publishIntakeMetrics(intake: Intake, at date: Date) {
        let part = DayPart.from(hour: calendar.hour(of: date))
        metrics.record(MetricEvent(
            name: .intakeAdded, value: Double(intake.amountMl), occurredAt: date,
            sourceRef: intake.id, payload: ["source": String(intake.sourceRaw)]
        ))
        metrics.record(MetricEvent(
            name: .intakeCount, value: 1, occurredAt: date, sourceRef: intake.id
        ))
        metrics.record(MetricEvent(
            name: .part(part.rawValue), value: Double(intake.amountMl), occurredAt: date, sourceRef: intake.id
        ))
    }

    private func publishGoalMet(day: DayKey, at date: Date, pct: Int) {
        metrics.record(MetricEvent(
            name: .dayGoalMet, value: 1, occurredAt: date,
            sourceRef: Self.goalMetRef(day), payload: ["pct": String(pct)]
        ))
    }

    /// Детермінований ключ події «норма дня виконана» — одна на добу, з можливістю відкату.
    static func goalMetRef(_ day: DayKey) -> UUID {
        DeterministicID.uuid(from: "day.goalMet:\(day.rawValue)")
    }

    static func snapshot(from log: DayLog) -> DaySnapshot {
        DaySnapshot(
            dayKey: DayKey(rawValue: log.dayKey),
            goalMl: log.goalMlSnapshot,
            totalMl: log.totalMl,
            countedMl: log.countedMl,
            entriesCount: log.entriesCount,
            partTotals: log.partTotals,
            isCapped: log.isCapped
        )
    }

}
