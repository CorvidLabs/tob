import ArgumentParser
import Foundation
import TobKit

/// The control plane's operational view (control-plane FRD FR-1, REQ-core-59):
/// `tob agents` lists the live agents from the two independent sources — the
/// daemon's rune sessions and herdr terminals — and names the concurrency cap
/// and the headroom. Each source degrades honestly and independently.
struct AgentsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "agents",
        abstract: "List the live agents (daemon rune sessions + herdr terminals) and the concurrency cap."
    )

    mutating func run() async throws {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let live = AgentsLive.gather(daemonSocket: DaemonCore.runeSocketURL(env: env, config: nil), environment: env)
        let cap = try agentsCap(env: env, home: SeatConfig.homeDirectory)
        print(live.report(cap: cap))
    }

    /// The `[agents] max_live` cap from the tob config (FR-2): nil = no cap.
    func agentsCap(env: [String: String], home: URL) throws -> Int? {
        try SeatsConfig.agentsMaxLive(inHome: home, env: env["TOB_SEATS"])
    }
}
