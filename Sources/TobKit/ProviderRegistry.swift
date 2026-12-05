import Foundation

/// The provider-registry slice 1 (REQ-core-50): read + validate
/// `~/.config/tob/providers.toml`, resolve profiles by explicit name, and
/// probe an endpoint per docs/DESIGN-provider-layer.md §6/§12 as amended by
/// the 2026-12-04 three-family council round:
/// - resolve is by explicit profile name only (no seat fallback, no built-in
///   silent default);
/// - `list` is read-only over the config file and never touches the Keychain;
/// - the probe carries a 5-second connect+read timeout, refuses cross-origin
///   redirects (a credential never reaches another origin), runs the `/health`
///   pre-probe only for the built-in `omlx` profile, sends no Authorization
///   header for a keyless profile, and treats "ok" as 2xx plus every profile
///   model id present in the `/models` response;
/// - a 401 body is never logged or printed;
/// - every failure is a plain message and a non-zero exit (TOB-6).
public enum ProviderRegistryError: Error, CustomStringConvertible {
    case missingFile(String)
    case unreadableFile(String)
    case invalidLine(Int, String)
    case invalidProfile(String, String)
    case unknownProfile(String, String)
    case missingKeyRef(String, String)

    public var description: String {
        switch self {
        case .missingFile(let p):
            return "providers: no providers.toml at \(p) — there is no built-in fallback; create the file first (see docs/DESIGN-provider-layer.md §3)"
        case .unreadableFile(let p):
            return "providers: cannot read \(p)"
        case .invalidLine(let n, let why):
            return "providers.toml:\(n): \(why)"
        case .invalidProfile(let name, let why):
            return "providers: profile \(name) is invalid: \(why)"
        case .unknownProfile(let name, let path):
            return "providers: no profile named \(name) in \(path)"
        case .missingKeyRef(let ref, let origin):
            return "providers: key ref \(ref) names no Keychain item (origin \(origin)) — store it with `tob providers key` when that ships, or create the item manually (TOB-6)"
        }
    }
}

/// One model row: `{ context_window, max_tokens }`.
public struct ProviderModel: Sendable, Equatable {
    public let contextWindow: Int
    public let maxTokens: Int

    public init(contextWindow: Int, maxTokens: Int) { self.contextWindow = contextWindow; self.maxTokens = maxTokens }
}

/// One provider profile (§3): name, base_url, optional api_key_ref, models.
public struct ProviderProfile: Sendable, Equatable {
    public let name: String
    public let baseURL: URL
    public let apiKeyRef: String?
    public let models: [String: ProviderModel]
    /// True for the built-in `omlx` profile — the only profile whose probe
    /// carries the `/health` server-root pre-probe (council 2026-12-04).
    public var isBuiltInOmlx: Bool { name == "omlx" }

    public init(name: String, baseURL: URL, apiKeyRef: String?, models: [String: ProviderModel]) {
        self.name = name; self.baseURL = baseURL; self.apiKeyRef = apiKeyRef; self.models = models
    }
}

/// The parsed registry: every profile in config order.
public struct ProviderRegistry: Sendable, Equatable {
    public let profiles: [ProviderProfile]
    public let sourcePath: String

    /// Known top-level and per-model keys (§3.2: unknown keys refuse loudly).
    static let knownProfileKeys: Set<String> = ["name", "base_url", "api_key_ref", "models"]
    static let knownModelKeys: Set<String> = ["context_window", "max_tokens"]

