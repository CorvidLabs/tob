import Foundation
import Logging
import Scribe

/**
 * A logger for the `tob` CLI built on CorvidLabs Scribe.
 *
 * Logs through swift-log and delivers every entry to a console-printing plugin,
 * so Tob's CLI has structured, leveled logging without adding a new logging
 * dependency.
 */
public actor TobLogger {
    private let scribe: Scribe

    public init(label: String = "tob") {
        self.scribe = Scribe(label: label, plugins: [ConsoleLogPlugin()])
    }

    public func info(_ message: String, metadata: Logger.Metadata? = nil) {
        scribe.info(Logger.Message(stringLiteral: message), metadata: metadata)
    }

    public func warning(_ message: String, metadata: Logger.Metadata? = nil) {
        scribe.warning(Logger.Message(stringLiteral: message), metadata: metadata)
    }

    public func error(_ message: String, metadata: Logger.Metadata? = nil) {
        scribe.error(Logger.Message(stringLiteral: message), metadata: metadata)
    }

    public func debug(_ message: String, metadata: Logger.Metadata? = nil) {
        scribe.debug(Logger.Message(stringLiteral: message), metadata: metadata)
    }

    /// Wait until all logged entries have been delivered (e.g. at shutdown).
    public func flush() async {
        await scribe.flush()
    }
}

/// Prints each Scribe entry to stdout.
private struct ConsoleLogPlugin: ScribePlugin {
    nonisolated func handle(value: Scribe.PluginPayload) async throws {
        let level = String(describing: value.level).uppercased()
        print("[\(level)] \(value.message)")
    }
}
