import Foundation

/**
 * The dashboard's quests card (REQ-dashboard-6, quest q-18-4).
 *
 * `tob quest list` renders the quest ledger through the shared board renderer
 * (REQ-core-board-1): tree characters, one status glyph per quest, the blocked
 * reason beneath the blocked row, and the text label beside every glyph so
 * meaning never depends on color. This file puts the same board on the page.
 *
 * Two rules shape the whole file.
 *
 * **Reuse, never re-parse.** The collect pass reads the ledger through the same
 * TobKit quest reading `tob quest list` uses — the same `$TOB_QUESTS` root
 * resolution (`Quest.questsRoot`) and the same `Quest.listQuests`/`Quest.subs`
 * reads — and builds the same `BoardRow`s the command builds. The card renders
 * them through the same `BoardRenderer`, so the page's board is byte-identical
 * to the terminal's for the same ledger. There is no second parser and no
 * second status table here: `BoardStatus.agentState` maps every quest and
 * subquest status word the way the command's board maps it (pinned in
 * DashboardTests against the real command's output), and `BoardRenderer`
 * stays pure — it only ever sees structured rows.
 *
 * **Absent, never invented.** Every read is optional (REQ-dash-2). A missing
 * root, an empty ledger or a quest record that cannot be read is no rows and
 * no card — never an empty shell, never a crash and never an invented quest.
 *
 * This lives in its own file rather than in `Dashboard.swift` because that file
 * sits at the repository's 800-line file ceiling (`tools/lint_limits.py`); the
 * wiring there is two added lines (797 → 799 of the ceiling). The pattern is
 * REQ-dashboard-5's party card.
 */

// MARK: - The card

/**
 * The whole quests card, or `""` when the ledger holds no quest: with no
 * quests the card is absent from the page — not empty, never an error and
 * never a crash (REQ-dashboard-6).
 *
 * The board text is the shared renderer's own output — glyphs, tree characters,
 * labels and blocked notes — escaped through the page's `esc` seam, so every
 * dynamic string is HTML-safe and the glyphs survive escaping. The `.qtree`
 * block is monospace with preserved line breaks, which keeps the tree aligned
 * and the label's double-space separators intact. No new page asset, no
 * script, and nothing conveyed by color alone.
 */
public func dashboardQuestsCard(_ rows: [BoardRow]) -> String {
    guard !rows.isEmpty else { return "" }
    let esc = DashboardRenderer.esc
    let board = BoardRenderer.render(rows: rows, color: false)
    let plural = rows.count == 1 ? "quest" : "quests"
    let caption = esc("\(rows.count) \(plural) · the same board as tob quest list")
    return "<div class=card><h2>Quests <span>\(caption)</span></h2>"
        + "<div class=qtree>\(esc(board))</div></div>"
}

// MARK: - The read

extension DashboardCollector {
    /**
     * The quest ledger as board rows, through the same TobKit quest reading
     * `tob quest list` uses: the same `$TOB_QUESTS` root resolution
     * (`Quest.questsRoot`, default `~/.tob/quests`) and the same
     * `Quest.listQuests`/`Quest.subs` reads — reuse, never a second parse.
     *
     * The rows carry the command's own label shape (`id  kind  status  goal`,
     * and `id  status  worker: …  goal` for a subquest) and the shared status
     * vocabulary: `BoardStatus.agentState` maps every `QuestStatus` and
     * `Substatus` word the way `QuestList`'s board maps it, and the byte
     * identity of the two boards is pinned against the real command's output
     * in DashboardTests. A blocked reason becomes the `blocked: <reason>`
     * note the renderer prints beneath the row.
     *
     * Every read is optional (REQ-dash-2): a missing root, an empty ledger or
     * a quest record that cannot be read is NO rows — the card is absent,
     * never an empty shell and never a crash (REQ-dashboard-6). The collect
     * pass makes no network call and no subprocess.
     */
    static func questRows(env: [String: String] = ProcessInfo.processInfo.environment) -> [BoardRow] {
        let root = Quest.questsRoot(env: env["TOB_QUESTS"], home: TobKit.resolvedHomeDirectory(in: env))
        guard let quests = try? Quest.listQuests(root: root), !quests.isEmpty else { return [] }
        return quests.map { quest in
            let subs = (try? Quest.subs(of: quest.id, root: root)) ?? []
            return BoardRow(
                label: "\(quest.id)  \(quest.kind.rawValue)  \(quest.status.rawValue)  \(quest.goal)",
                status: BoardStatus.agentState(quest.status.rawValue),
                note: quest.blockedReason.flatMap { $0.isEmpty ? nil : "blocked: \($0)" },
                children: subs.map { sub in
                    BoardRow(
                        label: "\(sub.id)  \(sub.status.rawValue)  worker: \(sub.worker)  \(sub.goal)",
                        status: BoardStatus.agentState(sub.status.rawValue),
                        note: sub.blockedReason.flatMap { $0.isEmpty ? nil : "blocked: \($0)" })
                })
        }
    }
}
