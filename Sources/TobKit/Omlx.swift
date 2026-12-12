import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - Errors

/// Errors thrown by the local oMLX server client.
public enum OmlxClientError: Error, CustomStringConvertible, @unchecked Sendable {
    /// The oMLX server could not be reached.
    case unreachable(String)
    /// The oMLX server answered with a non-2xx status code.
    case httpError(Int, String)

    public var description: String {
        switch self {
        case .unreachable(let url):
            return "oMLX is not reachable at \(url)"
        case .httpError(let code, let body):
            return "oMLX returned HTTP \(code): \(body)"
        }
    }
}

// MARK: - Response DTOs

/// Server-wide status from `GET /api/status`.
public struct OmlxServerStatus: Codable, @unchecked Sendable {
    public let status: String?
    public let version: String?
    public let uptimeSeconds: Double?
    public let modelsDiscovered: Int?
    public let modelsLoaded: Int?
    public let modelsLoading: Int?
    public let defaultModel: String?
    public let loadedModels: [String]?
    public let totalRequests: Int?
    public let activeRequests: Int?
    public let waitingRequests: Int?
    public let totalPromptTokens: Double?
    public let totalCompletionTokens: Double?
    public let totalCachedTokens: Double?
    public let cacheEfficiency: Double?
    public let avgPrefillTps: Double?
    public let avgGenerationTps: Double?
    public let modelMemoryUsed: Double?
    public let modelMemoryMax: Double?
    public let modelMemoryUsedFormatted: String?
    public let modelMemoryMaxFormatted: String?
    public let customKernels: [String: OmlxCustomKernel]?

    public struct OmlxCustomKernel: Codable {
        public let available: Bool?
        public let importError: String?

        public enum CodingKeys: String, CodingKey {
            case available
            case importError = "import_error"
        }
    }

    public enum CodingKeys: String, CodingKey {
        case status
        case version
        case uptimeSeconds = "uptime_seconds"
        case modelsDiscovered = "models_discovered"
        case modelsLoaded = "models_loaded"
        case modelsLoading = "models_loading"
        case defaultModel = "default_model"
        case loadedModels = "loaded_models"
        case totalRequests = "total_requests"
        case activeRequests = "active_requests"
        case waitingRequests = "waiting_requests"
        case totalPromptTokens = "total_prompt_tokens"
        case totalCompletionTokens = "total_completion_tokens"
        case totalCachedTokens = "total_cached_tokens"
        case cacheEfficiency = "cache_efficiency"
        case avgPrefillTps = "avg_prefill_tps"
        case avgGenerationTps = "avg_generation_tps"
        case modelMemoryUsed = "model_memory_used"
        case modelMemoryMax = "model_memory_max"
        case modelMemoryUsedFormatted = "model_memory_used_formatted"
        case modelMemoryMaxFormatted = "model_memory_max_formatted"
        case customKernels = "custom_kernels"
    }
}

/// One model entry from `GET /v1/models/status`.
public struct OmlxModelStatus: Codable, @unchecked Sendable {
    public let id: String?
    public let modelPath: String?
    public let loaded: Bool?
    public let isLoading: Bool?
    public let loadingStartedAt: Double?
    public let estimatedSize: Double?
    public let actualSize: Double?
    public let residentEstimatedSize: Double?
    public let pinned: Bool?
    public let engineType: String?
    public let modelType: String?
    public let configModelType: String?
    public let realtimeStt: Bool?
    public let realtimeVoice: Bool?
    public let modelContextLength: Double?
    public let isHelper: Bool?
    public let thinkingDefault: Bool?
    public let preserveThinkingDefault: Bool?
    public let reasoningEfforts: [String]?
    public let sourceType: String?
    public let sourceRepoId: String?
    public let sourcePath: String?
    public let lastAccess: Double?
    public let maxContextWindow: Double?
    public let reasoningLevels: [String]?
    public let isFavorite: Bool?
    public let isHidden: Bool?
    public let maxTokens: Double?

