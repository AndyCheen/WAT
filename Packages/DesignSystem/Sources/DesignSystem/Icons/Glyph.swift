import SwiftUI

/// Знак досягнення, призу чи вузла шляху рівнів: у поточному дизайні — емодзі каталогу, у нових — лінійний значок
/// (WAT-72, макети: «емодзі — кольорові іконки: замість них лінійні значки однієї товщини»).
///
/// Каталоги (`AchievementCatalog`, `RewardCatalog`) лишаються з емодзі: на них стоять тексти, сповіщення й поточний
/// дизайн. Значок вибирається тут, за емодзі — одна таблиця для всіх екранів, без другого поля в доменних моделях.
public struct WTGlyph: View {
    @Environment(\.wtTheme) private var theme
    private let emoji: String
    private let size: CGFloat
    private let color: Color?

    /// - Parameters:
    ///   - size: кегль емодзі в поточному дизайні; значок нових — тієї ж видимої величини.
    ///   - color: колір значка; типово — колір тексту теми.
    public init(_ emoji: String, size: CGFloat, color: Color? = nil) {
        self.emoji = emoji
        self.size = size
        self.color = color
    }

    public var body: some View {
        if theme.design == .classic {
            Text(emoji).font(.system(size: size))
        } else {
            let frame = (size * 1.2).rounded()
            WTLineIcon(Self.icon(for: emoji), size: frame, color: color ?? theme.textPrimary,
                       lineWidth: Self.lineWidth(frame: frame))
        }
    }

    /// Товщина на сітці 24. Сітка масштабується разом із рамкою, тож велика скриня в «Таємному призі» стала б
    /// товстим маркером: видима лінія тримається в межах 1,5–3,5 pt.
    static func lineWidth(frame: CGFloat) -> CGFloat {
        let visible = min(max(frame * 0.06, 1.5), 3.5)
        return visible * 24 / frame
    }

    /// Значок для емодзі. Невідоме — зірка: краще рівний значок, ніж кольорова пляма серед лінійних.
    public static func icon(for emoji: String) -> WTLineIconName {
        known(emoji) ?? .star
    }

    /// Значок з таблиці без запасної зірки — для тесту, що каталоги покрито повністю.
    static func known(_ emoji: String) -> WTLineIconName? {
        table[emoji] ?? table[emoji.replacingOccurrences(of: "\u{FE0F}", with: "")]
    }

    /// Підбір — за змістом досягнення, а там, де макет показує сам (`ACH` у `Design/Styles/Monochrome.html`,
    /// призи, шлях рівнів), — як у макеті. Без варіанта-селектора U+FE0F: його в каталогах ставлять не всюди.
    private static let table: [String: WTLineIconName] = {
        let pairs: [(String, WTLineIconName)] = [
            // Вода й об'єм
            ("💧", .drop), ("💦", .drop), ("🚰", .drop), ("🤐", .drop),
            ("🥤", .bottle), ("🛢", .bottle), ("🏺", .jug), ("🪣", .bucket),
            ("🐠", .waves), ("🛁", .waves), ("🏊", .waves), ("🐳", .waves), ("🐋", .waves), ("🌊", .waves),
            ("🏞", .waves), ("〰", .waves), ("🐟", .waves),
            ("🥛", .glass), ("🫗", .glass), ("🤏", .glass), ("✍", .glass),
            // Ціль і влучність
            ("🎯", .target), ("🍎", .target), ("🏹", .target),
            // Кількість порцій і нагороди
            ("🔟", .medal), ("💯", .medal), ("🏵", .medal), ("🏅", .medal), ("🎖", .trophy), ("👑", .crown),
            ("🏆", .trophy), ("🗂", .trophy), ("🏛", .trophy),
            // Серія й дні
            ("🔥", .calendarCheck), ("🟩", .calendarCheck), ("🌳", .calendarCheck),
            ("⭐", .star), ("🌟", .spark), ("☄", .mountain), ("🗻", .mountain), ("🪨", .mountain), ("🏔", .mountain),
            ("🚀", .trend), ("💎", .gem), ("💠", .gem), ("🌞", .sun),
            ("🌱", .trend), ("📈", .trend), ("📉", .trend), ("🆙", .trend),
            ("🌤", .sun), ("🌈", .sun), ("☀", .sun), ("🏖", .sun), ("🌻", .sun),
            ("🛟", .anchor), ("⚓", .anchor), ("⛵", .anchor),
            ("🖐", .hand), ("🤝", .hand),
            ("📅", .calendar), ("🗓", .calendar), ("🍂", .calendar), ("🐸", .calendar),
            ("🧱", .chart), ("📊", .chart), ("🧩", .chart), ("📲", .chart),
            ("✏", .check), ("✅", .check), ("📋", .check),
            ("🧷", .repeatArrows), ("🔀", .repeatArrows), ("🎼", .repeatArrows), ("🎻", .repeatArrows),
            ("🧬", .repeatArrows), ("♊", .repeatArrows), ("🔢", .repeatArrows),
            // Ритм дня
            ("🌅", .sunrise), ("🌄", .sunrise), ("🌙", .moon), ("🌕", .moon), ("🕯", .moon), ("🐈‍⬛", .moon),
            ("📐", .ruler), ("📏", .ruler), ("🥧", .ruler),
            ("⏰", .bell), ("🔔", .bell),
            ("🏃", .timer), ("⏱", .timer), ("⏳", .timer),
            ("🕰", .clock), ("🕛", .clock), ("🕒", .clock),
            // Рівні
            ("🌍", .compass), ("🧭", .compass), ("✈", .compass), ("🧠", .compass),
            // Завдання, скрині, призи
            ("🎲", .gift), ("🎁", .gift), ("🔓", .gift), ("🗝", .gift), ("🎂", .gift),
            ("🛡", .snow), ("🧊", .snow), ("⛄", .snow),
            ("⚡", .zap), ("✨", .spark), ("🍀", .spark), ("💡", .spark), ("🎆", .spark), ("🪩", .spark),
            ("🎉", .star), ("🗃", .star), ("🖼", .star),
            // Відкриття
            ("🔙", .undo), ("🎛", .gear), ("🛠", .gear), ("🗣", .user), ("👋", .hand),
            ("🪜", .flag), ("📖", .book), ("📚", .book), ("🎓", .book),
            ("🔍", .search), ("🔎", .search), ("🔦", .search), ("🌓", .contrast),
            // Таємне
            ("🤔", .question), ("🃏", .question), ("🤫", .question), ("❓", .question), ("?", .question),
            ("🥚", .egg), ("🔒", .lock), ("🔥", .calendarCheck),
        ]
        return Dictionary(pairs, uniquingKeysWith: { first, _ in first })
    }()
}
