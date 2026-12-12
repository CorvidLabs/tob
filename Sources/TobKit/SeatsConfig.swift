import Foundation

/**
 * The user seat roster for tob (party-cast-1, amended by agent-safety-1 scope 2 /
 * decision 1): the characters the local agent team consists of, read from the
 * user's seats config.
 *
 * ONE seats file: `~/.config/tob/tob.toml` (`TOB_CONFIG_HOME` overrides the config
 * home, `TOB_SEATS` overrides the seats file itself — tests pin it to a temp file).
 * The `[seats.<name>]` tables there carry `harness`, `template`, `model`, `provider`
 * and the optional `role` (lead | reviewer | worker | advisor) per seat. The
 * roster is config-only: a missing or empty file is an honest empty roster, never a
 * built-in example roster, always a plain pointer to the documented format. A leftover
 * `seats.toml` is refused with a plain migration hint, never silently ignored.
 */

public enum SeatsError: Error, Equatable, CustomStringConvertible {
    case missingRoster(String)
    case unreadableRoster(String)
    case invalidLine(Int, String)
    case unknownSeat(String)
    case incompleteSeat(String)
    case unknownHarness(String)
    case unknownProvider(String)
    case movedSeatsFile(String)
    case invalidAgentsCap(String)

    public var description: String {
        switch self {
        case .missingRoster(let path):
            return "seats config not found: \(path) (no characters are configured; create the file or point TOB_SEATS at it — the documented seats format is the `[seats.<name>]` tables in that file)"
        case .unreadableRoster(let path):
            return "seats config unreadable: \(path) (check the file is UTF-8 TOML)"
        case .invalidLine(let line, let detail):
            return "seats config line \(line) is invalid: \(detail)"
        case .unknownSeat(let name):
            return "unknown seat: \(name) (no [seats.\(name)] entry in the seats config)"
        case .incompleteSeat(let name):
            return "seat \(name) is incomplete: runtime, model, provider and harness are all required to bind a harness run"
        case .unknownHarness(let name):
            return "unknown harness: \(name) (use one of: herdr, rune-shell, rune)"
        case .unknownProvider(let name):
            return "unknown provider: \(name) (no [providers/\(name)] entry in the providers config)"
        case .movedSeatsFile(let path):
            return "the seats file moved from seats.toml to tob.toml: \(path) (rename or move it, then re-run)"
        case .invalidAgentsCap(let raw):
            return "[agents] max_live is not a whole number: \(raw) (the cap is a count of live agents; remove the line for no cap)"
        }
    }
}

/// One configured character seat of the roster: the harness binding, the Herdr
/// template that runs it, the model it names and the provider profile it is bound
/// to (party-cast-1: name, harness, template, model, provider), the agent runtime
/// it runs on (harness-side binding) and the optional party `role` declared in its
/// config table (nil = unassigned).
public struct SeatsSeat: Sendable, Equatable {
    public let name: String
    public let harness: String
    public let template: String?
    public let model: String?
    public let provider: String?
    public let role: String?
    public let runtime: String?

    public init(
        name: String,
        harness: String,
        template: String? = nil,
        model: String? = nil,
        provider: String? = nil,
        role: String? = nil,
        runtime: String? = nil
    ) {
        self.name = name
        self.harness = harness
        self.template = template
        self.model = model
        self.provider = provider
        self.role = role
        self.runtime = runtime
    }
}