    public enum CodingKeys: String, CodingKey {
        case id
        case modelPath = "model_path"
        case loaded
        case isLoading = "is_loading"
        case loadingStartedAt = "loading_started_at"
        case estimatedSize = "estimated_size"
        case residentEstimatedSize = "resident_estimated_size"
        case actualSize = "actual_size"
        case pinned
        case engineType = "engine_type"
        case modelType = "model_type"
        case configModelType = "config_model_type"
        case realtimeStt = "realtime_stt"
        case realtimeVoice = "realtime_voice"
        case modelContextLength = "model_context_length"
        case isHelper
        case thinkingDefault = "thinking_default"
        case preserveThinkingDefault = "preserve_thinking_default"
        case reasoningEfforts
        case sourceType = "source_type"
        case sourceRepoId = "source_repo_id"
        case sourcePath = "source_path"
        case lastAccess = "last_access"
        case maxContextWindow = "max_context_window"
        case reasoningLevels = "reasoning_levels"
        case isFavorite = "is_favorite"
        case isHidden
        case maxTokens = "max_tokens"
    }
}

/// Model list / memory snapshot from `GET /v1/models/status`.
public struct OmlxModelsStatus: Codable, @unchecked Sendable {
    public let finalCeiling: Double?
    public let currentModelMemory: Double?
    public let modelCount: Int?
    public let loadedCount: Int?
    public let loadSecondsPerGbEstimate: Double?
    public let loadTimeObservations: Int?
    public let models: [OmlxModelStatus]?

    public enum CodingKeys: String, CodingKey {
        case finalCeiling = "final_ceiling"
        case currentModelMemory = "current_model_memory"
        case modelCount = "model_count"
        case loadedCount = "loaded_count"
        case loadSecondsPerGbEstimate = "load_seconds_per_gb_estimate"
        case loadTimeObservations = "load_time_observations"
        case models
    }
}

/// Token / speed totals from an oMLX usage response.
public struct OmlxUsageTotals: Codable, @unchecked Sendable {
    public let requests: Int?
    public let promptTokens: Double?
    public let completionTokens: Double?
    public let cachedTokens: Double?
    public let prefillSeconds: Double?
    public let generationSeconds: Double?
    public let requestSeconds: Double?
    public let timedRequests: Int?
    public let totalTokens: Double?
    public let cacheEfficiency: Double?
    public let generationTps: Double?
    public let prefillTps: Double?
    public let averageRequestSeconds: Double?

    public enum CodingKeys: String, CodingKey {
        case requests
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case cachedTokens = "cached_tokens"
        case prefillSeconds = "prefill_seconds"
        case generationSeconds = "generation_seconds"
        case requestSeconds = "request_seconds"
        case timedRequests = "timed_requests"
        case totalTokens = "total_tokens"
        case cacheEfficiency = "cache_efficiency"
        case generationTps = "generation_tps"
        case prefillTps = "prefill_tps"
        case averageRequestSeconds = "average_request_seconds"
    }
}

/// One model entry inside an oMLX usage response `models[]` array.
public struct OmlxUsageModel: Codable, @unchecked Sendable {
    public let modelId: String?
    public let requests: Int?
    public let promptTokens: Double?
    public let completionTokens: Double?
    public let cachedTokens: Double?
    public let prefillSeconds: Double?
    public let generationSeconds: Double?
    public let requestSeconds: Double?
    public let timedRequests: Int?
    public let totalTokens: Double?
    public let cacheEfficiency: Double?
    public let generationTps: Double?
    public let prefillTps: Double?
    public let averageRequestSeconds: Double?

    public enum CodingKeys: String, CodingKey {
        case modelId = "model_id"
        case requests
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case cachedTokens = "cached_tokens"
        case prefillSeconds = "prefill_seconds"
        case generationSeconds = "generation_seconds"
        case requestSeconds = "request_seconds"
        case timedRequests = "timed_requests"
        case totalTokens = "total_tokens"
        case cacheEfficiency = "cache_efficiency"
        case generationTps = "generation_tps"
        case prefillTps = "prefill_tps"
        case averageRequestSeconds = "average_request_seconds"
    }
}

