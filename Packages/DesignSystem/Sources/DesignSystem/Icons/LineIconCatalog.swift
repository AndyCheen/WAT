import SwiftUI

// Створено з `Design/Styles/Monochrome.html` (<symbol id="i-…">, сітка 24) — однакові в усіх трьох нових дизайнах.
// Новий значок — рядок у `WTLineIconName` і його елементи тут, тими самими числами, що в SVG.

/// Лінійні значки нових дизайнів (WAT-72): одна товщина, круглі кінці — замість емодзі.
public enum WTLineIconName: String, CaseIterable, Sendable {
    case drop
    case chart
    case medal
    case book
    case gear
    case plus
    case minus
    case close
    case arrowForward
    case arrowBack
    case chevronRight
    case chevronLeft
    case chevronDown
    case check
    case clock
    case bell
    case snow
    case zap
    case spark
    case gift
    case lock
    case target
    case sun
    case moon
    case sunrise
    case calendar
    case calendarCheck
    case star
    case trophy
    case ruler
    case search
    case question
    case anchor
    case flag
    case glass
    case bottle
    case jug
    case bucket
    case waves
    case trend
    case compass
    case egg
    case crown
    case mountain
    case gem
    case repeatArrows
    case timer
    case trash
    case undo
    case vibration
    case contrast
    case scale
    case user
    case play
    case cup
    case hand
}

