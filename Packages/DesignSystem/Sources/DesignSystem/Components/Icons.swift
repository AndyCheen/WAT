import SwiftUI

/// Іконки з макета. Ті, що є в SF Symbols, беремо звідти; краплю рівня малюємо шляхом,
/// бо саме її форма — впізнаваний елемент шапки 1a.
public enum WTIcons {
    @ViewBuilder
    public static func chevronLeft(color: Color, size: CGFloat = 16) -> some View {
        if let line = lineIcon(.chevronLeft, color: color, size: size) {
            line
        } else {
            Image(systemName: "chevron.left")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    public static func chevronRight(color: Color, size: CGFloat = 16) -> some View {
        if let line = lineIcon(.chevronRight, color: color, size: size) {
            line
        } else {
            Image(systemName: "chevron.right")
                .font(.system(size: size, weight: .semibold))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    public static func gear(color: Color, size: CGFloat = 20) -> some View {
        if let line = lineIcon(.gear, color: color, size: size) {
            line
        } else {
            Image(systemName: "gearshape")
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    public static func close(color: Color, size: CGFloat = 12) -> some View {
        if let line = lineIcon(.close, color: color, size: size) {
            line
        } else {
            Image(systemName: "xmark")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    public static func trash(color: Color, size: CGFloat = 15) -> some View {
        if let line = lineIcon(.trash, color: color, size: size) {
            line
        } else {
            Image(systemName: "trash")
                .font(.system(size: size, weight: .medium))
                .foregroundStyle(color)
        }
    }

    /// «?» — довідник («Звідки XP» у вікні шляху рівнів).
    @ViewBuilder
    public static func question(color: Color, size: CGFloat = 16) -> some View {
        if let line = lineIcon(.question, color: color, size: size) {
            line
        } else {
            Image(systemName: "questionmark")
                .font(.system(size: size, weight: .bold))
                .foregroundStyle(color)
        }
    }

    @ViewBuilder
    public static func check(color: Color, size: CGFloat = 13) -> some View {
        if let line = lineIcon(.check, color: color, size: size) {
            line
        } else {
            Image(systemName: "checkmark")
                .font(.system(size: size, weight: .heavy))
                .foregroundStyle(color)
        }
    }

    /// Нові дизайни (WAT-72) — лінійні значки макетів замість SF Symbols. `size` — кегль символу; лінійний значок
    /// на сітці 24 має поля, тож рамка більша, щоб видима частина лишилась того самого розміру.
    static func lineIcon(_ name: WTLineIconName, color: Color, size: CGFloat) -> WTLineIcon? {
        guard WTDesign.active != .classic else { return nil }
        return WTLineIcon(name, size: (size * 1.4).rounded(), color: color, lineWidth: 1.7)
    }

    /// Лійка фільтра. Малюємо шляхом з макета: у SF Symbols лійки немає, а
    /// `line.3.horizontal.decrease` читається як «сортування», не як «фільтр».
    public static func filter(color: Color, size: CGFloat = 15) -> some View {
        WTFunnelShape()
            .stroke(color, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
    }
}

/// Лійка — `M2 3h12l-4.6 5.2v4.1L6.6 14V8.2z` у сітці 16 × 16 (Design/Achievements.html).
public struct WTFunnelShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        let sx = rect.width / 16, sy = rect.height / 16
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy) }
        var path = Path()
        path.move(to: p(2, 3))
        path.addLine(to: p(14, 3))
        path.addLine(to: p(9.4, 8.2))
        path.addLine(to: p(9.4, 12.3))
        path.addLine(to: p(6.6, 14))
        path.addLine(to: p(6.6, 8.2))
        path.closeSubpath()
        return path
    }
}

/// Крапля з номером рівня — кнопка переходу на екран прогресу (макет 1a).
public struct WTDropShape: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        // Пропорції з макета: M12 2s7 8 7 13a7 7 0 0 1-14 0c0-5 7-13 7-13z
        let w = rect.width, h = rect.height
        var path = Path()
        path.move(to: CGPoint(x: 0.5 * w, y: 0.083 * h))
        path.addCurve(
            to: CGPoint(x: 0.79 * w, y: 0.625 * h),
            control1: CGPoint(x: 0.79 * w, y: 0.42 * h),
            control2: CGPoint(x: 0.79 * w, y: 0.5 * h)
        )
        path.addArc(
            center: CGPoint(x: 0.5 * w, y: 0.625 * h),
            radius: 0.29 * w,
            startAngle: .degrees(0),
            endAngle: .degrees(180),
            clockwise: false
        )
        path.addCurve(
            to: CGPoint(x: 0.5 * w, y: 0.083 * h),
            control1: CGPoint(x: 0.21 * w, y: 0.5 * h),
            control2: CGPoint(x: 0.21 * w, y: 0.42 * h)
        )
        path.closeSubpath()
        return path
    }
}

public struct WTLevelDrop: View {
    private let level: Int
    private let color: Color
    private let size: CGFloat
    private let hasBadge: Bool
    private let badgeBorder: Color
    /// Цифра на краплі — `onAccent` теми: у «Графіті» темної теми крапля світла.
    private let ink: Color

    public init(level: Int, color: Color, ink: Color = .white, size: CGFloat = 30, hasBadge: Bool = false,
                badgeBorder: Color = .white) {
        self.level = level
        self.color = color
        self.ink = ink
        self.size = size
        self.hasBadge = hasBadge
        self.badgeBorder = badgeBorder
    }

    public var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                WTDropShape().fill(color)
                Text("\(level)")
                    .font(WTFont.number(size * 0.4, .bold))
                    .foregroundStyle(ink)
                    .offset(y: size * 0.09)
            }
            .frame(width: size, height: size)

            if hasBadge {
                Circle()
                    .fill(WTColor.orange)
                    .frame(width: 7, height: 7)
                    .overlay(Circle().stroke(badgeBorder, lineWidth: 1.5))
                    .offset(x: 1, y: -1)
            }
        }
        .frame(width: size, height: size)
    }
}

