import Darwin
import Foundation

/**
 * TobKit — foundational kit for the `tob` CLI on Tob's Mac.
 *
 * Dogfoods the Swift packages already on this machine (AppState, Scribe, Plugin)
 * and drives the native CorvidLabs binaries (chough, specsync) plus direct
 * read/write of Human Intent (HI) files and Obsidian vault notes.
 */
public struct TobKit {
    public let name = "TobKit"
    public let version = "0.2.0"

    public init() {}

    /// One-line summary of this machine's local tooling environment.
    public var environmentSummary: String {
        "macOS \(ProcessInfo.processInfo.operatingSystemVersionString) on \(hostName)"
    }

    /// Seated local Ollama models after the 2026-11-20 compile check.
    /// `flint:40b` and `qwen3.8:27b` are the same families as the `128k` tags.
    public var orchestraSummary: String {
        """
        orchestra (Ollama, 4 GPU slots):
          chat / fast second check: qwen3.8-128k (18 GB, ~72 tok/s) — template qwen38-reviewer, never the only review
          worker: flint-128k (22 GB, ~76 tok/s with thinking off) — template flint-worker
          correctness, complex work, primary review: nemotron-super-128k (79 GB, ~66 tok/s) — nemotron-orchestrator, nemotron-reviewer
          deep review: flint-reviewer, only on a diff Flint did not write
          council: nemotron-super-128k, flint-128k, qwen3.8-128k
          fallback on disk: nemotron-3.5-super (79 GB); do not load it beside nemotron-super-128k
          removed 2026-11-20: glm4:9b, glm-4.7-flash, qwen2.5-coder:32b (none compiled); flint:40b, qwen3.8:27b (redundant 128k variants)
          load nemotron-super for a complex turn or a review, then let it expire. Do not load both 79 GB models.
        """
    }

    private var hostName: String {
        var buffer = [CChar](repeating: 0, count: Int(MAXHOSTNAMELEN))
        gethostname(&buffer, buffer.count)
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    // MARK: - Canonical paths on this Mac

    /// Home directory of the current user.
    public var homeDirectory: URL {
        URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
    }

    /// The `_tob` development folder — this Mac's local agent/tools workspace.
    public var tobWorkspace: URL {
        homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true)
    }

    /// CorvidLabs chough project.
    public var choughProject: URL {
        homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true)
    }

    /// Life/_notes — the Obsidian vault / personal knowledge base.
    public var lifeNotesVault: URL {
        homeDirectory.appendingPathComponent("Life/_notes", isDirectory: true)
    }

    /// Path to the installed `chough` binary, if present.
    public var choughBinary: String {
        "/Users/tob/.local/bin/chough"
    }

    /// Path to the installed `specsync` binary, if present.
    public var specsyncBinary: String {
        "/opt/homebrew/bin/specsync"
    }

    /// Path to the installed `hc` (Herdr Core) binary, if present.
    public var hcBinary: String {
        "/Users/tob/.local/bin/hc"
    }
}
