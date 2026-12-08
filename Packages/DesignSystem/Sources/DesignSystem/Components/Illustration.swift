import SwiftUI

/// Ілюстрації нових дизайнів (WAT-75): `il-*` з `Design/Styles/*.html` — «чорне лінійне + один акцент».
///
/// Шляхи — тими самими рядками SVG, що в макеті (розбір — `SVGPath`), щоб правка макета переносилась копіюванням.
/// Класи макета стали ролями: `b` — мʼяка пляма тла, `p` — «папір» з обведенням, `k` — лінія, `s` — суцільне
/// чорнило, `w` — вода, `dash` — пунктир води. Кольори — з теми, тож у темній темі лінії світлі, а на інверсній
/// картці — кольору її тексту.
public enum WTIllustrationName: String, CaseIterable, Sendable {
    /// Натюрморт вітання: глечик, склянка, рослина.
    case welcome
    /// Склянка й сонце — ранок.
    case morning
    /// Дзвоник — нагадування.
    case bell
    /// Будильник і склянка — ритм дня.
    case clock
    /// Погруддя, налите водою, — «Вода й тіло».
    case bust
    /// Кубик льоду — заморозка.
    case ice
    /// Блискавка — буст.
    case bolt
    /// Телефон зі сповіщеннями — «Нагадувань забагато?».
    case phone
}

/// Одна фігура ілюстрації.
struct WTIllustrationElement {
    enum Role { case blob, paper, ink, solid, water, dash }
    enum Shape {
        case path(String)
        case circle(cx: CGFloat, cy: CGFloat, r: CGFloat)
        case rect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, radius: CGFloat)
        case ellipse(cx: CGFloat, cy: CGFloat, rx: CGFloat, ry: CGFloat)
    }

    let role: Role
    let shape: Shape
    /// Обрізка `clip-path` макета — вода всередині глечика й погруддя.
    var clip: String?
    /// `--lw` макета: тонші бульбашки погруддя.
    var lineWidth: CGFloat = 2.2

    var path: Path {
        switch shape {
        case .path(let data):
            return SVGPath.path(data)
        case let .circle(cx, cy, r):
            return Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: 2 * r, height: 2 * r))
        case let .rect(x, y, width, height, radius):
            return Path(roundedRect: CGRect(x: x, y: y, width: width, height: height), cornerRadius: radius,
                        style: .circular)
        case let .ellipse(cx, cy, rx, ry):
            return Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: 2 * rx, height: 2 * ry))
        }
    }
}

/// Ілюстрація на всю ширину: вписується в рамку зі збереженням пропорцій `viewBox`.
public struct WTIllustration: View {
    @Environment(\.wtTheme) private var theme
    private let name: WTIllustrationName
    private let ink: Color?
    private let paper: Color?
    private let water: Color?

    /// - Parameters:
    ///   - ink: колір ліній; типово — текст теми, на інверсній картці — її текст.
    ///   - paper: заливка «паперу» — колір того, на чому лежить ілюстрація (екран, картка, інверсна картка).
    ///   - water: колір води; на інверсній картці — `theme.inverseWater`, інакше в «Графіті» вода темна на темному.
    public init(_ name: WTIllustrationName, ink: Color? = nil, paper: Color? = nil, water: Color? = nil) {
        self.name = name
        self.ink = ink
        self.paper = paper
        self.water = water
    }

