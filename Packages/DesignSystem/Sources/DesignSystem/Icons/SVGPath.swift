import SwiftUI

/// Розбір атрибута `d` SVG у `Path` — щоб лінійні значки нових дизайнів (WAT-72) жили в коді тими самими рядками, що й
/// у макетах `Design/Styles`, без ручного перекладу кожної кривої. Підтримано все, що є в макетах: M L H V C S Q T A Z,
/// великими й малими літерами; дуга перекладається в кубічні криві.
enum SVGPath {
    static func path(_ data: String) -> Path {
        var parser = Parser(data)
        return parser.parse()
    }

    private struct Parser {
        private let chars: [Character]
        private var index = 0
        private var path = Path()
        private var current = CGPoint.zero
        private var start = CGPoint.zero
        /// Друга контрольна точка попередньої кривої — для S і T.
        private var lastCubic: CGPoint?
        private var lastQuad: CGPoint?

        init(_ data: String) { chars = Array(data) }

        mutating func parse() -> Path {
            var command: Character = "M"
            while skipSeparators(), index < chars.count {
                if chars[index].isLetter {
                    command = chars[index]
                    index += 1
                }
                let before = index
                apply(command)
                // Після M наступні пари без літери — L (специфікація SVG).
                if command == "M" { command = "L" } else if command == "m" { command = "l" }
                // Z без чисел нічого не читає — наступна ітерація візьме нову літеру. Зіпсований рядок не зациклює.
                if index == before, index < chars.count, !chars[index].isLetter { index += 1 }
            }
            return path
        }

        private mutating func apply(_ command: Character) {
            let relative = command.isLowercase
            let base = relative ? current : .zero
            switch command.uppercased() {
            case "M":
                let p = point(base)
                path.move(to: p)
                current = p; start = p
                reset()
            case "L":
                let p = point(base)
                path.addLine(to: p)
                current = p
                reset()
            case "H":
                let x = number() + (relative ? current.x : 0)
                current = CGPoint(x: x, y: current.y)
                path.addLine(to: current)
                reset()
            case "V":
                let y = number() + (relative ? current.y : 0)
                current = CGPoint(x: current.x, y: y)
                path.addLine(to: current)
                reset()
            case "C":
                let c1 = point(base), c2 = point(base), p = point(base)
                path.addCurve(to: p, control1: c1, control2: c2)
                current = p; lastCubic = c2; lastQuad = nil
            case "S":
                let c1 = reflect(lastCubic)
                let c2 = point(base), p = point(base)
                path.addCurve(to: p, control1: c1, control2: c2)
                current = p; lastCubic = c2; lastQuad = nil
            case "Q":
                let c = point(base), p = point(base)
                path.addQuadCurve(to: p, control: c)
                current = p; lastQuad = c; lastCubic = nil
            case "T":
                let c = reflect(lastQuad)
                let p = point(base)
                path.addQuadCurve(to: p, control: c)
                current = p; lastQuad = c; lastCubic = nil
            case "A":
                let rx = number(), ry = number(), rotation = number()
                let large = flag(), sweep = flag()
                let p = point(base)
                arc(to: p, rx: rx, ry: ry, rotation: rotation, large: large, sweep: sweep)
                current = p
                reset()
            case "Z":
                path.closeSubpath()
                current = start
                reset()
            default:
                index += 1
            }
        }

        private mutating func reset() { lastCubic = nil; lastQuad = nil }

        private func reflect(_ control: CGPoint?) -> CGPoint {
            guard let control else { return current }
            return CGPoint(x: 2 * current.x - control.x, y: 2 * current.y - control.y)
        }

        private mutating func point(_ base: CGPoint) -> CGPoint {
            let x = number(), y = number()
            return CGPoint(x: base.x + x, y: base.y + y)
        }

        /// Прапорці дуги в SVG можна писати без розділювачів («0 0 1-13.2 0» і «011»), тож — одна цифра.
        private mutating func flag() -> Bool {
            _ = skipSeparators()
            guard index < chars.count else { return false }
            let value = chars[index] == "1"
            index += 1
            return value
        }

        @discardableResult
        private mutating func skipSeparators() -> Bool {
            while index < chars.count, chars[index] == " " || chars[index] == "," || chars[index].isNewline {
                index += 1
            }
            return true
        }

