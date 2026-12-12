#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
import Foundation

/**
 * TobKit — foundational kit for the `tob` CLI on Tob's Mac.
 *
 * Dogfoods the Swift packages already on this machine (AppState, Scribe, Plugin)
 * and drives the native CorvidLabs binaries (chough, specsync) plus direct
 * read/write of Human Intent (HI) files and Obsidian vault notes.
 */
public struct TobKit {
    public let name = "TobKit"

    /// The single source of truth for the version (the 0.3.0 drift finding,
    /// quest q-6-3): the CLI's `CommandConfiguration`, the instance
    /// `version` property, and every version print read this one constant.
    public static let version = "0.6.0"

    /// Instance accessor on the shared constant, so existing `kit.version`
    /// call sites keep working while the second literal is gone.
    public var version: String { TobKit.version }

    public init() {}

    /// One-line summary of this machine's local tooling environment.
    public var environmentSummary: String {
#if os(macOS)
        "macOS \(ProcessInfo.processInfo.operatingSystemVersionString) on \(hostName)"
#elseif os(Linux)
        "Linux \(ProcessInfo.processInfo.operatingSystemVersionString) on \(hostName)"
#else
        "\(ProcessInfo.processInfo.operatingSystemVersionString) on \(hostName)"
#endif
    }

    /// Seated local oMLX models — the current model team, rendered from the
    /// team roster file (`team.toml` in the tob config directory, the shipped
    /// default when the file is missing): one line per member, then the
    /// retired line from the file's `[meta] retired`. Seat rows are never
    /// hardcoded here (the approved change moved the roster into the config
    /// file; seat swaps are config edits). A malformed file is a loud refusal:
    /// the property throws `TeamRosterError` and the command surfaces print the
    /// plain message and exit non-zero — never a silent fallback.
    public var orchestraSummary: String {
        get throws {
            try TobKit.orchestraSummary(
                for: TeamRoster.load(
                    configDirectory: SeatsConfig.configHome(in: ProcessInfo.processInfo.environment)))
        }
    }

    /// The guide render of one loaded roster: a header, one line per member
    /// (`seat: model — template`), and the retired line the roster carries.
    /// Pure over the roster so tests pin it against fixture files.
    public static func orchestraSummary(for roster: TeamRoster) -> String {
        let header = "orchestra (oMLX at http://127.0.0.1:8000/v1; \(roster.members.count) models; roster: team.toml in the tob config directory — seat swaps are config edits):"
        let seats = roster.members.map { member in
            "  \(member.seat): omlx/\(member.modelID) — template \(member.template)"
        }
        return ([header] + seats + ["  retired: \(roster.retired)"]).joined(separator: "\n")
    }

    // MARK: - Image models

    /// One recommended local image-generation model: the CLI token, its label,
    /// its size, what it is for, and the Hugging Face repo behind it.
    public struct ImageModel: Codable, @unchecked Sendable {
        public let name: String
        public let label: String
        public let size: String
        public let notes: String
        public let repo: String?
        public let gated: Bool

        public init(name: String, label: String, size: String, notes: String, repo: String? = nil, gated: Bool = false) {
            self.name = name
            self.label = label
            self.size = size
            self.notes = notes
            self.repo = repo
            self.gated = gated
        }
    }

    /// One row of the `tob image list-models --json` payload.
    public struct ImageModelReport: Codable, @unchecked Sendable {
        public let name: String
        public let label: String
        public let size: String
        public let notes: String
        public let repo: String?
        public let gated: Bool
        public let installed: Bool

        public init(name: String, label: String, size: String, notes: String, repo: String? = nil, gated: Bool = false, installed: Bool = false) {
            self.name = name
            self.label = label
            self.size = size
            self.notes = notes
            self.repo = repo
            self.gated = gated
            self.installed = installed
        }