extension WTLineIconName {
    var elements: [WTLineIconElement] {
        switch self {
        case .drop: return [.path("M12 2.8c3.7 4.3 6.6 7.7 6.6 11.3a6.6 6.6 0 0 1-13.2 0c0-3.6 2.9-7 6.6-11.3Z", .line)]
        case .chart: return [.rect(x: 3.5, y: 11, width: 4.5, height: 9.5, radius: 1.6, .line),
                .rect(x: 9.75, y: 4, width: 4.5, height: 16.5, radius: 1.6, .line),
                .rect(x: 16, y: 14, width: 4.5, height: 6.5, radius: 1.6, .line)]
        case .medal: return [.path("M8.6 13.6 7.4 21.2l4.6-2.6 4.6 2.6-1.2-7.6", .line),
                .circle(cx: 12, cy: 8.8, r: 6.2, .line)]
        case .book: return [.path("M4 5.2A2.2 2.2 0 0 1 6.2 3H20v14.5H6.2A2.2 2.2 0 0 0 4 19.7Z", .line),
                .path("M4 19.7A1.8 1.8 0 0 0 5.8 21.5H20v-4", .lineOnly)]
        case .gear: return [.path("M10.24 4.81 L10.57 2.51 L13.43 2.51 L13.76 4.81 L15.84 5.67 L17.70 4.27 L19.73 6.30 L18.33 8.16 L19.19 10.24 L21.49 10.57 L21.49 13.43 L19.19 13.76 L18.33 15.84 L19.73 17.70 L17.70 19.73 L15.84 18.33 L13.76 19.19 L13.43 21.49 L10.57 21.49 L10.24 19.19 L8.16 18.33 L6.30 19.73 L4.27 17.70 L5.67 15.84 L4.81 13.76 L2.51 13.43 L2.51 10.57 L4.81 10.24 L5.67 8.16 L4.27 6.30 L6.30 4.27 L8.16 5.67Z", .line),
                .circle(cx: 12, cy: 12, r: 3.2, .line)]
        case .plus: return [.path("M12 5v14M5 12h14", .line)]
        case .minus: return [.path("M5 12h14", .line)]
        case .close: return [.path("M6 6l12 12M18 6 6 18", .line)]
        case .arrowForward: return [.path("M5 12h14M13 6l6 6-6 6", .line)]
        case .arrowBack: return [.path("M19 12H5M11 6l-6 6 6 6", .line)]
        case .chevronRight: return [.path("M9 5.5l6.5 6.5L9 18.5", .line)]
        case .chevronLeft: return [.path("M15 5.5 8.5 12l6.5 6.5", .line)]
        case .chevronDown: return [.path("M5.5 9l6.5 6.5L18.5 9", .line)]
        case .check: return [.path("M5 12.5l4.5 4.5L19 7.5", .line)]
        case .clock: return [.circle(cx: 12, cy: 12, r: 9, .line),
                .path("M12 7v5l3.2 2", .line)]
        case .bell: return [.path("M6 8.5a6 6 0 0 1 12 0c0 6.5 2.8 8.5 2.8 8.5H3.2S6 15 6 8.5Z", .line),
                .path("M10.2 20.5a2 2 0 0 0 3.6 0", .line)]
        case .snow: return [.path("M12 2.5v19M3.8 7.25l16.4 9.5M3.8 16.75l16.4-9.5M9.5 4 12 6.5 14.5 4M9.5 20l2.5-2.5 2.5 2.5", .line)]
        case .zap: return [.path("M13.5 2.5 4.5 14h7l-1 7.5 9-11.5h-7Z", .line)]
        case .spark: return [.path("M11 3.5l1.9 5.2 5.2 1.9-5.2 1.9L11 17.7l-1.9-5.2-5.2-1.9 5.2-1.9ZM18.5 15v5M16 17.5h5", .line)]
        case .gift: return [.rect(x: 3, y: 8, width: 18, height: 4.5, radius: 1.2, .line),
                .path("M12 8v13.5M19.5 12.5v7a2 2 0 0 1-2 2h-11a2 2 0 0 1-2-2v-7M7.6 8a2.6 2.6 0 0 1 0-5.2C10.4 2.8 12 8 12 8s1.6-5.2 4.4-5.2a2.6 2.6 0 0 1 0 5.2", .line)]
        case .lock: return [.rect(x: 5, y: 10.5, width: 14, height: 10.5, radius: 2.5, .line),
                .path("M8.5 10.5V7.2a3.5 3.5 0 0 1 7 0v3.3", .line)]
        case .target: return [.circle(cx: 12, cy: 12, r: 9, .line),
                .circle(cx: 12, cy: 12, r: 5, .line),
                .circle(cx: 12, cy: 12, r: 1.2, .line)]
        case .sun: return [.circle(cx: 12, cy: 12, r: 4, .line),
                .path("M12 2.5v2M12 19.5v2M5.3 5.3l1.4 1.4M17.3 17.3l1.4 1.4M2.5 12h2M19.5 12h2M5.3 18.7l1.4-1.4M17.3 6.7l1.4-1.4", .line)]
        case .moon: return [.path("M19.5 14.6A8 8 0 1 1 9.4 4.5a6.4 6.4 0 0 0 10.1 10.1Z", .line)]
        case .sunrise: return [.path("M12 3v5M9 5.5 12 2.5l3 3M4.6 11.1l1.5 1.5M19.4 11.1l-1.5 1.5M2.5 18h2.5M19 18h2.5M2.5 21.5h19M16.5 18a4.5 4.5 0 0 0-9 0", .line)]
        case .calendar: return [.rect(x: 3.5, y: 5, width: 17, height: 16, radius: 3, .line),
                .path("M8 3v4M16 3v4M3.5 10h17", .line)]
        case .calendarCheck: return [.rect(x: 3.5, y: 5, width: 17, height: 16, radius: 3, .line),
                .path("M8 3v4M16 3v4M3.5 10h17M9 15.2l2 2 4-4", .line)]
        case .star: return [.path("M12 3.2l2.7 5.5 6 .9-4.35 4.25 1 6L12 17l-5.35 2.85 1-6L3.3 9.6l6-.9Z", .line)]
        case .trophy: return [.path("M8 21h8M12 16.5V21M7 3.5h10V9a5 5 0 0 1-10 0ZM7 5.5H4.8a2.5 2.5 0 0 0 0 5H7M17 5.5h2.2a2.5 2.5 0 0 1 0 5H17", .line)]
        case .ruler: return [.path("M3.5 16.5 16.5 3.5l4 4-13 13Z", .line),
                .path("M8 12l2 2M11 9l2 2M14 6l2 2", .line)]
        case .search: return [.circle(cx: 11, cy: 11, r: 7, .line),
                .path("m20.5 20.5-4.5-4.5", .line)]
        case .question: return [.circle(cx: 12, cy: 12, r: 9, .line),
                .path("M9.2 9.2a2.9 2.9 0 0 1 5.6 1c0 1.9-2.8 2.6-2.8 2.6M12 17h.01", .line)]
        case .anchor: return [.circle(cx: 12, cy: 5, r: 2.3, .line),
                .path("M12 7.3v14M4.5 13H3a9 9 0 0 0 18 0h-1.5M8.5 10.5h7", .line)]
        case .flag: return [.path("M5 21.5V3.5M5 4h12.5l-2.5 4.5 2.5 4.5H5", .line)]
        case .glass: return [.path("M5.5 3h13l-1.7 16.4A2 2 0 0 1 14.8 21H9.2a2 2 0 0 1-2-1.6Z", .line),
                .path("M6.4 10.5c2-.8 3.7.8 5.6 0s3.6-.8 5.6 0", .line)]
        case .bottle: return [.path("M10 2.5h4v3l1.8 2.6V19.5a2 2 0 0 1-2 2h-3.6a2 2 0 0 1-2-2V8.1L10 5.5Z", .line),
                .path("M8.2 12.5h7.6", .line)]
        case .jug: return [.path("M7.5 3h7l-.8 3.2c2.6 1.9 3.8 4.8 3.8 8.3v4.5a2 2 0 0 1-2 2h-9a2 2 0 0 1-2-2v-4.5c0-3.5 1.2-6.4 3.8-8.3Z", .line),
                .path("M17 9.5c2.8 0 3.4 5.3.2 6M5.3 13h11.9", .line)]
        case .bucket: return [.path("M4 8.5h16l-1.9 11.2a2 2 0 0 1-2 1.8H7.9a2 2 0 0 1-2-1.8Z", .line),
                .path("M5.5 8.5C5.5 2.5 18.5 2.5 18.5 8.5", .line)]
        case .waves: return [.path("M2.5 7.5q2.4-2 4.75 0t4.75 0 4.75 0 4.75 0M2.5 12.5q2.4-2 4.75 0t4.75 0 4.75 0 4.75 0M2.5 17.5q2.4-2 4.75 0t4.75 0 4.75 0 4.75 0", .line)]
        case .trend: return [.path("M3 17.5l6-6 4 4 8-8M15 7.5h6v6", .line)]
        case .compass: return [.circle(cx: 12, cy: 12, r: 9, .line),
                .path("m15.6 8.4-2.2 5-5 2.2 2.2-5Z", .line)]
        case .egg: return [.path("M12 2.8c3.6 0 6.6 6.2 6.6 10.8a6.6 6.6 0 0 1-13.2 0C5.4 9 8.4 2.8 12 2.8Z", .line)]
        case .crown: return [.path("M3.5 19.5h17M4 7.5l4.2 4.2L12 5l3.8 6.7L20 7.5l-1.6 9H5.6Z", .line)]
        case .mountain: return [.path("M2.5 20 9.5 8l4.2 7.2 2.6-4.2L21.5 20Z", .line)]
        case .gem: return [.path("M6.5 3.5h11l3.5 5.5L12 20.5 3 9Z", .line),
                .path("M3 9h18M12 20.5 8.7 9l2-5.5M12 20.5 15.3 9l-2-5.5", .line)]
        case .repeatArrows: return [.path("M17 2.5l3.5 3.5L17 9.5M3.5 11V10a4 4 0 0 1 4-4h13M7 21.5 3.5 18 7 14.5M20.5 13v1a4 4 0 0 1-4 4h-13", .line)]
        case .timer: return [.path("M10 2.5h4M12 13.5l3-3", .line),
                .circle(cx: 12, cy: 13.5, r: 8, .line)]
        case .trash: return [.path("M4 7h16M9.5 7V4.5h5V7M6 7l1 12.6A2 2 0 0 0 9 21.5h6a2 2 0 0 0 2-1.9L18 7", .line)]
        case .undo: return [.path("M9 14.5 4 9.5l5-5", .line),
                .path("M4 9.5h10.5a5.5 5.5 0 0 1 0 11H11", .line)]
        case .vibration: return [.rect(x: 8, y: 3.5, width: 8, height: 17, radius: 2.2, .line),
                .path("M4.5 8.5v7M19.5 8.5v7M1.8 10.5v3M22.2 10.5v3", .line)]
        case .contrast: return [.circle(cx: 12, cy: 12, r: 9, .line),
                .path("M12 3a9 9 0 0 1 0 18Z", .solid)]
        case .scale: return [.rect(x: 3.5, y: 3.5, width: 17, height: 17, radius: 5, .line),
                .path("M8.5 9.5a5 5 0 0 1 7 0L13 12.2M12 9.5", .line)]
        case .user: return [.circle(cx: 12, cy: 8, r: 4, .line),
                .path("M4.5 21a7.5 7.5 0 0 1 15 0", .line)]
        case .play: return [.path("M8 5.2v13.6L19 12Z", .solid)]
        case .cup: return [.path("M4 9h13v5a6 6 0 0 1-6 6h-1a6 6 0 0 1-6-6Z", .line),
                .path("M17 11h1.5a2.5 2.5 0 0 1 0 5H17M8.5 3c-.8 1.2.8 2.3 0 3.5M12.5 3c-.8 1.2.8 2.3 0 3.5", .line)]
        case .hand: return [.path("M7.5 11.5V6a1.5 1.5 0 0 1 3 0v5M10.5 10V4.5a1.5 1.5 0 0 1 3 0V10M13.5 10V5.5a1.5 1.5 0 0 1 3 0v6M16.5 9.5a1.5 1.5 0 0 1 3 0V14a7.5 7.5 0 0 1-7.5 7.5h-.6a7 7 0 0 1-5.2-2.4l-2.7-3.4a1.6 1.6 0 0 1 2.4-2.1l1.6 1.5", .line)]
        }
    }
}