        private mutating func number() -> CGFloat {
            _ = skipSeparators()
            var text = ""
            var seenDot = false, seenExp = false
            if index < chars.count, chars[index] == "-" || chars[index] == "+" {
                text.append(chars[index]); index += 1
            }
            while index < chars.count {
                let c = chars[index]
                if c.isNumber {
                    text.append(c)
                } else if c == ".", !seenDot, !seenExp {
                    seenDot = true; text.append(c)
                } else if c == "e" || c == "E", !seenExp {
                    seenExp = true; text.append(c)
                    if index + 1 < chars.count, chars[index + 1] == "-" || chars[index + 1] == "+" {
                        index += 1; text.append(chars[index])
                    }
                } else {
                    break
                }
                index += 1
            }
            return CGFloat(Double(text) ?? 0)
        }

        /// Дуга еліпса — за алгоритмом з додатка F.6 специфікації SVG: центр і кути, далі шматки по ≤ 90° кубічними.
        private mutating func arc(to end: CGPoint, rx rxIn: CGFloat, ry ryIn: CGFloat, rotation: CGFloat,
                                  large: Bool, sweep: Bool) {
            var rx = abs(rxIn), ry = abs(ryIn)
            let p0 = current
            guard rx > 0, ry > 0, p0 != end else {
                path.addLine(to: end)
                return
            }
            let phi = rotation * .pi / 180
            let cosPhi = cos(phi), sinPhi = sin(phi)
            let dx = (p0.x - end.x) / 2, dy = (p0.y - end.y) / 2
            let x1 = cosPhi * dx + sinPhi * dy
            let y1 = -sinPhi * dx + cosPhi * dy
            let lambda = (x1 * x1) / (rx * rx) + (y1 * y1) / (ry * ry)
            if lambda > 1 { rx *= sqrt(lambda); ry *= sqrt(lambda) }
            let num = rx * rx * ry * ry - rx * rx * y1 * y1 - ry * ry * x1 * x1
            let den = rx * rx * y1 * y1 + ry * ry * x1 * x1
            var coef = sqrt(max(0, num / den))
            if large == sweep { coef = -coef }
            let cxp = coef * rx * y1 / ry
            let cyp = -coef * ry * x1 / rx
            let cx = cosPhi * cxp - sinPhi * cyp + (p0.x + end.x) / 2
            let cy = sinPhi * cxp + cosPhi * cyp + (p0.y + end.y) / 2

            func angle(_ ux: CGFloat, _ uy: CGFloat, _ vx: CGFloat, _ vy: CGFloat) -> CGFloat {
                let a = atan2(ux * vy - uy * vx, ux * vx + uy * vy)
                return a
            }
            let theta1 = angle(1, 0, (x1 - cxp) / rx, (y1 - cyp) / ry)
            var delta = angle((x1 - cxp) / rx, (y1 - cyp) / ry, (-x1 - cxp) / rx, (-y1 - cyp) / ry)
            if !sweep, delta > 0 { delta -= 2 * .pi }
            if sweep, delta < 0 { delta += 2 * .pi }

            let segments = max(1, Int(ceil(abs(delta) / (.pi / 2))))
            let step = delta / CGFloat(segments)
            let k = 4 / 3 * tan(step / 4)
            var theta = theta1
            func onEllipse(_ t: CGFloat) -> (CGPoint, CGPoint) {
                let x = rx * cos(t), y = ry * sin(t)
                let dxT = -rx * sin(t), dyT = ry * cos(t)
                let point = CGPoint(x: cosPhi * x - sinPhi * y + cx, y: sinPhi * x + cosPhi * y + cy)
                let tangent = CGPoint(x: cosPhi * dxT - sinPhi * dyT, y: sinPhi * dxT + cosPhi * dyT)
                return (point, tangent)
            }
            for _ in 0..<segments {
                let (a, ta) = onEllipse(theta)
                let (b, tb) = onEllipse(theta + step)
                path.addCurve(
                    to: b,
                    control1: CGPoint(x: a.x + k * ta.x, y: a.y + k * ta.y),
                    control2: CGPoint(x: b.x - k * tb.x, y: b.y - k * tb.y)
                )
                theta += step
            }
        }
    }
}
