import Foundation

// MARK: - Workflow nodes

/// One node of the ComfyUI workflow, as sent to `POST /prompt`.
public struct ComfyUIWorkflowNode: @unchecked Sendable {
    public let classType: String
    public var inputs: [String: Any]

    public init(classType: String, inputs: [String: Any] = [:]) {
        self.classType = classType
        self.inputs = inputs
    }

    /// Read an input value as a string, if it is one.
    public func comfyString(_ key: String) -> String? {
        inputs[key] as? String
    }

    /// Read an input value as an integer, if it is one.
    public func comfyInt(_ key: String) -> Int? {
        if let number = inputs[key] as? NSNumber {
            return number.intValue
        }
        if let value = inputs[key] as? Int {
            return value
        }
        if let double = inputs[key] as? Double {
            return Int(double.rounded(.toNearestOrAwayFromZero))
        }
        if let string = inputs[key] as? String, let int = Int(string) {
            return int
        }
        return nil
    }

    /// Read an input value as a boolean, if it is one.
    public func comfyBool(_ key: String) -> Bool? {
        if let value = inputs[key] as? Bool {
            return value
        }
        if let number = inputs[key] as? NSNumber {
            return number.boolValue
        }
        if let string = inputs[key] as? String {
            return ["true", "1"].contains(string.lowercased())
        }
        return nil
    }

    /// Read an input value as a double, if it is one.
    public func comfyDouble(_ key: String) -> Double? {
        if let number = inputs[key] as? NSNumber {
            return number.doubleValue
        }
        if let double = inputs[key] as? Double {
            return double
        }
        if let int = inputs[key] as? Int {
            return Double(int)
        }
        if let string = inputs[key] as? String, let value = Double(string) {
            return value
        }
        return nil
    }
}

// MARK: - History

/// The status a finished ComfyUI job reports.
public struct ComfyUIHistoryStatus: Decodable, @unchecked Sendable {
    public let statusStr: String?
    public let messages: [ComfyUIHistoryMessage]?

    public enum CodingKeys: String, CodingKey {
        case statusStr = "status_str"
        case messages
    }

    public init(statusStr: String? = nil, messages: [ComfyUIHistoryMessage]? = nil) {
        self.statusStr = statusStr
        self.messages = messages
    }
}

/// One message of a finished ComfyUI job: the `[tag, payload]` pair like
/// `["execution_error", { "node_id": "4", "node_type": "VoxelToMesh", "exception_type": "RuntimeError", "exception_message": "..." }]`,
/// or a bare message.
public struct ComfyUIHistoryMessage: Decodable, @unchecked Sendable {
    /// The history tag this message carries, e.g. `"execution_start"`, `"execution_error"`.
    public let tag: String?
    /// The message text, for bare-string and bare-payload messages.
    public let text: String?
    /// The error detail carried by this message, if any.
    public let message: String?
    /// The node id the error happened at, e.g. `"4"`.
    public let nodeId: String?
    /// The node type the error happened at, e.g. `"VoxelToMesh"`.
    public let nodeType: String?
    /// The node class type the error happened at, e.g. `"VoxelToMesh"` (ComfyUI's alternate key).
    public let classType: String?
    /// The exception type, e.g. `"RuntimeError"`.
    public let exceptionType: String?
    /// The exception message, e.g. `"..."`.
    public let exceptionMessage: String?

    public enum CodingKeys: String, CodingKey {
        case tag = "tag"
        case text
        case message
        case nodeId = "node_id"
        case nodeType = "node_type"
        case classType = "class_type"
        case exceptionType = "exception_type"
        case exceptionMessage = "exception_message"
    }

    public init(
        tag: String? = nil,
        text: String? = nil,
        message: String? = nil,
        nodeId: String? = nil,
        nodeType: String? = nil,
        classType: String? = nil,
        exceptionType: String? = nil,
        exceptionMessage: String? = nil
    ) {
        self.tag = tag
        self.text = text
        self.message = message
        self.nodeId = nodeId
        self.nodeType = nodeType
        self.classType = classType
        self.exceptionType = exceptionType
        self.exceptionMessage = exceptionMessage
    }

