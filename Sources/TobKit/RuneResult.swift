import Foundation

/**
 * The Swift port of `rune/result.rb` — the `Result` envelope the Harness
 * layer consumes (DESIGN-harness-layer.md §2.3; DESIGN-rune-swift-port.md §3).
 *
 * One envelope for the whole rune backend: `status` (`ok` | `error`), the
 * backend's own payload in `data`, an optional prose `error`, and the process
 * exit status the caller should exit with. The exit status is distinct from the
 * wrapped command's own exit code, which travels inside `data` — PTYRunner
 * exits with the child's own code so `rune run` composes correctly with shell
 * `&&`/`||`/`set -e`.
 */
public enum RuneStatus: String, Sendable, Equatable, Codable {
    case ok = "ok"
    case error = "error"
}

public struct RuneResult: @unchecked Sendable {
    public let status: RuneStatus
    public let data: [String: Any]?
    public let error: String?
    public let exitCode: Int?

    public init(
        status: RuneStatus = .ok,
        data: [String: Any]? = nil,
        error: String? = nil,
        exitCode: Int? = nil
    ) {
        self.status = status
        self.data = data
        self.error = error
        self.exitCode = exitCode
    }

    public var success: Bool { status == .ok }
    public var failure: Bool { status == .error }

    public static func success(_ data: [String: Any]? = nil, exitCode: Int? = nil) -> RuneResult {
        RuneResult(status: .ok, data: data, error: nil, exitCode: exitCode)
    }

    public static func failure(_ error: String, data: [String: Any]? = nil, exitCode: Int? = nil) -> RuneResult {
        RuneResult(status: .error, data: data, error: error, exitCode: exitCode)
    }

    /// The process exit status a CLI should exit with: the wrapped command's
    /// own override when the backend recorded one, else the usual
    /// success=0 / failure=1 mapping.
    public var effectiveExitCode: Int { exitCode ?? (success ? 0 : 1) }

    /// The envelope as a plain value dictionary (the shape `to_h` returned).
    public func toDictionary() -> [String: Any] {
        var dictionary: [String: Any] = ["status": status.rawValue]
        if let data { dictionary["data"] = data }
        if let error { dictionary["error"] = error }
        return dictionary
    }
}