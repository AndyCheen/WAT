import SwiftUI
import CoreGraphics

// Фактура «Графітів» (WAT-76, секції «Дизайн-система» й «ФАКТУРА» `Design/Styles/Graphite.html` і `GraphiteBlue.html`):
// те, що там замінює колір. Словник макета — штрих — обʼєм води; растр — ціль, тло, «ще не»; суцільне чорнило — дія,
// «закрито», сьогодні; риски — шкала часу; зерно — папір під усім. В інших дизайнах кожен виклик тут — звичайна заливка,
// тож компоненти розгалужуються не за дизайном, а за роллю («вода», «доріжка»).

/// Малюнок фактури.
public enum WTTexture: Equatable, Sendable {
    /// Штрих (`--hatch`): лінії «/» 1,2 pt через 4,2 pt.
    case hatch
    /// Растр (`--dots`): крапки через 5 pt.
    case dots
}

public extension WTDesign {
    /// Чи є в дизайні фактура замість кольору.
    var isTextured: Bool { self == .graphite || self == .graphiteBlue }

    /// Штрих і у вузьких смугах та стовпчиках. У «Графіті · синьому» там суцільний синій: на 8–16 pt штрих рябить
    /// (пом'якшення 2 у макеті).
    var hatchesNarrow: Bool { self == .graphite }

    /// Моноширинні мітки («+30 XP»). У «синьому» моноширинні лише надрядки й підписи осей (пом'якшення 3).
    var monoTags: Bool { self == .graphite }

    /// Прозорість зерна паперу: у «Графіті» — повне, у «синьому» вдвічі слабше, а в темній темі ледь помітне —
    /// на весь екран воно місцями читалось як бруд (пом'якшення 1).
    func grainOpacity(dark: Bool) -> Double {
        switch self {
        case .graphite: return 1
        case .graphiteBlue: return dark ? 0.22 : 0.5
        case .classic, .monochrome: return 0
        }
    }
}

public extension WTTheme {
    var isTextured: Bool { design.isTextured }

    /// Сильніша межа (`--border-strong`): обведення кнопок, доріжка циферблата. Без неї — звичайна лінія.
    var lineStrongColor: Color { lineStrong ?? line }

    /// Вода на інверсній картці (`.inv{--water:var(--water-inv)}`): у «Графіті» вода — те саме чорнило, що й текст,
    /// тож на темній картці вона світла, як її текст. В інших дизайнах вода кольорова й видна на обох.
    var inverseWater: Color { design == .graphite ? onInverseColor : accent }

    /// Растр чорнила — 46 % (`--dots`); вода — 52 % (`--wdots`).
    static let rasterOpacity: Double = 0.46
    static let waterRasterOpacity: Double = 0.52
}

// MARK: - Малювання

enum WTTextureMetrics {
    /// Крок штриха — 4,2 pt поперек ліній; по горизонталі це 4,2 · √2.
    static let hatchPeriod: CGFloat = 4.2
    static let hatchWidth: CGFloat = 1.25
    static let dotsPeriod: CGFloat = 5
    static let dotRadius: CGFloat = 1.2
    /// Рамка води штрихом — `inset 0 0 0 1.4px var(--water)`: половина лінії, що лягає всередину фігури.
    static let waterFrame: CGFloat = 1.4
}

public extension GraphicsContext {
    /// Заливає фігуру фактурою. Малюнок прив'язаний до початку координат контексту, а не до фігури: сусідні фігури
    /// (дуги, стовпчики) мають спільну сітку, і штрих не «стрибає» між ними.
    func wtFill(_ path: Path, texture: WTTexture, color: Color) {
        let bounds = path.boundingRect
        guard !bounds.isEmpty else { return }
        var layer = self
        layer.clip(to: path)
        switch texture {
        case .hatch:
            // Лінія «/» — це x + y = c; крок c уздовж горизонталі.
            let step = WTTextureMetrics.hatchPeriod * 2.0.squareRoot()
            var c = (floor((bounds.minX + bounds.minY) / step)) * step
            var lines = Path()
            while c <= bounds.maxX + bounds.maxY {
                lines.move(to: CGPoint(x: c - bounds.maxY, y: bounds.maxY))
                lines.addLine(to: CGPoint(x: c - bounds.minY, y: bounds.minY))
                c += step
            }
            layer.stroke(lines, with: .color(color), lineWidth: WTTextureMetrics.hatchWidth)
        case .dots:
            let step = WTTextureMetrics.dotsPeriod, r = WTTextureMetrics.dotRadius
            var dots = Path()
            var y = floor(bounds.minY / step) * step + step / 2
            while y < bounds.maxY + r {
                var x = floor(bounds.minX / step) * step + step / 2
                while x < bounds.maxX + r {
                    dots.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
                    x += step
                }
                y += step
            }
            layer.fill(dots, with: .color(color))
        }
    }