    /// Read + validate the providers.toml at `url`. A missing file is a loud
    /// refusal — there is no silent built-in fallback (council 2026-12-04).
    public static func load(url: URL) throws -> ProviderRegistry {
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw ProviderRegistryError.missingFile(url.path)
        }
        guard let content = try? String(contentsOf: url, encoding: .utf8) else {
            throw ProviderRegistryError.unreadableFile(url.path)
        }
        return try parse(content, sourcePath: url.path)
    }

    /// Default location: `~/.config/tob/providers.toml` (`TOB_CONFIG_HOME`
    /// overrides, same as the seats file).
    public static func defaultURL(env: [String: String]) -> URL {
        if let raw = env["TOB_CONFIG_HOME"], !raw.isEmpty {
            return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: true)
                .appendingPathComponent("providers.toml", isDirectory: false)
        }
        return URL(fileURLWithPath: NSString(string: "~/.config/tob").expandingTildeInPath, isDirectory: true)
            .appendingPathComponent("providers.toml", isDirectory: false)
    }

    /// Parse the TOML subset the schema needs: `[providers.<key>]` tables,
    /// model rows either as `[providers.<key>.models."<id>"]` subtables or as
    /// inline rows under the `[providers.<key>.models]` container
    /// (`"id" = { context_window = n, max_tokens = n }`), `key = value`
    /// scalars, `#` comments. Unknown keys, duplicate profiles, duplicate
    /// models and a `name` that disagrees with the table key all refuse
    /// (§3.2 + council 2026-12-04).
    static func parse(_ content: String, sourcePath: String) throws -> ProviderRegistry {
        var order: [String] = []
        var names: [String: String] = [:]
        var baseURLs: [String: String] = [:]
        var keyRefs: [String: String] = [:]
        var models: [String: [String: ProviderModel]] = [:]
        var currentProfile: String?
        var currentModel: String?
        var pendingModel: [String: Int] = [:]
        var declaredProfiles: Set<String> = []
        var declaredModels: Set<String> = []

        let lines = content.components(separatedBy: .newlines)
        func flushModel() throws {
            if let profile = currentProfile, let model = currentModel, !model.isEmpty {
                let cw = pendingModel["context_window"]
                let mt = pendingModel["max_tokens"]
                if cw == nil || mt == nil {
                    let missing = cw == nil ? (mt == nil ? "context_window, max_tokens" : "context_window") : "max_tokens"
                    throw ProviderRegistryError.invalidProfile(profile, "model \(model) is missing \(missing) (§3.1: both context_window and max_tokens are required)")
                }
                models[profile, default: [:]][model] = ProviderModel(contextWindow: cw!, maxTokens: mt!)
            }
            pendingModel = [:]
            currentModel = nil
        }

        for (index, rawLine) in lines.enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let lineNo = index + 1
            if line.hasPrefix("[") && line.hasSuffix("]") {
                try flushModel()
                let inner = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
                if inner.hasPrefix("providers.") {
                    let rest = String(inner.dropFirst("providers.".count))
                    if rest.hasSuffix("\"") && rest.contains(".models.\"") {
                        // [providers.<key>.models."<id>"]
                        guard let quoteRange = rest.range(of: ".models.\"") else {
                            throw ProviderRegistryError.invalidLine(lineNo, "malformed table header: \(line)")
                        }
                        let profileKey = String(rest[..<quoteRange.lowerBound])
                        var modelID = String(rest[quoteRange.upperBound...])
                        guard modelID.hasSuffix("\"") else {
                            throw ProviderRegistryError.invalidLine(lineNo, "malformed model table header: \(line)")
                        }
                        modelID = String(modelID.dropLast())
                        guard declaredModels.insert("\(profileKey)/\(modelID)").inserted else {
                            throw ProviderRegistryError.invalidProfile(profileKey, "duplicate model table for \(modelID) (TOB-6)")
                        }
                        currentProfile = profileKey
                        currentModel = modelID
                        if names[profileKey] == nil { order.append(profileKey); names[profileKey] = profileKey }
                    } else if rest.hasSuffix(".models") {
                        // Bare [providers.<key>.models] container: models follow as
                        // inline tables `"id" = { context_window = n, max_tokens = n }`.
                        let profileKey = String(rest.dropLast(".models".count))
                        guard !profileKey.isEmpty,
                              profileKey.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) else {
                            throw ProviderRegistryError.invalidLine(lineNo, "malformed table header: \(line)")
                        }
                        currentProfile = profileKey
                        currentModel = ""
                        if names[profileKey] == nil { order.append(profileKey); names[profileKey] = profileKey }
                    } else if rest.contains("\"") || !rest.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }) {
                        throw ProviderRegistryError.invalidLine(lineNo, "malformed table header: \(line)")
                    } else {
                        // [providers.<key>]
                        guard declaredProfiles.insert(rest).inserted else {
                            throw ProviderRegistryError.invalidProfile(rest, "duplicate profile (TOB-6)")
                        }
                        currentProfile = rest
                        currentModel = nil
                        if names[rest] == nil { order.append(rest); names[rest] = rest }
                    }
                } else {
                    throw ProviderRegistryError.invalidLine(lineNo, "unknown table \(inner) — only [providers.<key>] tables are defined (TOB-6)")
                }
                continue
            }
            guard let eq = line.firstIndex(of: "=") else {
                throw ProviderRegistryError.invalidLine(lineNo, "not a `key = value` line: \(line)")
            }
            let key = String(line[..<eq]).trimmingCharacters(in: .whitespaces)
            var value = String(line[line.index(after: eq)...]).trimmingCharacters(in: .whitespaces)
            // Strip inline comments outside quotes.
            if !value.hasPrefix("\""), let hash = value.firstIndex(of: "#") {
                value = String(value[..<hash]).trimmingCharacters(in: .whitespaces)
            }
            if value.hasPrefix("\"") {
                // Quoted value: find the closing quote, then drop any comment after it.
                if let close = value.dropFirst().firstIndex(of: "\"") {
                    let inner = String(value[value.index(after: value.startIndex)..<close])
                    value = inner
                }
            }
            if currentModel == "" {
                // Inline-table model row: "id" = { context_window = n, max_tokens = n }
                guard key.hasPrefix("\"") && key.hasSuffix("\"") else {
                    throw ProviderRegistryError.invalidLine(lineNo, "model id must be a quoted string under [providers.\(currentProfile ?? "").models], got \(key)")
                }
                let id = String(key.dropFirst().dropLast())
                guard value.hasPrefix("{") && value.hasSuffix("}") else {
                    throw ProviderRegistryError.invalidLine(lineNo, "model \(id) must be an inline table { context_window = n, max_tokens = n }")
                }
                var cw: Int?, mt: Int?
                var seenKeys: Set<String> = []
                for pair in value.dropFirst().dropLast().split(separator: ",") {
                    let kv = pair.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
                    guard kv.count == 2 else {
                        throw ProviderRegistryError.invalidLine(lineNo, "model \(id) has a malformed pair: \(pair)")
                    }
                    guard seenKeys.insert(kv[0]).inserted else {
                        throw ProviderRegistryError.invalidLine(lineNo, "model \(id) repeats key \(kv[0]) (TOB-6)")
                    }
                    guard let n = Int(kv[1]) else {
                        throw ProviderRegistryError.invalidLine(lineNo, "model \(id) key \(kv[0]) must be an integer, got \(kv[1])")
                    }
                    switch kv[0] {
                    case "context_window": cw = n
                    case "max_tokens": mt = n
                    default:
                        throw ProviderRegistryError.invalidLine(lineNo, "unknown model key \(kv[0]) in \(id) — known keys: context_window, max_tokens (TOB-6)")
                    }
                }
                if cw == nil || mt == nil {
                    throw ProviderRegistryError.invalidProfile(currentProfile ?? "", "model \(id) is missing \(cw == nil && mt == nil ? "context_window, max_tokens" : (cw == nil ? "context_window" : "max_tokens"))")
                }
                guard declaredModels.insert("\(currentProfile!)/\(id)").inserted else {
                    throw ProviderRegistryError.invalidProfile(currentProfile!, "duplicate model \(id) (TOB-6)")
                }
                models[currentProfile!, default: [:]][id] = ProviderModel(contextWindow: cw!, maxTokens: mt!)
            } else if let model = currentModel {
                guard key == "context_window" || key == "max_tokens" else {
                    throw ProviderRegistryError.invalidLine(lineNo, "unknown model key \(key) under [providers.\(currentProfile ?? "").models.\"\(model)\"] — known keys: context_window, max_tokens (TOB-6)")
                }
                guard let n = Int(value) else {
                    throw ProviderRegistryError.invalidLine(lineNo, "model key \(key) must be an integer, got \(value)")
                }
                pendingModel[key] = n
            } else if let profile = currentProfile {
                switch key {
                case "name":
                    let existing = names[profile]
                    if existing == nil { names[profile] = value }
                    else if existing != value {
                        throw ProviderRegistryError.invalidProfile(profile, "name field \(value) disagrees with the table key [providers.\(profile)] — one identity per profile (council 2026-12-04)")
                    }
                case "base_url":
                    baseURLs[profile] = value
                case "api_key_ref":
                    keyRefs[profile] = value
                case "models":
                    throw ProviderRegistryError.invalidLine(lineNo, "models must be the subtable [providers.<key>.models.\"<id>\"] or inline rows under the [providers.<key>.models] container, not an inline value")
                default:
                    throw ProviderRegistryError.invalidLine(lineNo, "unknown profile key \(key) under [providers.\(profile)] — known keys: name, base_url, api_key_ref, models (TOB-6)")
                }
            } else {
                throw ProviderRegistryError.invalidLine(lineNo, "top-level key \(key) outside any [providers.<key>] table (TOB-6)")
            }
        }
        try flushModel()

        var profiles: [ProviderProfile] = []
        var seen: Set<String> = []
        for key in order {
            guard !seen.contains(key) else {
                throw ProviderRegistryError.invalidProfile(key, "duplicate profile (TOB-6)")
            }
            seen.insert(key)
            guard let baseRaw = baseURLs[key] else {
                throw ProviderRegistryError.invalidProfile(key, "missing base_url (§3.1: every profile needs an endpoint)")
            }
            guard let base = URL(string: baseRaw), let scheme = base.scheme, scheme == "http" || scheme == "https" else {
                throw ProviderRegistryError.invalidProfile(key, "base_url must be an http(s) URL, got \(baseRaw)")
            }
            try Self.validateOrigin(base, profile: key)
            let profile = ProviderProfile(
                name: names[key] ?? key,
                baseURL: base,
                apiKeyRef: keyRefs[key],
                models: models[key] ?? [:]
            )
            profiles.append(profile)
        }
        return ProviderRegistry(profiles: profiles, sourcePath: sourcePath)
    }

    /// Origin rule (§3.2, adopted A1+F1): remote origins must be https;
    /// plain http only for loopback (127.0.0.1, localhost, ::1).
    static func validateOrigin(_ url: URL, profile: String) throws {
        guard let host = url.host else {
            throw ProviderRegistryError.invalidProfile(profile, "base_url has no host")
        }
        let loopback = host == "127.0.0.1" || host == "localhost" || host == "::1"
        if url.scheme == "http" && !loopback {
            throw ProviderRegistryError.invalidProfile(profile, "remote origin \(host) over plain http:// is refused — use https:// (loopback origins excepted; §3.2)")
        }
    }

    /// Resolve one profile by explicit name (§12: no seat fallback, no
    /// built-in default). `keyResolver` is injectable so tests never touch the
    /// real Keychain (grok, council 2026-12-04, blocking 3).
    public static func resolve(
        name: String,
        in registry: ProviderRegistry,
        keyResolver: (String) throws -> String = Self.defaultKeyResolver
    ) throws -> (profile: ProviderProfile, key: String?) {
        guard let profile = registry.profiles.first(where: { $0.name == name }) else {
            throw ProviderRegistryError.unknownProfile(name, registry.sourcePath)
        }
        guard let ref = profile.apiKeyRef else { return (profile, nil) }
        // The ref must be origin-namespaced for THIS profile's origin (§3.2).
        let expected = Self.originNamespace(baseURL: profile.baseURL, profile: profile.name)
        if ref != expected {
            throw ProviderRegistryError.invalidProfile(profile.name, "api_key_ref \(ref) is not origin-namespaced for this profile — expected \(expected) (§3.2)")
        }
        do {
            let key = try keyResolver(ref)
            return (profile, key)
        } catch {
            throw ProviderRegistryError.missingKeyRef(ref, expected)
        }
    }

    /// The origin namespace: `tob.<host>:<port>/<profile>` (§3.2). Loopback
    /// IPv6 hosts are bracketed so the ref stays parseable (grok, council
    /// 2026-12-04, blocking 4).
    public static func originNamespace(baseURL: URL, profile: String) -> String {
        let host = baseURL.host ?? ""
        let displayHost = host.contains(":") ? "[\(host)]" : host
        let port = baseURL.port ?? (baseURL.scheme == "https" ? 443 : 80)
        return "tob.\(displayHost):\(port)/\(profile)"
    }

    /// The real key resolver: Keychain via `security find-generic-password`.
    /// The key never touches argv or env; failures name the ref, never the key.
    public static func defaultKeyResolver(_ ref: String) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/security")
        process.arguments = ["find-generic-password", "-s", ref, "-w"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else {
            throw ProviderRegistryError.missingKeyRef(ref, ref)
        }
        let raw = String(data: data, encoding: .utf8) ?? ""
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ProviderRegistryError.missingKeyRef(ref, ref)
        }
        return trimmed
    }
}

