import Foundation
import XCTest
@testable import TobKit

/// Red-first pins for the shared board renderer (REQ-core-board-1/2/3, TOB-18):
/// one status glyph per status, tree characters for nested rows, no ANSI escapes
/// in the no-color render, color only when requested, and byte-identical output
/// for identical rows.
final class BoardRendererTests: XCTestCase {

    /// A quest board with two quests: the first is blocked and carries two
    /// subquests (one waiting, one active), the second is waiting with one done
    /// subquest.
    private let fixture: [BoardRow] = [
        BoardRow(
            label: "q-1  quest  Fix the login bug",
            status: .blocked,
            note: "blocked: Waiting on Flint",
            children: [
                BoardRow(label: "q-1-1  worker: qwen4  Verify the fix", status: .waiting),
                BoardRow(label: "q-1-2  worker: bonsai  Write the report", status: .active)
            ]
        ),
        BoardRow(
            label: "q-2  side  Ship the release",
            status: .waiting,
            children: [
                BoardRow(label: "q-2-1  worker: none  Prepare the notes", status: .done)
            ]
        )
    ]

    private let expectedNoColor = """
    ⛔ q-1  quest  Fix the login bug
        blocked: Waiting on Flint
    ├── ⬜ q-1-1  worker: qwen4  Verify the fix
    └── 🟢 q-1-2  worker: bonsai  Write the report
    ⬜ q-2  side  Ship the release
    └── ✅ q-2-1  worker: none  Prepare the notes
    """

    /// The byte-exact golden of the fixture's color render: every escape, the
    /// column it sits in, and the reset after each label. Written as explicit
    /// escapes so the bytes are the pin rather than a description of them.
    private let expectedColor = [
        "⛔ \u{1B}[31mq-1  quest  Fix the login bug\u{1B}[0m",
        "    blocked: Waiting on Flint",
        "├── ⬜ \u{1B}[2mq-1-1  worker: qwen4  Verify the fix\u{1B}[0m",
        "└── 🟢 \u{1B}[36mq-1-2  worker: bonsai  Write the report\u{1B}[0m",
        "⬜ \u{1B}[2mq-2  side  Ship the release\u{1B}[0m",
        "└── ✅ \u{1B}[32mq-2-1  worker: none  Prepare the notes\u{1B}[0m"
    ]

