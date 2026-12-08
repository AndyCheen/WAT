import SwiftUI

// «Сьогодні» нових дизайнів (WAT-73, секція `#today` у `Design/Styles/*.html`): циферблат доби, чипи порцій з однією
// кнопкою, завдання й порції рядками в картках. Поточний дизайн цього не бачить — у нього кільце й чотири кнопки.

// MARK: - Циферблат доби

/// Дуга частини доби. Положення — частки доби від підйому (0) до відбою (1), заливка — частка цілі частини.
public struct WTDialArc: Equatable, Sendable {
    public let start: Double
    public let end: Double
    public let fill: Double

    public init(start: Double, end: Double, fill: Double) {
        self.start = start
        self.end = end
        self.fill = fill
    }
}

/// Підпис межі частини («12:00») біля кола.
public struct WTDialTick: Equatable, Sendable {
    public let position: Double
    public let label: String

    public init(position: Double, label: String) {
        self.position = position
        self.label = label
    }
}

/// Рядок під циферблатом: «Ранок ✓ · День · Вечір». Минулі й поточна — чорнилом, майбутні — другорядним.
public struct WTDialLegendItem: Equatable, Sendable {
    public let title: String
    public let isActive: Bool
    public let isClosed: Bool

    public init(title: String, isActive: Bool, isClosed: Bool) {
        self.title = title
        self.isActive = isActive
        self.isClosed = isClosed
    }
}

/// Циферблат доби (`heroDial` макета): коло — доба від підйому до відбою, дуга — частина доби, крапка — зараз,
/// у центрі — випито й скільки ще до межі поточної частини. Що й як рахувати, вирішує екран — тут лише малювання.
public struct WTDayDial: View {
    @Environment(\.wtTheme) private var theme
    private let arcs: [WTDialArc]
    private let ticks: [WTDialTick]
    private let now: Double?
    private let amount: String
    private let unit: String
    private let caption: String
    private let line: String?
    private let legend: [WTDialLegendItem]

    /// Сторона циферблата, радіус дуг і товщина — `.dial{width:320px}`, `R = 116`, `stroke-width:16`.
    static let side: CGFloat = 320
    static let radius: CGFloat = 116
    static let stroke: CGFloat = 16
    /// Проміжок між дугами — по 7° з кожного боку межі частин.
    static let gapDegrees: Double = 7
    /// Підписи меж — на 26 pt за колом.
    static let tickOffset: CGFloat = 26
    static let dotRadius: CGFloat = 7
    static let dotRing: CGFloat = 3
    /// Шкала з рисок «Графітів»: `.dial .tr{stroke-width:14}`, `.dial .fl{stroke-width:26}`, `dasharray:1.3 3.1`.
    static let tickTrack: CGFloat = 14
    static let tickFill: CGFloat = 26
    static let tickDash: [CGFloat] = [1.3, 3.1]
    /// `.dial text{font-size:10.5px}` — моноширинний.
    static let tickFont: CGFloat = 10.5

    /// - Parameters:
    ///   - now: частка доби, де крапка; `nil` — до підйому чи після відбою крапки немає.
    ///   - amount: «1 000» — число без одиниці, одиниця окремо (`unit`).
    ///   - caption: «із 2 000 · 50 %».
    ///   - line: «ще 350 мл до 17:00» / «День закрито ✓».
    public init(arcs: [WTDialArc], ticks: [WTDialTick], now: Double?, amount: String, unit: String, caption: String,
                line: String?, legend: [WTDialLegendItem]) {
        self.arcs = arcs
        self.ticks = ticks
        self.now = now
        self.amount = amount
        self.unit = unit
        self.caption = caption
        self.line = line
        self.legend = legend
    }