/// «⚡×2» — діє подвійний XP, на донаті рівня (3f). На краплі головного екрана бейджа
/// немає свідомо (рішення від 27.09.2026): шапка 1a лишається без змін.
struct WTBoostBadge: View {
    @Environment(\.wtTheme) private var theme
    let label: String
    let fontSize: CGFloat
    let border: Color

    var body: some View {
        Text(label)
            .font(WTFont.text(fontSize, .heavy))
            .foregroundStyle(WTColor.onInk)
            .padding(.horizontal, fontSize * 0.5)
            .padding(.vertical, fontSize * 0.2)
            .background(WTColor.orange, in: Capsule())
            .overlay(Capsule().stroke(border, lineWidth: 2))
            .accessibilityHidden(true)
    }
}

/// Довга серія в шапці: число днів і одна крапля замість рядка крапок (WAT-10).
///
/// Колір розведений навмисне: помаранчева тут тільки крапля, число — звичайний
/// текстовий колір теми. Дві помаранчеві плями поруч перетягували б увагу з кільця,
/// а крапля лишається впізнаваною й сама.
public struct WTStreakDrop: View {
    private let count: Int
    private let numberColor: Color
    private let dropColor: Color
    private let size: CGFloat

    public init(count: Int, numberColor: Color, dropColor: Color = WTColor.orange, size: CGFloat = 26) {
        self.count = count
        self.numberColor = numberColor
        self.dropColor = dropColor
        self.size = size
    }

    @Environment(\.wtTheme) private var theme

    public var body: some View {
        if theme.design == .classic {
            HStack(spacing: 4) {
                Text("\(count)")
                    .font(WTFont.number(20, .medium))
                    .foregroundStyle(numberColor)
                WTDropShape()
                    .fill(dropColor)
                    .frame(width: size, height: size)
            }
        } else {
            // Нові дизайни — пігулка з контуром (`.pillo` макетів): лінійна крапля й число, без помаранчевого.
            HStack(spacing: 6) {
                WTLineIcon(.drop, size: 18, color: numberColor, lineWidth: 1.6)
                Text("\(count)")
                    .font(WTFont.number(15, .semibold))
                    .foregroundStyle(numberColor)
            }
            .padding(.horizontal, 12)
            .frame(height: 36)
            .overlay(Capsule().strokeBorder(theme.line, lineWidth: 1.5))
        }
    }
}
