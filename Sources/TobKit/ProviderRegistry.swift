import Foundation
#if canImport(Darwin)
import Darwin
#endif

/**
 * The provider layer's key surface (docs/DESIGN-provider-layer.md §3.2, §6–§7; council
 * F12 of the v0.4.0 review, the "F12 residual").
 *
 * Profiles come from the one `providers.toml` reader (SeatsConfig.providers); a key lives
 * only in its origin-namespaced Keychain item `tob.<host>:<port>/<profile>`. F12 fixed
 * here: there is a command to store a key off argv (`tob providers key <name>` reads the
 * secret from stdin and writes it through `security add-generic-password`), and a 401 is
 * reported with the MASKED key only, so no secret — and no response body that may echo
 * one — reaches output (TOB-4).
 *
 * Measured on macOS 15 (2026-12-07), and the reason storeKey looks the way it does:
 * `security add-generic-password -w` with no value prompts twice ("password data for new
 * item:", then "retype password for new item:"); a single piped line leaves the retype at
 * EOF and the tool can retry and store an EMPTY password — and it exits 0 even when the
 * two prompts disagree. So the secret is fed twice on stdin and the store is verified by
 * reading it back; the exit code proves nothing. `find-generic-password -w` exits 44
 * (errSecItemNotFound) when the item is missing.
 */

public enum ProviderRegistryError: Error, Equatable, CustomStringConvertible {
    /// No `[providers.<name>]` table in providers.toml (missing file counts as none).
    case unknownProfile(String, String)
    /// The table exists but states no `base_url` — every profile needs an endpoint (§3.2).
    case missingBaseURL(String)
    /// `base_url` is not an http(s) URL with a host.
    case invalidBaseURL(String, String)
    /// `http://` to a non-loopback origin: remote origins require `https://` (§3.2, F1).
    case insecureRemoteBaseURL(String, String)
    /// The declared `api_key_ref` is not the ref derived from the profile's own base_url.
    case keyRefMismatch(String, String, String)
    /// The profile declares no `api_key_ref`; the message names the ref line to add.
    case keylessProfile(String, String)
    /// The stdin secret contained an inner newline (a key is one line).
    case multiLineKey
    /// Nothing was piped on stdin.
    case emptyKeyInput
    /// `security` is not on PATH (the Keychain is the only key store in this slice).
    case securityToolMissing
    /// `security` could not be launched.
    case securityRunFailed
    /// The Keychain item exists but holds an empty value (the measured single-line trap).
    case emptyStoredKey(String)
    /// A declared ref names no Keychain item — fails loudly at resolve/test time (TOB-2).
    case noKeyStored(String, String)
    /// The read-back after storing did not return the entered secret; nothing is reported
    /// as stored. Carries the ref only — never the secret.
    case storeUnverified(String)

    public var description: String {
        switch self {
        case .unknownProfile(let name, let path):
            return "unknown provider profile: \(name) (no [providers.\(name)] entry in \(path))"
        case .missingBaseURL(let name):
            return "profile \(name) states no base_url (every profile needs an endpoint — add base_url = \"http://127.0.0.1:8000/v1\" or the provider's URL to its [providers.\(name)] table)"
        case .invalidBaseURL(let name, let raw):
            return "profile \(name) has an invalid base_url: \(raw) (expected an http:// or https:// URL)"
        case .insecureRemoteBaseURL(let name, let base):
            return "profile \(name) base_url \(base) is http:// to a non-loopback origin (remote origins require https://; http:// is permitted only for loopback)"
        case .keyRefMismatch(let name, let declared, let expected):
            return "profile \(name) declares api_key_ref \"\(declared)\" but its base_url requires \"\(expected)\" (origin-namespaced refs are tob.<host>:<port>/<profile> — fix providers.toml, then re-run)"
        case .keylessProfile(let name, let expected):
            return "profile \(name) declares no api_key_ref (a keyless profile resolves no key); add api_key_ref = \"\(expected)\" to its [providers.\(name)] table, then re-run `tob providers key \(name)`"
        case .multiLineKey:
            return "the key must be a single line (the stdin value contained a newline)"
        case .emptyKeyInput:
            return "no key on stdin — pipe it in: printf '%s' \"<key>\" | tob providers key <name> (the key never touches argv)"
        case .securityToolMissing:
            return "the `security` tool was not found on PATH (the macOS Keychain is the only key store in this slice)"
        case .securityRunFailed:
            return "the `security` tool could not be launched (check the Keychain is available)"
        case .emptyStoredKey(let ref):
            return "the Keychain item \"\(ref)\" holds an empty value; re-store the key with: tob providers key <name>"
        case .noKeyStored(let name, let ref):
            return "no key stored for profile \(name) (Keychain item \"\(ref)\" not found); store it with: tob providers key \(name)"
        case .storeUnverified(let ref):
            return "the Keychain did not confirm a stored key under \"\(ref)\" (the read-back did not match; nothing was reported as stored) — re-run `tob providers key <name>`"
        }
    }
}

