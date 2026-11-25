import Foundation

/**
 * Seat resolution for tob — the noun both the provider layer and the harness
 * layer consume (docs/DESIGN-provider-layer.md §5.1, docs/DESIGN-harness-layer.md
 * §5; amended TOB-5; REQ-core-25).
 *
 * A seat lives in `~/.config/tob/tob.toml` under `[seats.<name>]`, with the
 * fields `runtime`, `model`, `provider` and `harness`. Resolution is by
 * explicit binding only: no environment variable and no global pointer may
 * override a seat's provider or harness (TOB-5 as amended). Unknown seat, harness
 * or provider names refuse with a plain non-zero message (TOB-2, TOB-6).
 */
public enum SeatError: Error, Equatable, CustomStringConvertible {
    case unknownSeat(String)
    case incompleteSeat(String)
    case unknownHarness(String)
    case unknownProvider(String)

    public var description: String {
        switch self {
        case .unknownSeat(let name):
            return "unknown seat: \(name) (no [seats.\(name)] entry in ~/.config/tob/tob.toml)"
        case .incompleteSeat(let name):
            return "seat \(name) is incomplete: runtime, model, provider and harness are all required"
        case .unknownHarness(let name):
            return "unknown harness: \(name) (use one of: herdr, rune-shell, rune)"
        case .unknownProvider(let name):
            return "unknown provider: \(name) (no [providers/\(name)] entry in ~/.config/tob/providers.toml)"
        }
    }
}

/// One resolved seat: agent runtime + model + provider profile + harness binding.
public struct Seat: Sendable, Equatable {
    public let name: String
    public let runtime: String
    public let template: String?
    public let model: String?
    public let provider: String
    public let harness: String

    public init(
        name: String,
        runtime: String,
        template: String? = nil,
        model: String? = nil,
        provider: String,
        harness: String
    ) {
        self.name = name
        self.runtime = runtime
        self.template = template
        self.model = model
        self.provider = provider
        self.harness = harness
    }
}

/// Reads seats from the user config (`~/.config/tob/tob.toml`) and resolves one
/// by explicit binding only.
public enum SeatConfig {
    /// The user-config home that holds `tob.toml` and `providers.toml`.
    public static let homeDirectory: URL = URL(fileURLWithPath: NSHomeDirectory() + "/.config/tob", isDirectory: true)

    /// The harnesses tob knows (design §5).
    public static func knownHarnesses() -> Set<String> {
        ["herdr", "rune-shell", "rune"]
    }

    /// Every seat declared in `[seats.<name>]` of the user config.
    public static func seats(inHome home: URL = homeDirectory) throws -> [Seat] {
        let tables = try parseTables(inHome: home)
        var seats: [Seat] = []
        let prefix = "seats/"
        for key in Array(tables.keys).sorted() where key.hasPrefix(prefix) {
            let name = String(key.dropFirst(prefix.count))
            guard let fields = tables[key] else { continue }
            let runtime = fields["runtime"] ?? ""
            let model = fields["model"]
            let provider = fields["provider"] ?? ""
            let harness = fields["harness"] ?? ""
            let template = fields["template"]
            let allEmpty = runtime.isEmpty && (model ?? "").isEmpty && provider.isEmpty && harness.isEmpty && (template ?? "").isEmpty
            if allEmpty { continue }
            seats.append(Seat(
                name: name,
                runtime: runtime,
                template: template,
                model: model,
                provider: provider,
                harness: harness
            ))
        }
        return seats
    }

    /// Resolve one seat by explicit name; refuse unknown / incomplete / unknown
    /// harness / unknown provider with plain errors.
    public static func resolve(name: String, inHome home: URL = homeDirectory) throws -> Seat {
        let tables = try parseTables(inHome: home)
        guard let fields = tables["seats/\(name)"] else {
            throw SeatError.unknownSeat(name)
        }
        let runtime = fields["runtime"] ?? ""
        let model = fields["model"]
        let provider = fields["provider"] ?? ""
        let harness = fields["harness"] ?? ""
        guard !runtime.isEmpty, let modelValue = model, !modelValue.isEmpty, !provider.isEmpty, !harness.isEmpty else {
            throw SeatError.incompleteSeat(name)
        }
        guard knownHarnesses().contains(harness) else {
            throw SeatError.unknownHarness(harness)
        }
        let providerEntry = try providers(inHome: home)["providers/\(provider)"]
        guard providerEntry != nil else {
            throw SeatError.unknownProvider(provider)
        }
        return Seat(
            name: name,
            runtime: runtime,
            template: fields["template"],
            model: modelValue,
            provider: provider,
            harness: harness
        )
    }

    /// The flat `path -> fields` view of the user config (`tob.toml` tables).
    static func parseTables(inHome home: URL) throws -> [String: [String: String]] {
        parseFile(inHome: home, fileName: "tob.toml")
    }

    /// The provider profiles declared in `providers.toml` (`[providers.<name>]`).
    public static func providers(inHome home: URL = homeDirectory) throws -> [String: [String: String]] {
        parseFile(inHome: home, fileName: "providers.toml")
    }

    /// The flat `path -> fields` view of one user config file.
    private static func parseFile(inHome home: URL, fileName: String) -> [String: [String: String]] {
        let url = home.appendingPathComponent(fileName)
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
            if value.hasPrefix("\"") && value.hasSuffix("\"") && value.count >= 2 {
                value = String(value.dropFirst().dropLast())
            }
            fields[key] = value
            if !currentKey.isEmpty { tables[currentKey] = fields }
        }
        return tables
    }
}
