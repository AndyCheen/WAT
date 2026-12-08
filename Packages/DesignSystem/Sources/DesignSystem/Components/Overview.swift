import SwiftUI

// «Статистика» й «Прогрес» нових дизайнів (WAT-74, `Design/Styles/*.html`, секції `stats` і `progress`): графіки без
// декору — тонкі бари, пунктир норми, синє лише там, де норму закрито; рівень — один контрастний блок, далі по рядку
// на кожну механіку. Компоненти лише малюють: що й якими словами — вирішують презентери у `Features`.

// MARK: - Заголовки

/// Заголовок вкладки (`.h1` у рядку 44 pt макета): «Статистика», «Прогрес».
public struct WTTabTitle: View {
    @Environment(\.wtTheme) private var theme
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        Text(title)
            .font(WTFont.text(36, .bold))
            .tracking(-0.9)
            .foregroundStyle(theme.textPrimary)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Надрядок (`.over` макета): «РІВЕНЬ», «ВОДА · СЕРЕДНЄ».
public struct WTOverline: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let color: Color?

    public init(_ title: String, color: Color? = nil) {
        self.title = title
        self.color = color
    }

    public var body: some View {
        Text(Self.display(title, design: WTDesign.active))
            .font(WTFont.overline(12, .semibold))
            .tracking(0.8)
            .foregroundStyle(color ?? theme.textMuted)
    }

    /// Рядок надрядка. У «Графітах» він моноширинний (IBM Plex Mono), і там велика кирилична «З» — майже «3»:
    /// «ПРОДОВЖИТИ · 1 З 7» читалось як «1 3 7». Тож лічильник «N з M» там пишемо «N/M»; в інших дизайнах гарнітура
    /// пропорційна і «з» лишається.
    static func display(_ title: String, design: WTDesign) -> String {
        let text = design.isTextured
            ? title.replacingOccurrences(of: #"(\d) з (\d)"#, with: "$1/$2", options: .regularExpression)
            : title
        return text.uppercased()
    }
}

// MARK: - Смуга прогресу

/// Тонка смуга (`.bar` макета): мʼякий акцент і заливка акцентом.
public struct WTLineBar: View {
    @Environment(\.wtTheme) private var theme
    private let fraction: Double
    private let height: CGFloat
    private let track: Color?
    private let ink: Color?

    /// - Parameters:
    ///   - track: тло смуги; на інверсній картці — чорнило з прозорістю (`.inv .bar`).
    ///   - ink: чорнило блока, на якому смуга (на інверсній картці — її текст): у «Графітах» доріжка — його растр,
    ///     заповнене — воно ж суцільне (`.bar{background:var(--dots)}`, `.bar i{background:var(--ink)}`).
    public init(fraction: Double, height: CGFloat = 6, track: Color? = nil, ink: Color? = nil) {
        self.fraction = fraction
        self.height = height
        self.track = track
        self.ink = ink
    }

    public var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().wtRaster(track ?? theme.chip, ink: ink)
                Capsule().fill(theme.isTextured ? (ink ?? theme.textPrimary) : theme.accent)
                    .frame(width: proxy.size.width * min(1, max(0, fraction)))
            }
        }
        .frame(height: height)
        .animation(WTAnimation.fade, value: fraction)
        .accessibilityHidden(true)
    }
}

// MARK: - Рядок групи

/// Що стоїть на початку рядка групи: мініатюра (`.thumb`), коло з обведенням (`.circ`) чи нічого.
public enum WTListLeading: Equatable {
    case thumb(WTLineIconName)
    case circle(WTLineIconName)
}

/// Що стоїть у кінці рядка: шеврон — вхід, галочка — уже пройдене (прочитана історія «Знань»).
public enum WTListTrailing: Equatable, Sendable {
    case chevron
    case check
}

/// Рядок-вхід (`.li` макета): значок, назва з підписом, мітка й шеврон. Ділить групу лінією, у останнього її немає.
public struct WTListRow: View {
    @Environment(\.wtTheme) private var theme
    private let leading: WTListLeading?
    private let title: String
    private let subtitle: String?
    private let tag: String?
    private let showsDivider: Bool
    private let action: () -> Void

    private let trailing: WTListTrailing

