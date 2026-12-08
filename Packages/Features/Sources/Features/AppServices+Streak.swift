import Foundation
import Core

extension AppServices {
    /// Жива серія — останній зарахований день сьогодні чи вчора: серія переобчислюється лише на діях людини, тож
    /// `streakSummary().current` сам по собі може бути вчорашнім і показував би обірвану серію. Пігулка «Сьогодні»,
    /// рядок серії на «Прогресі» й календар нових дизайнів (WAT-73, WAT-74) кажуть одне число.
    public var liveStreakDays: Int {
        let streak = gamification.streakSummary()
        guard let last = streak.lastCountedDay,
              (0...1).contains(calendar.daysBetween(last, calendar.today)) else { return 0 }
        return streak.current
    }
}
