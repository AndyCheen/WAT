import XCTest
import Core
@testable import Features
import DesignSystem

/// Чисті тексти нових дизайнів WAT-75: бібліотека «Знань» і лічильник кроків онбордингу.
final class LearnSettingsDesignTests: XCTestCase {
    private typealias Entry = LearnLibraryModel.Entry

    private func entry(_ id: String, _ badge: WTLearnBadge, quiz: Bool = false) -> Entry {
        Entry(story: LearnCatalog.story(id)!, badge: badge, hasQuiz: quiz)
    }

    func testIntroPlural() {
        XCTAssertEqual(LearnLibraryPresenter.intro(count: 12), "12 коротких історій — про воду, звички й застосунок.")
        XCTAssertEqual(LearnLibraryPresenter.intro(count: 1), "1 коротка історія — про воду, звички й застосунок.")
        XCTAssertEqual(LearnLibraryPresenter.intro(count: 3), "3 короткі історії — про воду, звички й застосунок.")
    }

    /// Обкладинка: незакінчена — «Продовжити», інакше перша непрочитана; усе прочитано — обкладинки немає.
    func testFeature() {
        let entries = [entry("app.start", .read), entry("app.xp", .new), entry("app.streak", .none)]
        let feature = LearnLibraryPresenter.feature(entries: entries, resume: nil)
        XCTAssertEqual(feature?.story.id, "app.xp")
        XCTAssertEqual(feature?.kicker, "Нове · 1 хв")

        let plain = LearnLibraryPresenter.feature(entries: [entry("app.streak", .none)], resume: nil)
        XCTAssertEqual(plain?.kicker, "2 хв", "не нова — лише тривалість")

        let resume = LearnLibraryPresenter.feature(entries: entries,
                                                   resume: (LearnCatalog.story("app.streak")!, 3, 7))
        XCTAssertEqual(resume?.story.id, "app.streak")
        XCTAssertEqual(resume?.kicker, "Продовжити · 3 з 6")

        XCTAssertNil(LearnLibraryPresenter.feature(entries: [entry("app.start", .read)], resume: nil))
    }

    func testSubtitle() {
        XCTAssertEqual(LearnLibraryPresenter.subtitle(entry("app.start", .read)), "2 хв · прочитано")
        XCTAssertEqual(LearnLibraryPresenter.subtitle(entry("app.start", .progress(0.4))), "2 хв · почато")
        XCTAssertEqual(LearnLibraryPresenter.subtitle(entry("app.start", .new, quiz: true)), "2 хв · нове · вікторина")
        XCTAssertEqual(LearnLibraryPresenter.subtitle(entry("app.start", .none, quiz: true)), "2 хв · вікторина")
        XCTAssertEqual(LearnLibraryPresenter.subtitle(entry("app.start", .none)), "2 хв")
    }

    /// Свої картинки — у історій, де вони є в макеті; решта — за полицею.
    func testIllustration() {
        XCTAssertEqual(LearnLibraryPresenter.illustration(LearnCatalog.story("app.streak")!), .ice)
        XCTAssertEqual(LearnLibraryPresenter.illustration(LearnCatalog.story("app.reminders")!), .bell)
        XCTAssertEqual(LearnLibraryPresenter.illustration(LearnCatalog.story("habits.special")!), .clock)
        XCTAssertEqual(LearnLibraryPresenter.illustration(LearnCatalog.story("app.start")!), .welcome)
        for story in LearnCatalog.stories where story.shelf == .body {
            XCTAssertEqual(LearnLibraryPresenter.illustration(story), .bust, story.id)
        }
    }

    func testStepCounter() {
        XCTAssertEqual(OnboardingPresenter.stepCounter(3, of: 10), "Крок 3 з 10")
    }
}