        public init(model: ImageModel, installed: Bool) {
            self.name = model.name
            self.label = model.label
            self.size = model.size
            self.notes = model.notes
            self.repo = model.repo
            self.gated = model.gated
            self.installed = installed
        }
    }

    /// The `--json` payload: `{ "models": [ … ] }`.
    public struct ImageModelsReport: Codable, @unchecked Sendable {
        public let models: [ImageModelReport]

        public init(models: [ImageModelReport]) {
            self.models = models
        }
    }

    /// Encode an image-model report as stable JSON: sorted keys, compact.
    public static func encodeImageModelsReport(_ report: ImageModelsReport) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(report)
    }

    /// The stable JSON encoding of the recommended image-model table.
    public static func imageModelsJSON() throws -> Data {
        let report = ImageModelsReport(models: imageModels.map { ImageModelReport(model: $0, installed: imageModelInstalled($0)) })
        return try encodeImageModelsReport(report)
    }

    /// The one image-model table: name, label, size, notes, Hugging Face repo, gated.
    /// The repos come from `tools/image-gen.py` (`MODEL_MAP`).
    public static let imageModels: [ImageModel] = [
        ImageModel(name: "sd15", label: "Stable Diffusion 1.5", size: "~2 GB", notes: "fast baseline", repo: "runwayml/stable-diffusion-v1-5", gated: false),
        ImageModel(name: "sdxl", label: "SDXL", size: "~7 GB", notes: "quality default", repo: "stabilityai/stable-diffusion-xl-base-1.0", gated: false),
        ImageModel(name: "sdxl-turbo", label: "SDXL Turbo/Lightning", size: "~2.5-7 GB", notes: "ultra-fast (1-4 steps)", repo: "stabilityai/sdxl-turbo", gated: false),
        ImageModel(name: "flux-schnell", label: "FLUX.1 [schnell]", size: "~10-12 GB", notes: "4-step, fast+good", repo: "black-forest-labs/FLUX.1-schnell", gated: false),
        ImageModel(name: "flux-dev", label: "FLUX.1 [dev]", size: "~24 GB", notes: "top quality (HF token)", repo: "black-forest-labs/FLUX.1-dev", gated: true),
        ImageModel(name: "qwen-image", label: "Qwen/Qwen-Image", size: "~20 GB", notes: "Qwen image gen (HF token)", repo: "Qwen/Qwen-Image", gated: true),
        ImageModel(name: "qwen-image-2.1", label: "Qwen/Qwen-Image-2.1", size: "~31 GB", notes: "Qwen 7B t2i+edit (HF token)", repo: "Qwen/Qwen-Image-2.1", gated: true),
    ]

    /// Whether an image model is installed in the Hugging Face cache:
    /// `~/.cache/huggingface/hub/models--<org>--<name>/snapshots/*/` holds a
    /// `model_index.json` or a `*.safetensors`.
    /// - Parameter cacheRoot: injectable cache root (tests pass a temp directory).
    public static func imageModelInstalled(_ model: ImageModel, cacheRoot: URL? = nil) -> Bool {
        let root = cacheRoot ?? TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment)
            .appendingPathComponent(".cache/huggingface/hub", isDirectory: true)
        guard let repo = model.repo, !repo.isEmpty else { return false }
        let snapshots = root
            .appendingPathComponent("models--" + repo.replacingOccurrences(of: "/", with: "--"), isDirectory: true)
            .appendingPathComponent("snapshots", isDirectory: true)
        guard FileManager.default.fileExists(atPath: snapshots.path) else { return false }
        guard let entries = try? FileManager.default.contentsOfDirectory(at: snapshots, includingPropertiesForKeys: nil) else { return false }
        for entry in entries {
            let full = snapshots.appendingPathComponent(entry.lastPathComponent)
            var isDir = ObjCBool(false)
            FileManager.default.fileExists(atPath: full.path, isDirectory: &isDir)
            let files: [URL]
            if isDir.boolValue {
                files = (try? FileManager.default.contentsOfDirectory(at: full, includingPropertiesForKeys: nil)) ?? []
            } else {
                files = [full]
            }
            for f in files where f.lastPathComponent == "model_index.json" || f.lastPathComponent.hasSuffix(".safetensors") {
                return true
            }
        }
        return false
    }

    /// Pick the Python interpreter for the image-gen backend: the local image
    /// venv when it exists, else python3 from PATH, else the system python.
    public enum ImageBackend {
        public static func resolvePython(exists: @escaping (String) -> Bool = { path in
            FileManager.default.fileExists(atPath: path)
        }, homeDirectory: String = NSHomeDirectory()) -> String {
            let venvPython = homeDirectory + "/venvs/image/bin/python"
            if exists(venvPython) { return venvPython }
            if let pathEnv = ProcessInfo.processInfo.environment["PATH"] {
                for dir in pathEnv.components(separatedBy: ":") where !dir.isEmpty {
                    let candidate = URL(fileURLWithPath: dir).appendingPathComponent("python3").path
                    if exists(candidate) { return candidate }
                }
            }
            return "/usr/bin/python3"
        }
    }

    private var hostName: String {
#if canImport(Darwin)
        let hostCap = Int(MAXHOSTNAMELEN)
#else
        let hostCap = 256
#endif
        var buffer = [CChar](repeating: 0, count: hostCap)
        gethostname(&buffer, buffer.count)
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    // MARK: - Canonical paths on this Mac

    /// Home directory of the current user, honouring the `HOME` environment
    /// variable. agent-safety-1 scope 2 / decision 1: the live empty-`HOME` run
    /// proved that `NSHomeDirectory()` ignores the variable and read the real
    /// ledger anyway, so every tob path resolution goes through the environment
    /// first and falls back to the current user's home.
    public var homeDirectory: URL {
        TobKit.resolvedHomeDirectory(in: ProcessInfo.processInfo.environment)
    }

    /// The home directory of one environment: the `HOME` variable when set and
    /// non-empty, else the current user's home (`NSHomeDirectory`).
    public static func resolvedHomeDirectory(in environment: [String: String]) -> URL {
        if let raw = environment["HOME"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        return URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
    }

    /// The `_tob` development folder — this Mac's local agent/tools workspace.
    ///
    /// Honors the `TOB_WORKSPACE` environment variable (with `~` expansion), falling back to
    /// `~/Development/_tob`.
    public var tobWorkspace: URL {
        Self.tobWorkspaceDirectory(in: ProcessInfo.processInfo.environment)
    }

    /// The `_tob` development folder for one environment: `TOB_WORKSPACE` when set (with `~`
    /// expansion), else `~/Development/_tob`.
    public static func tobWorkspaceDirectory(in environment: [String: String]) -> URL {
        if let raw = environment["TOB_WORKSPACE"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        return URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true).appendingPathComponent("Development/_tob", isDirectory: true)
    }

    /// CorvidLabs chough project. Resolution: `TOB_CHOUGH_PROJECT` env override,
    /// then the conventional `~/Development/CorvidLabs/chough` checkout. A stranger
    /// without the chough checkout sees "(chough project not found)", not a crash.
    public var choughProject: URL {
        if let raw = ProcessInfo.processInfo.environment["TOB_CHOUGH_PROJECT"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
        }
        return homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true)
    }

    /// The one agent vault root: `~/Vault`, override with the `TOB_VAULT` environment
    /// variable (resolved by the vault module, `Vault.resolveRoot`). Replaces the retired
    /// personal Obsidian vault (`lifeNotesVault`).
    public var vaultRoot: URL {
        Vault.resolveRoot(env: ProcessInfo.processInfo.environment["TOB_VAULT"], home: homeDirectory)
    }

    /// Path to the installed `chough` binary, if present.
    /// Resolution: `TOB_CHOUGH` env override, then `chough` on `PATH`, then the
    /// conventional `~/.local/bin/chough` install location (the hcBinary pattern;
    /// a machine-specific absolute path is a fallback, never the primary answer).
    public var choughBinary: String {
        resolveToolBinary(named: "chough", envOverride: "TOB_CHOUGH")
    }

    /// Path to the installed `specsync` binary, if present.
    /// Resolution: `TOB_SPECSYNC` env override, then `specsync` on `PATH`, then
    /// the Homebrew prefix (`/opt/homebrew/bin`) — specsync is brew-installed on
    /// this machine — falling back to `~/.local/bin`.
    public var specsyncBinary: String {
        let env = ProcessInfo.processInfo.environment
        if let override = env["TOB_SPECSYNC"], !override.isEmpty { return override }
        if let fromPath = Self.executableOnPath("specsync", env: env) { return fromPath }
        let home = TobKit.resolvedHomeDirectory(in: env)
        let brew = URL(fileURLWithPath: "/opt/homebrew/bin/specsync")
        if FileManager.default.isExecutableFile(atPath: brew.path) { return brew.path }
        return home.appendingPathComponent(".local/bin/specsync").path
    }

    /// Shared resolver for an installed tool binary: PATH search, then the
    /// conventional `~/.local/bin` install location.
    private static func executableOnPath(_ name: String, env: [String: String]) -> String? {
        guard let path = env["PATH"] else { return nil }
        for dir in path.split(separator: ":") {
            let candidate = URL(fileURLWithPath: String(dir)).appendingPathComponent(name)
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: candidate.path, isDirectory: &isDirectory),
               !isDirectory.boolValue,
               FileManager.default.isExecutableFile(atPath: candidate.path) {
                return candidate.path
            }
        }
        return nil
    }

    /// `TOB_<NAME>` env override, then PATH, then `~/.local/bin/<name>`.
    private func resolveToolBinary(named name: String, envOverride: String) -> String {
        let env = ProcessInfo.processInfo.environment
        if let override = env[envOverride], !override.isEmpty { return override }
        if let fromPath = Self.executableOnPath(name, env: env) { return fromPath }
        let home = TobKit.resolvedHomeDirectory(in: env)
        return home.appendingPathComponent(".local/bin/\(name)").path
    }

    /// Path to the installed `hc` (Herdr Core) binary, if present.
    /// Resolution: `TOB_HC` env override, then `hc` on `PATH`, then the
    /// conventional `~/.local/bin/hc` install location (tob#38's resolveHc
    /// pattern; the machine-specific absolute path is a fallback, not the
    /// primary answer).
    public var hcBinary: String {
        resolveToolBinary(named: "hc", envOverride: "TOB_HC")
    }

    // MARK: - Failure reporting

    /// Whether a `chough status` result is a real failure. A missing open session (empty
    /// output whose stderr mentions `no open session`) is a muted hint and does not fail
    /// the report; any other non-zero exit is a real failure (TOB-2, TOB-6).
    public static func choughStatusFailed(_ result: Shell.Result) -> Bool {
        guard result.exitCode != 0 else { return false }
        let out = result.standardOutput.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !out.isEmpty else { return !result.standardError.lowercased().contains("no open session") }
        return true
    }

    /// The outcome of reading one agent-vault note by its vault-relative path:
    /// the note's contents, a missing note inside the vault, or a refused path
    /// (a `people` or `..` component, or a path that resolves outside the resolved
    /// `agents/` directory, including through symlinks — REQ-vault-5).
    public enum VaultNoteRead: Equatable {
        case contents(String)
        case missing
        case refused
    }

    /// Read one agent-vault note by its vault-relative path (a leading `agents/` is
    /// accepted, as in `tob vault new`). Both the `agents/` directory and the
    /// requested path are resolved with symlinks followed, and a path whose resolved
    /// location lies outside the resolved `agents/` directory is `.refused` before
    /// any file is opened; a note that is absent inside it is `.missing` (REQ-vault-5).
    /// Because the check-then-open sequence is not atomic, containment is re-checked
    /// at the last instant before the open (REQ-core-28): a symlink whose outside
    /// target materialized between the existence check and the open is refused, not
    /// followed.
    public static func readVaultNote(relativePath: String, root: URL) -> VaultNoteRead {
        var components = relativePath.split(separator: "/").map(String.init)
        if let first = components.first, first == "agents" { components.removeFirst() }
        guard !components.isEmpty else { return .missing }
        for component in components where component == "people" || component == ".." || component.hasPrefix("../") {
            return .refused
        }
        let fileManager = FileManager.default
        let agents = root.appendingPathComponent("agents", isDirectory: true)
        guard let targetPath = Self.resolvedVaultNotePath(agents: agents, components: components) else { return .refused }
        guard fileManager.fileExists(atPath: targetPath) else { return .missing }
        // TOCTOU re-check: re-resolve and re-contain immediately before opening, so a
        // symlink whose outside target materialized since the first resolve is refused,
        // not followed out of agents/.
        guard let openPath = Self.resolvedVaultNotePath(agents: agents, components: components) else { return .refused }
        guard let contents = try? String(contentsOf: URL(fileURLWithPath: openPath), encoding: .utf8) else { return .missing }
        return .contents(contents)
    }

    /// Resolve a vault-relative note path against the vault root with symlinks
    /// followed and check that the resolved location stays inside the resolved
    /// `agents/` directory: the resolved path to read, or `nil` when it escapes
    /// (refuse). The trailing-`/` prefix guard keeps sibling folders such as
    /// `agents-evil` from masquerading as inside.
    static func resolvedVaultNotePath(agents: URL, components: [String]) -> String? {
        let agentsPath = agents.resolvingSymlinksInPath().path
        let targetPath = agents.appendingPathComponent(components.joined(separator: "/"), isDirectory: false).resolvingSymlinksInPath().path
        let agentsPrefix = agentsPath.hasSuffix("/") ? agentsPath : agentsPath + "/"
        guard targetPath.hasPrefix(agentsPrefix) else { return nil }
        return targetPath
    }

    /// The `<YYYYmmdd-HHMMSS>-<slug>-comfyui.png` filename a comfyui text-to-image run saves to:
    /// the run timestamp, the prompt slug, and `-comfyui` in place of the model token.
    public static func comfyImageFilename(forPrompt prompt: String, date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let timestamp = formatter.string(from: date)
        var slug = ""
        for character in prompt {
            slug += (character.isLetter || character.isNumber) ? String(character) : "-"
        }
        let trimmedSlug = String(slug.prefix(40)).trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let slugValue = trimmedSlug.isEmpty ? "image" : trimmedSlug
        return "\(timestamp)-\(slugValue)-comfyui.png"
    }
}

/// A failed check inside a `tob` report: the plain failure line the command prints before
/// exiting non-zero, naming the failure and the next action (TOB-2, TOB-6).
public struct TobFailure: Sendable, Equatable {
    /// The failed check or read, e.g. `chough status`, `specsync check`, or `note read`.
    public let failed: String
    /// What the failure is about (a project root or a note); empty when there is none.
    public let subject: String
    /// The failed command's exit code, when there is one; nil for in-process reads.
    public let exitCode: Int32?
    /// The next action for the human to take.
    public let nextAction: String

    public init(failed: String, subject: String = "", exitCode: Int32? = nil, nextAction: String) {
        self.failed = failed
        self.subject = subject
        self.exitCode = exitCode
        self.nextAction = nextAction
    }

    /// The plain one-line message: names the failure and the next action.
    public var message: String {
        var line = "\(failed) failed"
        if !subject.isEmpty { line += " in \(subject)" }
        if let exitCode { line += " (exit \(exitCode))" }
        return line + " — next action: \(nextAction)"
    }
}