/// Usage report from `GET /admin/api/usage?range=<r>`.
public struct OmlxUsage: Codable, @unchecked Sendable {
    public let range: String?
    public let start: String?
    public let end: String?
    public let timezone: String?
    public let retentionDays: Int?
    public let flushSeconds: Int?
    public let enabled: Bool?
    public let available: Bool?
    public let droppedRequests: Int?
    public let totals: OmlxUsageTotals?
    public let models: [OmlxUsageModel]?

    public enum CodingKeys: String, CodingKey {
        case range
        case start
        case end
        case timezone
        case retentionDays = "retention_days"
        case flushSeconds = "flush_seconds"
        case enabled
        case available
        case droppedRequests = "dropped_requests"
        case totals
        case models
    }
}

/// SSD cache bookkeeping: on-disk usage of `~/.omlx/cache` vs the configured max.
public struct OmlxCacheInfo: Codable, @unchecked Sendable {
    public let directory: String?
    public let usedBytes: Double?
    public let maxBytes: Double?
    public let usedGiB: Double?
    public let maxGiB: Double?

    public enum CodingKeys: String, CodingKey {
        case directory
        case usedBytes = "used_bytes"
        case maxBytes = "max_bytes"
        case usedGiB = "used_gib"
        case maxGiB = "max_gib"
    }
}

/// Whether the oMLX service is running under `brew services`.
public struct OmlxServiceState: Codable, @unchecked Sendable {
    public let name: String?
    public let installed: Bool?
    public let running: Bool?

    public enum CodingKeys: String, CodingKey {
        case name
        case installed
        case running
    }
}

/// The single combined JSON object printed by `tob omlx status --json`.
public struct OmlxStatusReport: Codable, @unchecked Sendable {
    public let server: OmlxServerStatus?
    public let models: OmlxModelsStatus?
    public let usage: OmlxUsage?
    public let cache: OmlxCacheInfo?
    public let service: OmlxServiceState?

    public init(
        server: OmlxServerStatus?,
        models: OmlxModelsStatus?,
        usage: OmlxUsage?,
        cache: OmlxCacheInfo?,
        service: OmlxServiceState?
    ) {
        self.server = server
        self.models = models
        self.usage = usage
        self.cache = cache
        self.service = service
    }

    public enum CodingKeys: String, CodingKey {
        case server
        case models
        case usage
        case cache
        case service
    }
}

// MARK: - Client