// MARK: - probe (§6/§12 council rules)

/// The probe result: what `tob providers test` reports.
public struct ProviderProbeResult: Sendable, Equatable {
    public let ok: Bool
    public let summary: String
    public let modelAvailability: [String: Bool]
}

/// The probe engine: the generic `/models` probe with the council-pinned
/// rules — 5s timeout, cross-origin redirects refused, omlx-only `/health`
/// pre-probe, keyless sends no Authorization header, ok = 2xx + every model
/// id present, 401 body never printed.
public enum ProviderProbe {
    /// The pinned timeout (ComfyUI probe precedent, §12 council 2026-12-04).
    public static let timeoutSeconds: TimeInterval = 5

    /// Run the probe for `profile`. `key` is the resolved key (nil = keyless).
    /// `sessionConfiguration` is injectable for URLProtocol-fake tests.
    public static func run(
        profile: ProviderProfile,
        key: String?,
        sessionConfiguration: URLSessionConfiguration = .default
    ) async throws -> ProviderProbeResult {
        let delegate = RedirectGuard(origin: profile.baseURL)
        let session = URLSession(configuration: sessionConfiguration, delegate: delegate, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }

        // omlx-only pre-probe: GET /health on the server root (§6).
        if profile.isBuiltInOmlx {
            let root = Self.serverRoot(profile.baseURL)
            var health = URLRequest(url: root.appendingPathComponent("health"))
            health.timeoutInterval = timeoutSeconds
            if let key { health.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
            let (hData, hResp) = try await Self.body(of: health, session: session, profile: profile)
            let healthStatus = (hResp as? HTTPURLResponse)?.statusCode ?? 0
            guard (200...299).contains(healthStatus) else {
                return ProviderProbeResult(ok: false, summary: "oMLX /health pre-probe failed at \(root.absoluteString) (start it with: omlx start)", modelAvailability: [:])
            }
            _ = hData
        }

        // The generic probe: GET <base>/models (no double-prefix; §6 F12).
        var request = URLRequest(url: profile.baseURL.appendingPathComponent("models"))
        request.timeoutInterval = timeoutSeconds
        if let key {
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        // else: keyless — NO Authorization header at all (some keyless servers
        // reject an empty Bearer; glm53, council 2026-12-04).
        let (data, response) = try await Self.body(of: request, session: session, profile: profile)
        guard let http = response as? HTTPURLResponse else {
            return ProviderProbeResult(ok: false, summary: "providers: no HTTP response from \(profile.baseURL.absoluteString)", modelAvailability: [:])
        }
        if http.statusCode == 401 || http.statusCode == 403 {
            // The body may echo a masked key — never logged or printed (§6).
            return ProviderProbeResult(ok: false, summary: "providers: unauthenticated at \(profile.baseURL.absoluteString) (HTTP \(http.statusCode))", modelAvailability: [:])
        }
        if (300...399).contains(http.statusCode) {
            // The redirect guard passed nil: URLSession hands back the 3xx itself.
            // The credential was NOT replayed; say so plainly (corvid-agent review).
            return ProviderProbeResult(ok: false, summary: "providers: cross-origin redirect refused at \(profile.baseURL.absoluteString) (HTTP \(http.statusCode)) — a credential never reaches another origin (§3.3)", modelAvailability: [:])
        }
        guard (200...299).contains(http.statusCode) else {
            return ProviderProbeResult(ok: false, summary: "providers: unreachable at \(profile.baseURL.absoluteString) (HTTP \(http.statusCode))", modelAvailability: [:])
        }
        // Ok predicate: every profile model id present in the /models response.
        let listed = Self.modelIDs(in: data)
        var availability: [String: Bool] = [:]
        for id in profile.models.keys.sorted() { availability[id] = listed.contains(id) }
        let missing = availability.filter { !$0.value }.keys.sorted()
        if !missing.isEmpty {
            return ProviderProbeResult(ok: false, summary: "providers: reachable at \(profile.baseURL.absoluteString) but model(s) missing from /models: \(missing.joined(separator: ", "))", modelAvailability: availability)
        }
        return ProviderProbeResult(ok: true, summary: "providers: ok at \(profile.baseURL.absoluteString) — \(profile.models.count) model(s) available", modelAvailability: availability)
    }

    /// The server root of a base URL: scheme+host+port (for the omlx /health).
    static func serverRoot(_ base: URL) -> URL {
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false)!
        components.path = ""
        components.query = nil
        components.fragment = nil
        return components.url!
    }

    /// Extract model ids from a `/models` JSON body (OpenAI shape: data[].id;
    /// tolerate a bare array).
    static func modelIDs(in data: Data) -> Set<String> {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return [] }
        var ids: Set<String> = []
        if let dict = object as? [String: Any], let list = dict["data"] as? [[String: Any]] {
            for entry in list { if let id = entry["id"] as? String { ids.insert(id) } }
        } else if let list = object as? [[String: Any]] {
            for entry in list { if let id = entry["id"] as? String { ids.insert(id) } }
        }
        return ids
    }

