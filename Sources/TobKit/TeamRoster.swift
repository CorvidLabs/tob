import Foundation

/**
 * The model-team roster: the seats `tob` renders (the `tob guide models`
 * orchestra summary, the dashboard team card, the onboard seats template),
 * read from the tob config directory's `team.toml` instead of hardcoded in
 * product code (the approved change "move the model-team roster into a
 * config file", Leif decision 2026-12-08). Seat swaps become config edits,
 * never code PRs.
 *
 * The file mirrors the `tob.toml` seats shape and is parsed by the same
 * line-based TOML pattern `SeatsConfig` uses (tob's config files carry no
 * TOML library dependency):
 *
 * ```toml
 * [[member]]
 * key = "glm"
 * label = "GLM-5.3-Flash"
 * modelID = "GLM-5.3-Flash-oQ4e-mtp"
 * seat = "orchestrator · 2nd review"
 * template = "glm53-orchestrator"
 * role = "orchestrator"
 *
 * [meta]
 * retired = "..."
 * ```
 *
 * A missing file renders the shipped default team. A malformed row is a loud
 * refusal with a plain message (fail closed, like the rest of tob's config
 * handling) — never a silent fallback. A row naming a model the local server
 * does not serve is marked unseated in renders (`unseatedKeys` with an
 * injected checker), never silently dropped: the operator sees the drift
 * between the file and the server instead.
 *
 * Trust model: `team.toml` is operator config, like `tob.toml` — not
 * evidence. No gate records flow through it; a wrong roster is a cosmetic
 * defect, not an integrity one. `tob omlx status` remains the ground truth.
 */

/// One row of the team roster: a seat on the local model team. `key` is the
/// stable identifier the dashboard indexes agents by; `label` the short family
/// name; `modelID` the full served id (the id the server publishes, without
/// the provider prefix); `seat` the display seat line; `template` the Herdr
/// template that runs it; `role` the party-binding role (the canonical
/// vocabulary is the party's: orchestrator, primary-reviewer, reviewer,
/// checker, worker, advisor, lead — a role outside it passes through to a
/// generated seats file and the party cast refuses it loudly there).
public struct TeamMember: Codable, Sendable, Equatable {
    public let key: String
    public let label: String
    public let modelID: String
    public let seat: String
    public let template: String
    public let role: String

    public init(key: String, label: String, modelID: String, seat: String, template: String, role: String) {
        self.key = key
        self.label = label
        self.modelID = modelID
        self.seat = seat
        self.template = template
        self.role = role
    }

    /// The family token of the label — its first hyphen-separated segment
    /// (`"GLM-5.3-Flash"` → `"GLM"`, `"Qwen4-35B-A3B"` → `"Qwen4"`,
    /// `"Ternary-Bonsai-2.5-27B"` → `"Ternary"`): what a scorecard or usage
    /// row typically carries instead of the full served id.
    public var labelPrefix: String {
        guard let first = label.split(separator: "-").first else { return label }
        return String(first)
    }
}

/// The refusal a malformed `team.toml` raises: a plain named reason with the
/// line and the fix (TOB-2, TOB-6) — never a silent fallback to the default.
public enum TeamRosterError: Error, Equatable, CustomStringConvertible {
    /// The file exists but could not be read as UTF-8.
    case unreadable(String)
    /// A line that is neither a section header nor a `key = value` row.
    case invalidLine(Int, String)
    /// A `[[member]]` row missing one of the six required fields.
    case missingField(Int, String)
    /// A field a `[[member]]` row or `[meta]` table does not carry.
    case unknownField(Int, String)
    /// Two member rows with the same key (the dashboard indexes by key).
    case duplicateKey(String, Int)
    /// The file exists but names no team members.
    case noMembers(String)

    public var description: String {
        switch self {
        case .unreadable(let path):
            return "team roster unreadable: \(path) (check the file is UTF-8 TOML)"
        case .invalidLine(let line, let detail):
            return "team.toml line \(line) is invalid: \(detail) (fix the row, or delete the file to render the shipped default team)"
        case .missingField(let line, let field):
            return "the member row starting at team.toml line \(line) is missing \(field) (key, label, modelID, seat, template and role are all required)"
        case .unknownField(let line, let field):
            return "team.toml line \(line): unknown field \"\(field)\" (a member row carries key, label, modelID, seat, template, role; [meta] carries retired)"
        case .duplicateKey(let key, let line):
            return "team.toml line \(line): duplicate member key \"\(key)\" (keys are unique — the dashboard indexes agents by key)"
        case .noMembers(let path):
            return "team.toml names no team members: \(path) (add [[member]] rows, or delete the file to render the shipped default team)"
        }
    }
}

