import SwiftUI

/// Біла картка з радіусом 24 і мʼякою тінню — основа екрана 4a.
public struct WTCard<Content: View>: View {
    @Environment(\.wtTheme) private var theme
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(.vertical, WTSpacing.cardPaddingV)
            .padding(.horizontal, WTSpacing.cardPaddingH)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtPrintFrame(RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtShadow(.card)
    }
}

/// Службовий заголовок секції: «ЗАВДАННЯ НА СЬОГОДНІ», «ПРИЗИ».
public struct WTSectionLabel: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let size: CGFloat
    private let color: Color?

    public init(_ title: String, size: CGFloat = 13, color: Color? = nil) {
        self.title = title
        self.size = size
        self.color = color
    }

    public var body: some View {
        if theme.design == .classic {
            Text(title)
                // Надрядок: у «Графітах» — моноширинний (WAT-70).
                .font(WTFont.overline(size, .heavy))
                .tracking(0.3)
                .foregroundStyle(color ?? theme.textMuted)
        } else {
            // `.over` макетів: 12, напівжирний, розрідження .07em, великими літерами.
            Text(title.uppercased())
                .font(WTFont.overline(12, .semibold))
                .tracking(0.84)
                .foregroundStyle(color ?? theme.textMuted)
                .padding(.horizontal, 4)
        }
    }
}

/// Текстова дія праворуч у заголовку секції: «Всі», «Виконані · 2», «Сховати».
///
/// Окремий компонент, бо той самий вигляд потрібен уже в трьох секціях, а у
/// Feature-шарі шрифтам і масштабу натискання не місце.
public struct WTSectionAction: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let action: () -> Void

    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(WTFont.text(14, .heavy))
                .foregroundStyle(theme.accent)
        }
        .buttonStyle(WTPressStyle(scale: 0.97))
    }
}

/// Кругла кнопка-іконка (38 / 42 / 26 pt у макетах).
public struct WTCircleButton: View {
    @Environment(\.wtTheme) private var theme
    private let size: CGFloat
    private let background: Color?
    private let action: () -> Void
    private let icon: AnyView

    public init<Icon: View>(
        size: CGFloat = 38,
        background: Color? = nil,
        action: @escaping () -> Void,
        @ViewBuilder icon: () -> Icon
    ) {
        self.size = size
        self.background = background
        self.action = action
        self.icon = AnyView(icon())
    }

    public var body: some View {
        Button(action: action) {
            icon
                .frame(width: size, height: size)
                .background(background ?? theme.chip, in: Circle())
        }
        .buttonStyle(WTPressStyle())
    }
}

/// Головна кнопка: акцентний фон, радіус 20, шрифт Fredoka 18.
///
/// Неактивна — приглушена (`chip` + `textMuted`), а не напівпрозора: напівпрозорий
/// акцент на темному фоні читався як «натиснута», а не «недоступна».
public struct WTPrimaryButton: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let background: Color?
    private let isEnabled: Bool
    private let action: () -> Void

    public init(_ title: String, background: Color? = nil, isEnabled: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.background = background
        self.isEnabled = isEnabled
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            if theme.design == .classic {
                Text(title)
                    .font(WTFont.display(18, .semibold))
                    .foregroundStyle(isEnabled ? theme.onAccent : theme.textMuted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(
                        isEnabled ? (background ?? theme.accent) : theme.chip,
                        in: RoundedRectangle(cornerRadius: WTRadius.primaryButton, style: .continuous)
                    )
            } else {
                // Нові дизайни (WAT-75, `.btn.b-dark` макетів): головна дія — темна пігулка. Синя кнопка лишається
                // тільки для порцій (`WTWideButton`) — вода й рішення не мають виглядати однаково.
                Text(title)
                    .font(WTFont.text(16, .semibold))
                    .foregroundStyle(isEnabled ? (background == nil ? theme.onInverseColor : theme.onAccent) : theme.textMuted)
                    .frame(maxWidth: .infinity, minHeight: WTSpacing.pillHeight)
                    .background(isEnabled ? (background ?? theme.inverseColor) : theme.chip, in: Capsule())
            }
        }
        .buttonStyle(WTPressStyle())
        .disabled(!isEnabled)
    }
}