    public var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Canvas { context, size in draw(in: &context, size: size) }
                center
            }
            .frame(width: Self.side, height: Self.side)
            .frame(maxWidth: .infinity)

            if !legend.isEmpty {
                HStack(spacing: 18) {
                    ForEach(Array(legend.enumerated()), id: \.offset) { _, item in
                        Text(item.title + (item.isClosed ? " ✓" : ""))
                            .font(WTFont.text(13, item.isActive ? .semibold : .regular))
                            .foregroundStyle(item.isActive ? theme.textPrimary : theme.textMuted)
                    }
                }
                .accessibilityHidden(true)
            }
        }
        .animation(WTAnimation.ring, value: arcs)
    }

    private var center: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(amount)
                    .font(WTFont.number(52, .bold))
                    .tracking(-2)
                    .monospacedDigit()
                    .foregroundStyle(theme.textPrimary)
                    .contentTransition(.numericText())
                Text(unit)
                    .font(WTFont.text(16, .semibold))
                    .foregroundStyle(theme.textMuted)
            }
            Text(caption)
                .font(WTFont.text(12, .regular))
                .foregroundStyle(theme.textMuted)
                .padding(.top, 6)
            if let line {
                Text(line)
                    .font(WTFont.text(15, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
            }
        }
        // Усередині кола — не ширше за його внутрішній діаметр.
        .frame(maxWidth: (Self.radius - Self.stroke) * 2)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        // «Графіти» (WAT-76): доба — шкала з рисок, як на годиннику. Доріжка — короткі риски сильнішою межею,
        // випите — довгі кольору води. Однаковий крок і спільний початок дуги — риски лягають одна на одну.
        let ticked = theme.isTextured
        let track = ticked
            ? StrokeStyle(lineWidth: Self.tickTrack, lineCap: .butt, dash: Self.tickDash)
            : StrokeStyle(lineWidth: Self.stroke, lineCap: .round)
        let water = ticked
            ? StrokeStyle(lineWidth: Self.tickFill, lineCap: .butt, dash: Self.tickDash)
            : StrokeStyle(lineWidth: Self.stroke, lineCap: .round)
        for arc in arcs {
            let a0 = arc.start * 360 + Self.gapDegrees, a1 = arc.end * 360 - Self.gapDegrees
            guard a1 > a0 else { continue }
            context.stroke(Self.arc(center: c, from: a0, to: a1),
                           with: .color(ticked ? theme.lineStrongColor : theme.track), style: track)
            let fill = max(0, min(1, arc.fill))
            if fill > 0 {
                // Найменша заливка — пів градуса: порція в частині видна, навіть коли вона крихітна.
                let end = a0 + max(0.5, (a1 - a0) * fill)
                context.stroke(Self.arc(center: c, from: a0, to: end), with: .color(theme.accent), style: water)
            }
        }
        for tick in ticks {
            let p = Self.point(center: c, radius: Self.radius + Self.tickOffset, degrees: tick.position * 360)
            let font = ticked ? WTFont.overline(Self.tickFont, .regular) : WTFont.text(11, .regular)
            context.draw(Text(tick.label).font(font).foregroundStyle(theme.textMuted), at: p)
        }
        if let now {
            let p = Self.point(center: c, radius: Self.radius, degrees: max(0, min(1, now)) * 360)
            let r = Self.dotRadius + Self.dotRing / 2
            let dot = Path(ellipseIn: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
            context.fill(dot, with: .color(theme.textPrimary))
            context.stroke(dot, with: .color(theme.screen), lineWidth: Self.dotRing)
        }
    }

    /// Кут — від верху за годинниковою стрілкою, як у макеті. У SwiftUI 0° — праворуч, тож зсув на −90°.
    static func arc(center: CGPoint, from: Double, to: Double) -> Path {
        var path = Path()
        path.addArc(center: center, radius: radius, startAngle: .degrees(from - 90), endAngle: .degrees(to - 90),
                    clockwise: false)
        return path
    }

    static func point(center: CGPoint, radius: CGFloat, degrees: Double) -> CGPoint {
        let a = CGFloat((degrees - 90) * .pi / 180)
        return CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a))
    }
}

// MARK: - Порції: чипи й одна кнопка

/// Чипи обʼєму (`.chips.c` макета): обраний — інверсний, решта — текст без тла. Останній («Інше») — звичайна дія.
public struct WTAmountChips: View {
    @Environment(\.wtTheme) private var theme
    private let options: [WTOption]
    private let selection: String?
    private let identifierPrefix: String
    private let onSelect: (String) -> Void
    private let alignment: Alignment