    private static func body(of request: URLRequest, session: URLSession, profile: ProviderProfile) async throws -> (Data, URLResponse) {
        do {
            let (data, response) = try await session.data(for: request)
            return (data, response)
        } catch let error as RedirectGuardError {
            throw error
        } catch {
            throw ProviderProbeFailure(message: "providers: unreachable at \(profile.baseURL.absoluteString) — \(error.localizedDescription)")
        }
    }
}

/// A probe failure that is a plain message (TOB-6); never includes a 401 body.
public struct ProviderProbeFailure: Error, CustomStringConvertible {
    public let message: String
    public init(message: String) { self.message = message }
    public var description: String { message }
}

/// Refuses cross-origin redirects (grok, council 2026-12-04, blocking 4):
/// URLSession follows redirects by default and would replay the Bearer token
/// on the redirect target — a credential never reaches a host other than the
/// origin it was issued for (§3.3).
final class RedirectGuard: NSObject, URLSessionTaskDelegate {
    let origin: URL
    init(origin: URL) { self.origin = origin }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        guard let target = request.url else { completionHandler(nil); return }
        let sameOrigin = target.scheme == origin.scheme && target.host == origin.host && target.port == origin.port
        completionHandler(sameOrigin ? request : nil)
    }
}

enum RedirectGuardError: Error, CustomStringConvertible {
    case crossOriginRedirect(String)
    var description: String {
        switch self {
        case .crossOriginRedirect(let where_):
            return "providers: cross-origin redirect refused at \(where_) — a credential never reaches another origin (§3.3)"
        }
    }
}