/// Кругла темна кнопка з лінійним значком (`.fab` макетів нових дизайнів): «Далі» онбордингу, «Читати» в «Знаннях».
public struct WTFab: View {
    @Environment(\.wtTheme) private var theme
    private let icon: WTLineIconName
    private let side: CGFloat
    private let isAccent: Bool
    private let action: () -> Void

    /// - Parameter isAccent: синя — на інверсній картці темна зливалась би з тлом.
    public init(_ icon: WTLineIconName, side: CGFloat = WTSpacing.fab, isAccent: Bool = false,
                action: @escaping () -> Void) {
        self.icon = icon
        self.side = side
        self.isAccent = isAccent
        self.action = action
    }

    public var body: some View {
        let ink = isAccent ? theme.onAccent : theme.onInverseColor
        Button(action: action) {
            WTLineIcon(icon, size: side * 0.38, color: ink, lineWidth: 1.8, filled: icon == .play)
                .frame(width: side, height: side)
                .background(isAccent ? theme.accent : theme.inverseColor, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(WTPressStyle())
    }
}

/// Тиха текстова дія під пігулкою (`.b-link` / `.lnk` макетів): «Не зараз», «Пропустити».
public struct WTLinkButton: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let isMuted: Bool
    private let action: () -> Void

    public init(_ title: String, isMuted: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isMuted = isMuted
        self.action = action
    }

    public var body: some View {
        Button(title, action: action)
            .font(WTFont.text(15, .semibold))
            .foregroundStyle(isMuted ? theme.textMuted : theme.textPrimary)
            .frame(minHeight: 44)
            .buttonStyle(WTPressStyle())
    }
}

/// Кнопка швидкого додавання («200 мл», «Інше»).
public struct WTQuickButton: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let isAccent: Bool
    private let action: () -> Void

    public init(_ title: String, isAccent: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isAccent = isAccent
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(WTFont.display(16, .semibold))
                .foregroundStyle(isAccent ? theme.onAccent : theme.textButton)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    isAccent ? theme.accent : theme.button,
                    in: RoundedRectangle(cornerRadius: WTRadius.button, style: .continuous)
                )
        }
        .buttonStyle(WTPressStyle())
    }
}

/// Маленький чіп-пресет («150», «250»).
public struct WTChip: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let isSelected: Bool
    private let action: () -> Void

    public init(_ title: String, isSelected: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(WTFont.text(14, .bold))
                .foregroundStyle(isSelected ? theme.onAccent : theme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? theme.accent : theme.chip, in: Capsule())
                // Видима капсула лишається 32 pt, як у макеті, але зона дотику
                // добирається до рекомендованих 44 pt прозорим полем.
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(WTPressStyle())
    }
}

/// Круглий степер «–» / «+».
public struct WTStepperButton: View {
    @Environment(\.wtTheme) private var theme
    private let symbol: String
    private let size: CGFloat
    private let action: () -> Void

    public init(_ symbol: String, size: CGFloat = 52, action: @escaping () -> Void) {
        self.symbol = symbol
        self.size = size
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(symbol)
                .font(.system(size: size * 0.55, weight: .semibold))
                .foregroundStyle(theme.textButton)
                .frame(width: size, height: size)
                .background(theme.button, in: Circle())
        }
        .buttonStyle(WTPressStyle())
    }
}

/// iOS-подібний перемикач у кольорах макета.
public struct WTToggle: View {
    @Environment(\.wtTheme) private var theme
    @Binding private var isOn: Bool

    public init(isOn: Binding<Bool>) {
        self._isOn = isOn
    }

    public var body: some View {
        Button {
            withAnimation(WTAnimation.toggle) { isOn.toggle() }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                // «Графіти»: увімкнене — чорнило (`.tg.on`), а не вода: синій «синього» тут не про воду.
                Capsule()
                    .fill(isOn ? onColor : theme.dotOff)
                    .frame(width: 52, height: 31)
                // На світлому акценті «Графіту» темної теми білий кружок зливався б із доріжкою.
                Circle()
                    .fill(isOn ? knobOnColor : .white)
                    .frame(width: 25, height: 25)
                    .wtShadow(.knob)
                    .padding(.horizontal, 3)
            }
        }
        // Перемикач і так рухається сам — масштабування додаємо ледь помітне.
        .buttonStyle(WTPressStyle(scale: 0.98, opacity: 0.95))
        .wtFeedback(.toggle, trigger: isOn)
    }

    private var onColor: Color { theme.isTextured ? theme.inverseColor : theme.accent }
    private var knobOnColor: Color { theme.isTextured ? theme.onInverseColor : theme.onAccent }
}

