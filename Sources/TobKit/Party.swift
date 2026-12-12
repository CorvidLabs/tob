import Foundation
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

/**
 * The party layer's first build slice (party-cast-1 build step 3): the pinned
 * party file, the shipped roles with their hard requirements, and the cast that
 * binds roles to configured seats and refuses loudly (TOB-6) when a role's hard
 * requirements cannot be met (party-cast-1 design: docs/DESIGN-party-layer.md
 * §2, §6; requirements REQ-party-3).
 */

public enum PartyError: Error, Equatable, CustomStringConvertible {
    case castRefused(String)
    case bindingMismatch(seat: String, castDigest: String, currentDigest: String)
    case unknownParty(name: String, root: String)
    case switchRefused(String)

    public var description: String {
        switch self {
        case .castRefused(let detail):
            return "party cast refused: \(detail)"
        case .bindingMismatch(let seat, let castDigest, let currentDigest):
            return "party spawn refused: seat \(seat)'s binding changed since cast — cast-time digest \(castDigest), current digest \(currentDigest) (re-cast the party, or restore the seat's tob.toml binding)"
        case .unknownParty(let name, let root):
            return "no party file named \(name) at \(root) (cast one with: tob party cast \(name))"
        case .switchRefused(let detail):
            return "party harness switch refused: \(detail)"
        }
    }
}

// MARK: - one-command party backend switch

/**
 `tob party harness <party> herdr|rune` — the one command that switches the
 whole party between the herdr and rune backends (party-harness-driving,
 REQ-core-52): every seat of the party is bound to the requested backend in
 the seats file (the seat's `harness` binding IS the backend — the conductor
 legs resolve it per seat), the party file's cast-time binding digests are
 refreshed so the pinned cast stays valid, and the live backend is printed by
 name. A mixed party — seats resolving to different backends — refuses
 plainly, naming the seats and their conflicting bindings: the switch never
 guesses across a conflict. The switch is idempotent: a party already on the
 requested backend reports the live backend without a rewrite.
 */
public enum PartyHarnessSwitching {
    /// The outcome of one switch: the party, the live backend by name, the
    /// party's seat names, and whether the switch rewrote bindings.
    public struct SwitchResult: Sendable, Equatable {
        public let party: String
        public let backend: String
        public let seats: [String]
        public let switched: Bool

        public init(party: String, backend: String, seats: [String], switched: Bool) {
            self.party = party
            self.backend = backend
            self.seats = seats
            self.switched = switched
        }
    }

