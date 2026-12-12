import Foundation

/**
 * The dashboard's party card (REQ-dashboard-5, quest q-13-4).
 *
 * The page already answers "what is the machine doing" (oMLX today, Throughput)
 * and "how is the team scoring" (recall, ratings). What it does not answer is
 * the party: who is seated, what level each has reached, how much XP the next
 * level needs, and what each model is generating on the newest recorded day.
 * `tob agent status` knows all of it; this file puts it on the page.
 *
 * Two rules shape the whole file.
 *
 * **Reuse, never re-derive.** The level, the XP total and the next-level
 * threshold come from `CharacterCompute.state` — the same call, over the same
 * scorecard files, the same evidence ledger and the same `xp.toml` weights the
 * agent-status panel reads. A second XP formula here would be a second place to
 * be wrong, however close it read.
 *
 * **Absent, never invented.** Every source is optional (REQ-dash-2). No seats,
 * no recorded day, or weights the operator could not be read → no card at all,
 * never an empty card, never an error and never a number nobody measured.
 *
 * This lives in its own file rather than in `Dashboard.swift` because that file
 * sits at 795 of the repository's 800-line ceiling (`tools/lint_limits.py`);
 * the wiring there is four lines.
 */

// MARK: - The data

/**
 * One model's generation rate on the newest recorded day of the usage history.
 * The rate is that day's summed completion tokens over that day's summed
 * generation seconds — the rule REQ-dashboard-4 states for a whole day, applied
 * to one model, and never the model's own reported `generation_tps`.
 */
public struct DashboardPartyModelRate: Sendable, Equatable {
    /// The model as the history records it, or as the seats file writes it when
    /// no row exists. The provider prefix is a join detail, not part of the name.
    public var model: String
    /// That model's summed `completion_tokens` on the newest recorded day.
    public var completionTokens: Int
    /// That model's summed `generation_seconds` on the newest recorded day.
    public var generationSeconds: Double
    /// False when the model has no row on that day. The numbers are then an
    /// honest zero, never an older day's rate and never a blank.
    public var recorded: Bool

    /// tokens ÷ seconds; `0` when there were no generation seconds, never `nan`.
    public var tokPerSecond: Double {
        generationSeconds > 0 ? Double(completionTokens) / generationSeconds : 0
    }

    public init(model: String, completionTokens: Int, generationSeconds: Double, recorded: Bool = true) {
        self.model = model
        self.completionTokens = completionTokens
        self.generationSeconds = generationSeconds
        self.recorded = recorded
    }
}

/**
 * One seated character's row: the numbers `CharacterCompute.state` returns for
 * that character over the evidence it could read, plus the model's rate.
 */
public struct DashboardPartyMember: Sendable, Equatable {
    /// The character's id, as the panel prints it (uppercased by the card).
    public var name: String
    public var level: Int
    /// The evidence total: scorecard awards plus ledger awards.
    public var xp: Int
    /// The XP the next level needs.
    public var xpNext: Int
    /// The seat's model, exactly as the seats file writes it.
    public var model: String
    /// The scorecard rows behind the XP, for the hover title.
    public var scorecardRows: Int
    /// The ledger events this seat is paid from, for the hover title. Not every
    /// event pays — an unwitnessed bare completion earns nothing — so the title
    /// names the source rather than claiming every event is an award.
    public var ledgerEvents: Int
    public var rate: DashboardPartyModelRate

    public init(
        name: String, level: Int, xp: Int, xpNext: Int,
        model: String, scorecardRows: Int, ledgerEvents: Int, rate: DashboardPartyModelRate
    ) {
        self.name = name
        self.level = level
        self.xp = xp
        self.xpNext = xpNext
        self.model = model
        self.scorecardRows = scorecardRows
        self.ledgerEvents = ledgerEvents
        self.rate = rate
    }
}

/**
 * The party card's data. Empty `day`, `members` or `rates` means the card is
 * absent from the page — not an empty card and not an error.
 */
public struct DashboardParty: Sendable, Equatable {
    /// The newest recorded day, `yyyy-MM-dd`, exactly as the history files it.
    public var day: String
    /// One row per seated character, sorted by character id.
    public var members: [DashboardPartyMember]
    /// The newest day's recorded models, then any seated model with no row that
    /// day, fastest first.
    public var rates: [DashboardPartyModelRate]
    /// True when the evidence ledger could not be read at all. The card says so
    /// rather than paying every seat nothing as if the ledger were empty.
    public var ledgerUnreadable: Bool
    /// Whether the ledger's hash chain verified, checked the same way
    /// `tob agent status` checks it. `nil` only when the ledger could not be
    /// read, in which case there is no chain to check. A ledger that pays XP
    /// from a chain the panel would call unverified says so on the card.
    public var ledgerVerified: Bool?