/// Pill-таби: перемикач періодів і категорій.
public struct WTSegmentedTabs: View {
    @Environment(\.wtTheme) private var theme
    private let titles: [String]
    private let selection: Int
    private let filled: Bool
    private let onSelect: (Int) -> Void

    public init(titles: [String], selection: Int, filled: Bool = false, onSelect: @escaping (Int) -> Void) {
        self.titles = titles
        self.selection = selection
        self.filled = filled
        self.onSelect = onSelect
    }

    public var body: some View {
        if theme.design == .classic { classic } else { chips }
    }

    /// Нові дизайни (WAT-75, екран «Сповіщення» макетів): режими — малі чипи в самому рядку, обраний — інверсний.
    /// Не влазять у ширину — гортаються вбік, а не стискаються.
    private var chips: some View {
        let row = HStack(spacing: 6) {
            ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                let isOn = index == selection
                Button { onSelect(index) } label: {
                    Text(title)
                        .font(WTFont.text(13, .semibold))
                        .foregroundStyle(isOn ? theme.onInverseColor : theme.textMuted)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 14)
                        .frame(height: WTSpacing.chipSmall)
                        .background(isOn ? theme.inverseColor : .clear, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(WTPressStyle())
                .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
            }
        }
        return ViewThatFits(in: .horizontal) {
            row.frame(maxWidth: .infinity, alignment: .leading)
            ScrollView(.horizontal, showsIndicators: false) { row }
        }
        .animation(WTAnimation.fade, value: selection)
        .wtFeedback(.toggle, trigger: selection)
    }

    private var classic: some View {
        HStack(spacing: filled ? 8 : 6) {
            ForEach(Array(titles.enumerated()), id: \.offset) { index, title in
                Button { onSelect(index) } label: {
                    Text(title)
                        .font(WTFont.display(filled ? 14 : 13, .semibold))
                        .foregroundStyle(index == selection ? theme.onAccent : theme.textPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, filled ? 10 : 10)
                        .background(
                            index == selection ? theme.accent : (filled ? theme.chip : .clear),
                            in: RoundedRectangle(cornerRadius: filled ? WTRadius.control : 11, style: .continuous)
                        )
                }
                .buttonStyle(WTPressStyle())
            }
        }
        .padding(filled ? 0 : 4)
        .background(
            filled ? Color.clear : theme.chip,
            in: RoundedRectangle(cornerRadius: WTRadius.control, style: .continuous)
        )
        .animation(WTAnimation.fade, value: selection)
        .wtFeedback(.toggle, trigger: selection)
    }
}

/// Варіант для рядів вибору — скрол-чипів і меню. `id` стабільний і йде в ідентифікатор e2e.
public struct WTOption: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }
}

/// Скрол-чипи по ширині контенту (екран 2e, чипи стану).
///
/// Окремо від `WTSegmentedTabs`: рівні сегменти тут не вміщаються — 354 / 4 = 88 pt,
/// а «У процесі» просить ~95 (SPEC-ACHIEVEMENTS §3.2).
public struct WTChipTabs: View {
    @Environment(\.wtTheme) private var theme
    private let options: [WTOption]
    private let selection: String
    private let identifierPrefix: String
    private let onSelect: (String) -> Void

    /// Ширина згасання праворуч: чипи йдуть під сусідню кнопку, а не обрізаються «ножем».
    private static let fadeWidth: CGFloat = 16

    public init(
        options: [WTOption], selection: String, identifierPrefix: String,
        onSelect: @escaping (String) -> Void
    ) {
        self.options = options
        self.selection = selection
        self.identifierPrefix = identifierPrefix
        self.onSelect = onSelect
    }

    public var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options) { option in
                    let isSelected = option.id == selection
                    Button { onSelect(option.id) } label: {
                        Text(option.title)
                            .font(WTFont.display(14, .semibold))
                            .foregroundStyle(isSelected ? theme.onAccent : theme.textPrimary)
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .background(isSelected ? theme.accent : theme.chip, in: Capsule())
                    }
                    .buttonStyle(WTPressStyle())
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                    .accessibilityIdentifier("\(identifierPrefix).\(option.id)")
                }
            }
            // Останній чип має змогу виїхати з-під згасання повністю.
            .padding(.trailing, Self.fadeWidth)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .mask {
            HStack(spacing: 0) {
                Rectangle()
                LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: Self.fadeWidth)
            }
        }
        .animation(WTAnimation.fade, value: selection)
        .wtFeedback(.toggle, trigger: selection)
    }
}

