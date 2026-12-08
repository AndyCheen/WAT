import Foundation
import Core
import DesignSystem

/// Бібліотека «Знань» нових дизайнів (WAT-75, `#learn` макетів): одна інверсна обкладинка, полиці-чипи й рядки з
/// мініатюрою. Чиста функція записів бібліотеки — без сервісів.
enum LearnLibraryPresenter {
    struct Feature: Equatable {
        let story: LearnStory
        let kicker: String
    }

    /// «12 коротких історій — про воду, звички й застосунок.»
    static func intro(count: Int) -> String {
        "\(count) \(Plural.uk(count, one: "коротка історія", few: "короткі історії", many: "коротких історій")) — про воду, звички й застосунок."
    }

    /// Обкладинка — незакінчена історія («Продовжити»), інакше перша непрочитана за порядком каталогу. Усе
    /// прочитано — обкладинки немає: «нове» вона б обіцяла даремно.
    static func feature(entries: [LearnLibraryModel.Entry],
                        resume: (story: LearnStory, slide: Int, count: Int)?) -> Feature? {
        if let resume {
            return Feature(story: resume.story, kicker: "Продовжити · \(resume.slide) з \(resume.count - 1)")
        }
        guard let entry = entries.first(where: { $0.badge != .read }) else { return nil }
        let minutes = "\(entry.story.minutes) хв"
        return Feature(story: entry.story, kicker: entry.badge == .new ? "Нове · \(minutes)" : minutes)
    }

    /// «2 хв · прочитано», «3 хв · вікторина», «2 хв · почато».
    static func subtitle(_ entry: LearnLibraryModel.Entry) -> String {
        let minutes = "\(entry.story.minutes) хв"
        switch entry.badge {
        case .read: return "\(minutes) · прочитано"
        case .progress: return "\(minutes) · почато"
        case .new: return entry.hasQuiz ? "\(minutes) · нове · вікторина" : "\(minutes) · нове"
        case .none: return entry.hasQuiz ? "\(minutes) · вікторина" : minutes
        }
    }

    /// Ілюстрація обкладинки. Для історій, де макет має свою картинку (заморозка, буст, нагадування, ритм), — її;
    /// решта — за полицею.
    static func illustration(_ story: LearnStory) -> WTIllustrationName {
        switch story.id {
        case "app.reminders": return .bell
        case "app.streak": return .ice
        case "app.xp", "app.prizes": return .bolt
        case "habits.anchors": return .morning
        default:
            switch story.shelf {
            case .body: return .bust
            case .habits: return .clock
            case .app: return .welcome
            }
        }
    }
}