    public init(
        day: String = "", members: [DashboardPartyMember] = [],
        rates: [DashboardPartyModelRate] = [], ledgerUnreadable: Bool = false,
        ledgerVerified: Bool? = nil
    ) {
        self.day = day
        self.members = members
        self.rates = rates
        self.ledgerUnreadable = ledgerUnreadable
        self.ledgerVerified = ledgerVerified
    }
}

// MARK: - The newest day

/**
 * The newest recorded day of the usage history and that day's per-model rates.
 * Pure: no clock and no file, so the day is the newest date the rows carry —
 * which is not necessarily today, and the card names the day it read.
 */
func dashboardPartyModelRates(_ rows: [OmlxUsageRow]) -> (day: String, rates: [DashboardPartyModelRate]) {
    guard let day = rows.map({ $0.date }).max(), !day.isEmpty else { return ("", []) }
    var tokens: [String: Int] = [:]
    var seconds: [String: Double] = [:]
    for row in rows where row.date == day {
        tokens[row.model, default: 0] += row.completionTokens
        seconds[row.model, default: 0] += row.generationSeconds
    }
    let rates = tokens.keys.sorted().map {
        DashboardPartyModelRate(
            model: $0, completionTokens: tokens[$0] ?? 0, generationSeconds: seconds[$0] ?? 0)
    }
    return (day, rates)
}

/**
 * A seat's model against a recorded model id: equal, or equal after a leading
 * `<provider>/` segment. The seats file writes `omlx/Qwen4-35B-A3B-oQ6e-mtp`;
 * the usage history records `Qwen4-35B-A3B-oQ6e-mtp`.
 */
func dashboardPartyRate(
    for model: String, in rates: [DashboardPartyModelRate]
) -> DashboardPartyModelRate? {
    // The exact row first. A suffix match is the fallback for a history that
    // records the bare model id, and letting `first` decide between the two
    // would pay a seat from a looser row whenever that row came first.
    rates.first { $0.model == model } ?? rates.first { model.hasSuffix("/\($0.model)") }
}

/**
 * The trailing tokens a model id carries that name the quantisation, the
 * runtime or the sampler rather than the model. The card's label is narrow, so
 * they are dropped there; the full id is in the hover title.
 */
private let dashboardPartyModelTail = [
    "mtp", "mlx", "awq", "gptq", "gguf", "fp16", "bf16", "dq",
    "2bit", "3bit", "4bit", "6bit", "8bit", "oq2e", "oq3e", "oq4e", "oq5e", "oq6e", "oq8e", "q4k", "q8_0",
]

/**
 * A model id as the card's label reads it: no provider prefix, no quantisation
 * tail, no more than nineteen characters. `omlx/Qwen4-35B-A3B-oQ6e-mtp` reads
 * `Qwen4-35B-A3B`; a subscription string is not a model id, so it keeps its
 * first word. The hover title always carries all of it.
 */
func dashboardPartyModelLabel(_ id: String) -> String {
    var parts = id.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
    if parts.count > 1, let first = parts.first, !first.contains(" "), first.count <= 24 {
        parts.removeFirst()
    }
    while parts.count > 1, let last = parts.last, dashboardPartyModelTail.contains(last.lowercased()) {
        parts.removeLast()
    }
    var label = parts.joined(separator: "-")
    // The quantisation tokens hang off the model's own name with dashes, so the
    // tail is stripped word by word, not segment by segment.
    var words = label.split(separator: "-", omittingEmptySubsequences: false).map(String.init)
    while words.count > 1, let last = words.last, dashboardPartyModelTail.contains(last.lowercased()) {
        words.removeLast()
    }
    label = words.joined(separator: "-")
    if let space = label.firstIndex(of: " ") { label = String(label[..<space]) }
    return label.count > 19 ? String(label.prefix(18)) + "…" : label
}

// MARK: - The card

/**
 * The first row's grid-track class from the number of cards it carries. A
 * class, never an inline style: an inline `grid-template-columns` beats the
 * `@media (max-width:900px)` stacking rule whatever the selector. The
 * stylesheet carries `.r4` and `.r5`, so five cards is what it can hold.
 *
 * Past five there is no track to ask for, and quietly answering ` r5` would let
 * a sixth card wrap into an implicit grid row with nothing to notice it. The
 * card count in `DashboardRenderer.html` is fixed by code, not by data, so this
 * can only fire after an edit that adds a card to the row — and the page is
 * rendered in the test suite, which fails first.
 */
