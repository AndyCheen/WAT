import SwiftUI

// Будівельні блоки екрана налаштувань (екран «Сповіщення», SPEC-NOTIFICATIONS §15.1).
// Макету екрана ще немає (окрема дизайн-задача) — блоки зібрані з токенів шторки
// налаштувань на 1a, щоб екран виглядав її продовженням.

/// Рядок налаштування: назва (і підпис) ліворуч, контрол праворуч.
public struct WTSettingRow<Control: View>: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let subtitle: String?
    private let control: Control

    public init(_ title: String, subtitle: String? = nil, @ViewBuilder control: () -> Control) {
        self.title = title
        self.subtitle = subtitle
        self.control = control()
    }

    public var body: some View {
        let classic = theme.design == .classic
        HStack(spacing: classic ? 12 : 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(classic ? WTFont.text(16, .bold) : WTFont.text(15, .medium))
                    .foregroundStyle(theme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(classic ? WTFont.text(13, .semibold) : WTFont.text(12, .regular))
                        .foregroundStyle(theme.textMuted)
                }
            }
            Spacer(minLength: 8)
            control
        }
        // `.li` макетів нових дизайнів: рядок не нижчий за 60.
        .padding(.vertical, classic ? 8 : 10)
        .frame(minHeight: classic ? nil : WTSpacing.listRow)
    }
}

/// Рядок-перехід: назва, значення праворуч і шеврон. Увесь рядок — одна кнопка.
public struct WTNavigationRow: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let value: String?
    private let action: () -> Void

    public init(_ title: String, value: String? = nil, action: @escaping () -> Void) {
        self.title = title
        self.value = value
        self.action = action
    }

    public var body: some View {
        let classic = theme.design == .classic
        Button(action: action) {
            HStack(spacing: classic ? 8 : 14) {
                Text(title)
                    .font(classic ? WTFont.text(17, .bold) : WTFont.text(15, .medium))
                    .foregroundStyle(theme.textPrimary)
                Spacer(minLength: 8)
                if let value {
                    Text(value)
                        .font(classic ? WTFont.text(15, .bold) : WTFont.text(14, .regular))
                        .foregroundStyle(theme.textMuted)
                        .lineLimit(1)
                }
                WTIcons.chevronRight(color: theme.textMuted, size: 13)
            }
            .padding(.vertical, classic ? 6 : 10)
            .frame(minHeight: classic ? 44 : WTSpacing.listRow)
            .contentShape(Rectangle())
        }
        .buttonStyle(WTPressStyle(scale: 0.98))
    }
}

/// «–  08:00  +» — компактний степер значення для часу й об'єму.
public struct WTValueStepper: View {
    @Environment(\.wtTheme) private var theme
    private let value: String
    private let identifier: String
    private let onDecrement: () -> Void
    private let onIncrement: () -> Void

    /// `identifier` — для e2e: значення отримує його сам, кнопки — `.minus` / `.plus`
    /// (ідентифікатор на контейнері перекрив би дочірні).
    public init(_ value: String, identifier: String, onDecrement: @escaping () -> Void, onIncrement: @escaping () -> Void) {
        self.value = value
        self.identifier = identifier
        self.onDecrement = onDecrement
        self.onIncrement = onIncrement
    }

    public var body: some View {
        if theme.design == .classic { classic } else { outlined }
    }

    /// `.stepper` макетів нових дизайнів: обведені кнопки 32 зі значками й число між ними.
    private var outlined: some View {
        HStack(spacing: 6) {
            WTOutlineIconButton(.minus, side: 32, action: onDecrement)
                .accessibilityLabel("Менше")
                .accessibilityIdentifier("\(identifier).minus")
            Text(value)
                .font(WTFont.text(14, .semibold))
                .foregroundStyle(theme.textPrimary)
                .monospacedDigit()
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 66)
                .accessibilityIdentifier(identifier)
            WTOutlineIconButton(.plus, side: 32, action: onIncrement)
                .accessibilityLabel("Більше")
                .accessibilityIdentifier("\(identifier).plus")
        }
    }

    private var classic: some View {
        HStack(spacing: 10) {
            WTStepperButton("–", size: 34, action: onDecrement)
                .accessibilityIdentifier("\(identifier).minus")
            Text(value)
                .font(WTFont.number(18, .semibold))
                .foregroundStyle(theme.textPrimary)
                .monospacedDigit()
                // «10:00 пп» у 12-годинному форматі ширше за «22:00» — переносити його не можна.
                .lineLimit(1)
                .fixedSize()
                .frame(minWidth: 62)
                .accessibilityIdentifier(identifier)
            WTStepperButton("+", size: 34, action: onIncrement)
                .accessibilityIdentifier("\(identifier).plus")
        }
    }
}

/// Тонка лінія між рядками картки.
public struct WTDivider: View {
    @Environment(\.wtTheme) private var theme
    public init() {}
    public var body: some View {
        Rectangle().fill(theme.line).frame(height: 1)
    }
}

/// Дні тижня для тихого періоду: сім круглих перемикачів «Пн…Нд».
/// Чипи `WTChip` у ряд із семи не вміщуються в ширину картки.
public struct WTWeekdayPicker: View {
    @Environment(\.wtTheme) private var theme
    private let titles: [String]
    private let isSelected: (Int) -> Bool
    private let onToggle: (Int) -> Void
    private let identifierPrefix: String