/// The loaded team roster: the members the renders show, plus the retired
/// line the guide prints under them (`[meta] retired` in the file, the
/// shipped default text when the file is missing or omits it).
public struct TeamRoster: Sendable, Equatable {
    /// The shipped default team — the served team as of 2026-12-08 (Leif,
    /// seats 2026-12-06, amended 2026-12-07): GLM orchestrates and gives the
    /// second review, Qwen4 is the general seat (the default), Ternary-Bonsai
    /// is the worker under its full id (the short name 404s). This constant
    /// is the one place product code may name seat rows; everything else
    /// renders from the file.
    public static let defaultTeam: [TeamMember] = [
        TeamMember(
            key: "glm", label: "GLM-5.3-Flash", modelID: "GLM-5.3-Flash-oQ4e-mtp",
            seat: "orchestrator · 2nd review", template: "glm53-orchestrator", role: "orchestrator"),
        TeamMember(
            key: "qwen", label: "Qwen4-35B-A3B", modelID: "Qwen4-35B-A3B-oQ6e-mtp",
            seat: "general agent · reviewer · checker · default", template: "qwen4-worker", role: "reviewer"),
        TeamMember(
            key: "bonsai", label: "Ternary-Bonsai-2.5-27B", modelID: "Ternary-Bonsai-2.5-27B-mlx-2bit",
            seat: "worker", template: "bonsai-worker", role: "worker"),
    ]

    /// The shipped default retired line — the guide's `retired:` row when the
    /// file's `[meta]` carries none.
    public static let defaultRetired = "Qwen3-Coder-Next (2026-12-07); Flint (2026-12-06); Qwen3.8 (2026-12-04); Inkling-2-Mini and Inkling-2-Small (2026-11-21); DeepSeek-V4.1-Flash; Ollama, Nemotron and Gemma (2026-11-20); no Herdr template runs Claude"

    /// The roster a missing file renders: the shipped default team and its
    /// default retired line.
    public static let shippedDefault = TeamRoster(members: defaultTeam, retired: defaultRetired)

    public var members: [TeamMember]
    /// The retired line rendered under the roster (the file's `[meta] retired`).
    public var retired: String

    public init(members: [TeamMember], retired: String = TeamRoster.defaultRetired) {
        self.members = members
        self.retired = retired
    }