    /// Switch the whole party to `backend` (herdr or rune): resolve every party
    /// seat, refuse a mixed party naming the seats and their conflicting
    /// bindings, rewrite each seat's `harness` binding in the seats file,
    /// refresh the party file's binding digests, and report the live backend
    /// by name resolved back from the rewritten config.
    public static func switchParty(
        name: String,
        to backend: String,
        partiesRoot: URL,
        seatsFile: URL,
        environment: [String: String]
    ) throws -> SwitchResult {
        let target = backend.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard target == "herdr" || target == "rune" else {
            throw PartyError.switchRefused("backend '\(backend)' is not a backend — the switch takes herdr or rune")
        }
        let store = PartyFileStore(root: partiesRoot)
        guard let file = try store.load(name: name) else {
            throw PartyError.unknownParty(name: name, root: store.rootURL.path)
        }
        guard !file.seats.isEmpty else {
            throw PartyError.switchRefused("party \(name) names no seats — there is nothing to switch")
        }
        let home = SeatsConfig.configHome(in: environment)
        let roster = try SeatsConfig.seats(inHome: home, env: seatsFile.path)
        var resolved: [(seat: SeatsSeat, kind: String)] = []
        for assignment in file.seats {
            guard let seat = roster.first(where: { $0.name == assignment.seat }) else {
                throw PartyError.switchRefused("party \(name) names seat \(assignment.seat), which is not in the seats config at \(seatsFile.path) — the switch resolves every party seat before it switches anything")
            }
            resolved.append((seat, try AgentCommandHarness.backendKind(for: seat, environment: environment)))
        }
        let kinds = resolved.map { $0.kind }
        guard let current = kinds.first else {
            throw PartyError.switchRefused("party \(name) names no seats — there is nothing to switch")
        }
        guard kinds.allSatisfy({ $0 == current }) else {
            let detail = resolved
                .map { "\($0.seat.name) (binding \($0.seat.harness.isEmpty ? "unbound" : $0.seat.harness), live \($0.kind))" }
                .joined(separator: ", ")
            throw PartyError.switchRefused("party \(name) is mixed — \(detail) — the switch refuses a mixed party; align the seats' bindings first, then switch the whole party at once")
        }
        let seats = resolved.map { $0.seat.name }
        if current == target {
            return SwitchResult(party: name, backend: target, seats: seats, switched: false)
        }
        if target == "herdr", !AgentCommandHarness.herdrInstallPresent(in: environment) {
            throw PartyError.switchRefused("the herdr install is absent (no hc on PATH, no TOB_HC, no ~/.local/bin/hc) — party \(name) cannot switch to herdr: every seat would resolve to rune. Install herdr, or switch the party to rune")
        }
        guard let content = try? String(contentsOf: seatsFile, encoding: .utf8) else {
            throw PartyError.switchRefused("the seats config at \(seatsFile.path) is unreadable — the switch rewrites the seats' bindings in place and cannot")
        }
        var rewritten = content
        for seatName in seats {
            rewritten = try rewriteHarnessBinding(in: rewritten, seat: seatName, to: target, seatsFile: seatsFile)
        }
        try rewritten.write(to: seatsFile, atomically: true, encoding: .utf8)
        // Refresh the party file's cast-time binding digests so the pinned cast
        // stays valid against the rewritten bindings.
        let updatedRoster = try SeatsConfig.seats(inHome: home, env: seatsFile.path)
        var updatedSeats: [PartySeatAssignment] = []
        for assignment in file.seats {
            guard let seat = updatedRoster.first(where: { $0.name == assignment.seat }) else {
                throw PartyError.switchRefused("seat \(assignment.seat) vanished from the seats config at \(seatsFile.path) after the rewrite — the party file was not refreshed")
            }
            updatedSeats.append(PartySeatAssignment(
                role: assignment.role,
                character: assignment.character,
                seat: assignment.seat,
                bindingDigest: PartyFileStore.bindingDigest(seat: seat)
            ))
        }
        try store.save(PartyFile(name: file.name, seats: updatedSeats))
        // The live backend is resolved back from the rewritten config, by name.
        var liveKinds: [String] = []
        for seatName in seats {
            guard let seat = updatedRoster.first(where: { $0.name == seatName }) else {
                throw PartyError.switchRefused("seat \(seatName) vanished from the seats config at \(seatsFile.path) after the rewrite")
            }
            liveKinds.append(try AgentCommandHarness.backendKind(for: seat, environment: environment))
        }
        let live = liveKinds.allSatisfy({ $0 == liveKinds.first }) ? (liveKinds.first ?? target) : liveKinds.joined(separator: "/")
        return SwitchResult(party: name, backend: live, seats: seats, switched: true)
    }