    public var body: some View {
        let box = name.viewBox
        let elements = WTIllustrationCache.elements(for: name)
        let ink = ink ?? theme.textPrimary
        let paper = paper ?? theme.screen
        let water = water ?? theme.accent
        let soft = theme.chip
        let textured = theme.isTextured
        Canvas { context, canvas in
            let scale = min(canvas.width / box.width, canvas.height / box.height)
            context.translateBy(x: (canvas.width - box.width * scale) / 2, y: (canvas.height - box.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            for element in elements {
                var layer = context
                if let clip = element.clip { layer.clip(to: WTIllustrationCache.clip(clip)) }
                let path = element.path
                let stroke = StrokeStyle(lineWidth: element.lineWidth, lineCap: .round, lineJoin: .round)
                switch element.role {
                case .blob:
                    // «Графіти»: мʼяка пляма — растр води (`.b{fill:var(--soft-fill)}`), вода — штрих (`.w`).
                    if textured {
                        layer.wtFill(path, texture: .dots, color: water.opacity(WTTheme.waterRasterOpacity))
                    } else {
                        layer.fill(path, with: .color(soft))
                    }
                case .paper:
                    layer.fill(path, with: .color(paper))
                    layer.stroke(path, with: .color(ink), style: stroke)
                case .ink:
                    layer.stroke(path, with: .color(ink), style: stroke)
                case .solid:
                    layer.fill(path, with: .color(ink))
                case .water:
                    if textured {
                        layer.wtFill(path, texture: .hatch, color: water)
                    } else {
                        layer.fill(path, with: .color(water))
                    }
                case .dash:
                    layer.stroke(path, with: .color(water),
                                 style: StrokeStyle(lineWidth: element.lineWidth, lineCap: .round, dash: [4, 9]))
                }
            }
        }
        .aspectRatio(box.width / box.height, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Розібрані фігури — раз на ілюстрацію: шляхи довгі, а екран із нею перебудовується щокадру під час переходу.
@MainActor
enum WTIllustrationCache {
    private static var parsed: [WTIllustrationName: [WTIllustrationElement]] = [:]
    private static var clips: [String: Path] = [:]

    static func elements(for name: WTIllustrationName) -> [WTIllustrationElement] {
        if let cached = parsed[name] { return cached }
        let elements = name.elements
        parsed[name] = elements
        return elements
    }

    static func clip(_ data: String) -> Path {
        if let cached = clips[data] { return cached }
        let path = SVGPath.path(data)
        clips[data] = path
        return path
    }
}

extension WTIllustrationName {
    var viewBox: CGSize {
        switch self {
        case .ice, .bolt: return CGSize(width: 200, height: 200)
        default: return CGSize(width: 320, height: 300)
        }
    }

    // swiftlint:disable function_body_length
    var elements: [WTIllustrationElement] {
        typealias E = WTIllustrationElement
        func b(_ d: String) -> E { E(role: .blob, shape: .path(d)) }
        func p(_ d: String) -> E { E(role: .paper, shape: .path(d)) }
        func k(_ d: String) -> E { E(role: .ink, shape: .path(d)) }
        func s(_ d: String) -> E { E(role: .solid, shape: .path(d)) }
        func w(_ d: String, clip: String? = nil) -> E { E(role: .water, shape: .path(d), clip: clip) }
        func circle(_ role: E.Role, _ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, lineWidth: CGFloat = 2.2) -> E {
            E(role: role, shape: .circle(cx: cx, cy: cy, r: r), lineWidth: lineWidth)
        }

        switch self {
        case .welcome:
            let jug = "M200 92v26c-26 14-34 50-32 96 1 26 8 48 30 48h44c22 0 29-22 30-48 2-46-6-82-32-96V92Z"
            return [
                b("M58 160C52 92 118 46 182 56c66 10 108 62 98 128-10 66-72 98-136 90C86 266 62 222 58 160Z"),
                k("M66 218C64 190 58 168 50 150M66 218c2-26 10-46 24-62M66 218c0-30-2-58 4-84"),
                p("M50 150c-20-4-30-22-26-36 16 2 28 16 26 36Z"), k("M50 150 30 122"),
                p("M90 156c4-20 22-30 36-26-2 16-16 28-36 26Z"), k("M90 156l30-22"),
                p("M70 134c-8-18-2-38 10-46 8 14 4 34-10 46Z"), k("M70 134l8-40"),
                p("M38 216h56v10H38Z"), p("M42 226h48l-6 36H48Z"),
                p(jug),
                w("M160 178c10-5 20 5 30 0s20-5 30 0 20 5 30 0 20-5 30 0V270H160Z", clip: jug),
                k(jug),
                k("M258 136c30-6 38 40 12 54"),
                E(role: .paper, shape: .rect(x: 194, y: 86, width: 52, height: 9, radius: 4.5)),
                p("M104 196h48l-5 66h-38Z"),
                w("M106 222c8-4 14 3 22 0s14-4 22 0l-3 40h-38Z"),
                k("M104 196h48l-5 66h-38Z"), k("M113 205l1.5 10"),
                w("M132 151c5 6 7 9 7 12a7 7 0 0 1-14 0c0-3 2-6 7-12Z"),
                w("M150 172c3.5 4 5 6 5 8.5a5 5 0 0 1-10 0c0-2.5 1.5-4.5 5-8.5Z"),
                k("M22 262h276"),
                s("M282 61q1.4 7.6 9 9-7.6 1.4-9 9-1.4-7.6-9-9 7.6-1.4 9-9Z"),
                s("M158 92q1 5 6 6-5 1-6 6-1-5-6-6 5-1 6-6Z"),
                s("M34 88q.8 4.2 5 5-4.2.8-5 5-.8-4.2-5-5 4.2-.8 5-5Z")
            ]
        case .morning:
            return [
                b("M66 170c-6-62 44-110 104-106 62 4 96 56 90 116-6 58-56 90-110 84-48-6-80-40-84-94Z"),
                circle(.paper, 238, 78, 22),
                k("M268 78h8M259.2 99.2l5.7 5.7M238 108v8M208 78h-8M216.8 56.8l-5.7-5.7M238 48v-8M259.2 56.8l5.7-5.7"),
                p("M112 100h96l-10 160h-76Z"),
                E(role: .dash, shape: .path("M122 182h76")),
                k("M127 116l3 42"),
                w("M160 50c6 7 8 11 8 14a8 8 0 0 1-16 0c0-3 2-7 8-14Z"),
                k("M56 260h208"),
                s("M84 92q1.2 6.4 7.5 7.5-6.3 1.1-7.5 7.5-1.2-6.4-7.5-7.5 6.3-1.1 7.5-7.5Z"),
                s("M250 168q.9 4.6 5.5 5.5-4.6.9-5.5 5.5-.9-4.6-5.5-5.5 4.6-.9 5.5-5.5Z")
            ]
        case .bell:
            return [
                b("M64 150c0-60 50-104 110-100 58 4 92 52 88 110-4 60-52 94-108 90-54-4-90-40-90-100Z"),
                k("M88 106c-11 15-11 37 0 52M70 94c-17 23-17 53 0 76M232 106c11 15 11 37 0 52M250 94c17 23 17 53 0 76"),
                circle(.paper, 160, 58, 7),
                p("M146 190a14 14 0 0 0 28 0Z"),
                p("M160 64c-32 0-50 26-50 58v40l-16 26h132l-16-26v-40c0-32-18-58-50-58Z"),
                w("M160 106c10 12 14 19 14 25a14 14 0 0 1-28 0c0-6 4-13 14-25Z"),
                k("M126 130c0-14 6-26 18-32"),
                s("M244 52q1.3 7 8 8-6.7 1-8 8-1.3-7-8-8 6.7-1 8-8Z"),
                s("M88 214q.9 4.6 5.5 5.5-4.6.9-5.5 5.5-.9-4.6-5.5-5.5 4.6-.9 5.5-5.5Z")
            ]
        case .clock:
            return [
                b("M60 164c-4-64 50-110 112-106 60 4 96 54 92 114-4 58-54 92-110 88-56-4-90-38-94-96Z"),
                k("M40 244h240"),
                circle(.paper, 262, 86, 13),
                k("M262 62v-6M262 116v-6M238 86h-6M292 86h-6M245 69l-4-4M279 69l4-4"),
                k("M108 208l-12 20M172 208l12 20"),
                circle(.paper, 100, 96, 17), circle(.paper, 180, 96, 17),
                k("M140 86V74M128 72h24"),
                circle(.paper, 140, 152, 62),
                k("M140 100v8M192 152h-8M140 204v-8M88 152h8"),
                k("M140 152v38M140 152l-7 24"),
                circle(.solid, 140, 152, 4.5),
                p("M206 186h38l-4.4 58h-29.2Z"),
                w("M207.6 206c6-3 11 2 17 0s11-3 17.8 0l-2.8 38h-29.2Z"),
                k("M206 186h38l-4.4 58h-29.2Z"),
                s("M84 46q1 5.2 6 6-5 1-6 6-1-5.2-6-6 5-1 6-6Z")
            ]
        case .bust:
            let bust = "M160 54a38 38 0 1 1 0 76 38 38 0 1 1 0-76ZM146 126h28v30h-28ZM84 270c0-70 30-118 76-118s76 48 76 118Z"
            return [
                b("M54 168c-6-66 46-120 110-116 66 4 106 58 100 122-6 62-60 98-120 92-56-6-86-44-90-98Z"),
                p("M84 270c0-70 30-118 76-118s76 48 76 118Z"),
                p("M146 124h28v32h-28Z"),
                circle(.paper, 160, 92, 38),
                w("M60 110c12-6 24 6 36 0s24-6 36 0 24 6 36 0 24-6 36 0 24 6 36 0 24-6 36 0V280H60Z", clip: bust),
                k("M84 270c0-70 30-118 76-118s76 48 76 118M146 126v26M174 126v26"),
                circle(.ink, 160, 92, 38),
                circle(.ink, 142, 204, 5, lineWidth: 1.8), circle(.ink, 180, 232, 3.5, lineWidth: 1.8),
                circle(.ink, 168, 120, 3, lineWidth: 1.8), circle(.ink, 196, 186, 2.5, lineWidth: 1.8),
                k("M40 270h240"),
                s("M252 70q1.3 7 8 8-6.7 1-8 8-1.3-7-8-8 6.7-1 8-8Z"),
                circle(.ink, 80, 110, 5), circle(.ink, 248, 196, 4)
            ]
        case .ice:
            return [
                circle(.blob, 100, 104, 80),
                p("M52 72l48-24 48 24-48 24Z"),
                p("M52 72l48 24v64l-48-24Z"),
                p("M100 96l48-24v64l-48 24Z"),
                k("M76 100v28M64 107l24 14M64 121l24-14"),
                k("M114 103v38M126 97v38M138 91v38"),
                E(role: .water, shape: .ellipse(cx: 108, cy: 172, rx: 34, ry: 5)),
                w("M150 142c4 5 6 8 6 10.5a6 6 0 0 1-12 0c0-2.5 2-5.5 6-10.5Z"),
                s("M160 40q1 5.2 6 6-5 1-6 6-1-5.2-6-6 5-1 6-6Z")
            ]
        case .bolt:
            return [
                circle(.blob, 100, 104, 80),
                circle(.paper, 100, 100, 56),
                s("M108 54 70 112h28l-8 42 38-62h-28Z"),
                k("M30 70c-8 12-8 30 0 42M170 88c8 12 8 30 0 42"),
                s("M164 44q1 5.2 6 6-5 1-6 6-1-5.2-6-6 5-1 6-6Z")
            ]
        case .phone:
            func card(_ y: CGFloat) -> [E] {
                [E(role: .paper, shape: .rect(x: 122, y: y, width: 76, height: 30, radius: 9)),
                 circle(.water, 136, y + 15, 5),
                 k("M148 \(Int(y + 10))h38M148 \(Int(y + 20))h24")]
            }
            return [
                b("M62 160c-4-62 46-108 108-104 60 4 96 54 92 114-4 58-54 92-110 88-54-4-86-40-90-98Z"),
                E(role: .paper, shape: .rect(x: 108, y: 36, width: 104, height: 216, radius: 20)),
                k("M146 50h28")
            ] + card(78) + card(116) + card(154) + [
                k("M230 84h14l-14 16h14M252 58h10l-10 12h10M76 196h12l-12 14h12"),
                s("M70 76q1 5.2 6 6-5 1-6 6-1-5.2-6-6 5-1 6-6Z")
            ]
        }
    }
    // swiftlint:enable function_body_length
}

#Preview("Ілюстрації") {
    ScrollView {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 160))], spacing: 16) {
            ForEach(WTIllustrationName.allCases, id: \.self) { name in
                WTIllustration(name).frame(height: 150)
            }
        }
        .padding()
    }
    .environment(\.wtTheme, WTTheme.make(.monochrome, dark: false))
}