    public init(_ title: String, subtitle: String? = nil, leading: WTListLeading? = nil, tag: String? = nil,
                trailing: WTListTrailing = .chevron, showsDivider: Bool = true, action: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.leading = leading
        self.tag = tag
        self.trailing = trailing
        self.showsDivider = showsDivider
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let leading { leadingView(leading) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(WTFont.text(15, .medium))
                        .foregroundStyle(theme.textPrimary)
                    if let subtitle {
                        Text(subtitle)
                            .font(WTFont.text(12, .regular))
                            .foregroundStyle(theme.textMuted)
                    }
                }
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                if let tag { WTTag(tag) }
                WTLineIcon(trailing == .check ? .check : .chevronRight, size: 18, color: theme.textMuted)
            }
            .padding(.vertical, 10)
            .frame(minHeight: 60)
            .contentShape(Rectangle())
            .overlay(alignment: .bottom) {
                if showsDivider { WTRowDivider() }
            }
        }
        .buttonStyle(WTPressStyle())
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func leadingView(_ leading: WTListLeading) -> some View {
        switch leading {
        case .thumb(let icon):
            WTThumb(icon)
        case .circle(let icon):
            WTLineIcon(icon, size: 22, color: theme.textPrimary, lineWidth: 1.4)
                .frame(width: 44, height: 44)
                .overlay {
                    Circle().strokeBorder(theme.isTextured ? theme.lineStrongColor : theme.line,
                                          lineWidth: theme.isTextured ? 1.2 : 1.5)
                }
        }
    }
}

/// Мініатюра (`.thumb` макета): квадрат на мʼякому акценті й лінійний значок чорнилом.
public struct WTThumb<Icon: View>: View {
    @Environment(\.wtTheme) private var theme
    private let side: CGFloat
    private let icon: Icon

    public init(side: CGFloat = 56, @ViewBuilder icon: () -> Icon) {
        self.side = side
        self.icon = icon()
    }

    public var body: some View {
        // «Графіти»: мініатюра — растр замість мʼякого кола (`.thumb{background:var(--dots)}`).
        icon
            .frame(width: side, height: side)
            .background {
                RoundedRectangle(cornerRadius: side * 0.32, style: .continuous).wtRaster(theme.chip)
            }
    }
}

public extension WTThumb where Icon == WTLineIcon {
    init(_ icon: WTLineIconName, side: CGFloat = 56) {
        self.init(side: side) { WTLineIcon(icon, size: side / 2, lineWidth: 1.4) }
    }
}

// MARK: - Рівномірність

/// Рядок «Рівномірності» нових дизайнів — частина доби, яку ще можна закрити, проти минулих і майбутніх.
public struct WTEvennessLine: Identifiable, Equatable, Sendable {
    public enum Phase: Sendable { case past, current, future }

    public let id: Int
    public let title: String
    /// «до 12:00».
    public let caption: String
    /// Частка цілі — повна смуга і є ціль.
    public let fill: Double
    public let phase: Phase
    /// «✓ 750», «ще 350», «ціль 670», «500 / 670».
    public let value: String
    /// Закрито чи поточна, що ще не закрита, — число чорнилом.
    public let isEmphasized: Bool
    /// Пунктир від випитого до межі «закрито» (90 % цілі) — лише поточна незакрита.
    public let showsGap: Bool

    public init(id: Int, title: String, caption: String, fill: Double, phase: Phase, value: String,
                isEmphasized: Bool, showsGap: Bool) {
        self.id = id
        self.title = title
        self.caption = caption
        self.fill = fill
        self.phase = phase
        self.value = value
        self.isEmphasized = isEmphasized
        self.showsGap = showsGap
    }
}

/// «Рівномірність» смугами (`.evb` макета): ті самі частини, що дуги циферблата на «Сьогодні», — тут точні числа.
public struct WTEvennessCard: View {
    @Environment(\.wtTheme) private var theme
    private let title: String?
    private let detail: String?
    private let lines: [WTEvennessLine]
    /// Межа «закрито» — частка цілі (`GoalBlock.reachedShare`).
    private let threshold: Double
    private let isFramed: Bool