    /// - Parameter alignment: порції — по центру під циферблатом, період «Статистики» — від лівого краю.
    public init(options: [WTOption], selection: String?, identifierPrefix: String, alignment: Alignment = .center,
                onSelect: @escaping (String) -> Void) {
        self.options = options
        self.selection = selection
        self.identifierPrefix = identifierPrefix
        self.alignment = alignment
        self.onSelect = onSelect
    }

    public var body: some View {
        HStack(spacing: 4) {
            ForEach(options) { option in
                let isOn = option.id == selection
                Button { onSelect(option.id) } label: {
                    Text(option.title)
                        .font(WTFont.text(15, .semibold))
                        .foregroundStyle(isOn ? theme.onInverseColor : theme.textMuted)
                        // Підпис чипа не обрізається ніколи: у «Графіті» поруч моноширинні мітки (Plex Mono), і без
                        // цього «200» вимірювалось вужчим, ніж малювалось, — «2…» при вільному місці (WAT-76).
                        .fixedSize()
                        .padding(.horizontal, 18)
                        .frame(height: 40)
                        .background(isOn ? theme.inverseColor : .clear, in: Capsule())
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(WTPressStyle(scale: 0.97))
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("\(identifierPrefix).\(option.id)")
            }
        }
        .frame(maxWidth: .infinity, alignment: alignment)
        .animation(WTAnimation.fade, value: selection)
        .wtFeedback(.toggle, trigger: selection)
    }
}

/// Широка кнопка-капсула з плюсом (`.btn.b-acc` макета): «Додати 250 мл».
public struct WTWideButton: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let icon: WTLineIconName?
    private let action: () -> Void

    public init(_ title: String, icon: WTLineIconName? = .plus, action: @escaping () -> Void) {
        self.title = title
        self.icon = icon
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                if let icon { WTLineIcon(icon, size: 22, color: theme.onAccent, lineWidth: 1.8) }
                Text(title)
                    .font(WTFont.text(16, .semibold))
                    .foregroundStyle(theme.onAccent)
                    .contentTransition(.numericText())
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .background(theme.accent, in: Capsule())
            .overlay {
                // «Графіти»: подвійна рамка — кнопка гравірована (`.b-acc{box-shadow:inset 0 0 0 3.5px, … 4.7px}`).
                if theme.isTextured {
                    Capsule().strokeBorder(theme.onAccent, lineWidth: 1.2).padding(3.5)
                }
            }
        }
        .buttonStyle(WTPressStyle(scale: 0.97))
    }
}

/// Кругла кнопка з контуром (`.ib` макета) — шестерня в шапці.
public struct WTOutlineIconButton: View {
    @Environment(\.wtTheme) private var theme
    private let icon: WTLineIconName
    private let side: CGFloat
    private let action: () -> Void

    /// - Parameter side: 40 — `.ib` макетів, 32 — у степері рядка, 64 — `.ib.lg` (поправка норми в онбордингу).
    public init(_ icon: WTLineIconName, side: CGFloat = 40, action: @escaping () -> Void) {
        self.icon = icon
        self.side = side
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            WTLineIcon(icon, size: side * 0.45, color: theme.textPrimary, lineWidth: 1.6)
                .frame(width: side, height: side)
                // На сірому папері «Графітів» звичайна межа майже зникає — там сильніша.
                .overlay(Circle().strokeBorder(theme.isTextured ? theme.lineStrongColor : theme.line,
                                               lineWidth: theme.isTextured ? 1.2 : 1.5))
                // Ціль торкання — не менша за 44, як у системних кнопок.
                .frame(width: max(side, 44), height: max(side, 44))
                .contentShape(Circle())
        }
        .buttonStyle(WTPressStyle())
    }
}

// MARK: - Секції й рядки

