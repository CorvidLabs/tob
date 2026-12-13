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
        succeeds. The outgoing binary is kept as tob.prev beside the install,
        so a bad release is survivable. An update must be strictly newer;
        --force is the one way past the guard (an intentional downgrade).
        Offline or unreachable GitHub exits non-zero with a plain message;
        no silent retries. The passive daily hint (tob --version,
        tob status) never self-installs — the update is always explicit.
        """
    )

    /// The config the command runs with: the production targets with the
    /// install.sh environment overrides (TOB_REPO, TOB_INSTALL_DIR) and the
    /// localhost test seam (TOB_UPDATE_API_BASE). Injectable for tests;
    /// throws `SelfUpdateError.config` when the seam is not loopback.
    static func resolveConfig(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) throws -> SelfUpdateConfig {
        var config = try SelfUpdateConfig.make(environment: environment)
        // The TOB_UPDATE_API_BASE seam already implies a test context (it is
        // loopback-only), and the platform gate would otherwise fire before
        // any test fixture on a non-Apple-Silicon host can exercise the
        // command surface. The real user path never sets the seam.
        if environment["TOB_UPDATE_API_BASE"]?.isEmpty == false {
            config.skipPlatformGuard = true
        }
        return config
    }

    @Flag(name: .long, help: "Install even when the latest release is not strictly newer (an intentional downgrade).")
    var force: Bool = false

    mutating func run() async throws {
        do {
            let config = try Self.resolveConfig()
            // M4: the localhost test seam says so, loudly — one stderr line,
            // so a stale dev or CI export can never silently install from a
            // fake channel. stdout stays clean for scripts.
            if let override = ProcessInfo.processInfo.environment["TOB_UPDATE_API_BASE"],
               !override.trimmingCharacters(in: .whitespaces).isEmpty {
                FileHandle.standardError.write(Data(
                    "tob update: TOB_UPDATE_API_BASE test override active — installing from a non-GitHub source (\(override))\n".utf8))
            }
            let result = try await SelfUpdate.runUpdate(config: config, force: force)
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