/// Talks to the local oMLX server (`http://127.0.0.1:8000` by default).
///
/// Transport selection: plain-`http` live clients use the raw-socket `RawHTTP`
/// GET (URLSession's first request in a process pays a ~20ms network-stack
/// init that dominated these small local GETs); https URLs, injected test
/// sessions, and anything needing URLSession semantics keep URLSession with
/// `liveConfiguration()`. The API key resolves through `resolveAPIKey()` (env,
/// then the `security` CLI — the keychain item's ACL does not permit
/// in-process reads) and is memoized per client so the probe overlaps the
/// other gathers instead of serializing ahead of them.
public actor OmlxClient {
    public let baseURL: URL
    public let apiKey: String?

    /// The transport. Tests inject a URLProtocol-faked session (no live server,
    /// no mock server process); live commands leave it nil and the client
    /// builds its own: a raw-socket GET for plain `http://` (skipping the
    /// process-wide URLSession init) and a lazily built URLSession for every
    /// other scheme or an injected session.
    private let session: URLSession?
    private var liveTransport: URLSession?

    /// When set, the API key is resolved lazily on first use instead of being
    /// handed in eagerly: the keychain probe then overlaps the transport
    /// warm-up and the local gathers instead of serializing ahead of them. The
    /// probe runs once per client and every request shares its result.
    private let keyResolver: (@Sendable () -> String?)?
    private var keyTask: Task<String?, Never>?
    /// Whether the throwaway warm-up request on this session already fired.
    private var warmStarted = false

    public init(baseURL: URL, apiKey: String?, session: URLSession? = nil) {
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.session = session
        self.keyResolver = nil
    }

    /// A client for live use that resolves the API key (env, then Keychain)
    /// lazily, off the request path, shared by every request.
    public init(baseURL: URL, resolvesKey: @escaping @Sendable () -> String?, session: URLSession? = nil) {
        self.baseURL = baseURL
        self.apiKey = nil
        self.session = session
        self.keyResolver = resolvesKey
    }

    /// The transport configuration for live commands: status GETs must never be
    /// served from cache or carry cookies, and dropping both trims the
    /// one-time URLSession init the first request pays. Timeouts stay at the
    /// platform default so a hung server behaves as it always did.
    public static func liveConfiguration() -> URLSessionConfiguration {
        var configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        return configuration
    }

    /// The key for this client's requests: the eagerly supplied one, or the
    /// memoized lazy resolution. Never resolves more than once.
    private func requestAPIKey() async -> String? {
        if let apiKey { return apiKey }
        guard let keyResolver else { return nil }
        if let keyTask { return await keyTask.value }
        let task = Task.detached(priority: .userInitiated, operation: keyResolver)
        keyTask = task
        return await task.value
    }

    /// The URLSession for transports that need one (injected session, https,
    /// or any non-`http` scheme), built once on first use.
    private func transport() -> URLSession {
        if let session { return session }
        if let liveTransport { return liveTransport }
        let built = URLSession(configuration: OmlxClient.liveConfiguration())
        liveTransport = built
        return built
    }

    /// Fire one throwaway request on the URLSession transport so its
    /// process-wide network-stack init overlaps the keychain probe. The result
    /// is discarded; a failure here changes nothing — the real fetches report
    /// errors honestly.
    private func warmTransportIfNeeded() {
        guard keyResolver != nil, session != nil || baseURL.scheme != "http", !warmStarted else { return }
        warmStarted = true
        let request = URLRequest(url: OmlxClient.endpointURL(base: baseURL, path: "/api/status"))
        transport().dataTask(with: request).resume()
    }

    /// The oMLX base URL: an explicit string (the `--url` flag) wins, then
    /// `$TOB_OMLX_URL` (tests pin it to a dead port so live probes fail fast),
    /// else `http://127.0.0.1:8000`.
    public static func baseURL(from string: String?) -> URL {
        if let explicit = normalizedBaseURL(string) { return explicit }
        if let env = normalizedBaseURL(ProcessInfo.processInfo.environment["TOB_OMLX_URL"]) { return env }
        return URL(string: "http://127.0.0.1:8000")!
    }

    private static func normalizedBaseURL(_ string: String?) -> URL? {
        guard let string = string?.trimmingCharacters(in: .whitespacesAndNewlines), !string.isEmpty else { return nil }
        var withScheme = string
        let lowered = withScheme.lowercased()
        if !lowered.hasPrefix("http://") && !lowered.hasPrefix("https://") {
            withScheme = "http://" + withScheme
        }
        var urlString = withScheme
        while urlString.hasSuffix("/") { urlString.removeLast() }
        return URL(string: urlString)
    }

    /// The oMLX API key: `$OMLX_API_KEY`, else the macOS Keychain item `omlx`.
    public static func resolveAPIKey() -> String? {
        if let fromEnvironment = ProcessInfo.processInfo.environment["OMLX_API_KEY"], !fromEnvironment.isEmpty {
            return fromEnvironment
        }
        return OmlxClient.keychainAPIKey()
    }

    /// Read the `omlx` API key from the macOS Keychain (`security find-generic-password -s omlx -w`).
    public static func keychainAPIKey() -> String? {
        guard let securityPath = OmlxClient.resolveTool("security") else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: securityPath)
        process.arguments = ["find-generic-password", "-s", "omlx", "-w"]
        let pipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = pipe
        process.standardError = errorPipe
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return nil
        }
        guard process.terminationStatus == 0 else { return nil }
        let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let trimmed = output.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Resolve an executable by scanning `$PATH`.
    public static func resolveTool(_ name: String) -> String? {
        guard let pathEnv = ProcessInfo.processInfo.environment["PATH"] else { return nil }
        for dir in pathEnv.components(separatedBy: ":") where !dir.isEmpty {
            let candidate = URL(fileURLWithPath: dir).appendingPathComponent(name).path
            if FileManager.default.isExecutableFile(atPath: candidate) { return candidate }
        }
        return nil
    }

    /// Build the absolute URL for an oMLX endpoint, e.g. `/api/status`.
    public static func endpointURL(base: URL, path: String, query: [String: String]? = nil) -> URL {
        var string = base.absoluteString
        while string.hasSuffix("/") { string.removeLast() }
        string += path
        if let query, !query.isEmpty {
            var components = URLComponents(string: string)
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            return components?.url ?? URL(string: string) ?? base
        }
        return URL(string: string) ?? base
    }

    /// `GET /api/status` — version, uptime, models, requests, token totals, cache, memory, kernels.
    public func fetchStatus() async throws -> OmlxServerStatus {
        let data = try await perform(path: "/api/status")
        return try await decode(OmlxServerStatus.self, data: data)
    }

    /// `GET /v1/models/status` — per-model loaded/size/context/effort/pinned state.
    public func fetchModels() async throws -> OmlxModelsStatus {
        let data = try await perform(path: "/v1/models/status")
        return try await decode(OmlxModelsStatus.self, data: data)
    }

    /// `GET /admin/api/usage?range=<r>` — totals and per-model token usage for a range.
    public func fetchUsage(range: String) async throws -> OmlxUsage {
        let data = try await perform(path: "/admin/api/usage", query: ["range": range])
        return try await decode(OmlxUsage.self, data: data)
    }

    /// Whether the oMLX service is currently started under `brew services`.
    ///
    /// On macOS this reads the same truth brew reports — the user LaunchAgents
    /// plist brew registers plus launchd's own job state — but answers in
    /// ~15ms where `brew services list` costs ~700ms of Ruby startup. Other
    /// platforms keep the original brew probe.
    ///
    /// `nonisolated`: the probe blocks a thread (subprocess, file reads) and
    /// touches no actor state; isolating it would stall the HTTP fetches
    /// queued on the same actor for its whole duration.
    public nonisolated func serviceState() async -> OmlxServiceState {
#if canImport(Darwin)
        let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let launchAgents = home.appendingPathComponent("Library/LaunchAgents", isDirectory: true)
        // Homebrew registers user services as a launchd plist: newer brew
        // labels it sh.brew.<name>, older releases homebrew.mxcl.<name>.
        for label in ["sh.brew.omlx", "homebrew.mxcl.omlx"] {
            let plist = launchAgents.appendingPathComponent("\(label).plist")
            guard FileManager.default.fileExists(atPath: plist.path) else { continue }
            // The plist exists: brew considers the service installed. A loaded
            // launchd job in state "running" is brew's "started".
            guard let launchctl = OmlxClient.resolveTool("launchctl") else {
                return OmlxServiceState(name: "omlx", installed: true, running: false)
            }
            let process = Process()
            process.executableURL = URL(fileURLWithPath: launchctl)
            process.arguments = ["print", "gui/\(getuid())/\(label)"]
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = Pipe()
            do {
                try process.run()
            } catch {
                return OmlxServiceState(name: "omlx", installed: true, running: false)
            }
            let output = (try? pipe.fileHandleForReading.readToEnd()).flatMap { String(data: $0, encoding: .utf8) } ?? ""
            process.waitUntilExit()
            let running = process.terminationStatus == 0
                && output.contains("state = running")
            return OmlxServiceState(name: "omlx", installed: true, running: running)
        }
        return OmlxServiceState(name: "omlx", installed: false, running: false)
#else
        let brew = OmlxClient.resolveTool("brew") ?? "/opt/homebrew/bin/brew"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: brew)
        process.arguments = ["services", "list"]
        let pipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = pipe
        process.standardError = errorPipe
        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return OmlxServiceState(name: "omlx", installed: false, running: false)
        }
        guard process.terminationStatus == 0 else { return OmlxServiceState(name: "omlx", installed: false, running: false) }
        let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let lines = output.split(separator: "\n").map { String($0) }
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            let parts = trimmed.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            if parts.count >= 2, parts[0] == "omlx" {
                let running = parts[1] == "started"
                return OmlxServiceState(name: "omlx", installed: true, running: running)
            }
        }
        return OmlxServiceState(name: "omlx", installed: false, running: false)
