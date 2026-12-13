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
struct AgentsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "agents",
        abstract: "List the live agents (daemon rune sessions + herdr terminals) and the concurrency cap."
    )

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let live = AgentsLive.gather(daemonSocket: DaemonCore.runeSocketURL(env: env, config: nil), environment: env)
        let cap = try agentsCap(env: env, home: SeatConfig.homeDirectory)
        print(live.report(cap: cap, color: Self.colorForOutput()))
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
