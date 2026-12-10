// AgentStatus: the per-seat status + character scorecard panel (moved
// verbatim from the Agent family split — REQ-core-46).

import ArgumentParser
import Foundation
import TobKit

struct AgentStatus: AsyncParsableCommand {
    /// The default scorecards' directory, relative to the tob workspace
    /// (TOB_WORKSPACE): q-5 finding 4 reads one file per seated character,
    /// `<seat>-scores.jsonl`, instead of a single hard-coded seat. The filename
    /// stem before `-scores` names the character.
    static let defaultScorecardDirectoryRelativePath = "docs/evidence"

    /// The default scorecard paths for a roster, relative to the tob workspace:
    /// one `<seat>-scores.jsonl` per seat id. Pure, so a test pins the shape.
    static func defaultScorecardRelativePaths(seatIds: [String]) -> [String] {
        seatIds.map { "\(defaultScorecardDirectoryRelativePath)/\($0)-scores.jsonl" }
    }
    static let configuration = CommandConfiguration(commandName: "status", abstract: "Render the character panel for the seated agents (tob agent <name> status for one seat; tob agent status for the roster).")

    @ParentCommand var parent: Agent

    @Option(name: .shortAndLong, help: "Character panel to render (any configured seat name).")
    var panel: String?

    @Option(name: .long, help: "Scorecard JSONL path (repeatable; default <tob workspace>/docs/evidence/<seat>-scores.jsonl, one per seated character — the filename stem before -scores names the character).")
    var scorecard: [String] = []

    @Flag(name: .long, help: "Print one sorted-key JSON object instead of the text panel.")
    var json: Bool = false

    @Flag(name: .long, help: "Print the plain ASCII fallback (no emoji, +,-,| edges, #/. bars).")
    var ascii: Bool = false

    @Option(name: .long, help: "Profile markdown path: the character_config: front-matter block (level curve, base; award values are fixed in the binary) drives the computation.")
    var profile: String?

    mutating func run() async throws {
        let text = try await Self.render(
            env: ProcessInfo.processInfo.environment,
            seatName: parent.seatName,
            panel: panel,
            scorecard: scorecard,
            json: json,
            ascii: ascii,
            profile: profile
        )
        print(text)
    }

    /// Renders the character panel for one seat, or the whole roster when no
    /// seat was named: the single implementation behind the name-first driving
    /// shape (`tob agent <name> status`) and the roster view (`tob agent status`,
    /// the bare parent view).
    static func render(env: [String: String], seatName: String?, panel: String?, scorecard: [String], json: Bool, ascii: Bool, profile: String?) async throws -> String {
        let kit = TobKit()
        var scorecardPaths: [URL] = []
        for raw in scorecard {
            scorecardPaths.append(URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false))
        }

        // --profile (depth, design §11.1/§11.2): read the character_config:
        // block from the profile's front matter. Plain errors name the path
        // (missing/unreadable) or the bad value (invalid config).
        var config: CharacterConfig
        if let profile, !profile.isEmpty {
            let profilePath = (profile as NSString).expandingTildeInPath
            let profileURL = URL(fileURLWithPath: profilePath, isDirectory: false)
            guard FileManager.default.fileExists(atPath: profileURL.path) else {
                FileHandle.standardError.write(Data("agent status: \(CharacterError.missingProfile(profilePath).description)\n".utf8))
                throw ExitCode(1)
            }
            do {
                let contents = try String(contentsOf: profileURL, encoding: .utf8)
                let matter = try CharacterFrontMatterParser.parse(contents, path: profilePath)
                config = matter.config ?? .default
                // REQ-core-38: award sizes are fixed in the binary; the profile
                // may shape the level curve / base but never the award values.
                config = try CharacterConfig(
                    curve: config.curve,
                    base: config.base,
                    completionAward: EvidenceLedger.completionAward,
                    reviewVerdictAward: EvidenceLedger.reviewVerdictAward,
                    completionMinChough: config.completionMinChough
                )
            } catch let error as CharacterError {
                FileHandle.standardError.write(Data("agent status: \(error.description)\n".utf8))
                throw ExitCode(1)
            } catch {
                FileHandle.standardError.write(Data("agent status: \(CharacterError.unreadableProfile(profilePath).description)\n".utf8))
                throw ExitCode(1)
            }
        } else {
            config = .default
        }