#endif
    }

    /// On-disk SSD cache size under `~/.omlx/cache` vs `cache.ssd_cache_max_size`.
    /// `nonisolated` for the same reason as `serviceState`: a blocking walk
    /// must not hold the actor away from the HTTP fetches.
    public nonisolated func cacheInfo() async -> OmlxCacheInfo {
        let home = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let cacheDir = home.appendingPathComponent(".omlx/cache", isDirectory: true)
        var usedBytes: Double = 0
        if FileManager.default.fileExists(atPath: cacheDir.path) {
            usedBytes = OmlxClient.sumFileBytes(at: cacheDir)
        }
        let maxBytes = OmlxClient.ssdCacheMaxBytes(home: home) ?? 0
        let usedGiB = usedBytes / 1073741824
        let maxGiB = maxBytes / 1073741824
        return OmlxCacheInfo(
            directory: cacheDir.path,
            usedBytes: usedBytes,
            maxBytes: maxBytes,
            usedGiB: usedGiB,
            maxGiB: maxGiB
        )
    }

    private static func sumFileBytes(at url: URL) -> Double {
        var total: Double = 0
        // One batched property fetch per directory (isDirectory + fileSize come
        // prefetched), instead of a fileExists stat plus a resourceValues call
        // per child — the cache holds thousands of entries and this runs on
        // every status report.
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey, .fileSizeKey]
        ) else { return 0 }
        for child in contents {
            let values = try? child.resourceValues(forKeys: [.isDirectoryKey, .fileSizeKey])
            if values?.isDirectory == true {
                total += OmlxClient.sumFileBytes(at: child)
            } else {
                total += Double(values?.fileSize ?? 0)
            }
        }
        return total
    }

    private static func ssdCacheMaxBytes(home: URL) -> Double? {
        let settingsURL = home.appendingPathComponent(".omlx/settings.json")
        guard let data = try? Data(contentsOf: settingsURL) else { return nil }
        guard let object = (try? JSONSerialization.jsonObject(with: data, options: [])) as? NSDictionary else { return nil }
        let cache = object["cache"] as? NSDictionary
        let raw = cache?["ssd_cache_max_size"] ?? cache?["ssd_cache_max"] as? NSNumber ?? cache?["ssd_cache_max_size"]
        return OmlxClient.byteCount(from: raw)
    }

    static func byteCount(from raw: Any?) -> Double? {
        if let number = raw as? NSNumber { return number.doubleValue }
        if let string = raw as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            let numberStart = trimmed.rangeOfCharacter(from: CharacterSet(charactersIn: "0123456789"))?.lowerBound ?? trimmed.startIndex
            let numberEnd = trimmed.rangeOfCharacter(from: CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"))?.lowerBound ?? trimmed.endIndex
            let numberPart = String(trimmed[numberStart..<numberEnd])
            if let value = Double(numberPart), !numberPart.isEmpty {
                let unit = String(trimmed[numberEnd..<trimmed.endIndex])
                let multiplier = OmlxClient.byteMultiplier(for: unit)
                if multiplier > 0 { return value * multiplier }
            }
        }
        return nil
    }

    static func byteMultiplier(for unit: String) -> Double {
        let upper = unit.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        switch upper {
        case "": return 1
        case "B": return 1
        case "KB", "KIB": return 1024
        case "MB", "MIB": return 1024 * 1024
        case "GB", "GIB": return 1024.0 * 1024 * 1024
        case "TB", "TIB": return 1024.0 * 1024 * 1024 * 1024
        default: return 0
        }
    }

    private func perform(path: String, query: [String: String]? = nil) async throws -> Data {
        warmTransportIfNeeded()
        let url = OmlxClient.endpointURL(base: baseURL, path: path, query: query)
        let apiKey = await requestAPIKey()
        if session == nil, url.scheme == "http" {
            // Plain HTTP to a local server: the raw-socket transport skips the
            // process-wide URLSession init that would dominate these GETs.
            // Connection-level failures map to the same unreachable error the
            // URLSession path reports; a non-2xx is a normal response below.
            var headers: [String: String] = [:]
            if let apiKey, !apiKey.isEmpty {
                headers["Authorization"] = "Bearer \(apiKey)"
            }
            let response: RawHTTP.Response
            do {
                response = try await Task.detached(priority: .userInitiated) {
                    try RawHTTP.get(url, headers: headers)
                }.value
            } catch {
                throw OmlxClientError.unreachable(baseURL.absoluteString)
            }
            guard (200..<300).contains(response.statusCode) else {
                let body = String(data: response.body, encoding: .utf8) ?? ""
                throw OmlxClientError.httpError(response.statusCode, body)
            }
            return response.body
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        if let apiKey, !apiKey.isEmpty {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }
        let (data, resp) = try await Self.dataTask(session: transport(), request: request, base: baseURL)
        guard let http = resp as? HTTPURLResponse else {
            throw OmlxClientError.unreachable(baseURL.absoluteString)
        }
        guard (200..<300).contains(http.statusCode) else {
            let body = String(data: data, encoding: .utf8) ?? ""
            throw OmlxClientError.httpError(http.statusCode, body)
        }
        return data
    }

    private static func dataTask(session: URLSession, request: URLRequest, base: URL) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw OmlxClientError.unreachable(base.absoluteString)
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, data: Data) async throws -> T {
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }
}

