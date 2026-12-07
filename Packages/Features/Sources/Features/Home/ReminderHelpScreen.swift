import SwiftUI
import Notifications
import DesignSystem

/// Тексти вікна «Нагадувань забагато?» (WAT-67, SPEC-NOTIFICATIONS §32): на «ти», без роду (§14.1).
enum ReminderHelpPresenter {
    static let glyph = "🔕"
    static let title = "Нагадувань забагато?"
    static let subtitle = "За тиждень вони майже не допомагали — воду ти записуєш і без них. Залишимо лише потрібне?"
    /// Без питання в кінці: у нових дизайнах відповіді — радіо під текстом, питання — сам заголовок.
    static let designedSubtitle = "За тиждень вони майже не допомагали — воду ти записуєш і без них."
    static let rarer = "Рідше й без повторних"
    static let checkpointsOnly = "Лише чекпоінти й вечір"
    static let keep = "Лишити як є"

    static func toast(_ choice: NotificationService.ReminderHelpChoice) -> String? {
        switch choice {
        case .rarer: return "Нагадування — рідше й без повторних"
        case .checkpointsOnly: return "Лишились чекпоінти й вечірній підсумок"
        case .keep: return nil
        }
    }
}

/// Разове питання, коли нагадування за тиждень майже не допомагали (WAT-67, SPEC-NOTIFICATIONS §32).
///
/// На весь екран і мінімум усього, як «Графік дня»: питання, одне речення, три відповіді. Рідшають нагадування
/// й без відповіді — питання, щоб людина вирішила сама; ✕ — те саме, що «Лишити як є» без відмови від адаптації.
struct ReminderHelpScreen: View {
    @Environment(\.wtTheme) private var theme
    let model: HomeViewModel
    /// Нові дизайни: три відповіді — радіо, рішення — «Готово» (макет: «Три варіанти — радіо в одній картці»).
    @State private var choice: NotificationService.ReminderHelpChoice = .rarer

    var body: some View {
        if theme.design == .classic { classic } else { designed }
    }

    private var designed: some View {
        ZStack {
            theme.screen.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 0) {
                WTOutlineIconButton(.close) { model.dismissSheet() }
                    .accessibilityLabel("Закрити")
                    .accessibilityIdentifier("reminderHelp.close")
                WTIllustration(.phone)
                    .frame(maxWidth: 270)
                    .frame(maxWidth: .infinity)
                    .layoutPriority(-1)
                    .wtStoryAppear(pop: true)
                Spacer(minLength: 0)
                WTDecisionHeader(title: ReminderHelpPresenter.title, text: ReminderHelpPresenter.designedSubtitle,
                                 identifier: "reminderHelp")
                WTSettingsGroup {
                    radio(.rarer, ReminderHelpPresenter.rarer, id: "rarer")
                    WTDivider()
                    radio(.checkpointsOnly, ReminderHelpPresenter.checkpointsOnly, id: "checkpointsOnly")
                    WTDivider()
                    radio(.keep, ReminderHelpPresenter.keep, id: "keep")
                }
                .padding(.vertical, WTSpacing.todaySectionGap)
                WTPrimaryButton("Готово") { model.answerReminderHelp(choice) }
                    .accessibilityIdentifier("reminderHelp.done")
            }
            .padding(.horizontal, WTSpacing.screenSide)
            .padding(.bottom, WTSpacing.screenBottom)
        }
    }

    private func radio(_ value: NotificationService.ReminderHelpChoice, _ title: String, id: String) -> some View {
        WTRadioRow(title, isOn: choice == value) { choice = value }
            .accessibilityIdentifier("reminderHelp.\(id)")
    }

    private var classic: some View {
        ZStack {
            theme.screen.ignoresSafeArea()
            WTBubbles().ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    WTCircleButton(action: { model.dismissSheet() }) {
                        WTIcons.close(color: theme.accent)
                    }
                    .accessibilityLabel("Закрити")
                    .accessibilityIdentifier("reminderHelp.close")
                    Spacer()
                }
                Spacer(minLength: 0)
                VStack(spacing: 0) {
                    WTGlyphBadge(ReminderHelpPresenter.glyph)
                        .padding(.bottom, 22)
                        .wtStoryAppear(pop: true)
                    Text(ReminderHelpPresenter.title)
                        .font(WTFont.display(28, .bold))
                        .foregroundStyle(theme.textPrimary)
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("reminderHelp.title")
                        .wtStoryAppear(delay: 0.1)
                    Text(ReminderHelpPresenter.subtitle)
                        .font(WTFont.text(15, .bold))
                        .foregroundStyle(theme.textMuted)
                        .multilineTextAlignment(.center)
                        .padding(.top, 8)
                        .wtStoryAppear(delay: 0.18)
                }
                Spacer(minLength: 0)
                VStack(spacing: 16) {
                    WTPrimaryButton(ReminderHelpPresenter.rarer) { model.answerReminderHelp(.rarer) }
                        .accessibilityIdentifier("reminderHelp.rarer")
                    HStack(spacing: 28) {
                        Button(ReminderHelpPresenter.checkpointsOnly) { model.answerReminderHelp(.checkpointsOnly) }
                            .foregroundStyle(theme.textButton)
                            .accessibilityIdentifier("reminderHelp.checkpointsOnly")
                        Button(ReminderHelpPresenter.keep) { model.answerReminderHelp(.keep) }
                            .foregroundStyle(theme.textMuted)
                            .accessibilityIdentifier("reminderHelp.keep")
                    }
                    .font(WTFont.text(15, .heavy))
                    .buttonStyle(WTPressStyle(scale: 0.96))
                }
            }
            .padding(.horizontal, WTSpacing.screenSideHome)
            .padding(.bottom, WTSpacing.screenBottom)
        }
    }
}