    public init(text: String? = nil, message: String? = nil) {
        self.init(
            tag: nil,
            text: text,
            message: message,
            nodeId: nil,
            nodeType: nil,
            classType: nil,
            exceptionType: nil,
            exceptionMessage: nil
        )
    }

    public init(from decoder: Decoder) throws {
        // A bare string message, e.g. `"progress"`.
        if let string = try? decoder.singleValueContainer().decode(String.self) {
            self.init(tag: string, text: string, message: string, nodeId: nil, nodeType: nil, classType: nil, exceptionType: nil, exceptionMessage: nil)
            return
        }
        // A bare error payload, e.g. `{"message": "boom"}` or `{"node_id": "4", …}`.
        if let container = try? decoder.container(keyedBy: CodingKeys.self) {
            self.init(
                tag: nil,
                text: nil,
                message: try container.decodeIfPresent(String.self, forKey: .message),
                nodeId: try container.decodeIfPresent(String.self, forKey: .nodeId),
                nodeType: (try? container.decodeIfPresent(String.self, forKey: .nodeType)) ?? (try? container.decodeIfPresent(String.self, forKey: .classType)),
                classType: try container.decodeIfPresent(String.self, forKey: .classType),
                exceptionType: try container.decodeIfPresent(String.self, forKey: .exceptionType),
                exceptionMessage: try container.decodeIfPresent(String.self, forKey: .exceptionMessage)
            )
            return
        }
        // A `[tag, payload]` pair like `["execution_error", { … }]`: the tag plus the error payload.
        var unkeyed = try decoder.unkeyedContainer()
        let tagValue = try unkeyed.decode(String.self)
        let nested = try unkeyed.nestedContainer(keyedBy: CodingKeys.self)
        self.init(
            tag: tagValue,
            text: nil,
            message: try nested.decodeIfPresent(String.self, forKey: .message),
            nodeId: try nested.decodeIfPresent(String.self, forKey: .nodeId),
            nodeType: (try? nested.decodeIfPresent(String.self, forKey: .nodeType)) ?? (try? nested.decodeIfPresent(String.self, forKey: .classType)),
            classType: try nested.decodeIfPresent(String.self, forKey: .classType),
            exceptionType: try nested.decodeIfPresent(String.self, forKey: .exceptionType),
            exceptionMessage: try nested.decodeIfPresent(String.self, forKey: .exceptionMessage)
        )
    }

    /// The one-line failure for a finished job: `node <id> (<node_type>): <exception_type>: <exception_message>`.
    public var failureDescription: String? {
        if let nodeId, let nodeType, let exceptionType, let exceptionMessage,
           !nodeId.isEmpty, !nodeType.isEmpty, !exceptionType.isEmpty, !exceptionMessage.isEmpty {
            return "node \(nodeId) (\(nodeType)): \(exceptionType): \(exceptionMessage)"
        }
        return message ?? text
    }
}


/// One saved result of a finished ComfyUI job, e.g. the `.glb` from `Save3DAdvanced`.
public struct ComfyUIHistoryOutput: Decodable, @unchecked Sendable {
    public let filename: String?
    public let subfolder: String?
    public let type: String?

    public enum CodingKeys: String, CodingKey {
        case filename
        case subfolder
        case type
    }

    public init(filename: String? = nil, subfolder: String? = nil, type: String? = nil) {
        self.filename = filename
        self.subfolder = subfolder
        self.type = type
    }
}

/// `GET /history/<prompt_id>` body: a map of prompt id to history entry, `{}` until done.
public typealias ComfyUIHistoryResponse = [String: ComfyUIHistoryEntry]

public struct ComfyUIHistoryEntry: Decodable, @unchecked Sendable {
    public let status: ComfyUIHistoryStatus?
    /// Maps the producing node id to its outputs, keyed by output name like `"3d"`.
    public let outputs: [String: [String: ComfyUIHistoryResults]]?

    public init(status: ComfyUIHistoryStatus?, outputs: [String: [String: ComfyUIHistoryResults]]? = nil) {
        self.status = status
        self.outputs = outputs
    }