// MARK: - Formatting helpers

/// Thousands-separated token count (e.g. `3885530` -> `"3,885,530"`).
public func formatTokenCount(_ value: Double?) -> String {
    guard let value, value >= 0 else { return "0" }
    let rounded = Int(value.rounded(.toNearestOrAwayFromZero))
    let digits = "\(rounded)"
    var result = ""
    var count = 0
    for char in digits.reversed() {
        result.append(char)
        count += 1
        if count % 3 == 0 && count < digits.count {
            result.append(",")
        }
    }
    return String(result.reversed())
}

/// Size in GiB, two decimals (e.g. `345548876485` bytes -> `"321.82"`).
public func formatGiB(_ bytes: Double?) -> String {
    guard let bytes, bytes > 0 else { return "0.00" }
    return String(format: "%.2f", bytes / 1073741824)
}

/// Human uptime from seconds (e.g. `3122.8` -> `"52m 03s"`).
public func formatUptime(_ seconds: Double?) -> String {
    guard let seconds, seconds > 0 else { return "0s" }
    let total = Int(seconds.rounded(.toNearestOrAwayFromZero))
    let hours = total / 3600
    let minutes = (total % 3600) / 60
    let secs = total % 60
    if hours > 0 { return "\(hours)h \(minutes)m" }
    if minutes > 0 { return "\(minutes)m \(String(format: "%02d", secs))s" }
    return seconds < 10 ? "0\(secs)s" : "\(secs)s"
}

