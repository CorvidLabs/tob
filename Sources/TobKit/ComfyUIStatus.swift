import Foundation

// MARK: - System stats and status

/// One device of a local ComfyUI server, from `GET /system_stats`.
public struct ComfyUIDevice: Decodable, @unchecked Sendable {
    public let name: String?
    public let type: String?
    public let vramBytes: Double?

    public init(name: String? = nil, type: String? = nil, vramBytes: Double? = nil) {
        self.name = name
        self.type = type
        self.vramBytes = vramBytes
    }

    public enum CodingKeys: String, CodingKey {
        case name
        case type
        case vramBytes = "vram"
    }
}

/// The local ComfyUI server's `GET /system_stats` reply: the version and the devices.
public struct ComfyUISystemStats: Decodable, @unchecked Sendable {
    public let version: String?
    public let devices: [ComfyUIDevice]?

    public init(version: String? = nil, devices: [ComfyUIDevice]? = nil) {
        self.version = version
        self.devices = devices
    }

    public enum CodingKeys: String, CodingKey {
        case version
        case devices
        case system
    }

    public enum SystemCodingKeys: String, CodingKey {
        case version = "comfyui_version"
        case legacyVersion = "ComfyUI Version"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // The version lives in the nested `system` object under ComfyUI's live key
        // `"comfyui_version"`; fall back to the legacy `"ComfyUI Version"` key. `devices` is
        // the list of per-device entries.
        if let systemContainer = try? container.nestedContainer(keyedBy: ComfyUISystemStats.SystemCodingKeys.self, forKey: .system) {
            version = (try? systemContainer.decodeIfPresent(String.self, forKey: .version))
                ?? (try? systemContainer.decodeIfPresent(String.self, forKey: .legacyVersion))
        } else {
            version = nil
        }
        devices = try container.decodeIfPresent([ComfyUIDevice].self, forKey: .devices) ?? []
    }
}

/// The `tob image status --json` payload for the local ComfyUI server: up or down, with the
/// version and the first device when up.
public struct ComfyUIStatusReport: Codable, Equatable, @unchecked Sendable {
    public let server: String
    public let up: Bool
    public let version: String?
    public let device: String?

    public init(server: String, up: Bool, version: String? = nil, device: String? = nil) {
        self.server = server
        self.up = up
        self.version = version
        self.device = device
    }

    public enum CodingKeys: String, CodingKey {
        case server
        case up
        case version
        case device
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        server = try container.decode(String.self, forKey: .server)
        up = try container.decode(Bool.self, forKey: .up)
        version = try container.decodeIfPresent(String.self, forKey: .version)
        device = try container.decodeIfPresent(String.self, forKey: .device)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(server, forKey: .server)
        try container.encode(up, forKey: .up)
        if let version {
            try container.encode(version, forKey: .version)
        } else {
            try container.encodeNil(forKey: .version)
        }
        if let device {
            try container.encode(device, forKey: .device)
        } else {
            try container.encodeNil(forKey: .device)
        }
    }

    /// Encode as one compact, sorted-key JSON object: stable byte-for-byte across runs.
    public static func encode(_ report: ComfyUIStatusReport) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(report)
    }

    /// The status report for one local ComfyUI server: up (with version and first device) or down.
    public static func comfyStatusReport(baseURL: URL, stats: ComfyUISystemStats?) -> ComfyUIStatusReport {
        let server = ComfyUIClient.baseURLString(base: baseURL)
        guard let stats else {
            return ComfyUIStatusReport(server: server, up: false, version: nil, device: nil)
        }
        let device = stats.devices?.first.flatMap { $0.name }
        return ComfyUIStatusReport(server: server, up: true, version: stats.version, device: device)
    }
}

// MARK: - Queue and stop

/// One entry of a `GET /queue` array (`queue_running` / `queue_pending`): an array whose second
/// element (index 1) is the prompt id. Only that field is read; the rest of the entry is
/// ignored, so a shape change elsewhere in the entry does not break the stop path.
public struct ComfyUIQueueEntry: Decodable, @unchecked Sendable {
    /// The prompt id of the queued job, or nil when the entry is not shaped as expected.
    public let promptId: String?

    public init(promptId: String? = nil) {
        self.promptId = promptId
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        _ = try? container.decodeIfPresent(Int.self)
        promptId = try? container.decodeIfPresent(String.self)
    }
}

/// The reply of `GET /queue`: the running and the pending entries.
public struct ComfyUIQueueInfo: Decodable, @unchecked Sendable {
    public let queueRunning: [ComfyUIQueueEntry]
    public let queuePending: [ComfyUIQueueEntry]

    public init(queueRunning: [ComfyUIQueueEntry] = [], queuePending: [ComfyUIQueueEntry] = []) {
        self.queueRunning = queueRunning
        self.queuePending = queuePending
    }

    public enum CodingKeys: String, CodingKey {
        case queueRunning = "queue_running"
        case queuePending = "queue_pending"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        queueRunning = try container.decodeIfPresent([ComfyUIQueueEntry].self, forKey: .queueRunning) ?? []
        queuePending = try container.decodeIfPresent([ComfyUIQueueEntry].self, forKey: .queuePending) ?? []
    }
}

/// The outcome of a `stopPrompt` attempt: whether the job was stopped, plus a plain note when
/// there is something worth saying (e.g. a pending job that was deliberately left queued).
public struct ComfyUIStopReport: Equatable, @unchecked Sendable {
    /// True when the server confirmed the job was interrupted or dequeued.
    public let cancelled: Bool
    /// A plain note for the caller's line, when the stop did not simply succeed (e.g. left-pending).
    public let note: String?

    public init(cancelled: Bool, note: String? = nil) {
        self.cancelled = cancelled
        self.note = note
    }
}

/// The reply of `POST /api/jobs/{prompt_id}/cancel`.
internal struct ComfyUIStopReply: Decodable {
    let cancelled: Bool?
}