    /// Вода: у «Графітах» — штрих у рамці кольору води (`.ev .bar i`, `.chart .b1`), інакше суцільна.
    /// - Parameter narrow: вузька смуга чи стовпчик — у «синьому» там суцільний синій.
    func wtFillWater(_ path: Path, theme: WTTheme, narrow: Bool = false) {
        guard theme.isTextured, !narrow || theme.design.hatchesNarrow else {
            fill(path, with: .color(theme.accent))
            return
        }
        wtFill(path, texture: .hatch, color: theme.accent)
        var frame = self
        frame.clip(to: path)
        frame.stroke(path, with: .color(theme.accent), lineWidth: WTTextureMetrics.waterFrame * 2)
    }
}

// MARK: - Фігури

/// Фігура, залита за роллю: у «Графітах» — фактурою, інакше — кольором.
public struct WTTexturedShape<S: Shape>: View {
    public enum Role: Equatable {
        /// Обʼєм води — штрих у рамці.
        case water(narrow: Bool)
        /// Доріжка, ціль, «ще не» — растр чорнила; інакше `fallback`.
        case raster(ink: Color?, fallback: Color)
        /// Ціль під водою — растр кольору води (`--wdots`); інакше `fallback`.
        case waterRaster(fallback: Color)
        /// Штрих без рамки — середня щільність теплокарти; інакше `fallback`.
        case hatch(fallback: Color)
    }

    @Environment(\.wtTheme) private var theme
    private let shape: S
    private let role: Role

    public init(_ shape: S, role: Role) {
        self.shape = shape
        self.role = role
    }

    public var body: some View {
        if let plain = plainColor {
            shape.fill(plain)
        } else {
            Canvas { context, size in
                let path = shape.path(in: CGRect(origin: .zero, size: size))
                switch role {
                case .water(let narrow): context.wtFillWater(path, theme: theme, narrow: narrow)
                case .raster(let ink, _):
                    context.wtFill(path, texture: .dots,
                                   color: (ink ?? theme.textPrimary).opacity(WTTheme.rasterOpacity))
                case .waterRaster:
                    context.wtFill(path, texture: .dots, color: theme.accent.opacity(WTTheme.waterRasterOpacity))
                case .hatch:
                    context.wtFill(path, texture: .hatch, color: theme.accent)
                }
            }
            .accessibilityHidden(true)
        }
    }

    /// Колір без фактури — поточний дизайн, «Монохром» і вузька вода «синього».
    private var plainColor: Color? {
        switch role {
        case .water(let narrow):
            return theme.isTextured && (!narrow || theme.design.hatchesNarrow) ? nil : theme.accent
        case .raster(_, let fallback), .waterRaster(let fallback), .hatch(let fallback):
            return theme.isTextured ? nil : fallback
        }
    }
}

public extension Shape {
    /// Обʼєм води: у «Графітах» — штрих.
    func wtWater(narrow: Bool = false) -> WTTexturedShape<Self> { WTTexturedShape(self, role: .water(narrow: narrow)) }

    /// Доріжка й тло: у «Графітах» — растр чорнила (`ink` — на інверсній картці її текст), інакше `fallback`.
    func wtRaster(_ fallback: Color, ink: Color? = nil) -> WTTexturedShape<Self> {
        WTTexturedShape(self, role: .raster(ink: ink, fallback: fallback))
    }

    /// Штрих без рамки: у «Графітах» — штрих кольору води, інакше `fallback`.
    func wtHatch(_ fallback: Color) -> WTTexturedShape<Self> { WTTexturedShape(self, role: .hatch(fallback: fallback)) }

    /// Ціль, закрита водою (день календаря з нормою): у «Графітах» — растр кольору води.
    func wtWaterRaster(_ fallback: Color) -> WTTexturedShape<Self> {
        WTTexturedShape(self, role: .waterRaster(fallback: fallback))
    }
}

// MARK: - Друк: волосяна рамка й пунктир

public extension View {
    /// Рамка картки «Графітів» (`.card,.group{box-shadow:inset 0 0 0 1px var(--border)}`) — аркуш замість тіні.
    func wtPrintFrame<S: InsettableShape>(_ shape: S) -> some View {
        modifier(WTPrintFrame(shape: shape))
    }
}

struct WTPrintFrame<S: InsettableShape>: ViewModifier {
    @Environment(\.wtTheme) private var theme
    let shape: S

    func body(content: Content) -> some View {
        content.overlay {
            if theme.isTextured { shape.strokeBorder(theme.line, lineWidth: 1).allowsHitTesting(false) }
        }
    }
}

/// Роздільник рядків групи: у «Графітах» — пунктир сильнішою межею (`.li{border-bottom:1px dashed}`), як у бланку.
public struct WTRowDivider: View {
    @Environment(\.wtTheme) private var theme
    public init() {}