/// Text bar for memory / cache usage: `█` filled, `░` empty, `width` cells.
public func textBar(used: Double, maximum: Double, width: Int = 30) -> String {
    guard maximum > 0 else { return String(repeating: "░", count: width) }
    let fraction = min(max(0, used / maximum), 1)
    let filled = Int((fraction * Double(width)).rounded(.toNearestOrAwayFromZero))
    let clamped = min(max(filled, 0), width)
    let bar = String(repeating: "█", count: clamped) + String(repeating: "░", count: max(0, width - clamped))
    return bar
}

/// Cache efficiency as a percentage string (fraction or percent input).
public func formatPercent(_ fraction: Double?) -> String {
    guard let fraction, fraction >= 0 else { return "0.00%" }
    return String(format: "%.2f", fraction * 100) + "%"
}

/// Token speed (tok/s) formatted to two decimals.
public func formatTps(_ value: Double?) -> String {
    guard let value, value >= 0 else { return "0.00" }
    return String(format: "%.2f", value)
}

/// Valid oMLX usage ranges: today (default), yesterday, 7d, 30d, 90d, month.
public func isValidUsageRange(_ range: String) -> Bool {
    let normalized = range.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return ["today", "yesterday", "7d", "30d", "90d", "month"].contains(normalized)
}

/// Normalize a usage range, defaulting to `today`.
public func normalizeUsageRange(_ range: String?) -> String {
    let normalized = (range ?? "today").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    return isValidUsageRange(normalized) ? normalized : "today"
}