    /// Remove the ANSI escape sequences the renderer emits (the four status
    /// colors plus the reset) so the structural text can be compared.
    private func stripANSI(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{1B}[31m", with: "")
            .replacingOccurrences(of: "\u{1B}[32m", with: "")
            .replacingOccurrences(of: "\u{1B}[36m", with: "")
            .replacingOccurrences(of: "\u{1B}[2m", with: "")
            .replacingOccurrences(of: "\u{1B}[0m", with: "")
    }

    private func hasANSI(_ text: String) -> Bool {
        text.contains("\u{1B}")
    }

    // MARK: - status glyphs

    /// Each of the four statuses renders exactly its glyph beside the label
    /// (AC2): done ✅, active 🟢, waiting ⬜, blocked ⛔.
    func testEachStatusRendersExactlyItsGlyphBesideTheLabel() {
        let rows: [BoardRow] = [
            BoardRow(label: "q-1", status: .done),
            BoardRow(label: "q-2", status: .active),
            BoardRow(label: "q-3", status: .waiting),
            BoardRow(label: "q-4", status: .blocked)
        ]
        let rendered = BoardRenderer.render(rows: rows, color: false)
        XCTAssertEqual(rendered, """
        ✅ q-1
        🟢 q-2
        ⬜ q-3
        ⛔ q-4
        """)
        // The label always sits right beside the glyph, in every status.
        XCTAssertTrue(rendered.contains("✅ q-1"), "done: label beside the glyph, got \(rendered)")
        XCTAssertTrue(rendered.contains("🟢 q-2"), "active: label beside the glyph, got \(rendered)")
        XCTAssertTrue(rendered.contains("⬜ q-3"), "waiting: label beside the glyph, got \(rendered)")
        XCTAssertTrue(rendered.contains("⛔ q-4"), "blocked: label beside the glyph, got \(rendered)")
    }

    // MARK: - tree characters

    /// The tree: `├──` for every row but the last child of its parent, `└──` for
    /// the last, and `│   ` continuation for the children of a non-last row
    /// (AC1).
    func testTreeCharactersForNestedAndLastChildRows() {
        let rendered = BoardRenderer.render(rows: fixture, color: false)
        XCTAssertEqual(rendered, expectedNoColor)
        // Non-last children use `├──`.
        XCTAssertTrue(rendered.contains("├── ⬜ q-1-1"), "non-last child must use ├──, got \(rendered)")
        // The last child of each parent uses `└──`.
        XCTAssertTrue(rendered.contains("└── 🟢 q-1-2"), "last child must use └──, got \(rendered)")
        XCTAssertTrue(rendered.contains("└── ✅ q-2-1"), "last child must use └──, got \(rendered)")
        // Top-level rows carry no branch character.
        XCTAssertTrue(rendered.contains("⛔ q-1  quest  Fix the login bug"))
        XCTAssertTrue(rendered.contains("⬜ q-2  side  Ship the release"))
    }

    /// Deeper nesting: the continuation `│   ` marks the children of a non-last
    /// row, and `    ` (blank) continues under the last row.
    func testContinuationUnderNonLastRowUsesVerticalBar() {
        let deep: [BoardRow] = [
            BoardRow(
                label: "root",
                status: .waiting,
                children: [
                    BoardRow(
                        label: "a",
                        status: .waiting,
                        children: [
                            BoardRow(label: "a-1", status: .waiting)
                        ]
                    ),
                    BoardRow(label: "b", status: .waiting)
                ]
            )
        ]
        let rendered = BoardRenderer.render(rows: deep, color: false)
        XCTAssertEqual(rendered, """
        ⬜ root
        ├── ⬜ a
        │   └── ⬜ a-1
        └── ⬜ b
        """)
        XCTAssertTrue(rendered.contains("│   └── ⬜ a-1"), "continuation must be │   , got \(rendered)")
    }

    // MARK: - no-color output

    /// The no-color render has zero ANSI escape bytes (AC1/AC3).
    func testNoColorRenderHasZeroANSIEscapes() {
        let rendered = BoardRenderer.render(rows: fixture, color: false)
        XCTAssertFalse(hasANSI(rendered), "no-color render must carry no escape bytes, got \(rendered)")
    }

    /// The color render differs from the no-color render only by escape codes:
    /// the glyphs and tree are identical once the escapes are removed (AC3).
    func testColorRenderDiffersOnlyByEscapeCodes() {
        let noColor = BoardRenderer.render(rows: fixture, color: false)
        let color = BoardRenderer.render(rows: fixture, color: true)
        XCTAssertTrue(hasANSI(color), "the color render must carry escape codes")
        XCTAssertEqual(stripANSI(color), noColor, "color and no-color must be structurally identical")
    }

    /// The color flag adds the status color to the label: blocked is red (31),
    /// done is green (32), active is cyan (36), waiting is dim (2). The whole
    /// render is pinned byte-exactly against the golden above — the escapes, their
    /// positions and the reset after every label — not counted against themselves.
    func testColorFlagAddsStatusColorsToLabels() {
        let rendered = BoardRenderer.render(rows: fixture, color: true)
        XCTAssertTrue(rendered.contains("\u{1B}[31m"), "blocked label must be red, got \(rendered)")
        XCTAssertTrue(rendered.contains("\u{1B}[32m"), "done label must be green, got \(rendered)")
        XCTAssertTrue(rendered.contains("\u{1B}[36m"), "active label must be cyan, got \(rendered)")
        XCTAssertTrue(rendered.contains("\u{1B}[2m"), "waiting label must be dim, got \(rendered)")
        let golden = expectedColor.joined(separator: "\n")
        XCTAssertEqual(rendered, golden, "the color render must match the golden exactly, got \(rendered)")
        XCTAssertEqual([UInt8](rendered.utf8), [UInt8](golden.utf8), "the color render must be byte-identical to the golden")
    }

    // MARK: - the note line

    /// A blocked row carries its reason on the line beneath it, indented four
    /// spaces past that row's own tree prefix — which puts a child row's note
    /// under its label and a top-level row's note two columns right of its label.
    /// A row without a reason has no note line.
    func testBlockedNoteRendersBeneathTheRow() {
        let rendered = BoardRenderer.render(rows: fixture, color: false)
        XCTAssertTrue(rendered.contains("    blocked: Waiting on Flint"), "the note must sit beneath the row, got \(rendered)")
        // Exactly one note line in the fixture.
        XCTAssertEqual(rendered.components(separatedBy: "\n").filter { $0.contains("blocked: ") }.count, 1)
    }

    // MARK: - determinism and emptiness

    /// Rendering the same rows twice yields byte-identical output (AC4).
    func testTwoRendersOfTheSameRowsAreByteIdentical() {
        let first = BoardRenderer.render(rows: fixture, color: false)
        let second = BoardRenderer.render(rows: fixture, color: false)
        XCTAssertEqual(first, second, "the render must be deterministic")
        // And with color on.
        XCTAssertEqual(BoardRenderer.render(rows: fixture, color: true), BoardRenderer.render(rows: fixture, color: true))
    }

    /// Empty rows render to the empty string; a row with no children or note
    /// renders to one line.
    func testEmptyRowsRenderEmptyAndLeafRowRendersOneLine() {
        XCTAssertEqual(BoardRenderer.render(rows: [], color: false), "")
        XCTAssertEqual(BoardRenderer.render(rows: [BoardRow(label: "q-1", status: .done)], color: false), "✅ q-1")
    }

    // MARK: - the agent-state vocabulary (REQ-core-board-4, TOB-18)

    /// Every agent-state word the backends report maps onto the board status
    /// it names (AC1): working/live/busy/running are active, idle/waiting/open
    /// wait, done/finished are done, blocked/error/failed/stopped/interrupted
    /// are blocked. The match is case-insensitive — the backends vary.
    func testAgentStateWordsMapOntoTheSharedVocabulary() {
        XCTAssertEqual(BoardStatus.agentState("working"), .active)
        XCTAssertEqual(BoardStatus.agentState("live"), .active)
        XCTAssertEqual(BoardStatus.agentState("busy"), .active)
        XCTAssertEqual(BoardStatus.agentState("running"), .active)
        XCTAssertEqual(BoardStatus.agentState("idle"), .waiting)
        XCTAssertEqual(BoardStatus.agentState("waiting"), .waiting)
        XCTAssertEqual(BoardStatus.agentState("open"), .waiting)
        XCTAssertEqual(BoardStatus.agentState("done"), .done)
        XCTAssertEqual(BoardStatus.agentState("finished"), .done)
        XCTAssertEqual(BoardStatus.agentState("blocked"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("error"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("failed"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("stopped"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("interrupted"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("WORKING"), .active)
        XCTAssertEqual(BoardStatus.agentState("Blocked"), .blocked)
        XCTAssertEqual(BoardStatus.agentState("Idle"), .waiting)
    }

    /// A word the vocabulary does not know maps honestly to the neutral
    /// waiting status — the plan's risk note: never invent a glyph for an
    /// unknown word; the caller's label (the raw word) carries the meaning.
    /// The mapping is pure: the same word always maps to the same status.
    func testUnknownAgentStateMapsToTheNeutralWaitingStatusAndIsDeterministic() {
        XCTAssertEqual(BoardStatus.agentState("weird-state"), .waiting)
        XCTAssertEqual(BoardStatus.agentState("unknown"), .waiting)
        XCTAssertEqual(BoardStatus.agentState(""), .waiting)
        for word in ["working", "idle", "done", "blocked", "live", "weird", ""] {
            XCTAssertEqual(BoardStatus.agentState(word), BoardStatus.agentState(word), "the mapping of \"\(word)\" must be deterministic")
        }
    }

    /// An agent row rendered through the shared renderer pairs the mapped
    /// glyph with the state label — never the glyph alone (AC1) — and the
    /// no-color render carries zero ANSI escapes while the color render
    /// differs only by escape codes (AC3/AC4).
    func testAgentRowsRenderGlyphWithLabelThroughTheSharedRenderer() {
        let rows: [BoardRow] = [
            BoardRow(label: "w-one — working (herdr)", status: .agentState("working")),
            BoardRow(label: "w-two — idle (herdr)", status: .agentState("idle")),
            BoardRow(label: "w-three — done (daemon-rune)", status: .agentState("done")),
            BoardRow(label: "w-four — blocked (daemon-rune)", status: .agentState("blocked")),
            BoardRow(label: "w-five — weird-state (herdr)", status: .agentState("weird-state"))
        ]
        let plain = BoardRenderer.render(rows: rows, color: false)
        XCTAssertEqual(plain, """
        🟢 w-one — working (herdr)
        ⬜ w-two — idle (herdr)
        ✅ w-three — done (daemon-rune)
        ⛔ w-four — blocked (daemon-rune)
        ⬜ w-five — weird-state (herdr)
        """)
        XCTAssertFalse(hasANSI(plain), "the no-color render carries no escapes, got \(plain)")
        let colored = BoardRenderer.render(rows: rows, color: true)
        XCTAssertTrue(hasANSI(colored), "the color render carries escapes")
        XCTAssertEqual(stripANSI(colored), plain, "color and no-color are structurally identical")
        XCTAssertEqual(BoardRenderer.render(rows: rows, color: false), plain, "the same rows render to the same bytes")
    }

    /// The shared color decision (REQ-core-board-2): color needs a terminal,
    /// and `NO_COLOR` present and non-empty turns it off (no-color.org). An
    /// unset or empty `NO_COLOR` is not a request, so a real terminal still
    /// gets color. The command layer feeds the result straight to the
    /// renderer's `color:` argument.
    func testColorDecisionNeedsATerminalAndHonorsNOColor() {
        XCTAssertTrue(BoardRenderer.colorDecision(isTerminal: true, environment: [:]), "a terminal with no NO_COLOR gets color")
        XCTAssertTrue(BoardRenderer.colorDecision(isTerminal: true, environment: ["NO_COLOR": ""]), "an empty NO_COLOR is not a request to disable color")
        XCTAssertFalse(BoardRenderer.colorDecision(isTerminal: true, environment: ["NO_COLOR": "1"]), "NO_COLOR=1 disables color")
        XCTAssertFalse(BoardRenderer.colorDecision(isTerminal: true, environment: ["NO_COLOR": "0"]), "any non-empty NO_COLOR disables color")
        XCTAssertFalse(BoardRenderer.colorDecision(isTerminal: false, environment: [:]), "a pipe never gets color")
        XCTAssertFalse(BoardRenderer.colorDecision(isTerminal: false, environment: ["NO_COLOR": ""]), "a pipe never gets color, NO_COLOR or not")
        XCTAssertTrue(BoardRenderer.colorDecision(isTerminal: true, environment: ["TERM": "xterm-256color", "NO_COLOR_OFF": "1"]))
    }
}
