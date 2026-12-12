import Foundation
import Logging
#if os(macOS)
import Scribe
#endif

/**
 * A logger for the `tob` CLI.
 *
 * On macOS it logs through Scribe. On Linux Scribe is not linked (it needs
 * OSAllocatedUnfairLock), so the same lines go straight to stdout.
 */
public actor TobLogger {
#if os(macOS)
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
#else
    public init(label: String = "tob") {}

    public func info(_ message: String, metadata: Logger.Metadata? = nil) {
        print("[INFO] \(message)")
    }

    public func warning(_ message: String, metadata: Logger.Metadata? = nil) {
        print("[WARNING] \(message)")
    }

    public func error(_ message: String, metadata: Logger.Metadata? = nil) {
        print("[ERROR] \(message)")
    }

    public func debug(_ message: String, metadata: Logger.Metadata? = nil) {
        print("[DEBUG] \(message)")
    }

    public func flush() async {}
#endif
}

#if os(macOS)
/// Prints each Scribe entry to stdout.
private struct ConsoleLogPlugin: ScribePlugin {
    nonisolated func handle(value: Scribe.PluginPayload) async throws {
        let level = String(describing: value.level).uppercased()
        print("[\(level)] \(value.message)")
    }
}
#endif