/// One `[providers.<name>]` table of `providers.toml`, validated: the profile is the
/// indivisible `(origin, key_ref)` pair of design §4 — `base_url` and `api_key_ref`
/// travel together, and the key resolves only under the ref derived from this base URL.
public struct ProviderProfile: Sendable, Equatable {
    public let name: String
    public let baseURL: URL
    public let apiKeyRef: String?

    public init(name: String, baseURL: URL, apiKeyRef: String? = nil) {
        self.name = name
        self.baseURL = baseURL
        self.apiKeyRef = apiKeyRef
    }
}

/// What the Keychain holds under one ref: no item, an empty value (the measured
/// single-line trap), or the stored secret.
public enum StoredProviderKey: Sendable, Equatable {
    case missing
    case empty
    case value(String)
}

public enum ProviderRegistry {

    // MARK: - profiles

    /// The providers config path for one config home.
    public static func providersFileURL(inHome home: URL) -> URL {
        home.appendingPathComponent("providers.toml", isDirectory: false)
    }

    /// Load and validate one profile from `providers.toml` by file alone — no Keychain
    /// check (the `providers key` command is what creates the item on first run, so a
    /// resolve here would be circular; design §7 sketch, Astra delta round 4). Validation
    /// per §3.2: `base_url` present and http(s); `http://` only for loopback origins.
    public static func loadFromFile(name: String, inHome home: URL = SeatsConfig.homeDirectory) throws -> ProviderProfile {
        let url = providersFileURL(inHome: home)
        let tables = (try? SeatsConfig.providers(inHome: home)) ?? [:]
        guard let fields = tables["providers/\(name)"] else {
            throw ProviderRegistryError.unknownProfile(name, url.path)
        }
        let rawBase = (fields["base_url"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !rawBase.isEmpty else { throw ProviderRegistryError.missingBaseURL(name) }
        guard let components = URLComponents(string: rawBase),
              let scheme = components.scheme?.lowercased(),
              ["http", "https"].contains(scheme),
              let host = components.host, !host.isEmpty
        else {
            throw ProviderRegistryError.invalidBaseURL(name, rawBase)
        }
        var base = rawBase
        while base.hasSuffix("/") { base.removeLast() }
        guard let baseURL = URL(string: base) else { throw ProviderRegistryError.invalidBaseURL(name, rawBase) }
        let loweredHost = (baseURL.host ?? host).lowercased()
        let loopback = loweredHost == "localhost" || loweredHost == "127.0.0.1" || loweredHost == "::1"
        if scheme == "http", !loopback {
            throw ProviderRegistryError.insecureRemoteBaseURL(name, base)
        }
        let ref = (fields["api_key_ref"] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return ProviderProfile(name: name, baseURL: baseURL, apiKeyRef: ref.isEmpty ? nil : ref)
    }

    /// The origin-namespaced Keychain item name a profile's key must live under (§3.2):
    /// `tob.<host>:<port>/<profile>`, the port defaulting from the scheme (443/80). The
    /// resolver derives this exact name from the profile's `base_url`, so a profile can
    /// only ever use the key stored for its own origin.
    public static func originRef(baseURL: URL, profile: String) -> String {
        let host = (baseURL.host ?? "invalid").lowercased()
        let port = baseURL.port ?? (baseURL.scheme?.lowercased() == "https" ? 443 : 80)
        return "tob.\(host):\(port)/\(profile)"
    }

    /// The ref a profile's key must live under, refusing a declared `api_key_ref` that
    /// does not match the profile's own origin (§3.2) and a keyless profile (which
    /// resolves no key at all, §4) — the message names the line to add.
    public static func validatedKeyRef(_ profile: ProviderProfile) throws -> String {
        let expected = originRef(baseURL: profile.baseURL, profile: profile.name)
        guard let declared = profile.apiKeyRef, !declared.isEmpty else {
            throw ProviderRegistryError.keylessProfile(profile.name, expected)
        }
        guard declared == expected else {
            throw ProviderRegistryError.keyRefMismatch(profile.name, declared, expected)
        }
        return expected
    }

    // MARK: - Keychain (the secret never touches argv, env or a config file — TOB-4)

    /// Store `secret` as the profile's key under `ref`, reading nothing from argv: the
    /// secret is written to `security add-generic-password`'s STDIN, fed twice because
    /// the tool prompts for the password and then asks to retype it (a single line can
    /// leave it storing an EMPTY password — measured 2026-12-07), and the store is
    /// verified by reading it back because the tool exits 0 even when the prompts
    /// disagree. Returns the stored (trimmed) secret.
    @discardableResult
    public static func storeKey(
        ref: String,
        account: String,
        secret: String,
        securityExecutable: String? = nil
    ) throws -> String {
        let trimmed = secret.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ProviderRegistryError.emptyKeyInput }
        guard !trimmed.contains(where: { $0 == "\n" || $0 == "\r" }) else {
            throw ProviderRegistryError.multiLineKey
        }
        guard let security = securityExecutable ?? OmlxClient.resolveTool("security") else {
            throw ProviderRegistryError.securityToolMissing
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: security)
        // `-w` with NO value: the tool prompts for the password instead of taking it as
        // an argument — the secret never rides argv (F12).
        process.arguments = ["add-generic-password", "-U", "-s", ref, "-a", account, "-w"]
        let input = Pipe()
        process.standardInput = input
        do {
            try process.run()
        } catch {
            throw ProviderRegistryError.securityRunFailed
        }
        #if canImport(Darwin)
        // A child that exits early must surface as a short write, not SIGPIPE: write(2)
        // is used below because FileHandle.write raises an Objective-C exception on a
        // broken pipe.
        signal(SIGPIPE, SIG_IGN)
        #endif
        let payload = Data((trimmed + "\n" + trimmed + "\n").utf8)
        let wroteAll = writeExactly(to: input.fileHandleForWriting, payload)
        input.fileHandleForWriting.closeFile()
        guard wroteAll else { throw ProviderRegistryError.storeUnverified(ref) }
        process.waitUntilExit()
        // The read-back is the proof, not the exit code (measured above).
        let stored = try lookupKey(ref: ref, securityExecutable: security)
        guard case .value(let storedValue) = stored, storedValue == trimmed else {
            throw ProviderRegistryError.storeUnverified(ref)
        }
        return trimmed
    }

    /// Read the key stored under `ref` (`security find-generic-password -s <ref> -w`):
    /// `.missing` when no item (or nothing readable) is there, `.empty` for the measured
    /// empty-value trap, `.value` otherwise. The value is trimmed of the tool's trailing
    /// newline, as OmlxClient.keychainAPIKey already does.
    public static func lookupKey(ref: String, securityExecutable: String? = nil) throws -> StoredProviderKey {
        guard let security = securityExecutable ?? OmlxClient.resolveTool("security") else {
            throw ProviderRegistryError.securityToolMissing
        }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: security)
        process.arguments = ["find-generic-password", "-s", ref, "-w"]
        let out = Pipe()
        let err = Pipe()
        process.standardOutput = out
        process.standardError = err
        do {
            try process.run()
        } catch {
            throw ProviderRegistryError.securityRunFailed
        }
        process.waitUntilExit()
        // Drain the pipes first: they hold the output whatever the exit status.
        let text = String(data: out.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard process.terminationStatus == 0 else { return .missing }
        return trimmed.isEmpty ? .empty : .value(trimmed)
    }

    /// Write every byte of `payload` to `handle`, tolerating a broken pipe as a short
    /// write (the caller has already installed SIG_IGN for SIGPIPE).
    private static func writeExactly(to handle: FileHandle, _ payload: Data) -> Bool {
        let total = payload.count
        var offset = 0
        while offset < total {
            let written = payload.withUnsafeBytes { raw -> Int in
                guard let base = raw.baseAddress else { return 0 }
                return write(handle.fileDescriptor, base.advanced(by: offset), total - offset)
            }
            if written <= 0 { break }
            offset += written
        }
        return offset == total
    }

    // MARK: - masking (TOB-4: tob never prints a secret)

    /// The masked form of a key for output: `"(not set)"` for no key, a fixed-width mask
    /// that reveals nothing — not even the length — for short values, and the last four
    /// characters after a fixed mask for real keys (enough to tell which key was
    /// rejected, never enough to use it).
    public static func maskKey(_ key: String?) -> String {
        guard let key, !key.isEmpty else { return "(not set)" }
        let characters = Array(key)
        guard characters.count >= 8 else { return "••••••••" }
        return "••••" + String(characters.suffix(4))
    }
}

/// The outcome of the generic provider probe — safe to print: the 401 case carries the
/// MASKED key (or nil when the profile sent none) and never the response body.
public enum ProviderProbeOutcome: Sendable, Equatable {
    case ok(modelCount: Int)
    case unauthenticated(statusCode: Int, maskedKey: String?)
    case unexpectedStatus(statusCode: Int)
    case unreachable(String)
}

/// The provider probe of docs/DESIGN-provider-layer.md §6 (council F12, adopted): the
/// generic OpenAI-compatible `/models` probe WITHOUT double-prefix — `base_url` already
/// carries the version prefix (`http://127.0.0.1:8000/v1`), so appending `/v1/models`
/// would double-prefix; the oMLX-specific `/v1/models/status` is not the generic probe.
public enum ProviderProbe {

    /// `GET <base>/models` with the resolved key as a Bearer token. On a 401/403 the
    /// response body may echo the key (masked or not): the body is deliberately dropped
    /// and never parsed into output — only the status code and the masked key tob holds
    /// are reported (F12, TOB-4).
    public static func probe(
        profile: ProviderProfile,
        key: String?,
        session: URLSession? = nil
    ) async -> ProviderProbeOutcome {
        let url = OmlxClient.endpointURL(base: profile.baseURL, path: "/models")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if let key, !key.isEmpty {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        let active: URLSession
        if let session {
            active = session
        } else {
            let configuration = URLSessionConfiguration.ephemeral
            configuration.timeoutIntervalForRequest = 15
            configuration.timeoutIntervalForResource = 30
            active = URLSession(configuration: configuration)
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await active.data(for: request)
        } catch {
            return .unreachable(profile.baseURL.absoluteString)
        }
        guard let http = response as? HTTPURLResponse else {
            return .unreachable(profile.baseURL.absoluteString)
        }
        switch http.statusCode {
        case 200..<300:
            var count = 0
            if let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let models = object["data"] as? [Any] {
                count = models.count
            }
            return .ok(modelCount: count)
        case 401, 403:
            // The body is dropped on purpose: it may echo the key (F12).
            return .unauthenticated(statusCode: http.statusCode, maskedKey: key.map { ProviderRegistry.maskKey($0) })
        default:
            return .unexpectedStatus(statusCode: http.statusCode)
        }
    }

    /// The one line a `tob providers` command prints for an outcome. Failure lines name
    /// the profile, the origin and the next action (TOB-2); the auth-failure line carries
    /// the MASKED key only — the secret never reaches output (TOB-4, F12).
    public static func reportLine(outcome: ProviderProbeOutcome, profile: ProviderProfile) -> String {
        let origin = profile.baseURL.host ?? profile.baseURL.absoluteString
        switch outcome {
        case .ok(let count):
            return "ok: profile \(profile.name) at \(profile.baseURL.absoluteString) — \(count) models"
        case .unauthenticated(let code, let maskedKey):
            guard let maskedKey else {
                return "auth failed (\(code)): profile \(profile.name) at \(origin) requires a key and this profile declares none; check its [providers.\(profile.name)] table in providers.toml"
            }
            return "auth failed (\(code)): the key for profile \(profile.name) (\(maskedKey)) was rejected at \(origin); re-store it with: tob providers key \(profile.name)"
        case .unexpectedStatus(let code):
            return "unexpected status \(code) from \(profile.baseURL.absoluteString)/models for profile \(profile.name)"
        case .unreachable(let base):
            return "unreachable: \(base) for profile \(profile.name) (is the provider running?)"
        }
    }
}