func dashboardRowTracks(cards: Int) -> String {
    precondition(
        cards <= 5,
        "dashboardRowTracks has no track past five cards (asked for \(cards)): add .r6 to the stylesheet and name it in the @media (max-width:900px) stacking rule before adding a card to the first row"
    )
    return cards >= 5 ? " r5" : (cards == 4 ? " r4" : "")
}

/**
 * The whole party card, or `""` when the roster or the history is empty: with
 * no seated character, or no recorded day to name, the card is absent from the
 * page rather than empty and never an error (REQ-dashboard-5). No new page
 * asset, no script, nothing by color alone — the level, the XP and the rate are
 * all text, and every row carries a hover title.
 */
public func dashboardPartyCard(_ party: DashboardParty) -> String {
    guard !party.members.isEmpty, !party.day.isEmpty else { return "" }
    let esc = DashboardRenderer.esc
    let day = dashboardUsageDayLabel(party.day)
    var seats = "<table><tr><th></th><th>Lv</th><th>XP to next</th></tr>"
    for m in party.members {
        let pct = m.xpNext > 0 ? min(100, max(0, Double(m.xp) / Double(m.xpNext) * 100)) : 0
        let why = "\(m.name) · level \(m.level) · \(m.scorecardRows) scorecard row\(m.scorecardRows == 1 ? "" : "s")"
            + " · \(m.ledgerEvents) ledger event\(m.ledgerEvents == 1 ? "" : "s") · \(m.model)"
        seats += "<tr><td class=name title='\(esc(why))'>\(esc(m.name.uppercased()))</td>"
            + "<td><span class='chip muted'>\(m.level)</span></td>"
            + "<td title='\(esc("\(m.xp)/\(m.xpNext) xp toward level \(m.level + 1)"))'>"
            + "<div class=bar><div style='width:\(DashboardRenderer.f(pct, 1))%'></div></div>"
            + "\(m.xp)/\(m.xpNext)</td></tr>"
    }
    seats += "</table>"
    var models = "<table><tr><th>model</th><th>tokens</th><th>tok/s</th></tr>"
    for r in party.rates {
        let how = "\(r.model) · \(dashboardUsageTokenCount(r.completionTokens)) tokens ÷ "
            + "\(DashboardRenderer.f(r.generationSeconds, 1)) s on \(party.day)"
            + (r.recorded ? "" : " · no row that day")
        models += "<tr><td class=name title='\(esc(how))'>\(esc(dashboardPartyModelLabel(r.model)))</td>"
            + "<td>\(dashboardUsageTokenCount(r.completionTokens))</td>"
            + "<td>\(DashboardRenderer.f(r.tokPerSecond, 1))</td></tr>"
    }
    models += "</table>"
    let ledgerNote: String
    if party.ledgerUnreadable {
        ledgerNote = " · the ledger could not be read, its awards are not counted"
    } else if party.ledgerVerified == false {
        ledgerNote = " · the ledger's hash chain is unverified, its awards are counted anyway"
    } else {
        ledgerNote = ""
    }
    let rule = "<div class=cap>\(esc(day)) · xp = scorecard + ledger awards, not the panel's live bars"
        + " · tok/s = tokens ÷ gen seconds\(ledgerNote)</div>"
    return "<div class=card><h2>Party <span title='\(esc(party.day)) · the newest recorded day'>\(esc(day))</span></h2>"
        + "\(seats)\(models)\(rule)</div>"
}

// MARK: - The read

