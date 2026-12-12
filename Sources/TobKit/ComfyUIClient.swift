import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

// MARK: - Client

/// Talks to the local ComfyUI server (`http://127.0.0.1:8188` by default).
public actor ComfyUIClient {
    public let baseURL: URL

    /// The local ComfyUI URL every command assumes when `--server` is not given.
    public static let defaultBaseURL = "http://127.0.0.1:8188"

    /// Boundary for the multipart upload body.
    public static let multipartBoundary = "tobBoundary"

    private let session: URLSession

    public init(baseURL: URL, session: URLSession = URLSession(configuration: URLSessionConfiguration.default)) {
        self.baseURL = baseURL
        self.session = session
    }

    /// The ComfyUI base URL: `http://127.0.0.1:8188` unless overridden.
    public static func baseURL(from string: String?) -> URL {
        baseURLOrNil(from: string) ?? URL(string: defaultBaseURL)!
    }

    /// The ComfyUI base URL for one `--server` input, or nil when the input yields no valid URL
    /// after the `http(s)://` prefix handling: an unparseable server is a usage error, never a
    /// silent fallback to the default base URL. An absent input resolves to the default.
    public static func baseURLOrNil(from string: String?) -> URL? {
        guard let trimmedInput = string else { return URL(string: defaultBaseURL) }
        let trimmed = trimmedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        // An input that is empty after trimming yields no URL, so it is a usage error rather than a
        // silent fallback to the default.
        guard !trimmed.isEmpty else { return nil }
        var withScheme = trimmed
        let lowered = withScheme.lowercased()
        if !lowered.hasPrefix("http://") && !lowered.hasPrefix("https://") {
            withScheme = "http://" + withScheme
        }
        var urlString = withScheme
        while urlString.hasSuffix("/") { urlString.removeLast() }
        return URL(string: urlString)
    }

    /// The one-line message for a local ComfyUI server that is not running (TOB-6).
    public static func unavailableMessage(baseURL: URL) -> String {
        return "ComfyUI isn't running at \(ComfyUIClient.baseURLString(base: baseURL)); start it in the comfyui terminal"
    }

    public enum ComfyUIClientError: Error, CustomStringConvertible, @unchecked Sendable {
        /// The ComfyUI server could not be reached.
        case unreachable(String)
        /// The ComfyUI server answered with a non-2xx status code.
        case httpError(Int, String)
        /// The job did not finish within the wait budget; the stop note says what happened to
        /// the job's stop attempt (nil when no stop was attempted).
        case timedOut(String, String?)
        /// The wait ended because the caller's stop predicate flipped; the stop note says what
        /// happened to the stop attempt.
        case cancelled(String, String?)

        public var description: String {
            switch self {
            case .unreachable(let url):
                return "ComfyUI is not reachable at \(url)"
            case .httpError(let code, let body):
                return "ComfyUI returned HTTP \(code): \(body)"
            case .timedOut(let promptId, let note):
                return "ComfyUI job \(promptId) timed out" + (note.map { "; \($0)" } ?? "")
            case .cancelled(let promptId, let note):
                return "ComfyUI job \(promptId) was cancelled" + (note.map { "; \($0)" } ?? "")
            }
        }
    }

    /// The reply of `POST /upload/image`.
    public struct ComfyUIImageUpload: Decodable, @unchecked Sendable {
        public let name: String
        public let subfolder: String
        public let type: String

        public init(name: String, subfolder: String, type: String) {
            self.name = name
            self.subfolder = subfolder
            self.type = type
        }
    }

    /// The reply of `POST /prompt`.
    public struct ComfyUIImageQueueResult: Decodable, @unchecked Sendable {
        public let promptId: String?
        public let number: Int?
        public let nodeErrors: [String: ComfyUIWorkflowNodeError]?

        public enum CodingKeys: String, CodingKey {
            case promptId = "prompt_id"
            case number
            case nodeErrors = "node_errors"
        }

        public init(promptId: String?, number: Int?, nodeErrors: [String: ComfyUIWorkflowNodeError]? = nil) {
            self.promptId = promptId
            self.number = number
            self.nodeErrors = nodeErrors
        }
    }

    /// One node error reported by `POST /prompt`.
    public struct ComfyUIWorkflowNodeError: Decodable, @unchecked Sendable {
        public let classType: String?
        public let errors: [ComfyUIWorkflowNodeError.ComfyUIValidationError]?

        public struct ComfyUIValidationError: Decodable, @unchecked Sendable {
            public let type: String?
            public let message: String?
            public let details: String?

            public enum CodingKeys: String, CodingKey {
                case type
                case message
                case details
            }

            public init(type: String? = nil, message: String? = nil, details: String? = nil) {
                self.type = type
                self.message = message
                self.details = details
            }
        }

        public enum CodingKeys: String, CodingKey {
            case classType = "class_type"
            case errors
        }

        public init(classType: String? = nil, errors: [ComfyUIWorkflowNodeError.ComfyUIValidationError]? = nil) {
            self.classType = classType
            self.errors = errors
        }
    }

    /// `GET /system_stats` — health probe for the local ComfyUI server.
    public func systemStats() async throws -> Data {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/system_stats"))
        request.httpMethod = "GET"
        // Fail fast on an unreachable host instead of waiting the default timeout.
        request.timeoutInterval = 5
        let (data, response) = try await perform(path: "/system_stats", method: "GET", request: request)
        try Self.validate(response: response, data: data, base: baseURL)
        return data
    }

    /// `GET /system_stats` — health probe, decoded into the version and devices.
    public func fetchSystemStats() async throws -> ComfyUISystemStats {
        let data = try await systemStats()
        return try await Self.decode(ComfyUISystemStats.self, data: data)
    }

    /// `POST /upload/image` — upload an image into the `tob` input subfolder.
    public func uploadImage(fileData: Data, fileName: String, mimeType: String, subfolder: String) async throws -> ComfyUIImageUpload {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/upload/image"))
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(ComfyUIClient.multipartBoundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = comfyMultipartFormData(boundary: ComfyUIClient.multipartBoundary, fileName: fileName, mimeType: mimeType, fileData: fileData, fields: ["type": "input", "subfolder": subfolder, "overwrite": "true"])
        let (data, response) = try await perform(path: "/upload/image", method: "POST", request: request)
        try Self.validate(response: response, data: data, base: baseURL)
        let decoded = try Self.decode(ComfyUIImageUpload.self, data: data)
        return decoded
    }

    /// `POST /prompt` — queue the patched image-to-3D workflow.
    public func queuePrompt(workflow: [String: ComfyUIWorkflowNode], clientId: String) async throws -> ComfyUIImageQueueResult {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/prompt"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var promptNode: [String: Any] = [:]
        for (id, node) in workflow {
            var inputs: [String: Any] = [:]
            for (key, value) in node.inputs { inputs[key] = value }
            promptNode[id] = ["class_type": node.classType, "inputs": inputs]
        }
        var payload: [String: Any] = ["prompt": promptNode, "client_id": clientId]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
        let (data, response) = try await perform(path: "/prompt", method: "POST", request: request)
        // An HTTP 400 reply carries the workflow's `node_errors`; decode them instead of failing
        // with a bare httpError before the reply body can be read. A body that is not a
        // ComfyUIImageQueueResult falls through to the normal validation, which reports the HTTP
        // error itself.
        if let http = response as? HTTPURLResponse, http.statusCode == 400 {
            if let result = try? Self.decode(ComfyUIImageQueueResult.self, data: data) {
                return result
            }
        }
        try Self.validate(response: response, data: data, base: baseURL)
        return try Self.decode(ComfyUIImageQueueResult.self, data: data)
    }

    /// `GET /history/<prompt_id>` — poll the job status.
    public func fetchHistory(promptId: String) async throws -> ComfyUIHistoryResponse {
        let (data, response) = try await perform(path: "/history/\(promptId)", method: "GET")
        try Self.validate(response: response, data: data, base: baseURL)
        return try Self.decode(ComfyUIHistoryResponse.self, data: data)
    }

    /// `POST /api/jobs/{prompt_id}/cancel` (ComfyUI v0.46+) — stop the named job and nothing
    /// else.
    ///
    /// The stop is addressed strictly to `promptId`: the server matches the job by prompt id,
    /// so no request in this path can name or remove another client's job. The endpoint is
    /// state-agnostic and idempotent: running jobs are interrupted, pending jobs dequeued, and
    /// finished or unknown ids are a no-op, replying `{"cancelled": bool}`.
    ///
    /// When the endpoint answers HTTP 404 (a server without it), the client falls back to a
    /// `GET /queue` snapshot: if the job is the running one, a targeted `POST /interrupt` whose
    /// body carries the prompt id; if it is only pending, no request is sent and the report
    /// carries a plain left-pending notice (an index delete could race the queue and hit a
    /// foreign job, so it is never used). The global interrupt form (no prompt id in the body)
    /// is never sent.
    ///
    /// Transport failures (unreachable, non-2xx other than the 404 fallback trigger) throw; the
    /// caller treats the stop as best-effort and folds the failure into its own plain line.
    public func stopPrompt(promptId: String, clientId: String) async throws -> ComfyUIStopReport {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/api/jobs/\(promptId)/cancel"))
        request.httpMethod = "POST"
        let (data, response) = try await perform(path: "/api/jobs/\(promptId)/cancel", method: "POST", request: request)
        guard let http = response as? HTTPURLResponse else {
            throw ComfyUIClientError.unreachable(baseURL.absoluteString)
        }
        if http.statusCode == 404 {
            // A server without the jobs API: fall back, addressed to this prompt id only.
            return try await fallbackStop(promptId: promptId, clientId: clientId)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ComfyUIClientError.httpError(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        let reply = try? Self.decode(ComfyUIStopReply.self, data: data)
        return ComfyUIStopReport(cancelled: reply?.cancelled ?? false)
    }

    /// The `GET /queue` fallback for servers without `/api/jobs`: a targeted interrupt for the
    /// running own job, a plain notice for a pending one, and a no-op when the job is gone.
    private func fallbackStop(promptId: String, clientId: String) async throws -> ComfyUIStopReport {
        let (data, response) = try await perform(path: "/queue", method: "GET")
        try Self.validate(response: response, data: data, base: baseURL)
        let queue = try Self.decode(ComfyUIQueueInfo.self, data: data)
        if queue.queueRunning.contains(where: { $0.promptId == promptId }) {
            // Targeted interrupt: the body carries this prompt id, so the server interrupts
            // only this job. A body without a prompt id would be a global interrupt — never sent.
            var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/interrupt"))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["prompt_id": promptId], options: [])
            let (interruptData, interruptResponse) = try await perform(path: "/interrupt", method: "POST", request: request)
            try Self.validate(response: interruptResponse, data: interruptData, base: baseURL)
            return ComfyUIStopReport(cancelled: true)
        }
        if queue.queuePending.contains(where: { $0.promptId == promptId }) {
            // Only pending: nothing is sent. Deleting by index could race the queue and remove a
            // foreign job, so the pending job is left in place with a plain notice.
            return ComfyUIStopReport(
                cancelled: false,
                note: "\(promptId) is still pending in the ComfyUI queue and was left in place; cancel it in ComfyUI if you do not want it"
            )
        }
        return ComfyUIStopReport(cancelled: false)
    }

    /// Attempt to stop the command's own job and describe the outcome in one plain phrase for
    /// the caller's line. The stop is best-effort: a failure here is folded into the phrase and
    /// must never mask the timeout or the cancellation.
    public func stopOutcomeNote(for promptId: String, clientId: String) async -> String {
        do {
            let report = try await stopPrompt(promptId: promptId, clientId: clientId)
            if report.cancelled {
                return "ComfyUI job \(promptId) stopped"
            }
            if let note = report.note {
                // The note already names the job (e.g. the left-pending notice).
                return note
            }
            return "ComfyUI job \(promptId) no longer in the queue"
        } catch {
            return "stopping ComfyUI job \(promptId) failed (\(error)) — the job may still be running; cancel it in the ComfyUI UI"
        }
    }

    /// Poll `GET /history/<promptId>` every 2 s until the job is done, bounded by `timeoutSeconds`.
    ///
    /// Returns the final history entry; throws `ComfyUIClientError.timedOut` when the budget is
    /// exhausted (after a best-effort stop of the own job) and `ComfyUIClientError.cancelled`
    /// when `shouldStop` flips (after the stop attempt), and tolerates a few consecutive
    /// unreadable polls before giving up. A job that composes normally sends no stop request.
    ///
    /// - `clientId`: used only for the stop call, so the stop keeps its prompt-scoped contract.
    /// - `shouldStop`: called once per poll iteration; when it returns true the wait stops the
    ///   own job and throws the cancelled error.
    /// - `onProgress`: called with the elapsed seconds once per progress interval (30 s) while
    ///   the job is still running, so callers can print their own progress line.
    public func waitForPrompt(
        promptId: String,
        timeoutSeconds: Int,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        clientId: String = "tob",
        shouldStop: (@Sendable () -> Bool)? = nil
    ) async throws -> ComfyUIHistoryEntry {
        let deadline = Date().addingTimeInterval(TimeInterval(timeoutSeconds))
        let startedAt = Date()
        var lastProgressAt: Double = 0
        var entry: ComfyUIHistoryEntry?
        var state = ComfyUIHistoryState.notDone
        var consecutiveFailures = 0
        while state == .notDone {
            // A cancel ends the wait after stopping the command's own job.
            if let shouldStop, shouldStop() {
                let note = await stopOutcomeNote(for: promptId, clientId: clientId)
                throw ComfyUIClientError.cancelled(promptId, note)
            }
            var history: ComfyUIHistoryResponse?
            do {
                history = try await fetchHistory(promptId: promptId)
                consecutiveFailures = 0
            } catch {
                consecutiveFailures += 1
                // Re-throw the real failure so the wait can tell a timeout, an unreachable server
                // and an HTTP error apart instead of collapsing every poll failure into a timeout.
                let failure: ComfyUIClientError = (error as? ComfyUIClientError) ?? ComfyUIClientError.timedOut(promptId, nil)
                if consecutiveFailures >= 5 || Date() >= deadline {
                    throw failure
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }
            entry = comfyHistoryEntry(forPromptId: promptId, in: history ?? [:])
            state = comfyHistoryState(for: entry)
            if state == .notDone {
                let now = Date()
                let elapsed = now.timeIntervalSince(startedAt)
                if elapsed - lastProgressAt >= 30 {
                    onProgress?(elapsed)
                    lastProgressAt = elapsed
                }
                if now >= deadline {
                    let note = await stopOutcomeNote(for: promptId, clientId: clientId)
                    throw ComfyUIClientError.timedOut(promptId, note)
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
        guard let entry else { throw ComfyUIClientError.timedOut(promptId, nil) }
        return entry
    }

    /// `GET /view?filename=…&subfolder=…&type=output` — download the saved model.
    public func downloadOutput(filename: String, subfolder: String, type: String) async throws -> Data {
        let (data, response) = try await perform(path: "/view", method: "GET", query: [
            "filename": filename,
            "subfolder": subfolder,
            "type": type,
        ])
        try Self.validate(response: response, data: data, base: baseURL)
        return data
    }

    // MARK: - Internals

    public static func baseURLString(base: URL) -> String {
        var string = base.absoluteString
        while string.hasSuffix("/") { string.removeLast() }
        return string
    }

    public static func endpointURL(base: URL, path: String, query: [String: String]? = nil) -> URL {
        var string = ComfyUIClient.baseURLString(base: base)
        string += path
        if let query, !query.isEmpty {
            var components = URLComponents(string: string)
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            return components?.url ?? URL(string: string) ?? base
        }
        return URL(string: string) ?? base
    }

    private func perform(path: String, method: String, query: [String: String]? = nil, request: URLRequest? = nil) async throws -> (Data, URLResponse) {
        let url: URL = request?.url ?? ComfyUIClient.endpointURL(base: baseURL, path: path, query: query)
        var finalRequest: URLRequest
        if let request {
            finalRequest = request
        } else {
            finalRequest = URLRequest(url: url)
        }
        finalRequest.httpMethod = method
        let (data, response) = try await Self.dataTask(session: session, request: finalRequest, base: baseURL)
        return (data, response)
    }

    private static func dataTask(session: URLSession, request: URLRequest, base: URL) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw ComfyUIClientError.unreachable(base.absoluteString)
        }
    }

    private static func validate(response: URLResponse, data: Data, base: URL) throws {
        guard let http = response as? HTTPURLResponse else {
            throw ComfyUIClientError.unreachable(base.absoluteString)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ComfyUIClientError.httpError(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, data: Data) throws -> T {
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }
}