    public init(titles: [String], isSelected: @escaping (Int) -> Bool, identifierPrefix: String = "weekday",
                onToggle: @escaping (Int) -> Void) {
        self.titles = titles
        self.isSelected = isSelected
        self.identifierPrefix = identifierPrefix
        self.onToggle = onToggle
    }

    public var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                let selected = isSelected(index)
                Button { onToggle(index) } label: {
                    Text(title)
                        .font(WTFont.text(13, .heavy))
                        .foregroundStyle(selected ? theme.onAccent : theme.textPrimary)
                        .frame(width: 36, height: 36)
                        .background(selected ? theme.accent : theme.chip, in: Circle())
                        .frame(minWidth: 40, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WTPressStyle())
                .accessibilityIdentifier("\(identifierPrefix).\(index)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .wtFeedback(.toggle, trigger: titles.indices.map(isSelected))
    }
}

/// Плашка-попередження зі стану, який користувач може виправити: «Сповіщення вимкнені
/// в налаштуваннях iOS · Відкрити», «На паузі до завтра · Відновити».
public struct WTNoticeBanner: View {
    @Environment(\.wtTheme) private var theme
    private let message: String
    private let actionTitle: String
    private let identifier: String
    private let action: () -> Void

    /// `identifier` — на тексті, кнопка — `.action`: на контейнері він перекрив би дочірні.
    public init(_ message: String, actionTitle: String, identifier: String, action: @escaping () -> Void) {
        self.message = message
        self.actionTitle = actionTitle
        self.identifier = identifier
        self.action = action
    }

    public var body: some View {
        HStack(spacing: 12) {
            Text(message)
                .font(WTFont.text(14, .bold))
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(identifier)
            Spacer(minLength: 8)
            WTSectionAction(actionTitle, action: action)
                .accessibilityIdentifier("\(identifier).action")
        }
        .padding(.vertical, 14)
        .padding(.horizontal, WTSpacing.cardPaddingH)
        .background(theme.chip, in: RoundedRectangle(cornerRadius: WTRadius.panel, style: .continuous))
    }
}

/// Картка рядків налаштувань: у поточному дизайні — `WTCard`, у нових — `.group` макетів (без вертикальних полів:
/// висоту дає сам рядок, WAT-75).
public struct WTSettingsGroup<Content: View>: View {
    @Environment(\.wtTheme) private var theme
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        if theme.design == .classic {
            WTCard { VStack(alignment: .leading, spacing: 0) { content } }
        } else {
            WTGroup { content }
        }
    }
}

/// Секція налаштувань: надрядок і картка рядків. У нових дизайнах — відступи `.gt` макетів (28 над надрядком,
/// 10 до картки).
public struct WTSettingsSection<Content: View>: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let content: Content

    public init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    public var body: some View {
        let classic = theme.design == .classic
        VStack(alignment: .leading, spacing: classic ? 8 : WTSpacing.groupTitleBottom) {
            WTSectionLabel(title)
            WTSettingsGroup { content }
        }
        // Секції стоять у стеку з проміжком `cardGap` — добираємо до 28 макета.
        .padding(.top, classic ? 0 : WTSpacing.groupTitleTop - WTSpacing.cardGap)
    }
}

/// Рядок-радіо (`.li` з `.rd` макетів, WAT-75): вибір одного з кількох у групі, рішення — окремою кнопкою під нею.
public struct WTRadioRow: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let isOn: Bool
    private let action: () -> Void

    public init(_ title: String, isOn: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isOn = isOn
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // Обране — товсте кільце кольору тексту, як `inset 0 0 0 7px` макета.
                Circle()
                    .strokeBorder(isOn ? theme.textPrimary : theme.textMuted, lineWidth: isOn ? 7 : 1.5)
                    .frame(width: 22, height: 22)
                Text(title)
                    .font(WTFont.text(15, .medium))
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(minHeight: WTSpacing.listRow)
            .contentShape(Rectangle())
        }
        .buttonStyle(WTPressStyle(scale: 0.98))
        .animation(WTAnimation.fade, value: isOn)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}

/// Заголовок вікна-рішення нових дизайнів (`.h1x` і `.body` макетів, WAT-75): «Змінити підйом?», «Нагадувань
/// забагато?». Ліворуч, не по центру: у макетах текст вікна йде від краю, як і решта екранів.
public struct WTDecisionHeader: View {
    @Environment(\.wtTheme) private var theme
    private let overline: String?
    private let title: String
    private let text: String
    private let identifier: String

    public init(overline: String? = nil, title: String, text: String, identifier: String) {
        self.overline = overline
        self.title = title
        self.text = text
        self.identifier = identifier
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let overline {
                WTOverline(overline)
                    .padding(.bottom, 10)
                    .accessibilityIdentifier("\(identifier).scope")
            }
            Text(title)
                .font(WTFont.display(40, .bold))
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("\(identifier).title")
            Text(text)
                .font(WTFont.text(14, .regular))
                .lineSpacing(5)
                .foregroundStyle(theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
                .accessibilityIdentifier("\(identifier).subtitle")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
