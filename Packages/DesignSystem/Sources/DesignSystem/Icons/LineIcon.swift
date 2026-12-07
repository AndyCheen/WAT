import SwiftUI

/// Елемент значка — `path`, `rect` чи `circle` SVG макета.
enum WTLineIconElement {
    /// `line` — контур, а в заповненому стані (обрана вкладка) — ще й заливка; `lineOnly` — завжди лише контур
    /// (`fill="none"` у макеті, корінець книжки); `solid` — завжди залитий (`fill="currentColor"`).
    enum Mode { case line, lineOnly, solid }

    case path(String, Mode)
    case rect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, radius: CGFloat, Mode)
    case circle(cx: CGFloat, cy: CGFloat, r: CGFloat, Mode)

    var mode: Mode {
        switch self {
        case .path(_, let mode), .rect(_, _, _, _, _, let mode), .circle(_, _, _, let mode): return mode
        }
    }

    var path: Path {
        switch self {
        case .path(let data, _):
            return SVGPath.path(data)
        case let .rect(x, y, width, height, radius, _):
            return Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius,
                        style: .circular)
        case let .circle(cx, cy, r, _):
            return Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        }
    }
}

/// Лінійний значок нових дизайнів (WAT-72): сітка 24, обведення 1,5, круглі кінці — як `svg.i` макетів.
/// Шляхи розбираються раз на значок і кешуються: значки стоять у сітках досягнень по сотні.
public struct WTLineIcon: View {
    private let name: WTLineIconName
    private let size: CGFloat
    private let color: Color?
    private let lineWidth: CGFloat
    private let filled: Bool

    @Environment(\.wtTheme) private var theme

    /// - Parameters:
    ///   - lineWidth: товщина на сітці 24 — як `stroke-width` макета (1,5; у кружках і плитках — 1,3–1,4).
    ///   - filled: заповнений стан — обрана вкладка нижньої панелі.
    public init(_ name: WTLineIconName, size: CGFloat = 24, color: Color? = nil, lineWidth: CGFloat = 1.5,
                filled: Bool = false) {
        self.name = name
        self.size = size
        self.color = color
        self.lineWidth = lineWidth
        self.filled = filled
    }

    public var body: some View {
        let shapes = WTLineIconCache.shapes(for: name)
        let ink = color ?? theme.textPrimary
        Canvas { context, canvas in
            let scale = canvas.width / 24
            context.scaleBy(x: scale, y: scale)
            if filled, let fill = shapes.fillWhenFilled { context.fill(fill, with: .color(ink)) }
            if let solid = shapes.solid { context.fill(solid, with: .color(ink)) }
            context.stroke(
                shapes.stroke,
                with: .color(ink),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
            )
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Розібрані шляхи значків. Доступ — лише з головного потоку (в'юшки), тож без замків.
@MainActor
enum WTLineIconCache {
    struct Shapes {
        let stroke: Path
        let fillWhenFilled: Path?
        let solid: Path?
    }

    private static var cache: [WTLineIconName: Shapes] = [:]

    static func shapes(for name: WTLineIconName) -> Shapes {
        if let hit = cache[name] { return hit }
        var stroke = Path(), fillable = Path(), solid = Path()
        for element in name.elements {
            let path = element.path
            switch element.mode {
            case .line:
                stroke.addPath(path)
                fillable.addPath(path)
            case .lineOnly:
                stroke.addPath(path)
            case .solid:
                // У макеті й залитий елемент обведений (`svg.i` дає `stroke` усім) — інакше він тонший за сусідів.
                stroke.addPath(path)
                solid.addPath(path)
            }
        }
        let shapes = Shapes(stroke: stroke, fillWhenFilled: fillable.isEmpty ? nil : fillable,
                            solid: solid.isEmpty ? nil : solid)
        cache[name] = shapes
        return shapes
    }
}