    /// Rewrite one seat's `harness` binding inside its `[seats.<name>]` table:
    /// the existing `harness = ...` line is replaced in place, or the binding is
    /// inserted right after the table header. No other table is touched (the
    /// `[daemon]` and `[[daemon.jobs]]` tables and every other seat pass
    /// through untouched).
    static func rewriteHarnessBinding(in content: String, seat: String, to backend: String, seatsFile: URL) throws -> String {
        let header = "[seats.\(seat)]"
        var lines = content.components(separatedBy: "\n")
        guard let headerIndex = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespacesAndNewlines) == header }) else {
            throw PartyError.switchRefused("seat \(seat) has no \(header) table in the seats config at \(seatsFile.path) — the switch rewrites the seat's binding in place and cannot find the table")
        }
        var tableEnd = lines.count
        for index in (headerIndex + 1)..<lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("[") { tableEnd = index; break }
        }
        if let bindingIndex = ((headerIndex + 1)..<tableEnd).first(where: { index in
            let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            let key = line.split(separator: "=", maxSplits: 1).first.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
            return key == "harness"
        }) {
            lines[bindingIndex] = "harness = \"\(backend)\""
        } else {
            lines.insert("harness = \"\(backend)\"", at: headerIndex + 1)
        }
        return lines.joined(separator: "\n")
    }
}

/// One party seat: the role that fills it, the character that fills it, the
/// configured seat that runs it, and the cast-time binding digest of that seat
/// (the model + provider + harness tuple resolved at cast time, hashed).
public struct PartySeatAssignment: Sendable, Equatable {
    public let role: String
    public let character: String
    public let seat: String
    public let bindingDigest: String

    public init(role: String, character: String, seat: String, bindingDigest: String) {
        self.role = role
        self.character = character
        self.seat = seat
        self.bindingDigest = bindingDigest
    }
}

/// The pinned party file: the composition half (which character fills which
/// party seat) and the seat half (which configured seat fills which party seat,
/// with its cast-time binding digest). Machine store — `~/.local/share/tob/parties/`
/// — never committed (party-cast-1 design: DESIGN-party-layer.md §3, §6 step 7).
public struct PartyFile: Sendable, Equatable {
    public let name: String
    public let seats: [PartySeatAssignment]
    /// The cast's recorded review warning (F11, v0.4.0 review; design
    /// docs/DESIGN-party-layer.md §7–§8, the solo-machine independence note):
    /// the NAMED degraded path on a one-model machine, or the QUEUED review
    /// when the review edge's reviewer seat cannot serve distinct weights —
    /// never a silent substitution. nil in party files cast before the warning
    /// existed; old inputs still parse and compare.
    public let reviewWarning: String?

    public init(name: String, seats: [PartySeatAssignment], reviewWarning: String? = nil) {
        self.name = name
        self.seats = seats
        self.reviewWarning = reviewWarning
    }

    /// Render the pinned party file as TOML.
    public func toTOML() -> String {
        var lines: [String] = ["name = \"\(name)\""]
        if let reviewWarning, !reviewWarning.isEmpty {
            lines.append("review_warning = \"\(Self.escapeTOML(reviewWarning))\"")
        }
        lines.append("")
        for seat in seats {
            lines.append("[[seat]]")
            lines.append("role = \"\(seat.role)\"")
            lines.append("character = \"\(seat.character)\"")
            lines.append("seat = \"\(seat.seat)\"")
            lines.append("binding_digest = \"\(seat.bindingDigest)\"")
            lines.append("")
        }
        return lines.joined(separator: "\n") + "\n"
    }

    /// Parse a pinned party file back: the top-level `name`, the optional
    /// top-level `review_warning`, and the `[[seat]]` array-of-tables entries.
    /// A file cast before the review warning existed simply has no
    /// `review_warning` key: it parses with `reviewWarning` nil (old inputs
    /// still load).
    public static func parseTOML(_ text: String) throws -> PartyFile {
        var name: String? = nil
        var reviewWarning: String? = nil
        var seats: [PartySeatAssignment] = []
        var current = ParsedSeat()
        for rawLine in text.components(separatedBy: "\n") {
            var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            if line.hasPrefix("[[seat]]") {
                if !current.role.isEmpty || !current.seat.isEmpty { seats.append(Self.seatAssignment(from: current)) }
                current = ParsedSeat()
                continue
            }
            guard let eq = line.firstIndex(of: "=") else { continue }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("\""), value.hasSuffix("\""), value.count >= 2 { value = String(value.dropFirst().dropLast()) }
            switch key {
            case "name":
                name = value
            case "review_warning":
                reviewWarning = value
            case "role":
                current.role = value
            case "character":
                current.character = value
            case "seat":
                current.seat = value
            case "binding_digest":
                current.bindingDigest = value
            default:
                continue
            }
        }
        if !current.role.isEmpty || !current.seat.isEmpty { seats.append(Self.seatAssignment(from: current)) }
        guard let resolved = name else { throw PartyError.castRefused("party file has no name") }
        return PartyFile(name: resolved, seats: seats, reviewWarning: reviewWarning)
    }