/// Заголовок секції (`.h2` і `.c12` праворуч): «Завдання · 1 з 3».
public struct WTSectionTitle: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let detail: String?

    public init(_ title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(title)
                .font(WTFont.text(20, .semibold))
                .foregroundStyle(theme.textPrimary)
            Spacer(minLength: 0)
            if let detail {
                Text(detail)
                    .font(WTFont.text(12, .regular))
                    .foregroundStyle(theme.textMuted)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Картка-група рядків (`.group` макета): рядки ділить лінія, у останнього її немає.
public struct WTGroup<Content: View>: View {
    @Environment(\.wtTheme) private var theme
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) { content }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtPrintFrame(RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtShadow(.card)
    }
}

/// Рядок завдання нових дизайнів (`.q` макета): кружок — виконане залите чорнилом із галочкою, назва з прогресом
/// під нею й мітка XP. Свято (`isCelebrating`) — галочка «вистрибує», як у `WTTaskRow`.
public struct WTQuestLine: View {
    @Environment(\.wtTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let title: String
    private let detail: String
    private let isDone: Bool
    private let xp: Int?
    private let showsDivider: Bool
    private let isCelebrating: Bool
    private let accessibilityText: String?

    public init(title: String, detail: String, isDone: Bool, xp: Int? = nil, showsDivider: Bool = true,
                isCelebrating: Bool = false, accessibilityLabel: String? = nil) {
        self.title = title
        self.detail = detail
        self.isDone = isDone
        self.xp = xp
        self.showsDivider = showsDivider
        self.isCelebrating = isCelebrating
        self.accessibilityText = accessibilityLabel
    }

    public var body: some View {
        HStack(spacing: 14) {
            check
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(WTFont.text(15, .medium))
                    .foregroundStyle(isDone && !isCelebrating ? theme.textMuted : theme.textPrimary)
                    .lineLimit(2)
                Text(detail)
                    .font(WTFont.text(12, .regular))
                    .foregroundStyle(theme.textMuted)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let xp { WTTag("+\(xp) XP") }
        }
        .padding(.vertical, 12)
        .frame(minHeight: 64)
        .overlay(alignment: .bottom) {
            if showsDivider { WTRowDivider() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText ?? "\(title), \(detail)")
    }

    private var check: some View {
        ZStack {
            if isDone {
                Circle().fill(theme.inverseColor)
                WTLineIcon(.check, size: 15, color: theme.onInverseColor, lineWidth: 2.2)
            } else {
                Circle().strokeBorder(theme.textMuted, lineWidth: 1.5)
            }
        }
        .frame(width: 26, height: 26)
        .keyframeAnimator(initialValue: 1.0, trigger: isCelebrating) { content, scale in
            content.scaleEffect(scale)
        } keyframes: { _ in
            if isCelebrating && !reduceMotion {
                LinearKeyframe(0.2, duration: 0.01)
                SpringKeyframe(1.0, duration: 0.45, spring: .bouncy)
            } else {
                LinearKeyframe(1.0, duration: 0.01)
            }
        }
        .animation(WTAnimation.fade, value: isDone)
    }
}

/// Мітка (`.tag` макета): «+30 XP» на мʼякому акценті.
public struct WTTag: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let icon: WTLineIconName?
    private let outlinedColor: Color?

    /// - Parameter outlined: контур цим кольором замість тла — на інверсній картці (`.tag-inv`).
    public init(_ title: String, icon: WTLineIconName? = nil, outlined: Color? = nil) {
        self.title = title
        self.icon = icon
        self.outlinedColor = outlined
    }

    public var body: some View {
        let ink = outlinedColor ?? theme.textPrimary
        // «Графіти»: мітка — штамп, обведення кольором тексту без тла; у «Графіті» ще й моноширинна (`.tag`).
        let stamped = theme.isTextured
        HStack(spacing: 4) {
            if let icon { WTLineIcon(icon, size: 14, color: ink, lineWidth: 1.6) }
            Text(title)
                .font(theme.design.monoTags ? WTFont.overline(11, .medium) : WTFont.text(12, .semibold))
                .foregroundStyle(ink)
        }
        .lineLimit(1)
        .padding(.horizontal, 10)
        .frame(height: 24)
        .background(outlinedColor == nil && !stamped ? theme.chip : .clear, in: Capsule())
        .overlay {
            if let outlinedColor {
                Capsule().strokeBorder(outlinedColor, lineWidth: 1.5)
            } else if stamped {
                Capsule().strokeBorder(ink, lineWidth: 1)
            }
        }
    }
}

/// Рядок порції (`.li.por` макета): час, обʼєм і примітка; тап — кнопка «Видалити» на місці примітки.
public struct WTPortionLine: View {
    @Environment(\.wtTheme) private var theme
    private let time: String
    private let amount: String
    private let note: String?
    private let isOpen: Bool
    private let showsDivider: Bool
    private let onTap: () -> Void
    private let onDelete: () -> Void

    public init(time: String, amount: String, note: String? = nil, isOpen: Bool, showsDivider: Bool = true,
                onTap: @escaping () -> Void, onDelete: @escaping () -> Void) {
        self.time = time
        self.amount = amount
        self.note = note
        self.isOpen = isOpen
        self.showsDivider = showsDivider
        self.onTap = onTap
        self.onDelete = onDelete
    }

    public var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Text(time)
                    .font(WTFont.number(15, .semibold))
                    .monospacedDigit()
                    .foregroundStyle(theme.textPrimary)
                    .frame(minWidth: 58, alignment: .leading)
                Text(amount)
                    .font(WTFont.text(15, .medium))
                    .foregroundStyle(theme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isOpen {
                    Button(action: onDelete) {
                        Text("Видалити")
                            .font(WTFont.text(14, .semibold))
                            .foregroundStyle(theme.textPrimary)
                            .padding(.horizontal, 14)
                            .frame(height: 36)
                            .overlay(Capsule().strokeBorder(theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(WTPressStyle(scale: 0.94))
                    .accessibilityIdentifier("history.delete")
                } else if let note {
                    Text(note)
                        .font(WTFont.text(14, .regular))
                        .foregroundStyle(theme.textMuted)
                        .lineLimit(1)
                }
            }
            .padding(.vertical, 10)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
        }
        .buttonStyle(WTPressStyle(scale: 0.99, opacity: 0.75))
        .overlay(alignment: .bottom) {
            if showsDivider { WTRowDivider() }
        }
    }
}

// MARK: - Інверсія

public extension WTTheme {
    /// Інверсна картка й обраний чип. У поточному дизайні її немає — там на цьому місці акцент.
    var inverseColor: Color { inverse ?? accent }
    var onInverseColor: Color { onInverse ?? onAccent }
}

#Preview("Монохром") {
    let theme = WTTheme.make(.monochrome, dark: false)
    ScrollView {
        VStack(spacing: 24) {
            WTDayDial(
                arcs: [WTDialArc(start: 0, end: 0.29, fill: 1.1), WTDialArc(start: 0.29, end: 0.61, fill: 0.4),
                       WTDialArc(start: 0.61, end: 1, fill: 0)],
                ticks: [WTDialTick(position: 0, label: "07:30"), WTDialTick(position: 0.29, label: "12:00"),
                        WTDialTick(position: 0.61, label: "17:00")],
                now: 0.43, amount: "1 000", unit: "мл", caption: "із 2 000 · 50 %", line: "ще 350 мл до 17:00",
                legend: [WTDialLegendItem(title: "Ранок", isActive: true, isClosed: true),
                         WTDialLegendItem(title: "День", isActive: true, isClosed: false),
                         WTDialLegendItem(title: "Вечір", isActive: false, isClosed: false)]
            )
            WTAmountChips(options: [WTOption(id: "0", title: "200"), WTOption(id: "1", title: "250"),
                                    WTOption(id: "2", title: "500"), WTOption(id: "custom", title: "Інше")],
                          selection: "1", identifierPrefix: "chip", onSelect: { _ in })
            WTWideButton("Додати 250 мл") {}
            WTGroup {
                WTQuestLine(title: "Норма до 21:00", detail: "1 000 / 2 000 мл", isDone: false, xp: 30)
                WTQuestLine(title: "Склянка після підйому", detail: "о 08:10", isDone: true, xp: 10, showsDivider: false)
            }
            WTGroup {
                WTPortionLine(time: "13:20", amount: "250 мл", isOpen: false, onTap: {}, onDelete: {})
                WTPortionLine(time: "08:10", amount: "250 мл", note: "ранкова склянка", isOpen: true,
                              showsDivider: false, onTap: {}, onDelete: {})
            }
        }
        .padding(24)
    }
    .background(theme.screen)
    .environment(\.wtTheme, theme)
}