extension DashboardCollector {
    /**
     * The party card's data, read from the same sources the agent-status panel
     * reads: the seats config roster, the per-seat scorecard files under the
     * workspace's `docs/evidence` (plus the files the operator's `[names]` map
     * resolves to a seat, read through `XpSourcesConfig.resolveName` and never
     * rewritten), the evidence ledger and `xp.toml` — fed through
     * `CharacterCompute.state`, the panel's own call.
     *
     * The panel's two live runtime bars are NOT included: they are computed in
     * the `tob` executable target, which TobKit cannot call, and re-deriving
     * their attribution here would be a second implementation of the same rule.
     * The card's caption says what its XP is.
     *
     * Every source is optional. A roster, a seat's scorecard or a ledger that
     * cannot be read degrades; an unreadable roster or an unreadable `xp.toml`
     * is no card rather than numbers computed with weights nobody chose.
     */
    static func party(
        env: [String: String] = ProcessInfo.processInfo.environment, usageURL: URL? = nil
    ) -> DashboardParty {
        let home = TobKit.resolvedHomeDirectory(in: env)
        let characters: [Character]
        do {
            characters = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
                .map { SeatsConfig.character(for: $0) }
                .sorted { $0.id < $1.id }
        } catch {
            return DashboardParty()
        }
        guard !characters.isEmpty else { return DashboardParty() }
        let xp: XpSourcesConfig
        do {
            xp = try XpSourcesConfig.load(env: env)
        } catch {
            return DashboardParty()
        }
        var ledgerEvents: [EvidenceLedgerEvent] = []
        var ledgerUnreadable = false
        var ledgerVerified: Bool?
        do {
            let ledger = EvidenceLedger(env: env["TOB_LEDGER"], home: home)
            ledgerEvents = try ledger.loadEvents()
            // The card pays XP from this ledger, so it checks the chain the way
            // `tob agent status` does instead of assuming it holds. Load and
            // verify stay separate: a tampered chain still pays, and the card
            // must mark it rather than erase the events (the panel's rule).
            ledgerVerified = (try? ledger.verify()) != nil
        } catch {
            ledgerUnreadable = true
        }
        let history = usageURL ?? OmlxUsageHistory.fileURL(env: env["TOB_USAGE"], home: home)
        let (day, recorded) = dashboardPartyModelRates((try? OmlxUsageHistory.read(at: history).rows) ?? [])
        guard !day.isEmpty else { return DashboardParty() }
        let evidence = TobKit.tobWorkspaceDirectory(in: env).appendingPathComponent("docs/evidence", isDirectory: true)
        let ledgerURL = EvidenceLedger.eventsURL(env: env["TOB_LEDGER"], home: home).path
        let liveSeats = Set(characters.map { $0.id })
        var members: [DashboardPartyMember] = []
        for character in characters {
            var names = [character.id]
            // The M3 rule the panel enforces (AgentStatus.swift:176-180): the
            // [names] map pays LEGACY evidence names to their current seats and
            // must never steal a live seat's own history. When an alias key is
            // itself a seated character, its scorecard file belongs to that
            // character, not to the seat the map points at.
            names += xp.names.keys.sorted().filter { !liveSeats.contains($0) && xp.resolveName($0) == character.id }
            // The events this character is paid from, and only those: the ledger
            // is shared, so its whole row count behind one seat's XP would be a
            // provenance claim the card cannot support. The actor rule is the
            // scorecard's own — a live seat's raw name is itself, anything else
            // goes through the [names] map (CharacterScorecard.resolvedActor).
            let ownLedgerEvents = ledgerEvents.filter { event in
                (liveSeats.contains(event.actor) ? event.actor : xp.resolveName(event.actor)) == character.id
            }.count
            var rows: [ScorecardRow] = []
            for name in names {
                let url = evidence.appendingPathComponent("\(name)-scores.jsonl", isDirectory: false)
                rows += (try? CharacterEvidence.loadScorecardRows(from: url)) ?? []
            }
            let scorecard = evidence.appendingPathComponent("\(character.id)-scores.jsonl", isDirectory: false)
            let state = CharacterCompute.state(
                character: character, rows: rows,
                source: CharacterSource(
                    scorecardPath: scorecard.path, rowCount: rows.count, ledgerPath: ledgerURL,
                    ledgerRowCount: ledgerEvents.count, ledgerVerified: ledgerUnreadable ? false : ledgerVerified),
                config: .default, ledgerEvents: ledgerEvents, xpSources: xp, liveSeats: liveSeats)
            let rate = dashboardPartyRate(for: character.modelId, in: recorded)
                ?? DashboardPartyModelRate(model: character.modelId, completionTokens: 0, generationSeconds: 0, recorded: false)
            members.append(
                DashboardPartyMember(
                    name: state.name, level: state.level, xp: state.xp, xpNext: state.xpNext,
                    model: character.modelId, scorecardRows: rows.count, ledgerEvents: ownLedgerEvents, rate: rate))
        }
        var rates = recorded
        for m in members where !m.rate.recorded && !rates.contains(where: { $0.model == m.rate.model }) {
            rates.append(m.rate)
        }
        rates.sort { ($0.tokPerSecond, $0.model) > ($1.tokPerSecond, $1.model) }
        return DashboardParty(
            day: day, members: members, rates: rates,
            ledgerUnreadable: ledgerUnreadable, ledgerVerified: ledgerUnreadable ? false : ledgerVerified)
    }
}
