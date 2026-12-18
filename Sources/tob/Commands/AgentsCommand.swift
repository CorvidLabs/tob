import ArgumentParser
import Foundation
import TobKit
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// The control plane's operational view (control-plane FRD FR-1, REQ-core-62):
/// `tob agents` lists the live agents from the two independent sources — the
/// daemon's rune sessions and herdr terminals — and names the concurrency cap
/// and the headroom. Each source degrades honestly and independently.
///
/// q-14-2 adds the agent-facing surfaces: `--json` prints one sorted-key JSON
/// object (every row with its session address, the cap view, and each
/// unavailable source's reason), and `--all` adds the finished herdr
/// terminals (they never count against the cap).
struct AgentsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "agents",
        abstract: "List the live agents (daemon rune sessions + herdr terminals) and the concurrency cap.",
        discussion: """
        --json prints the same view as one sorted-key JSON object for agents:
        every row with its session address (herdr terminals), the cap, live
        count, headroom, count_known, and each unavailable source's reason.
        --all adds the finished herdr terminals (marked finished; they never
        count against the cap).
        """
    )

    @Flag(name: .long, help: "Print one sorted-key JSON object (addresses, cap view, unavailable reasons) instead of the board report.")
    var json: Bool = false

    @Flag(name: .long, help: "Include finished herdr terminals (they never count against the cap).")
    var all: Bool = false

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let live = AgentsLive.gather(daemonSocket: DaemonCore.runeSocketURL(env: env, config: nil), hcPath: TobKit().hcBinary, environment: env, all: all)
        let cap = try agentsCap(env: env, home: SeatConfig.homeDirectory)
        if json {
            // F7 (REVIEW-q142): the agents-facing JSON surface never
            // substitutes `{}` for a failure — an encoding problem is a plain
            // refusal on stderr with a non-zero exit, and nothing prints.
            let text: String
            do {
                text = try Self.jsonText(live.json(cap: cap))
            } catch {
                FileHandle.standardError.write(Data("agents: could not encode the JSON view — nothing printed (\(error))\n".utf8))
                throw ExitCode(1)
            }
            print(text)
            return
        }
        print(live.report(cap: cap, color: Self.colorForOutput()))
    }

    /// The plain refusal the `--json` surface gives when the view cannot be
    /// encoded (F7): honest failure, never an empty object standing in for a
    /// broken one.
    struct JSONEncodingRefusal: Error, CustomStringConvertible {
        var description: String { "the JSON view could not be encoded as UTF-8 — this is a bug in the agents surface, report it" }
    }

    /// Encode one payload the way `--json` prints it (sorted keys, pretty).
    static func jsonText(_ payload: some Encodable) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)
        return try utf8Text(from: data)
    }

    /// The UTF-8 seam, pure and direct so the failure branch is testable:
    /// data that is not valid UTF-8 is a refusal, never `{}` (F7).
    static func utf8Text(from data: Data) throws -> String {
        guard let text = String(data: data, encoding: .utf8) else { throw JSONEncodingRefusal() }
        return text
    }

    /// Color when stdout is a terminal and `NO_COLOR` does not turn it off:
    /// the glyphs and labels carry the meaning, the color is decoration for
    /// the terminal (REQ-core-board-2). The decision itself is the shared
    /// pure seam `agent status` uses too — `BoardRenderer.commandColorDecision`,
    /// ascii folded in —; only the terminal probe and the environment read
    /// live here (the renderer stays free of terminal and environment I/O).
    /// `tob agents` has no `--ascii` flag of its own yet (a named follow-up;
    /// the old `●` was non-ASCII too), so the ascii request is always false.
    private static func colorForOutput() -> Bool {
        #if canImport(Darwin) || canImport(Glibc)
        let terminal = isatty(STDOUT_FILENO) != 0
        #else
        let terminal = false
        #endif
        return BoardRenderer.commandColorDecision(isTerminal: terminal, ascii: false, environment: ProcessInfo.processInfo.environment)
    }

    /// The `[agents] max_live` cap from the tob config (FR-2): nil = no cap.
    func agentsCap(env: [String: String], home: URL) throws -> Int? {
        try SeatsConfig.agentsMaxLive(inHome: home, env: env["TOB_SEATS"])
    }
}