/// Кнопка фільтра, яка при активному значенні розгортається в чип «Стріки ✕» (екран 2e).
///
/// Контрол прихований рівно доти, доки вимкнений, — і ніколи не приховує того,
/// що зараз фільтрує (SPEC-ACHIEVEMENTS §3.2).
public struct WTFilterButton: View {
    @Environment(\.wtTheme) private var theme
    private let activeTitle: String?
    private let accessibilityLabel: String
    private let identifier: String
    private let onOpen: () -> Void
    private let onClear: () -> Void

    public init(
        activeTitle: String?, accessibilityLabel: String, identifier: String,
        onOpen: @escaping () -> Void, onClear: @escaping () -> Void
    ) {
        self.activeTitle = activeTitle
        self.accessibilityLabel = accessibilityLabel
        self.identifier = identifier
        self.onOpen = onOpen
        self.onClear = onClear
    }

    public var body: some View {
        Group {
            if let activeTitle {
                HStack(spacing: 0) {
                    Button(action: onOpen) {
                        Text(activeTitle)
                            .font(WTFont.text(13, .bold))
                            .foregroundStyle(theme.onAccent)
                            .padding(.leading, 14)
                            .padding(.trailing, 6)
                            .frame(height: 36)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(WTPressStyle())
                    .accessibilityLabel(accessibilityLabel)
                    .accessibilityValue(activeTitle)
                    .accessibilityIdentifier(identifier)

                    Button(action: onClear) {
                        WTIcons.close(color: theme.onAccent.opacity(0.85), size: 11)
                            .frame(width: 28, height: 36)
                            .padding(.trailing, 4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(WTPressStyle())
                    .accessibilityLabel("Скинути фільтр")
                    .accessibilityIdentifier("\(identifier).clear")
                }
                .background(theme.accent, in: Capsule())
                .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .trailing)))
            } else {
                WTCircleButton(size: 36, action: onOpen) {
                    WTIcons.filter(color: theme.accent)
                }
                .accessibilityLabel(accessibilityLabel)
                .accessibilityValue("Всі")
                .accessibilityIdentifier(identifier)
                .transition(.opacity)
            }
        }
        .animation(WTAnimation.fade, value: activeTitle)
    }
}

/// Шапка екрана: кнопка «назад», заголовок по центру, симетричний відступ справа.
public struct WTNavBar: View {
    @Environment(\.wtTheme) private var theme
    private let title: String?
    private let onBack: (() -> Void)?

    public init(title: String? = nil, onBack: (() -> Void)? = nil) {
        self.title = title
        self.onBack = onBack
    }

    public var body: some View {
        if theme.design == .classic { classic } else { stacked }
    }

    /// Нові дизайни (WAT-75, `.nav` + `.h1` макетів): кнопка «назад» з обведенням, під нею — великий заголовок
    /// ліворуч, як у вкладок.
    private var stacked: some View {
        VStack(alignment: .leading, spacing: WTSpacing.todayGap) {
            if let onBack {
                WTOutlineIconButton(.arrowBack, action: onBack)
                    .accessibilityLabel("Назад")
                    .accessibilityIdentifier("nav.back")
                    // Коло 40 у рамці 44 — вирівнюємо саме коло з краєм тексту.
                    .padding(.leading, -2)
            }
            if let title { WTTabTitle(title) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var classic: some View {
        HStack {
            if let onBack {
                WTCircleButton(size: 38, action: onBack) {
                    WTIcons.chevronLeft(color: theme.accent, size: 16)
                }
                // На самій кнопці, не на шапці: ідентифікатор контейнера перекрив би дочірні.
                .accessibilityIdentifier("nav.back")
            } else {
                Color.clear.frame(width: 38, height: 38)
            }
            Spacer()
            if let title {
                Text(title)
                    .font(WTFont.display(20, .semibold))
                    .foregroundStyle(theme.textPrimary)
            }
            Spacer()
            Color.clear.frame(width: 38, height: 38)
        }
    }
}