    public var body: some View {
        if theme.isTextured {
            WTDashedLine().stroke(theme.lineStrongColor, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .frame(height: 1)
        } else {
            Rectangle().fill(theme.line).frame(height: 1)
        }
    }
}

struct WTDashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

// MARK: - Інверсний блок: растр від кута

/// Растр, що тане від верхнього правого кута (`.surprise::before`, `.lvl::before`): єдине «світло» в чорному блоці.
/// Лише в «Графітах»; в інших дизайнах — нічого.
public struct WTInverseGlow: View {
    @Environment(\.wtTheme) private var theme
    public init() {}

    static let period: CGFloat = 6
    static let radius: CGFloat = 1.3
    static let opacity: Double = 0.34
    /// Маска `linear-gradient(215deg, #000 0, transparent 62%)`.
    static let fadeEnd: Double = 0.62

    public var body: some View {
        if theme.isTextured {
            Canvas { context, size in
                let step = Self.period, r = Self.radius
                var dots = Path()
                var y = step / 2
                while y < size.height {
                    var x = step / 2
                    while x < size.width {
                        dots.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r))
                        x += step
                    }
                    y += step
                }
                context.fill(dots, with: .color(theme.onInverseColor.opacity(Self.opacity)))
            }
            .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .clear, location: Self.fadeEnd)],
                                 startPoint: .topTrailing, endPoint: .bottomLeading))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

public extension View {
    /// Тло інверсного блока з таймером чи рівнем (`.surprise`, `.lvl`, зворот вікторини): інверсна заливка, а в
    /// «Графітах» — ще й растр, що тане від кута.
    func wtInverseSurface(cornerRadius: CGFloat = WTRadius.card) -> some View {
        modifier(WTInverseSurface(cornerRadius: cornerRadius))
    }
}

struct WTInverseSurface: ViewModifier {
    @Environment(\.wtTheme) private var theme
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content.background {
            shape.fill(theme.inverseColor).overlay { WTInverseGlow().clipShape(shape) }
        }
    }
}

// MARK: - Зерно паперу

/// Зерно паперу (`--grain` макета) поверх усього екрана: прокрутка його не зсуває. Плитка 120 pt — та сама, що в
/// макеті, з тим самим генератором і зерном, тож фактура не міняється від запуску до запуску.
public struct WTPaperGrain: View {
    @Environment(\.wtTheme) private var theme
    public init() {}

    public var body: some View {
        let opacity = theme.design.grainOpacity(dark: theme.isDark)
        if opacity > 0, let tile = WTGrainTile.image {
            Image(decorative: tile, scale: WTGrainTile.scale)
                .resizable(resizingMode: .tile)
                .opacity(opacity)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

public extension View {
    /// Зерно паперу поверх вмісту — лише в «Графітах».
    func wtPaperGrain() -> some View { overlay { WTPaperGrain() } }
}

/// Плитка зерна — раз на запуск: шум рахується попіксельно, а екран перебудовується щокадру.
enum WTGrainTile {
    /// 240 пікселів на 120 pt — як `canvas 240` під `background-size:120px` макета.
    static let pixels = 240
    static let scale: CGFloat = 2

    nonisolated(unsafe) static let image: CGImage? = make()

    static func make() -> CGImage? {
        let n = pixels
        var seed: Int64 = 20_261_130
        func rnd() -> Double {
            seed = seed * 16_807 % 2_147_483_647
            return Double(seed) / 2_147_483_647
        }
        // Пам'ять віддає сам `CGContext`: вказівник на масив Swift не живе довше за виклик.
        guard let context = CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                                      space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = context.data else { return nil }
        let bytes = data.bindMemory(to: UInt8.self, capacity: n * n * 4)
        // Темні й світлі цятки з прозорістю: працює і на світлому папері, і на інверсних блоках. Пікселі —
        // з попередньо помноженою прозорістю, як хоче `CGContext`.
        for i in stride(from: 0, to: n * n * 4, by: 4) {
            let r = rnd()
            var value: UInt8 = 0, alpha: UInt8 = 0
            if r < 0.22 {
                alpha = UInt8(16 + rnd() * 40)
            } else if r > 0.86 {
                alpha = UInt8(12 + rnd() * 34)
                value = alpha
            }
            bytes[i] = value
            bytes[i + 1] = value
            bytes[i + 2] = value
            bytes[i + 3] = alpha
        }
        // Волокна: рідкі короткі штрихи — те, що відрізняє папір від шуму екрана.
        context.setLineWidth(0.8)
        for _ in 0..<70 {
            let x = rnd() * Double(n), y = rnd() * Double(n), a = rnd() * .pi, l = 3 + rnd() * 9
            let isDark = rnd() < 0.5
            let alpha = isDark ? 0.05 + rnd() * 0.07 : 0.05 + rnd() * 0.08
            context.setStrokeColor(gray: isDark ? 0 : 1, alpha: alpha)
            context.beginPath()
            context.move(to: CGPoint(x: x, y: y))
            context.addLine(to: CGPoint(x: x + cos(a) * l, y: y + sin(a) * l))
            context.strokePath()
        }
        return context.makeImage()
    }
}