    /// - Parameter framed: на власній картці; `false` — рядки всередині іншої картки (день у календарі).
    public init(title: String?, detail: String? = nil, lines: [WTEvennessLine], threshold: Double,
                framed: Bool = true) {
        self.title = title
        self.detail = detail
        self.lines = lines
        self.threshold = threshold
        self.isFramed = framed
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            if let title {
                HStack(alignment: .firstTextBaseline) {
                    Text(title).font(WTFont.text(16, .semibold)).foregroundStyle(theme.textPrimary)
                    Spacer(minLength: 8)
                    if let detail {
                        Text(detail).font(WTFont.text(12, .regular)).foregroundStyle(theme.textMuted)
                    }
                }
                .accessibilityAddTraits(.isHeader)
            }
            ForEach(lines) { line in row(line) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(WTCardSurface(isOn: isFramed, vertical: 18))
    }

    private func row(_ line: WTEvennessLine) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1) {
                Text(line.title)
                    .font(WTFont.text(15, line.phase == .future ? .medium : .semibold))
                    .foregroundStyle(line.phase == .future ? theme.textMuted : theme.textPrimary)
                Text(line.caption)
                    .font(WTFont.text(12, .regular))
                    .foregroundStyle(theme.textMuted)
            }
            .lineLimit(1)
            .frame(width: 72, alignment: .leading)

            track(line)

            Text(line.value)
                .font(WTFont.text(line.showsGap ? 15 : 13, line.isEmphasized ? .semibold : .regular))
                .foregroundStyle(line.isEmphasized ? theme.textPrimary : theme.textMuted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 66, alignment: .trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private func track(_ line: WTEvennessLine) -> some View {
        let isCurrent = line.phase == .current
        let height: CGFloat = isCurrent ? 16 : 10
        let fill = min(1, max(0, line.fill))
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                // «Графіти»: доріжка — растр, вода — штрих у рамці (у «синьому» смуга вузька — суцільна).
                Capsule().wtRaster(theme.chip)
                Capsule().wtWater(narrow: true).frame(width: width * fill)
                if line.showsGap, fill < threshold {
                    Capsule()
                        .strokeBorder(theme.accent, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                        .frame(width: width * (threshold - fill))
                        .offset(x: width * fill)
                }
                if isCurrent {
                    RoundedRectangle(cornerRadius: 1)
                        .fill(theme.textPrimary)
                        .frame(width: 2, height: height + 10)
                        .offset(x: width * threshold - 1)
                }
            }
            .frame(height: height)
            .frame(maxHeight: .infinity)
        }
        .frame(height: height + 10)
        .animation(WTAnimation.fade, value: line.fill)
    }
}

/// Тло картки нових дизайнів (`.card` макета): відступи, колір картки, радіус і тінь.
struct WTCardSurface: ViewModifier {
    @Environment(\.wtTheme) private var theme
    var isOn = true
    var vertical: CGFloat = 20

