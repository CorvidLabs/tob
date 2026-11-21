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

    /// Seated local oMLX models — the current model team.
    /// All on oMLX at http://127.0.0.1:8000/v1 (Pi provider `omlx`).
    /// Ollama and Nemotron are retired; no Herdr template runs Claude.
    public var orchestraSummary: String {
        """
        orchestra (oMLX at http://127.0.0.1:8000/v1; three models, three families, since 2026-11-21):
          orchestrator: omlx/GLM-5.3-Flash-oQ6e-mtp — template glm53-orchestrator; qwen38-checker before every human gate
          second reviewer (other family): omlx/GLM-5.3-Flash-oQ6e-mtp — template glm53-reviewer (start it only while no other GLM work runs)
          primary reviewer / everyday chat: omlx/Qwen3.8-27B-oQ6e-mtp — template qwen38-reviewer; pair with glm53-reviewer
          checker: omlx/Qwen3.8-27B-oQ6e-mtp — template qwen38-checker
          worker: omlx/flint-oQ4e — template flint-worker; flint-reviewer deep-reviews a diff Flint did not write
          council: one model per family: GLM-5.3-Flash (Zhipu), Qwen3.8 27B (Alibaba), and Flint (Recursive)
          context: 256K windows (262,144); see docs/MODELS.md
          retired: Inkling-2-Mini and Inkling-2-Small (2026-11-21); Ollama, Nemotron and Gemma (2026-11-20); no Herdr template runs Claude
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
