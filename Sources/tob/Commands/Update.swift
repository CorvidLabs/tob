import ArgumentParser
import Foundation
import TobKit

// MARK: - update (q-19, TOB-19, REQ-core-cli-update-1)

/// `tob update` — the self-update path the binary carries (TOB-19): fetch the
/// latest GitHub release, download the release asset for this platform,
/// verify its SHA-256 against the published checksum, and replace the binary
/// only after verification — the install.sh logic, in the binary. Network use
/// is explicit only: offline or unreachable GitHub exits non-zero with a plain
/// message naming the failure, nothing retries silently, and oMLX is never
/// touched (no oMLX host, key or admin endpoint appears in this file).
struct UpdateCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "update",
        abstract: "Update tob from the latest GitHub release (SHA-256 verified, explicit network only).",
        discussion: """
        Mirrors scripts/install.sh: fetches the latest release, downloads the
        release asset for the running platform, verifies its SHA-256 against
        the published checksum, and installs into the user's local bin
        directory (~/.local/bin), replacing the binary only after verification
        succeeds. Offline or unreachable GitHub exits non-zero with a plain
        message; no silent retries. The passive daily hint (tob --version,
        tob status) never self-installs — the update is always explicit.
        """
    )

    /// The config the command runs with: the production targets with the
    /// install.sh environment overrides (TOB_REPO, TOB_INSTALL_DIR) and the
    /// localhost test seam (TOB_UPDATE_API_BASE). Injectable for tests.
    static func resolveConfig(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> SelfUpdateConfig {
        SelfUpdateConfig.make(environment: environment)
    }

    mutating func run() async throws {
        let config = Self.resolveConfig()
        do {
            let result = try await SelfUpdate.runUpdate(config: config)
            print("Installed tob \(result.version) to \(result.installedPath)")
        } catch {
            // A refusal is a plain named reason on stderr (TOB-6); stdout
            // stays clean, and the exit is non-zero.
            FileHandle.standardError.write(Data("tob update: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}

// MARK: - the passive hint surface

/// The hint emission both `tob --version` and `tob status` share: the
/// non-blocking daily-release hint (REQ-core-cli-update-1 AC3). It rides
/// stderr — stdout stays parseable for scripts (the q-6-5 lesson) — and it is
/// silent unless a confirmed newer release exists: a fresh stamp makes no
/// network call, an offline check renders nothing, and the hint never blocks
/// the command path by more than the bounded passive timeout.
enum UpdateHintSurface {
    static func emit(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        today: String = SelfUpdate.utcDayString(Date()),
        fetch: (@Sendable () async throws -> SelfUpdateRelease)? = nil
    ) async {
        guard let line = await SelfUpdate.passiveHintLine(
            environment: environment, today: today, fetch: fetch) else { return }
        FileHandle.standardError.write(Data((line + "\n").utf8))
    }
}