    func body(content: Content) -> some View {
        if isOn {
            content
                .padding(.vertical, vertical)
                .padding(.horizontal, 20)
                .background(theme.card, in: RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
                .wtPrintFrame(RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
                .wtShadow(.card)
        } else {
            content
        }
    }
}

public extension View {
    /// Тло картки нових дизайнів (`.card` макета) довкола довільного вмісту.
    func wtCardSurface() -> some View { modifier(WTCardSurface()) }
}

/// Картка дня в календарі (`[data-day]` макета): дата з міткою, випите й рядки частин доби.
public struct WTDayCard: View {
    @Environment(\.wtTheme) private var theme
    private let title: String
    private let tag: String?
    private let tagIcon: WTLineIconName?
    private let amount: String
    private let unit: String
    private let caption: String
    private let lines: [WTEvennessLine]
    private let threshold: Double

    public init(title: String, tag: String?, tagIcon: WTLineIconName?, amount: String, unit: String, caption: String,
                lines: [WTEvennessLine], threshold: Double) {
        self.title = title
        self.tag = tag
        self.tagIcon = tagIcon
        self.amount = amount
        self.unit = unit
        self.caption = caption
        self.lines = lines
        self.threshold = threshold
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title).font(WTFont.text(16, .semibold)).foregroundStyle(theme.textPrimary)
                Spacer(minLength: 8)
                if let tag { WTTag(tag, icon: tagIcon) }
            }
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(amount).font(WTFont.number(32, .bold)).foregroundStyle(theme.textPrimary)
                Text("\(unit) · \(caption)").font(WTFont.text(12, .regular)).foregroundStyle(theme.textMuted)
            }
            .padding(.top, 12)
            if !lines.isEmpty {
                WTEvennessCard(title: nil, lines: lines, threshold: threshold, framed: false)
                    .padding(.top, 16)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(WTCardSurface())
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Тонкі бари

/// Стовпчик графіка обʼєму нових дизайнів.
public struct WTThinBar: Identifiable, Equatable, Sendable {
    public let id: String
    /// Підпис під стовпчиком; `nil` — без підпису (у місяці підписано кожен сьомий день).
    public let label: String?
    public let value: Double
    public let isMet: Bool
    public let isToday: Bool

    public init(id: String, label: String?, value: Double, isMet: Bool, isToday: Bool) {
        self.id = id
        self.label = label
        self.value = value
        self.isMet = isMet
        self.isToday = isToday
    }
}

/// Графік без декору (`svg.chart` макета): тонкі бари по центру слотів, пунктир норми, синє — дні з нормою.
/// Широкі сині бруски з'їли б більше десятої частини екрана на акцент.
public struct WTThinBarChart: View {
    @Environment(\.wtTheme) private var theme
    private let bars: [WTThinBar]
    private let maxValue: Double
    private let goalValue: Double
    private let accessibilityText: String

    static let height: CGFloat = 170
    static let top: CGFloat = 8
    static let bottom: CGFloat = 24
    static let maxBarWidth: CGFloat = 22

    public init(bars: [WTThinBar], maxValue: Double, goalValue: Double, accessibilityLabel: String) {
        self.bars = bars
        self.maxValue = maxValue
        self.goalValue = goalValue
        self.accessibilityText = accessibilityLabel
    }

    public var body: some View {
        Canvas { context, size in
            draw(in: &context, size: size)
        }
        .frame(height: Self.height)
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        guard !bars.isEmpty else { return }
        let plot = size.height - Self.top - Self.bottom
        let top = max(maxValue, goalValue, 1)
        let slot = size.width / CGFloat(bars.count)
        let width = min(Self.maxBarWidth, slot * 0.5)
        for (index, bar) in bars.enumerated() {
            let height = max(4, CGFloat(bar.value / top) * plot)
            let x = CGFloat(index) * slot + (slot - width) / 2
            let rect = CGRect(x: x, y: size.height - Self.bottom - height, width: width, height: height)
            let path = Path(roundedRect: rect, cornerRadius: min(width / 2, 6))
            if bar.isMet {
                context.wtFillWater(path, theme: theme, narrow: true)
            } else if theme.isTextured {
                // «Графіти»: день без норми — растр у рамці (`.chart .b0`).
                context.wtFill(path, texture: .dots, color: theme.textPrimary.opacity(WTTheme.rasterOpacity))
                context.stroke(path, with: .color(theme.lineStrongColor), lineWidth: 1)
            } else {
                context.fill(path, with: .color(theme.chip))
            }
            if let label = bar.label {
                let text = Text(label)
                    .font(WTFont.overline(11, bar.isToday ? .bold : .regular))
                    .foregroundColor(bar.isToday ? theme.textPrimary : theme.textMuted)
                context.draw(text, at: CGPoint(x: x + width / 2, y: size.height - 4), anchor: .bottom)
            }
        }
        let goalY = Self.top + (1 - CGFloat(goalValue / top)) * plot
        var line = Path()
        line.move(to: CGPoint(x: 0, y: goalY))
        line.addLine(to: CGPoint(x: size.width, y: goalY))
        context.stroke(line, with: .color(theme.textPrimary), style: StrokeStyle(lineWidth: 1.2, dash: [3, 5]))
    }
}

// MARK: - Теплокарта

/// Рядок теплокарти: день тижня й рівні 0…3 по годинах.
public struct WTHeatRow: Identifiable, Equatable, Sendable {
    public let id: Int
    public let label: String
    public let levels: [Int]

    public init(id: Int, label: String, levels: [Int]) {
        self.id = id
        self.label = label
        self.levels = levels
    }
}

/// «Коли ти пʼєш» (`.hm` макета): чотири рівні одного синього, а не градієнт.
public struct WTHeatGrid: View {
    @Environment(\.wtTheme) private var theme
    private let columns: [String]
    private let rows: [WTHeatRow]

    public init(columns: [String], rows: [WTHeatRow]) {
        self.columns = columns
        self.rows = rows
    }

    public var body: some View {
        Grid(horizontalSpacing: 5, verticalSpacing: 5) {
            GridRow {
                Color.clear.frame(width: 28, height: 1)
                ForEach(Array(columns.enumerated()), id: \.offset) { _, title in
                    Text(title)
                        .font(WTFont.overline(11, .regular))
                        .foregroundStyle(theme.textMuted)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                }
            }
            ForEach(rows) { row in
                GridRow {
                    Text(row.label)
                        .font(WTFont.overline(11, .regular))
                        .foregroundStyle(theme.textMuted)
                        .frame(width: 28, alignment: .leading)
                    ForEach(Array(row.levels.enumerated()), id: \.offset) { _, level in
                        cell(level)
                            .frame(height: 26)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// «Графіти»: чотири щільності однієї фарби — тінь чорнила, растр води, штрих, суцільна вода (`.hm i.l0…l3`).
    @ViewBuilder
    private func cell(_ level: Int) -> some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        switch level {
        case ...0: shape.fill(theme.isTextured ? theme.textPrimary.opacity(Self.emptyInk) : theme.line)
        case 1: shape.wtWaterRaster(theme.chip)
        case 2: shape.wtHatch(theme.accent.opacity(0.45))
        default: shape.fill(theme.accent)
        }
    }

    static let emptyInk: Double = 0.08
}

// MARK: - Календар кільцями

/// День календаря нових дизайнів: синя дуга — частка норми, заливка — норму закрито, сьогодні — інверсне коло.
public struct WTRingDay: Identifiable, Equatable, Sendable {
    public let id: String
    /// `nil` — порожня клітинка до першого числа.
    public let number: Int?
    public let fraction: Double
    public let isMet: Bool
    public let isToday: Bool
    public let isFuture: Bool
    public let isFrozen: Bool
    public let isSelected: Bool
    public let accessibilityLabel: String

    public init(id: String, number: Int?, fraction: Double, isMet: Bool, isToday: Bool, isFuture: Bool,
                isFrozen: Bool, isSelected: Bool, accessibilityLabel: String = "") {
        self.id = id
        self.number = number
        self.fraction = fraction
        self.isMet = isMet
        self.isToday = isToday
        self.isFuture = isFuture
        self.isFrozen = isFrozen
        self.isSelected = isSelected
        self.accessibilityLabel = accessibilityLabel
    }
}

/// Місяць кільцями (`.cal` макета). Порожні клітинки й заголовки днів — з власними ідентифікаторами: однакові 0…6
/// в одному `LazyVGrid` злили б комірки.
public struct WTRingCalendar: View {
    @Environment(\.wtTheme) private var theme
    private let weekdays: [String]
    private let days: [WTRingDay]
    private let identifierPrefix: String
    private let onSelect: (WTRingDay) -> Void

    static let cell: CGFloat = 42

    public init(weekdays: [String], days: [WTRingDay], identifierPrefix: String,
                onSelect: @escaping (WTRingDay) -> Void) {
        self.weekdays = weekdays
        self.days = days
        self.identifierPrefix = identifierPrefix
        self.onSelect = onSelect
    }

    public var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 8) {
            ForEach(Array(weekdays.enumerated()), id: \.offset) { _, title in
                Text(title)
                    .font(WTFont.overline(12, .regular))
                    .foregroundStyle(theme.textMuted)
                    .padding(.bottom, 4)
                    .id("wd.\(title)")
            }
            ForEach(days) { day in
                if day.number == nil {
                    Color.clear.frame(width: Self.cell, height: Self.cell)
                } else {
                    Button { onSelect(day) } label: { cell(day) }
                        .buttonStyle(WTPressStyle())
                        .disabled(day.isFuture)
                        .accessibilityLabel(day.accessibilityLabel)
                        .accessibilityAddTraits(day.isSelected ? .isSelected : [])
                        .accessibilityIdentifier("\(identifierPrefix).\(day.number ?? 0)")
                }
            }
        }
    }

    private func cell(_ day: WTRingDay) -> some View {
        let ink = day.isToday ? theme.onInverseColor : (day.isFuture ? theme.textMuted : theme.textPrimary)
        return ZStack {
            if day.isToday {
                Circle().fill(theme.inverseColor)
            } else if day.isMet {
                Circle().wtWaterRaster(theme.chip)
            } else if !day.isFuture {
                // «Графіти»: доріжка кільця — пунктир сильнішою межею (`.dc svg.r .tr`).
                Circle().strokeBorder(theme.isTextured ? theme.lineStrongColor : theme.line,
                                      style: StrokeStyle(lineWidth: 2.5, dash: theme.isTextured ? [1, 2.2] : []))
                Circle()
                    .inset(by: 1.25)
                    .trim(from: 0, to: min(1, max(0, day.fraction)))
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            if day.isFrozen {
                WTLineIcon(.snow, size: 16, color: ink)
            } else {
                Text("\(day.number ?? 0)")
                    .font(WTFont.text(14, day.isFuture ? .medium : .semibold))
                    .foregroundStyle(ink)
            }
        }
        .frame(width: Self.cell, height: Self.cell)
        .overlay {
            if day.isSelected {
                Circle().strokeBorder(theme.textPrimary, lineWidth: 1.5).padding(-3.5)
            }
        }
        .contentShape(Circle())
    }
}

/// Легенда календаря: норма, частка норми, заморожено.
public struct WTRingLegend: View {
    @Environment(\.wtTheme) private var theme

    public init() {}

    public var body: some View {
        HStack(spacing: 16) {
            item("норма") { Circle().wtWaterRaster(theme.chip).frame(width: 12, height: 12) }
            item("частка норми") {
                Circle()
                    .trim(from: 0, to: 0.6)
                    .stroke(theme.accent, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 11, height: 11)
            }
            item("заморожено") { WTLineIcon(.snow, size: 14, color: theme.textMuted) }
        }
        .font(WTFont.text(12, .regular))
        .foregroundStyle(theme.textMuted)
        .accessibilityElement(children: .combine)
    }

    private func item<Mark: View>(_ title: String, @ViewBuilder mark: () -> Mark) -> some View {
        HStack(spacing: 6) {
            mark()
            Text(title)
        }
    }
}

// MARK: - Прогрес

/// Рівень (`.inv` макета): єдиний контрастний блок вкладки. Буст — мітка на ній, там, де видно, що він множить.
public struct WTLevelCard: View {
    @Environment(\.wtTheme) private var theme
    private let level: Int
    private let fraction: Double
    private let xpCaption: String
    private let nextCaption: String
    private let boost: String?
    private let isWaiting: Bool

    /// - Parameters:
    ///   - boost: «×2 до 00:00», поки діє буст.
    ///   - isWaiting: на шляху рівнів чекає вибір чи 🎁 — крапка біля надрядка.
    public init(level: Int, fraction: Double, xpCaption: String, nextCaption: String, boost: String?,
                isWaiting: Bool) {
        self.level = level
        self.fraction = fraction
        self.xpCaption = xpCaption
        self.nextCaption = nextCaption
        self.boost = boost
        self.isWaiting = isWaiting
    }

    public var body: some View {
        let ink = theme.onInverseColor
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                WTOverline("Рівень", color: ink.opacity(0.7))
                if isWaiting {
                    // Чорнилом картки: «помаранчевий» нових дизайнів — темний і на інверсній картці зник би.
                    Circle().fill(ink).frame(width: 8, height: 8)
                }
                Spacer(minLength: 8)
                if let boost { WTTag(boost, icon: .zap, outlined: ink) }
            }
            Text("\(level)")
                .font(WTFont.number(80, .bold))
                .foregroundStyle(ink)
                .padding(.top, 6)
            WTLineBar(fraction: fraction, track: ink.opacity(0.16), ink: ink)
                .padding(.top, 16)
            HStack {
                Text(xpCaption)
                Spacer(minLength: 8)
                Text(nextCaption)
            }
            .font(WTFont.text(12, .regular))
            .foregroundStyle(ink.opacity(0.7))
            .padding(.top, 10)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .wtInverseSurface()
    }
}

/// Плитка призу (`.tile` макета): мініатюра значка, кількість і назва.
public struct WTPrizeTile: View {
    @Environment(\.wtTheme) private var theme
    private let emoji: String
    private let title: String
    private let count: Int
    private let isNew: Bool
    private let action: () -> Void

    public init(emoji: String, title: String, count: Int, isNew: Bool, action: @escaping () -> Void) {
        self.emoji = emoji
        self.title = title
        self.count = count
        self.isNew = isNew
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    WTThumb { WTGlyph(emoji, size: 23) }
                        .overlay(alignment: .topTrailing) {
                            if isNew {
                                Circle().fill(WTColor.orange).frame(width: 10, height: 10).offset(x: 2, y: -2)
                            }
                        }
                    Spacer(minLength: 8)
                    Text("×\(count)")
                        .font(WTFont.number(24, .bold))
                        .foregroundStyle(theme.textPrimary)
                }
                Text(title)
                    .font(WTFont.text(16, .semibold))
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtPrintFrame(RoundedRectangle(cornerRadius: WTRadius.card, style: .continuous))
            .wtShadow(.card)
        }
        .buttonStyle(WTPressStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(count)")
        .accessibilityAddTraits(.isButton)
    }
}

/// Значок досягнення (`.bdg` макета): відкрите — мʼяке коло й значок чорнилом; у процесі — синя дуга прогресу;
/// закрите — лише обведення.
public struct WTBadgeCircle: View {
    @Environment(\.wtTheme) private var theme
    private let emoji: String
    private let isUnlocked: Bool
    private let fraction: Double
    private let isNew: Bool

    public static let side: CGFloat = 72

    public init(emoji: String, isUnlocked: Bool, fraction: Double, isNew: Bool) {
        self.emoji = emoji
        self.isUnlocked = isUnlocked
        self.fraction = fraction
        self.isNew = isNew
    }

    public var body: some View {
        ZStack {
            if isUnlocked {
                Circle().wtRaster(theme.chip)
            } else {
                Circle().strokeBorder(theme.isTextured ? theme.lineStrongColor : theme.line,
                                      lineWidth: theme.isTextured ? 1.2 : 1.5)
                if fraction > 0 {
                    Circle()
                        .inset(by: 1.25)
                        .trim(from: 0, to: min(1, fraction))
                        .stroke(theme.accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
            }
            WTGlyph(emoji, size: 25, color: isUnlocked ? theme.textPrimary : theme.textMuted)
        }
        .frame(width: Self.side, height: Self.side)
        .overlay(alignment: .topTrailing) {
            if isNew { Circle().fill(WTColor.orange).frame(width: 12, height: 12).offset(x: -4, y: 4) }
        }
    }
}

#Preview("Статистика й прогрес") {
    let theme = WTTheme.make(.monochrome, dark: false)
    ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            WTTabTitle("Статистика")
            WTEvennessCard(title: "Рівномірність", detail: "сьогодні", lines: [
                .init(id: 0, title: "Ранок", caption: "до 12:00", fill: 1, phase: .past, value: "✓ 750",
                      isEmphasized: true, showsGap: false),
                .init(id: 1, title: "День", caption: "до 17:00", fill: 0.4, phase: .current, value: "ще 350",
                      isEmphasized: true, showsGap: true),
                .init(id: 2, title: "Вечір", caption: "до 23:00", fill: 0, phase: .future, value: "ціль 670",
                      isEmphasized: false, showsGap: false)
            ], threshold: 0.9)
            WTThinBarChart(bars: (0..<7).map {
                WTThinBar(id: "\($0)", label: ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"][$0],
                          value: $0 == 6 ? 1000 : 2100, isMet: $0 != 6, isToday: $0 == 6)
            }, maxValue: 2500, goalValue: 2000, accessibilityLabel: "")
            WTHeatGrid(columns: ["06", "", "10", "", "14"], rows: [
                .init(id: 0, label: "Пн", levels: [0, 1, 2, 3, 1]),
                .init(id: 1, label: "Вт", levels: [1, 3, 2, 0, 1])
            ])
            WTLevelCard(level: 7, fraction: 0.68, xpCaption: "340 / 500 XP", nextCaption: "до 8-го — 160",
                        boost: "×2 до 00:00", isWaiting: true)
            HStack { WTBadgeCircle(emoji: "🏺", isUnlocked: true, fraction: 1, isNew: true)
                WTBadgeCircle(emoji: "🏔", isUnlocked: false, fraction: 0.86, isNew: false) }
        }
        .padding(24)
    }
    .background(theme.screen)
    .environment(\.wtTheme, theme)
}
