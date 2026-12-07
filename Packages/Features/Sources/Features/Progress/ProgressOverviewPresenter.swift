import Foundation
import Core
import Gamification

/// Тексти вкладки «Прогрес» нових дизайнів (WAT-74, `#progress` макетів): рівень — одна інверсна картка, далі по
/// рядку на кожну механіку. Чисті функції — без сервісів.
enum ProgressOverviewPresenter {
    /// «340 / 500 XP».
    static func xpCaption(_ level: LevelProgress) -> String { "\(level.xpIntoLevel) / \(level.xpForNextLevel) XP" }

    /// «до 8-го — 160».
    static func nextCaption(_ level: LevelProgress) -> String {
        "до \(level.nextLevel)-го — \(level.xpLeft)"
    }

    /// «×2 до 00:00» — мітка буста на картці рівня.
    static func boost(_ prize: RewardSnapshot, until clock: String) -> String { "×\(prize.boostFactor ?? 2) до \(clock)" }

    // MARK: - Серія

    /// «12 днів поспіль»; без живої серії — заклик, а не «0 днів».
    static func streakTitle(_ days: Int) -> String { days > 0 ? "\(Plural.days(days)) поспіль" : "Серія ще попереду" }

    /// «Рекорд — 21 · календар».
    static func streakSubtitle(longest: Int) -> String {
        longest > 0 ? "Рекорд — \(longest) · календар" : "Закрий норму — почнеш серію"
    }

    // MARK: - Шлях рівнів

    /// Підпис рядка «Шлях рівнів»: що чекає дії, інакше — найближча нагорода: «8-й — заморозка серії».
    static func roadSubtitle(_ road: LevelRoadSnapshot) -> String {
        if let pending = road.pending.first, let reward = pending.reward {
            return "\(pending.level)-й — \(lowercasedFirst(LevelRoadPresenter.pendingCall(reward).title))"
        }
        if let next = road.nextReward, let reward = next.reward {
            return "\(next.level)-й — \(lowercasedFirst(LevelRoadPresenter.upcoming(reward).title))"
        }
        return "Усі нагороди зібрано"
    }

    /// «чекає 1» — мітка, поки вибір чи 🎁 чекають дії.
    static func roadTag(_ road: LevelRoadSnapshot) -> String? { road.pending.isEmpty ? nil : "чекає \(road.pending.count)" }

    // MARK: - Досягнення

    /// Три останні відкриті й найближче з прогресом — «Останній значок — найближче досягнення з прогресом» (макет).
    /// Відкриті — за часом відкриття, а не з вітрини 3f: та ставить попереду ті, що в процесі, і відкритих могло не
    /// лишитися зовсім.
    static func badges(_ achievements: [AchievementSnapshot]) -> [AchievementSnapshot] {
        let unlocked = achievements.filter(\.isUnlocked)
            .sorted { ($0.unlockedAt ?? .distantPast) > ($1.unlockedAt ?? .distantPast) }
        let nearest = achievements
            .filter { !$0.isUnlocked && !$0.isMasked && $0.state != .locked && $0.fraction > 0 }
            .max { $0.fraction < $1.fraction }
        let picked = Array(unlocked.prefix(nearest == nil ? 4 : 3)) + (nearest.map { [$0] } ?? [])
        return picked.isEmpty ? Array(achievements.showcase.prefix(4)) : picked
    }

    /// «23 з 102».
    static func achievementCount(_ tally: AchievementTally) -> String { "\(tally.unlocked) з \(tally.total)" }

    private static func lowercasedFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }
}
