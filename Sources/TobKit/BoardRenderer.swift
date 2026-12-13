import Foundation

/// One row of the quest board: a text label, a status, an optional note line
/// (for example the reason a quest is blocked) and its children.
///
/// The row is structured data only — the renderer that prints it performs no
/// file, environment or terminal I/O.
public struct BoardRow: Equatable, Sendable {
    public let label: String
    public let status: BoardStatus
    public let note: String?
    public let children: [BoardRow]

    public init(label: String, status: BoardStatus, note: String? = nil, children: [BoardRow] = []) {
        self.label = label
        self.status = status
        self.note = note
        self.children = children
    }
}

/// The status of one board row, with the glyph it prints and the ANSI color its
/// label gets when color is enabled.
///
/// The glyph is the status: the label always sits beside it, so meaning never
/// depends on color.
public enum BoardStatus: String, Equatable, Sendable {
    case waiting
    case active
    case done
    case blocked

    /// The status glyph: one per status.
    public var glyph: String {
        switch self {
        case .waiting: return "⬜"
        case .active: return "🟢"
        case .done: return "✅"
        case .blocked: return "⛔"
        }
    }

    /// The ANSI color the label gets when color is enabled; `nil` means the
    /// label prints in the terminal's default color.
    public var colorCode: String? {
        switch self {
        case .waiting: return "\u{1B}[2m"
        case .active: return "\u{1B}[36m"
        case .done: return "\u{1B}[32m"
        case .blocked: return "\u{1B}[31m"
        }
    }
}

extension BoardStatus {
    /// The board status an agent-state word maps to (REQ-core-board-4): the
    /// words the backends report — herdr terminals (`hc ls`) and daemon rune
    /// sessions (`HarnessStatus`) — land on the status they name. `working`,
    /// `live`, `busy` and `running` are active; `idle`, `waiting` and `open`
    /// wait; `done` and `finished` are done; `blocked`, `error`, `failed`,
    /// `stopped` and `interrupted` are blocked. The match is case-insensitive.
    ///
    /// A word the vocabulary does not know maps to the neutral waiting status:
    /// the glyph is the nearest honest board state and the caller's label — the
    /// raw word — carries the meaning (the dashboard chip's fallback). The
    /// mapping never invents a glyph for an unknown word, and it is pure: the
    /// same word always maps to the same status.
    public static func agentState(_ raw: String) -> BoardStatus {
        switch raw.lowercased() {
        case "working", "live", "busy", "running": return .active
        case "idle", "waiting", "open": return .waiting
        case "done", "finished": return .done
        case "blocked", "error", "failed", "stopped", "interrupted": return .blocked
        default: return .waiting
        }
    }
}

/// The shared quest-board renderer: pure functions over structured rows.
///
/// The renderer takes rows (label, status, children) and returns the rendered
/// text. It performs no file, environment or terminal I/O, and the same rows
/// always render to the same bytes. ANSI color is emitted only when the
/// caller passes `color: true`, so a plain terminal keeps the full meaning in
/// glyphs and text.
public enum BoardRenderer {
    /// Render a tree of rows. Top-level rows have no tree prefix; children use
    /// `├──` for every row but the last, `└──` for the last, and `│   `
    /// continuation under a non-last row. Each row prints its status glyph
    /// beside its label; a note, if any, prints on the line beneath.
    public static func render(rows: [BoardRow], color: Bool = false) -> String {
        renderRows(rows: rows, prefix: "", useBranch: false, color: color)
    }

    /// Render the rows of one list: each row gets `prefix` plus its branch
    /// character, then any note line, then its children at a deeper prefix.
    private static func renderRows(rows: [BoardRow], prefix: String, useBranch: Bool, color: Bool) -> String {
        var lines: [String] = []
        for (index, row) in rows.enumerated() {
            let last = index == rows.count - 1
            let branch = useBranch ? (last ? "└── " : "├── ") : ""
            lines.append(prefix + branch + rowText(row, color: color))
            if let note = row.note, !note.isEmpty {
                lines.append(prefix + "    " + note)
            }
            if !row.children.isEmpty {
                // A top-level row's children start at column 0; only children of a
                // child continue under the parent's branch ("│   " or "    ").
                let childPrefix = useBranch ? prefix + (last ? "    " : "│   ") : ""
                lines.append(renderRows(rows: row.children, prefix: childPrefix, useBranch: true, color: color))
            }
        }
        return lines.joined(separator: "\n")
    }

    /// The command layer's color decision minus the two things only the
    /// process can answer — the terminal probe and the environment read — so
    /// the wiring is pinned without a terminal (the seam shape `QuestList`
    /// and the agent surfaces share). Color needs a terminal, and `NO_COLOR`
    /// present and non-empty turns it off (no-color.org); an unset or empty
    /// `NO_COLOR` is not a request, so a real terminal still gets color.
    /// Its result is exactly the `color:` argument `render` takes.
    public static func colorDecision(isTerminal: Bool, environment: [String: String]) -> Bool {
        guard isTerminal else { return false }
        if let noColor = environment["NO_COLOR"], !noColor.isEmpty { return false }
        return true
    }

    /// The shared command-layer color decision for the agent surfaces
    /// (`tob agent status`, `tob agents`): the terminal decision with the
    /// ASCII degradation request folded in, so the ascii path can never carry
    /// ANSI escapes — `CharacterPanelRenderer.asciiify` passes 0x1B through
    /// untouched (it is < 128), so an ascii table colored "because it is a
    /// terminal" would ship escapes (q-14 contract; review BLOCKING 2).
    /// Its result is exactly the `color:` argument the renders take; the
    /// `isatty` probe and the environment read stay at the command layer, so
    /// this seam stays pure and pinnable.
    public static func commandColorDecision(isTerminal: Bool, ascii: Bool, environment: [String: String]) -> Bool {
        colorDecision(isTerminal: isTerminal, environment: environment) && !ascii
    }

    /// One row's line: the status glyph beside the label, the label in the
    /// status color when color is enabled, otherwise plain.
    private static func rowText(_ row: BoardRow, color: Bool) -> String {
        let glyph = row.status.glyph
        if color, let colorCode = row.status.colorCode {
            return "\(glyph) \(colorCode)\(row.label)\u{1B}[0m"
        }
        return "\(glyph) \(row.label)"
    }
}