        // F4 (agent-safety-2): the roster resolves FIRST; the default scorecard
        // under the tob workspace is a bonus, not a requirement — a fresh machine
        // with no default scorecard renders the roster with an empty state and
        // exits 0 (an explicitly-passed --scorecard that is unreadable still fails).
        let roster = try Self.characterRoster(env: ProcessInfo.processInfo.environment)
        // q-5 finding 4: one default scorecard per seated character. A default
        // that names no file is skipped silently (F4: the scorecard is a bonus,
        // not a requirement); an explicitly passed --scorecard still fails when
        // it is unreadable, because it is not in this set.
        var defaultScorecardPaths: Set<String> = []
        let defaultScorecardDirectory = kit.tobWorkspace.appendingPathComponent(Self.defaultScorecardDirectoryRelativePath, isDirectory: true)
        if scorecard.isEmpty {
            for seatId in roster.map({ $0.id }) {
                let url = defaultScorecardDirectory.appendingPathComponent("\(seatId)-scores.jsonl", isDirectory: false)
                defaultScorecardPaths.insert(url.path)
                scorecardPaths.append(url)
            }
        }
        var groups: [CharacterScorecardGroup] = []
        for path in scorecardPaths {
            let rows: [ScorecardRow]
            do {
                rows = try CharacterEvidence.loadScorecardRows(from: path)
            } catch let error as CharacterError {
                if defaultScorecardPaths.contains(path.path) && !FileManager.default.fileExists(atPath: path.path) {
                    continue
                }
                FileHandle.standardError.write(Data("agent status: \(error.description)\n".utf8))
                throw ExitCode(1)
            } catch {
                if defaultScorecardPaths.contains(path.path) && !FileManager.default.fileExists(atPath: path.path) {
                    continue
                }
                FileHandle.standardError.write(Data("agent status: scorecard unreadable at \(path.path) (check the file is JSONL, or pass --scorecard <path>)\n".utf8))
                throw ExitCode(1)
            }
            groups.append(CharacterScorecardGroup(characterId: Self.characterId(forScorecardPath: path.path), scorecardPath: path.path, rows: rows))
        }