    /// The roster for one config directory: `<configDirectory>/team.toml`, or
    /// the shipped default when the file is missing. A malformed row refuses
    /// with a plain message (fail closed) — the caller decides how loud; the
    /// command surfaces print the message and exit non-zero.
    public static func load(configDirectory: URL) throws -> TeamRoster {
        let url = configDirectory.appendingPathComponent("team.toml", isDirectory: false)
        guard FileManager.default.fileExists(atPath: url.path) else { return shippedDefault }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            throw TeamRosterError.unreadable(url.path)
        }
        return try parse(content, source: url.path)
    }

    /// The roster for one config directory without refusing: the file's roster,
    /// else the shipped default (a missing file AND a malformed one both land
    /// here). The render-compatibility paths use this; every command surface
    /// (`tob guide models`, `tob env`, `tob dashboard`, `tob onboard`) loads
    /// through the throwing `load` first, so a malformed file refuses before
    /// any render reaches the fallback.
    public static func loadOrShippedDefault(configDirectory: URL) -> TeamRoster {
        (try? load(configDirectory: configDirectory)) ?? shippedDefault
    }

    /// The name tokens a scorecard row must contain to count as a team row:
    /// each member's full label and its family prefix. The dashboard's
    /// scorecard filter derives from this — never from a hardcoded list.
    public var scorecardTokens: [String] {
        members.flatMap { [$0.label, $0.labelPrefix] }
    }

    /// The keys of the members whose modelID `isServed` reports as not served:
    /// the rows a render marks "(unseated)" instead of dropping, so the
    /// operator sees the drift between the file and the server. The checker is
    /// injected (tests pass a fixture; the dashboard passes the server's
    /// served-model list).
    public func unseatedKeys(isServed: (String) -> Bool) -> Set<String> {
        Set(members.filter { !isServed($0.modelID) }.map(\.key))
    }

    /// The TOML representation of this roster (header comment, one `[[member]]`
    /// block per member, the `[meta]` table): what `tob onboard` writes as the
    /// default `team.toml`, and what the round-trip test parses back.
    public func tomlString() -> String {
        var out = "# Tob team roster — the model team tob renders (tob guide models, the dashboard,\n"
        out += "# tob onboard seats). Seat swaps are config edits: change a row here, no code change.\n"
        out += "# The fields are key, label, modelID, seat, template, role; [meta] carries retired.\n"
        for member in members {
            out += "\n[[member]]\n"
            out += "key = \(TeamRoster.tomlQuote(member.key))\n"
            out += "label = \(TeamRoster.tomlQuote(member.label))\n"
            out += "modelID = \(TeamRoster.tomlQuote(member.modelID))\n"
            out += "seat = \(TeamRoster.tomlQuote(member.seat))\n"
            out += "template = \(TeamRoster.tomlQuote(member.template))\n"
            out += "role = \(TeamRoster.tomlQuote(member.role))\n"
        }
        out += "\n[meta]\nretired = \(TeamRoster.tomlQuote(retired))\n"
        return out
    }

    /// A basic TOML string literal: the value with backslashes and quotes
    /// escaped, wrapped in double quotes.
    public static func tomlQuote(_ value: String) -> String {
        "\"" + value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    /// Parse one `team.toml` document: `[[member]]` rows (all six fields
    /// required, keys unique) and the optional `[meta] retired`. Any other
    /// line is a refusal with the line number (fail closed).
    static func parse(_ text: String, source: String) throws -> TeamRoster {
        var members: [TeamMember] = []
        var retired: String?
        var inMeta = false
        // The member row being read: its fields and the line its block started on.
        var fields: [String: String] = [:]
        var memberStart = 0

        func closeMember() throws {
            guard memberStart > 0 else { return }
            for required in ["key", "label", "modelID", "seat", "template", "role"] {
                guard let value = fields[required], !value.isEmpty else {
                    throw TeamRosterError.missingField(memberStart, required)
                }
            }
            guard let key = fields["key"] else { return }
            if members.contains(where: { $0.key == key }) {
                throw TeamRosterError.duplicateKey(key, memberStart)
            }
            members.append(TeamMember(
                key: key,
                label: fields["label"] ?? "",
                modelID: fields["modelID"] ?? "",
                seat: fields["seat"] ?? "",
                template: fields["template"] ?? "",
                role: fields["role"] ?? ""
            ))
            fields = [:]
            memberStart = 0
        }

        let lines = text.components(separatedBy: .newlines)
        for (offset, rawLine) in lines.enumerated() {
            let lineNumber = offset + 1
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[[") && line.hasSuffix("]]") {
                let inner = String(line.dropFirst(2).dropLast(2)).trimmingCharacters(in: .whitespaces)
                guard inner == "member" else {
                    throw TeamRosterError.invalidLine(lineNumber, "unknown section \"\(line)\" (the file carries [[member]] rows and one [meta] table)")
                }
                try closeMember()
                inMeta = false
                memberStart = lineNumber
                continue
            }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                guard inner == "meta" else {
                    throw TeamRosterError.invalidLine(lineNumber, "unknown section \"\(line)\" (the file carries [[member]] rows and one [meta] table)")
                }
                try closeMember()
                inMeta = true
                continue
            }
            guard let eq = line.firstIndex(of: "=") else {
                throw TeamRosterError.invalidLine(lineNumber, "not a `key = value` line: \(line)")
            }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
                // Unescape in one pass (a sentinel for the escaped backslash):
                // a two-pass `\"`-then-`\\` order would eat a backslash that
                // directly precedes an escaped quote.
                value = String(value.dropFirst().dropLast())
                    .replacingOccurrences(of: "\\\\", with: "\u{0}")
                    .replacingOccurrences(of: "\\\"", with: "\"")
                    .replacingOccurrences(of: "\u{0}", with: "\\")
            }
            if inMeta {
                guard key == "retired" else {
                    throw TeamRosterError.unknownField(lineNumber, key)
                }
                retired = value
                continue
            }
            guard memberStart > 0 else {
                throw TeamRosterError.invalidLine(lineNumber, "key = value outside a [[member]] row or [meta]: \(line)")
            }
            guard ["key", "label", "modelID", "seat", "template", "role"].contains(key) else {
                throw TeamRosterError.unknownField(lineNumber, key)
            }
            if fields[key] != nil {
                throw TeamRosterError.invalidLine(lineNumber, "duplicate field \"\(key)\" in the [[member]] row starting at line \(memberStart)")
            }
            fields[key] = value
        }
        try closeMember()
        guard !members.isEmpty else { throw TeamRosterError.noMembers(source) }
        return TeamRoster(members: members, retired: retired ?? defaultRetired)
    }
}
