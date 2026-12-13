import ArgumentParser
import Foundation
import TobKit

// MARK: - morning-lessons

/// `tob morning-lessons` — the "process lessons in force" block for the
/// morning facts (TOB-20, REQ-core-morning-lessons-1): one rule line per open
/// process-classification bug in the tob workspace's `.chough/bugs/` and one
/// line per `learned` journal post from `knowledge/journal/` in the trailing
/// week, each citing its detection rule. Plain text on stdout, exit 0.
/// Absent or empty inputs print nothing — the block is absent entirely, never
/// an empty header (AC3) — the honest-empty contract the rest of the CLI
/// keeps. This is the surface the morning-facts seat's task calls; the daemon
/// itself stays domain-free (REQ-daemon-1: jobs are config, the daemon knows
/// no domain).
struct MorningLessonsCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "morning-lessons",
        abstract: "Print the 'process lessons in force' block for the morning facts (open process bugs + the week's learned posts)."
    )

    func run() throws {
        let kit = TobKit()
        if let block = MorningLessons.block(repoRoot: kit.tobWorkspace) {
            print(block)
        }
    }
}