    public enum CodingKeys: String, CodingKey {
        case status
        case outputs
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(ComfyUIHistoryStatus.self, forKey: .status)
        let decodedOutputs = try container.decodeIfPresent([String: [String: ComfyUIHistoryResults]].self, forKey: .outputs)
        outputs = decodedOutputs
    }
}

/// The saved results of one output of a history node.
public struct ComfyUIHistoryResults: Decodable, @unchecked Sendable {
    /// The saved results; empty when the value under an output name was not a result list.
    public let results: [ComfyUIHistoryOutput]

    public init(results: [ComfyUIHistoryOutput] = []) { self.results = results }

    public init(from decoder: Decoder) throws {
        let single = try decoder.singleValueContainer()
        results = (try? single.decode([ComfyUIHistoryOutput].self)) ?? []
    }
}

/// The state of a ComfyUI job, derived from its history entry.
public enum ComfyUIHistoryState: Equatable, @unchecked Sendable {
    case notDone
    case success
    case failed
}

/// Derive the job state from its history entry: not done yet, saved, or failed.
public func comfyHistoryState(for entry: ComfyUIHistoryEntry?) -> ComfyUIHistoryState {
    guard let entry, let statusStr = entry.status?.statusStr else { return .notDone }
    switch statusStr {
    case "success":
        return .success
    case "error":
        return .failed
    default:
        return .notDone
    }
}

/// The failure reason for a finished job, from its history `status.messages`: the `execution_error`
/// pair, formatted as `node <id> (<node_type>): <exception_type>: <exception_message>`.
public func comfyFailureReason(for messages: [ComfyUIHistoryMessage]?) -> String? {
    guard let messages, !messages.isEmpty else { return nil }
    let message = messages.first { $0.tag == "execution_error" }
        ?? messages.first { $0.message != nil || $0.text != nil }
        ?? messages.first
    guard let message else { return nil }
    return message.failureDescription ?? "unknown error"
}

/// Look up one prompt id in a `GET /history/<prompt_id>` response.
public func comfyHistoryEntry(forPromptId promptId: String, in history: ComfyUIHistoryResponse) -> ComfyUIHistoryEntry? {
    history[promptId]
}

/// The saved model output of a finished job — the `["3d"]` result of the saving node.
public func comfySavedOutput(in entry: ComfyUIHistoryEntry, saveNodeId: String) -> ComfyUIHistoryOutput? {
    guard let outputs = entry.outputs else { return nil }
    guard let byOutputName = outputs[saveNodeId] else { return nil }
    guard let results = byOutputName["3d"] else { return nil }
    return results.results.first
}

/// The saved image output of a finished ComfyUI text-to-image job — the first result with a
/// filename under the `SaveImage` node's outputs.
public func comfySavedImageOutput(in entry: ComfyUIHistoryEntry, saveNodeId: String) -> ComfyUIHistoryOutput? {
    guard let outputs = entry.outputs else { return nil }
    guard let byNode = outputs[saveNodeId] else { return nil }
    for (_, results) in byNode {
        for result in results.results {
            if let filename = result.filename, !filename.isEmpty {
                return result
            }
        }
    }
    return nil
}

// MARK: - Multipart upload

/// Build a single-file multipart form body (used for `POST /upload/image`).
public func comfyMultipartFormData(
    boundary: String = "tobBoundary",
    fileName: String,
    mimeType: String = "image/png",
    fileData: Data,
    fields: [String: String] = [:]
) -> Data {
    var body = Data()
    func append(_ text: String) {
        body.append(text.data(using: .utf8) ?? Data())
    }

    append("--\(boundary)\r\n")
    append("Content-Disposition: form-data; name=\"image\"; filename=\"\(fileName)\"\r\n")
    append("Content-Type: \(mimeType)\r\n")
    append("\r\n")
    body.append(fileData)
    append("\r\n")
    let sortedFields = fields.sorted { $0.key < $1.key }
    for (key, value) in sortedFields where !value.isEmpty {
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"\(key)\"\r\n")
        append("\r\n")
        append(value)
        append("\r\n")
    }
    append("--\(boundary)--\r\n")
    return body
}