    /// Escape a TOML basic string value: the recorded review warning carries
    /// free text (model ids, role names, punctuation).
    static func escapeTOML(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }

    /// The one `[[seat]]` table as a mutable parse scratch value, then its
    /// typed assignment (the seat's fields are `let` on the assignment).
    private static func seatAssignment(from parsed: ParsedSeat) -> PartySeatAssignment {
        PartySeatAssignment(role: parsed.role, character: parsed.character, seat: parsed.seat, bindingDigest: parsed.bindingDigest)
    }
}

/// The mutable parse scratch for one `[[seat]]` table of a party file.
private struct ParsedSeat {
    var role: String = ""
    var character: String = ""
    var seat: String = ""
    var bindingDigest: String = ""
}

/// File-backed pinned party files for the party layer.
public final class PartyFileStore: @unchecked Sendable {
    private let root: URL
    private let fileManager: FileManager
    private let queue = DispatchQueue(label: "tob.partyfilestore")

    /// The tob user-store home that holds the parties root.
    public static let homeDirectory: URL = TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment)
        .appendingPathComponent(".local/share/tob", isDirectory: true)

    public init(root: URL, fileManager: FileManager = FileManager.default) {
        self.root = root
        self.fileManager = fileManager
    }

    /// The store root this instance writes under.
    public var rootURL: URL { root }

    /// The parties root: `~/.local/share/tob/parties/`, overridable with the
    /// `TOB_PARTIES` environment variable (tests pass a temp directory).
    public static func partyStoreRoot(env: String?, home: URL = homeDirectory) -> URL {
        var raw = home.appendingPathComponent("parties", isDirectory: true).path
        if let env, !env.isEmpty { raw = env }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
    }

    /// The binding digest of a seat: the model + provider + harness + template
    /// tuple as resolved from the user config, hashed (design §6 step 7;
    /// agent-safety-1 B5 adds template — a template swap is a binding change).
    public static func bindingDigest(seat: SeatsSeat) -> String {
        let payload = "\(seat.model ?? "")|\(seat.provider ?? "")|\(seat.harness)|\(seat.template ?? "")"
        let digest = SHA256.hash(data: Data(payload.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    /// Check a seat's CURRENT binding against its cast-time digest before any
    /// spawn (agent-safety-1 B5: digests are written at cast and compared at
    /// spawn). A mismatch refuses naming both bindings.
    public static func validateBinding(seat: SeatsSeat, castDigest: String) throws {
        let current = bindingDigest(seat: seat)
        guard current == castDigest else {
            throw PartyError.bindingMismatch(
                seat: seat.name,
                castDigest: castDigest,
                currentDigest: current
            )
        }
    }

    /// A party name is used as a file name: reject path separators and
    /// traversal before it reaches the store (agent-safety-1 smaller item).
    public static func validatedFileName(_ name: String) throws -> String {
        let clean = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !clean.contains("/"), !clean.contains(".."), clean != ".", clean != ".." else {
            throw PartyError.castRefused("party name \(name) is not a safe file name")
        }
        return clean
    }

    /// Write the pinned party file for `name`.
    public func save(_ file: PartyFile) throws {
        let safeName = try PartyFileStore.validatedFileName(file.name)
        let url = root.appendingPathComponent("\(safeName).toml", isDirectory: false)
        try fileManager.createDirectory(at: root, withIntermediateDirectories: true)
        try file.toTOML().write(to: url, atomically: true, encoding: .utf8)
    }

    /// Read the pinned party file for `name`; nil when it was not cast yet.
    public func load(name: String) throws -> PartyFile? {
        let safeName = try PartyFileStore.validatedFileName(name)
        let url = root.appendingPathComponent("\(safeName).toml", isDirectory: false)
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            throw PartyError.castRefused("party file \(name) is unreadable at \(url.path)")
        }
        return try PartyFile.parseTOML(text)
    }
}

/// The review edge's independence between a reviewer seat's and a worker
/// seat's models, judged on WEIGHTS (F11, v0.4.0 review; design
/// docs/DESIGN-party-layer.md §7: level 2 is same family with distinct weights
/// — a quant or context variant of the same weights is level 3, never level 2;
/// and unknown never counts as different).
public enum ReviewIndependence: Sendable, Equatable {
    /// The reviewer and the worker run distinct weights: the review edge can
    /// be an independent review (a different model reviews the work).
    case distinctWeights
    /// The reviewer and the worker run the same weights — the same model id,
    /// or a quant/context variant of one base model — or either model is
    /// unknown: the review is level 3 (fresh-context, diff-only, same weights),
    /// never counted as independent.
    case sameWeights
}

/// The cast: bind a shape's roles to configured seats and refuse loudly when a
/// hard requirement cannot be met (TOB-6).
public enum PartyCasting {
    /// The shipped shapes: `solo` (one worker seat), `three` (orchestrator +
    /// primary-reviewer + worker — the design's main-three formation), `five`
    /// (three + two advisors) and `advisors` (two advisor seats, the advisor
    /// poll's party). Role names are the canonical vocabulary; seats declare
    /// them (aliases normalize, e.g. lead → orchestrator).
    public static func knownShapes() -> [String] { ["solo", "three", "five", "advisors"] }

    /// The roles one shape casts, in assign order.
    public static func shapeRoles(_ shape: String) throws -> [String] {
        switch shape {
        case "solo":
            return ["worker"]
        case "three", "trio":
            return ["orchestrator", "primary-reviewer", "worker"]
        case "five":
            return ["orchestrator", "primary-reviewer", "worker", "advisor", "advisor"]
        case "advisors":
            return ["advisor", "advisor"]
        default:
            throw PartyError.castRefused("unknown shape \(shape) (known shapes: solo, three, five, advisors)")
        }
    }

    /// The canonical party role vocabulary; a declared seat role outside it is
    /// unknown and the cast refuses it (agent-safety-1 scope 2: the roster has zero
    /// built-in names, so a role comes from the config and is never guessed from a
    /// seat name — and no alias may map a non-role name such as `deep-reviewer` onto
    /// the worker role).
    static func normalizedRole(_ declared: String) -> String? {
        switch declared.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
        case "orchestrator", "lead": return "orchestrator"
        case "primary-reviewer", "reviewer", "checker": return "primary-reviewer"
        case "worker": return "worker"
        case "advisor": return "advisor"
        default: return nil
        }
    }

    /// The weights identity of a model id (F11; design §7: distinct WEIGHTS,
    /// not distinct model ids): the provider prefix and the quantization /
    /// runtime-variant markers stripped, so the 4-bit and 6-bit rows of one
    /// base model (docs/MODELS.md) share one identity and never count as an
    /// independent reviewer pair. An unknown (nil/empty) model has the empty
    /// identity and never counts as distinct.
    public static func weightsIdentity(of model: String?) -> String {
        guard var id = model?.trimmingCharacters(in: .whitespacesAndNewlines), !id.isEmpty else { return "" }
        if let slash = id.lastIndex(of: "/") { id = String(id[id.index(after: slash)...]) }
        let variantMarkers: Set<String> = [
            "oq1e", "oq2e", "oq3e", "oq4e", "oq5e", "oq6e", "oq7e", "oq8e", "oq16e",
            "mtp", "mlx", "q2", "q3", "q4", "q5", "q6", "q7", "q8",
            "2bit", "3bit", "4bit", "5bit", "6bit", "8bit", "16bit",
            "fp16", "fp32", "bf16", "int4", "int8", "nvfp4", "awq", "gptq", "gguf", "dv",
        ]
        let tokens = id.lowercased().split(whereSeparator: { !($0.isLetter || $0.isNumber) }).map(String.init)
        return tokens.filter { !variantMarkers.contains($0) }.joined(separator: "-")
    }

    /// The review edge's independence between the reviewer's and the worker's
    /// models (F11; design §7). Unknown (nil/empty) model ids never count as
    /// distinct: a pair whose relationship cannot be identified is recorded as
    /// same weights, never claimed independent on "unknown".
    public static func reviewIndependence(reviewerModel: String?, workerModel: String?) -> ReviewIndependence {
        let reviewer = weightsIdentity(of: reviewerModel)
        let worker = weightsIdentity(of: workerModel)
        guard !reviewer.isEmpty, !worker.isEmpty else { return .sameWeights }
        return reviewer == worker ? .sameWeights : .distinctWeights
    }

    /// The seat that fills a shape role (F11): the review role prefers a
    /// candidate whose weights are distinct from the worker's — the cast never
    /// downgrades the review edge to a same-weights reviewer while a
    /// distinct-weights candidate is available. Every other role takes the
    /// first declaring seat, in roster order (unchanged).
    private static func preferredReviewerSeat(for role: String, candidates: [SeatsSeat], workerModel: String?) -> SeatsSeat? {
        guard role == "primary-reviewer",
              let workerModel,
              !weightsIdentity(of: workerModel).isEmpty,
              candidates.count > 1 else {
            return candidates.first
        }
        let workerIdentity = weightsIdentity(of: workerModel)
        // An unknown model has the empty identity and never counts as distinct
        // (the same rule reviewIndependence applies): preferring it would bind an
        // unverifiable reviewer while the warning still reports a queue that
        // never happened.
        return candidates.first(where: {
            let id = weightsIdentity(of: $0.model)
            return !id.isEmpty && id != workerIdentity
        }) ?? candidates.first
    }

    /// The cast's recorded review warning (F11; design §7–§8, the
    /// solo-machine independence note), nil when the review edge is independent
    /// or the party holds no review edge:
    /// - the NAMED degraded path on a one-model machine — the edge cannot be
    ///   met by construction, the substituted review runs fresh-context,
    ///   diff-only, by the same weights (level 3, same family, mitigated) and
    ///   the result is held for sign-off (§8: the cast proceeds degraded-only,
    ///   never silently);
    /// - the QUEUED review where the machine holds distinct weights but the
    ///   bound reviewer shares the worker's weights — the review waits for a
    ///   distinct-weights reviewer seat; independence is never downgraded on
    ///   budget grounds (§7).
    static func reviewWarning(assignments: [PartySeatAssignment], seats: [SeatsSeat]) -> String? {
        guard let reviewer = assignments.first(where: { $0.role == "primary-reviewer" }),
              let worker = assignments.first(where: { $0.role == "worker" }),
              let reviewerSeat = seats.first(where: { $0.name == reviewer.seat }),
              let workerSeat = seats.first(where: { $0.name == worker.seat }) else { return nil }
        guard reviewIndependence(reviewerModel: reviewerSeat.model, workerModel: workerSeat.model) == .sameWeights else { return nil }
        let edge = "review edge \(reviewer.role)(\(reviewer.seat))→\(worker.role)(\(worker.seat))"
        let models = "\(reviewer.seat) runs \(reviewerSeat.model ?? "unknown"), \(worker.seat) runs \(workerSeat.model ?? "unknown")"
        let weightsFact = "the same weights (the same model id or a quant/context variant of one base model) is level 3, never level 2"
        let identities = Set(seats.compactMap { seat -> String? in
            let id = weightsIdentity(of: seat.model)
            return id.isEmpty ? nil : id
        })
        if identities.count <= 1 {
            let machine = identities.count == 1 ? "one model on this machine" : "the roster declares no model ids"
            return "Degraded cast: \(machine); \(edge) cannot reach an independent review — \(models): \(weightsFact); the substituted review runs fresh-context, diff-only, by the same weights, recorded level 3, same family, never counted as independent (mitigations: smaller diffs, tob-run deterministic checks, an earlier human gate); the result is held for sign-off."
        }
        return "Review queued, not downgraded: \(edge) needs distinct weights — \(models): \(weightsFact); this machine holds distinct weights, so the review waits for a distinct-weights reviewer seat instead of downgrading — independence is never downgraded on budget grounds."
    }

    /// Cast one party: assign each shape role to a configured seat that declares
    /// it before returning the pinned party file. The cast does not REFUSE on
    /// review independence (Leif decision 3, agent-safety-1, stands), but since
    /// F11 (v0.4.0 review, approved delta) it keeps the review edge honest:
    /// distinct weights are computed, a same-weights reviewer never counts as
    /// independent, and the degraded path or the queued review is recorded on
    /// the party file and named in the cast report — never silently substituted.
    public static func cast(name: String, shape: String, seats: [SeatsSeat]) throws -> PartyFile {
        // Config-driven only: a shape's roles are filled from seats that declare
        // them in the one seats config. A shape role with no declaring seat refuses
        // loudly (TOB-6) — there is no built-in name fallback left.
        var assignments: [PartySeatAssignment] = []
        var taken = Set<String>()
        let shapeRolesList = try shapeRoles(shape)
        // Unknown DECLARED roles refuse (agent-safety-1: a role comes from the
        // config and is never guessed; the vocabulary is the shape's). A role may
        // be declared by several seats (two advisors); the shape decides how many
        // of each role a party binds.
        for seat in seats {
            guard seat.role == nil || normalizedRole(seat.role ?? "") != nil else {
                throw PartyError.castRefused("seat \(seat.name) declares unknown role \(seat.role ?? "nil") — the canonical role vocabulary is orchestrator, primary-reviewer, worker, advisor")
            }
        }
        // F11 (design §7): the review edge is judged on weights, so the worker
        // seat the shape binds resolves first — the reviewer fill then keeps
        // distinct weights instead of downgrading the edge.
        let workerSeat = seats.first(where: { normalizedRole($0.role ?? "") == "worker" })
        for role in shapeRolesList {
            let candidates = seats.filter { !taken.contains($0.name) && normalizedRole($0.role ?? "") == role }
            guard let seat = preferredReviewerSeat(for: role, candidates: candidates, workerModel: workerSeat?.model) else {
                throw PartyError.castRefused("role \(role) has no configured seat in the roster (TOB-6) — declare it in the seats config")
            }
            taken.insert(seat.name)
            assignments.append(PartySeatAssignment(role: role, character: seat.name, seat: seat.name, bindingDigest: PartyFileStore.bindingDigest(seat: seat)))
        }

        // F11 (design §7–§8): the recorded review warning — the named degraded
        // path on a one-model machine, or the queued review where the machine
        // holds distinct weights but the bound reviewer shares the worker's.
        // Role coverage stays the only hard refusal (Leif decision 3 stands);
        // the independence judgment is recorded, never silent.
        let warning = reviewWarning(assignments: assignments, seats: seats)

        return PartyFile(name: name, seats: assignments, reviewWarning: warning)
    }
}