        // The evidence ledger (design §6; the ledger first slice of party-cast-1's
        // XP kinds from real records): read the append-only hash chain the award
        // and evidence events live in, so the panel computes XP per actor from the
        // award values and not only from the scorecard proxy rows.
        var ledgerEvents: [EvidenceLedgerEvent] = []
        var ledgerVerified = false
        let ledgerURL = EvidenceLedger.eventsURL(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
        // F5 (agent-safety-2): the panel verifies the ledger the same way
        // `tob ledger verify` does; a missing or torn ledger is an honest
        // unverified state, never an exit-1 (the roster still renders).
        // Load and verify fail SEPARATELY: a tampered chain must not erase the
        // events from the panel — the rows stay visible next to the honest
        // "unverified" marker (a missing or unreadable ledger still renders as
        // zero rows). F5's intent is "unverified", not "absent".
        do {
            let ledger = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: kit.homeDirectory)
            ledgerEvents = try ledger.loadEvents()
            do {
                _ = try ledger.verify()
                ledgerVerified = true
            } catch {
                ledgerVerified = false
            }
        } catch {
            ledgerEvents = []
            ledgerVerified = false
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        let resolvedPanel: String? = seatName ?? panel
        if let resolvedPanel, !resolvedPanel.isEmpty {
            let character = roster.first { $0.id == resolvedPanel }
            if character == nil {
                let known = CharacterError.knownPanels(in: roster).joined(separator: ", ")
                FileHandle.standardError.write(Data("agent status: \(CharacterError.unknownPanel(resolvedPanel).description) (known panels: \(known))\n".utf8))
                throw ExitCode(1)
            }
            let target = character!
            // REQ-core-27: when the terminal is not UTF-8, degrade to plain
            // ASCII (the --ascii flag forces it either way).
            let useAscii = ascii || !Self.localeIsUTF8(ProcessInfo.processInfo.environment)
            let group = groups.first { $0.characterId == target.id }
            let rows = group?.rows ?? []
            var source = CharacterSource(scorecardPath: group?.scorecardPath ?? "", rowCount: rows.count)
            if !ledgerEvents.isEmpty {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: ledgerEvents.count, ledgerVerified: ledgerVerified)
            } else if ledgerVerified {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: 0, ledgerVerified: true)
            }
            let state = CharacterCompute.state(character: target, rows: rows, source: source, config: config, ledgerEvents: ledgerEvents)
            let party = Self.party(for: target, roster: roster, questRoot: Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory))
            let log = Self.log(for: rows, ledgerEvents: ledgerEvents, actor: target.seat)
            let storeRoot = CharacterEvidence.characterStoreRoot(env: ProcessInfo.processInfo.environment["TOB_CHARACTERS"], home: kit.homeDirectory)
            var stale = false
            if let stored = CharacterEvidence.loadStoredBlock(root: storeRoot, characterId: target.id) {
                stale = stored.differsFrom(state)
                if !stale, let computed = stored.computed, let computedDate = CharacterMath.date(fromISO: computed), let newest = CharacterMath.newestEvidenceDate(rows) {
                    if computedDate < newest { stale = true }
                }
            }
            if json {
                let entry = CharacterPanelJSONEntry(
                    name: state.name,
                    modelId: target.modelId,
                    level: state.level,
                    xp: state.xp,
                    xpNext: state.xpNext,
                    skills: state.skills,
                    stats: state.stats,
                    tasksCompleted: state.tasksCompleted,
                    tasksCompletedProvenance: state.tasksCompletedProvenance,
                    party: party.questId ?? "none",
                    sources: state.sources,
                    computedAt: state.computedAt
                )
                let payload = CharacterPanelJSON(characters: [entry])
                if let data = try? encoder.encode(payload), let printed = String(data: data, encoding: .utf8) {
                    return printed
                } else {
                    throw ExitCode(1)
                }
            }
            return CharacterPanelRenderer.panelLines(for: state, party: party, log: log, ascii: useAscii, stale: stale).joined(separator: "\n")
        }

        // Roster mode: one line per seated character, plus the computed sources.
        // An honest empty roster (agent-safety-1 scope 2): no seats are configured,
        // so print the pointer to the one seats file and exit 0 — never a built-in
        // example roster.
        if roster.isEmpty {
            return "no seats configured at \(SeatsConfig.homeDirectory.path)/tob.toml — the one seats file (override with TOB_SEATS); no characters are configured, so no panel renders"
        }
        let rosterAscii = ascii || !Self.localeIsUTF8(ProcessInfo.processInfo.environment)
        var entries: [(character: Character, state: CharacterState, party: CharacterPartyLine)] = []
        for character in roster.sorted(by: { $0.id < $1.id }) {
            let group = groups.first { $0.characterId == character.id }
            let rows = group?.rows ?? []
            var source = CharacterSource(scorecardPath: group?.scorecardPath ?? "", rowCount: rows.count)
            if !ledgerEvents.isEmpty {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: ledgerEvents.count, ledgerVerified: ledgerVerified)
            } else if ledgerVerified {
                source = CharacterSource(scorecardPath: source.scorecardPath, rowCount: source.rowCount, ledgerPath: ledgerURL.path, ledgerRowCount: 0, ledgerVerified: true)
            }
            let state = CharacterCompute.state(character: character, rows: rows, source: source, config: config, ledgerEvents: ledgerEvents)
            let party = Self.party(for: character, roster: roster, questRoot: Quest.questsRoot(env: ProcessInfo.processInfo.environment["TOB_QUESTS"], home: kit.homeDirectory))
            entries.append((character, state, party))
        }
        if json {
            // Additive section: when hc or the daemon is unreachable the panels
            // still render; the party table is skipped with a stderr note
            // (read-only command must not fail because a sampler backend is
            // down).
            let (herdrSeats, herdrNote, runeSeats, runeNote) = await Self.unifiedPartySeats(env: ProcessInfo.processInfo.environment)
            if let herdrNote {
                FileHandle.standardError.write(Data("tob agent status: \(herdrNote)\n".utf8))
            }
            if let runeNote {
                FileHandle.standardError.write(Data("tob agent status: \(runeNote)\n".utf8))
            }
            let partySeats = herdrSeats + runeSeats
            let payload = CharacterPanelJSON(characters: entries.map { entry -> CharacterPanelJSONEntry in
                CharacterPanelJSONEntry(
                    name: entry.state.name,
                    modelId: entry.character.modelId,
                    level: entry.state.level,
                    xp: entry.state.xp,
                    xpNext: entry.state.xpNext,
                    skills: entry.state.skills,
                    stats: entry.state.stats,
                    tasksCompleted: entry.state.tasksCompleted,
                    tasksCompletedProvenance: entry.state.tasksCompletedProvenance,
                    party: entry.party.questId ?? "none",
                    sources: entry.state.sources,
                    computedAt: entry.state.computedAt
                )
            }, partySeats: partySeats.isEmpty ? nil : partySeats)
            if let data = try? encoder.encode(payload), let printed = String(data: data, encoding: .utf8) {
                return printed
            } else {
                throw ExitCode(1)
            }
        }
        var text = ""
        for entry in entries {
            let line = CharacterPanelRenderer.rosterLine(for: entry.state)
            text += (rosterAscii ? CharacterPanelRenderer.asciiify(line) : line) + "\n"
        }
        // q-5 finding 4: the provenance line names a character that really has
        // a scorecard (or says none does), keeps the scorecard and ledger
        // clauses separate, and counts the ledger rows whose actor is not on
        // the roster instead of dropping them silently.
        if let first = entries.first {
            let scorecards: [(characterId: String, path: String, rowCount: Int)] = entries
                .map { (characterId: $0.character.id, path: $0.state.sources.scorecardPath, rowCount: $0.state.sources.rowCount) }
                .filter { !$0.path.isEmpty }
            let source = first.state.sources
            let line = Self.provenanceLine(
                scorecards: scorecards,
                ledgerPath: source.ledgerPath,
                ledgerRowCount: source.ledgerRowCount,
                ledgerVerified: source.ledgerVerified,
                ledgerEvents: ledgerEvents,
                rosterIds: Set(roster.map { $0.id }),
                scorecardSearch: "\(defaultScorecardDirectory.path)/<seat>-scores.jsonl"
            )
            text += (rosterAscii ? CharacterPanelRenderer.asciiify(line) : line) + "\n"
        }

        // The unified party table (REQ-core-54): one row per live seat across
        // both backends — herdr rows from the existing hc ls sampling, rune
        // rows from the daemon's rune sessions — with each row's tok/s from
        // the session's own pi record (PiSessionUsageSampler); a missing rate
        // is a dash, never a guess. The daemon is not auto-started here: the
        // daemon-rune status/spawn paths own the auto-start, so a daemon-less
        // machine renders the herdr rows and notes the absence.
        let (herdrSeats, herdrNote, runeSeats, runeNote) = await Self.unifiedPartySeats(env: ProcessInfo.processInfo.environment)
        if let herdrNote {
            FileHandle.standardError.write(Data("tob agent status: \(herdrNote)\n".utf8))
        }
        if let runeNote {
            FileHandle.standardError.write(Data("tob agent status: \(runeNote)\n".utf8))
        }
        let seats = herdrSeats + runeSeats
        guard !seats.isEmpty else { return text }
        return text + renderPartyTable(seats)
    }

    /// The unified party table rows (REQ-core-54): herdr rows from the hc ls
    /// sampling, rune rows from the daemon's rune sessions (no auto-start: a
    /// daemon-absent machine renders the herdr rows and returns the absence
    /// note). Each backend degrades independently — one backend down omits
    /// its rows and notes the reason, it never fails the whole command.
    static func unifiedPartySeats(env: [String: String]) async -> (herdr: [PartySeat], herdrNote: String?, rune: [PartySeat], runeNote: String?) {
        var herdrSeats: [PartySeat] = []
        var herdrNote: String?
        do {
            let kit = TobKit()
            let sampler = AgentSampler(client: HcClient(executable: kit.hcBinary))
            let samples = try await sampler.liveSamples()
            herdrSeats = partySeats(herdr: samples, rune: [], env: env)
        } catch {
            herdrNote = "party herdr rows unavailable (\(DaemonCore.plain(error))) — herdr rows omitted"
        }
        let config = try? DaemonConfig.load(env: env)
        let socketURL = DaemonCore.runeSocketURL(env: env, config: config)
        var runeSeats: [PartySeat] = []
        var runeNote: String?
        if DaemonRuneTransport.isAvailable(socketURL: socketURL) {
            do {
                let statuses = try DaemonRuneClient.status(socketURL: socketURL)
                runeSeats = partySeats(herdr: [], rune: statuses, env: env)
            } catch {
                runeNote = "party rune rows unavailable (the daemon is not answering: \(DaemonCore.plain(error))) — rune rows omitted"
            }
        } else {
            runeNote = "party rune rows unavailable (the tob daemon is not running) — rune rows omitted"
        }
        return (herdrSeats, herdrNote, runeSeats, runeNote)
    }

    /// Whether the locale in `env` renders UTF-8: the first set of `LC_ALL`,
    /// `LC_CTYPE`, `LANG` decides, case-insensitive (an unset, `C` or `POSIX`
    /// locale means not UTF-8, and the render degrades to plain ASCII).
    static func localeIsUTF8(_ env: [String: String]) -> Bool {
        for key in ["LC_ALL", "LC_CTYPE", "LANG"] {
            guard let value = env[key], !value.isEmpty else { continue }
            let lower = value.lowercased()
            if lower == "c" || lower == "posix" { return false }
            return lower.contains("utf-8") || lower.contains("utf8")
        }
        return false
    }

    /// The character id a scorecard file belongs to: the filename stem minus a
    /// trailing `-scores` (e.g. `flint-scores.jsonl` → `flint`).
    /// The roster-mode provenance line (q-5 finding 4). Three honest clauses,
    /// kept separate so a reader cannot mistake one source for the other:
    ///
    /// - the scorecard: a named seated character and the file that was really
    ///   read, or an explicit `scorecard: none` that says where the per-seat
    ///   defaults were looked for. The old line printed the FIRST roster
    ///   character's source, which is whoever sorts first — with one hard-coded
    ///   scorecard that rendered `computed from  (0 rows)` beside a real ledger.
    /// - the ledger: its own path and row count, the witnessed/unwitnessed/capped
    ///   words (REQ-core-38, F5, SOURCE 2, SOURCE 5), and — new — the rows whose
    ///   actor is not on the roster. XP is awarded only where the row's actor
    ///   equals a roster id, so those rows pay nobody; counting them is what
    ///   keeps an empty XP column from looking like a broken one.
    /// - the verify wording: the hash chain, not proof the evidence is true.
    ///
    /// Pure, so a test pins the shape without rendering a panel.
    static func provenanceLine(
        scorecards: [(characterId: String, path: String, rowCount: Int)],
        ledgerPath: String?,
        ledgerRowCount: Int?,
        ledgerVerified: Bool?,
        ledgerEvents: [EvidenceLedgerEvent],
        rosterIds: Set<String>,
        scorecardSearch: String
    ) -> String {
        var clauses: [String] = []
        if let carrier = scorecards.first {
            var scorecardClause = "scorecard: \(carrier.characterId) \(carrier.path) (\(carrier.rowCount) rows)"
            if scorecards.count > 1 {
                let extra = scorecards.count - 1
                let noun = extra == 1 ? "seat" : "seats"
                scorecardClause += " (+\(extra) more \(noun) scored)"
            }
            clauses.append(scorecardClause)
        } else {
            clauses.append("scorecard: none (no seated character has \(scorecardSearch))")
        }
        if let ledgerPath, let ledgerRowCount, ledgerRowCount > 0 {
            let witnessedCount = ledgerEvents.filter { $0.witnessed }.count
            let cappedUsageCount = ledgerEvents.filter { !$0.witnessed && $0.kind == "usage" }.count
            let unwitnessedCount = ledgerEvents.count - witnessedCount - cappedUsageCount
            var ledgerClause = "ledger: \(ledgerPath) (\(ledgerRowCount) rows) · witnessed \(witnessedCount) · unwitnessed \(unwitnessedCount)"
            if cappedUsageCount > 0 { ledgerClause += " · capped \(cappedUsageCount)" }
            let offRoster = ledgerEvents.filter { !rosterIds.contains($0.actor) }
            if !offRoster.isEmpty {
                var countsByActor: [String: Int] = [:]
                for event in offRoster {
                    countsByActor[event.actor, default: 0] += 1
                }
                let pairs: [(actor: String, count: Int)] = countsByActor.map { (actor: $0.key, count: $0.value) }
                let ordered = pairs.sorted { lhs, rhs in
                    if lhs.count != rhs.count { return lhs.count > rhs.count }
                    return lhs.actor < rhs.actor
                }
                var parts: [String] = []
                for pair in ordered {
                    parts.append("\(pair.actor) \(pair.count)")
                }
                let detail = parts.joined(separator: ", ")
                ledgerClause += " · \(offRoster.count) of \(ledgerEvents.count) rows name an actor off the roster (\(detail))"
            }
            clauses.append(ledgerClause)
            clauses.append(ledgerVerified == true ? "hash chain verified" : "unverified")
            clauses.append("unverified until evidence is cross-checked against artifacts")
        }
        return clauses.joined(separator: " · ")
    }

    static func characterId(forScorecardPath path: String) -> String {
        let name = URL(fileURLWithPath: path).lastPathComponent
        let stem = (name as NSString).deletingPathExtension
        if stem.hasSuffix("-scores") { return String(stem.dropLast(7)) }
        if stem.hasSuffix("-scorecard") { return String(stem.dropLast(10)) }
        if stem.hasSuffix("-jsonl") { return String(stem.dropLast(6)) }
        return stem
    }

    /// The character roster for this invocation (party-cast-1, amended by
    /// agent-safety-1 scope 2): the one seats config roster
    /// (`~/.config/tob/tob.toml`, `TOB_SEATS` override), mapped onto
    /// characters. A missing or empty seats config yields an honest empty
    /// roster — never a built-in example roster.
    static func characterRoster(env: [String: String]) throws -> [Character] {
        let home = SeatsConfig.configHome(in: env)
        let seats = try SeatsConfig.seats(inHome: home, env: env["TOB_SEATS"])
        return seats.map { SeatsConfig.character(for: $0) }.sorted { $0.id < $1.id }
    }

    /// The party line for one character from the quest store (read-only): a
    /// party is a quest with 2+ distinct assigned workers, and the character
    /// joins when its mapped seat is among them.
    static func party(for character: Character, roster: [Character], questRoot: URL) -> CharacterPartyLine {
        guard let seat = character.seat, seat != "none" else { return CharacterPartyLine(questId: nil, memberIds: []) }
        let quests: [Quest]
        do { quests = try Quest.listQuests(root: questRoot) } catch { return CharacterPartyLine(questId: nil, memberIds: []) }
        for quest in quests.sorted(by: { $0.id < $1.id }) {
            let subs = (try? Quest.subs(of: quest.id, root: questRoot)) ?? []
            // A subquest worker is any configured seat (the roster is config-only);
            // a party is a quest with 2+ distinct assigned workers the character
            // belongs to.
            let workers = Set((subs.map { $0.worker }).filter { !$0.isEmpty })
            guard workers.count >= 2, workers.contains(seat) else { continue }
            let members = roster.filter { !($0.seat ?? "").isEmpty && workers.contains($0.seat ?? "") }
            return CharacterPartyLine(questId: quest.id, memberIds: members.map { $0.id })
        }
        return CharacterPartyLine(questId: nil, memberIds: [])
    }

    /// The log line for one character from its rows. T4 (real characters):
    /// an advisor with no scorecard rows shows its latest ledger event's claim
    /// (e.g. a review_verdict row the council wrote for a delivered verdict)
    /// instead of "no recorded activity" — the panel reads real records.
    static func log(for rows: [ScorecardRow], ledgerEvents: [EvidenceLedgerEvent] = [], actor: String? = nil) -> String {
        if let last = rows.last { return last.task ?? "no recorded activity" }
        if let actor, let latest = ledgerEvents.last(where: { $0.actor == actor }) {
            let claim = latest.claim.trimmingCharacters(in: .whitespacesAndNewlines)
            if !claim.isEmpty {
                let firstLine = claim.components(separatedBy: .newlines).first ?? claim
                return firstLine.count > 80 ? String(firstLine.prefix(77)) + "…" : firstLine
            }
        }
        return "no recorded activity"
    }
}

/// One scorecard file mapped to the character it belongs to.
struct CharacterScorecardGroup: Equatable {
    let characterId: String
    let scorecardPath: String
    let rows: [ScorecardRow]
}

// MARK: - party

/**
 Parties: cast a party — bind roles to configured seats and write the pinned
 party file (`~/.local/share/tob/parties/<name>.toml`).
 */