/// Reads the roster of characters the local agent team consists of, from the one
/// seats file (`~/.config/tob/tob.toml`, `TOB_SEATS` override). Roster-only: the
/// party layer casts from this list.
public enum SeatsConfig {
    /// The user-config home that holds the seats config.
    public static let homeDirectory: URL = TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment)
        .appendingPathComponent(".config/tob", isDirectory: true)

    /// The user-config home for one environment: the `TOB_CONFIG_HOME`
    /// override, else the conventional `~/.config/tob`.
    public static func configHome(in environment: [String: String]) -> URL {
        if let raw = environment["TOB_CONFIG_HOME"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        return homeDirectory
    }

    /// The seats config path: the `TOB_SEATS` override, else
    /// `~/.config/tob/tob.toml`.
    public static func seatsFileURL(env: String?, home: URL = homeDirectory) -> URL {
        if let raw = env, !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false)
        }
        return home.appendingPathComponent("tob.toml", isDirectory: false)
    }

    /// Every seat declared in the roster, in config order (sorted by seat
    /// name). A missing or empty file yields an honest empty roster.
    public static func seats(inHome home: URL = homeDirectory, env: String? = nil) throws -> [SeatsSeat] {
        let url: URL
        if let raw = env, !raw.isEmpty {
            url = URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false)
            if url.lastPathComponent == "seats.toml" {
                throw SeatsError.movedSeatsFile(url.path)
            }
        } else {
            let legacy = home.appendingPathComponent("seats.toml", isDirectory: false)
            if FileManager.default.fileExists(atPath: legacy.path) {
                throw SeatsError.movedSeatsFile(legacy.path)
            }
            url = home.appendingPathComponent("tob.toml", isDirectory: false)
        }
        var tables: [String: [String: String]] = [:]
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { throw SeatsError.unreadableRoster(url.path) }
        var currentKey = ""
        var fields: [String: String] = [:]
        let lines = content.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast())
                let parts = inner.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                currentKey = parts.joined(separator: "/")
                fields = [:]
                tables[currentKey] = fields
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { throw SeatsError.invalidLine(index + 1, "not a `key = value` line: \(line)") }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            fields[key] = value
            if !currentKey.isEmpty { tables[currentKey] = fields }
        }
        var seats: [SeatsSeat] = []
        let prefix = "seats/"
        for key in Array(tables.keys).sorted() where key.hasPrefix(prefix) {
            let name = String(key.dropFirst(prefix.count))
            guard let fieldsForSeat = tables[key] else { continue }
            let harness = fieldsForSeat["harness"] ?? ""
            let template = fieldsForSeat["template"]
            let model = fieldsForSeat["model"]
            let provider = fieldsForSeat["provider"]
            let role = fieldsForSeat["role"]
            let runtime = fieldsForSeat["runtime"]
            let allEmpty = harness.isEmpty && (template ?? "").isEmpty && (model ?? "").isEmpty && (provider ?? "").isEmpty && (role ?? "").isEmpty && (runtime ?? "").isEmpty
            if allEmpty { continue }
            seats.append(
                SeatsSeat(
                    name: name,
                    harness: harness,
                    template: template,
                    model: model,
                    provider: provider,
                    role: role,
                    runtime: runtime
                )
            )
        }
        return seats
    }

    /// Resolve one seat by name; refuse an unknown seat with a plain error.
    public static func seat(name: String, inHome home: URL = homeDirectory, env: String? = nil) throws -> SeatsSeat {
        let tables = try parseTables(inHome: home, env: env)
        guard let fields = tables["seats/\(name)"] else { throw SeatsError.unknownSeat(name) }
        let harness = fields["harness"] ?? ""
        guard !harness.isEmpty else { throw SeatsError.unknownSeat(name) }
        return SeatsSeat(
            name: name,
            harness: harness,
            template: fields["template"],
            model: fields["model"],
            provider: fields["provider"],
            role: fields["role"],
            runtime: fields["runtime"]
        )
    }

    /// Resolve one seat by name for a harness run: the explicit binding only —
    /// runtime, model, provider and harness are all required, the harness must be
    /// known and the provider must resolve (TOB-2, TOB-5, TOB-6).
    public static func resolve(name: String, inHome home: URL = homeDirectory, env: String? = nil) throws -> SeatsSeat {
        let tables = try parseTables(inHome: home, env: env)
        guard let fields = tables["seats/\(name)"] else { throw SeatsError.unknownSeat(name) }
        let harness = fields["harness"] ?? ""
        let runtime = fields["runtime"] ?? ""
        let model = fields["model"]
        let provider = fields["provider"] ?? ""
        let template = fields["template"]
        let role = fields["role"]
        guard !runtime.isEmpty, let modelValue = model, !modelValue.isEmpty, !provider.isEmpty, !harness.isEmpty else {
            throw SeatsError.incompleteSeat(name)
        }
        guard knownHarnesses().contains(harness) else { throw SeatsError.unknownHarness(harness) }
        // Providers resolve from home (which follows TOB_CONFIG_HOME), never
        // from the seats-file override: passing `env` here let a TOB_SEATS file
        // double as the providers path and every seat resolve unknown-provider.
        let providers = try providers(inHome: home, env: nil)
        guard providers["providers/\(provider)"] != nil else { throw SeatsError.unknownProvider(provider) }
        return SeatsSeat(
            name: name,
            harness: harness,
            template: template,
            model: modelValue,
            provider: provider,
            role: role,
            runtime: runtime
        )
    }

    /// The harnesses tob knows (design §5).
    public static func knownHarnesses() -> Set<String> {
        ["herdr", "rune-shell", "rune"]
    }

    /// The provider profiles declared in `providers.toml` (`[providers.<name>]`).
    public static func providers(inHome home: URL = homeDirectory, env: String? = nil) throws -> [String: [String: String]] {
        let url: URL
        if let raw = env, !raw.isEmpty {
            url = URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false)
        } else {
            url = home.appendingPathComponent("providers.toml", isDirectory: false)
        }
        var tables: [String: [String: String]] = [:]
        guard FileManager.default.fileExists(atPath: url.path) else { return tables }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { return tables }
        var currentKey = ""
        var fields: [String: String] = [:]
        let lines = content.components(separatedBy: .newlines)
        for rawLine in lines {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast())
                let parts = inner.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                currentKey = parts.joined(separator: "/")
                fields = [:]
                tables[currentKey] = fields
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            fields[key] = value
            if !currentKey.isEmpty { tables[currentKey] = fields }
        }
        return tables
    }

    /// The `[agents] max_live` concurrency cap from the tob config (control
    /// plane FR-2): nil when the table or key is absent — no cap, the current
    /// behavior. An unparseable value is refused plainly.
    public static func agentsMaxLive(inHome home: URL = homeDirectory, env: String? = nil) throws -> Int? {
        try AgentsLive.maxLive(tables: parseTables(inHome: home, env: env))
    }

    /// The flat `path -> fields` view of the seats config (`tob.toml` tables).
    static func parseTables(inHome home: URL, env: String? = nil) throws -> [String: [String: String]] {
        let url = seatsFileURL(env: env, home: home)
        var tables: [String: [String: String]] = [:]
        guard FileManager.default.fileExists(atPath: url.path) else { return tables }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else { throw SeatsError.unreadableRoster(url.path) }
        var currentKey = ""
        var fields: [String: String] = [:]
        let lines = content.components(separatedBy: .newlines)
        for (index, rawLine) in lines.enumerated() {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                let inner = String(line.dropFirst().dropLast())
                let parts = inner.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
                currentKey = parts.joined(separator: "/")
                fields = [:]
                tables[currentKey] = fields
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { throw SeatsError.invalidLine(index + 1, "not a `key = value` line: \(line)") }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            fields[key] = value
            if !currentKey.isEmpty { tables[currentKey] = fields }
        }
        return tables
    }

    // MARK: - character mapping

    /// The character a configured seat stands for: the seat names the
    /// character (`id`), its model, and the harness binding that runs it. The
    /// glyph is character identity data, not a seat-name table (agent-safety-1
    /// scope 2 removed the built-in glyph table).
    public static func character(for seat: SeatsSeat) -> Character {
        Character(id: seat.name, displayName: displayName(for: seat.name), glyph: nil, modelId: seat.model ?? "", seat: seat.name)
    }

    /// The human-readable character name for a seat id.
    public static func displayName(for seatName: String) -> String {
        let trimmed = seatName.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard !trimmed.isEmpty else { return seatName }
        let lower = trimmed.lowercased()
        return String(lower.prefix(1).uppercased()) + String(lower.dropFirst())
    }
}
