import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
#if canImport(CryptoKit)
import CryptoKit
#elseif canImport(Crypto)
import Crypto
#endif
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// MARK: - Self-update (q-19, TOB-19, REQ-core-cli-update-1)

/// The failures `tob update` and the passive check can carry. Every case is a
/// plain sentence naming what failed — the house rule for refusals (TOB-6):
/// network use is explicit, an offline or unreachable GitHub exits non-zero
/// with a plain message, and nothing here retries silently.
public enum SelfUpdateError: Error, CustomStringConvertible {
    /// The platform has no release asset (install.sh parity: Apple Silicon
    /// macOS only; other platforms build from source).
    case unsupportedPlatform(String)
    /// The network failed: DNS, refused, timeout, non-2xx. Names the host.
    case network(String)
    /// The GitHub API answered, but there is no usable latest release.
    case releaseNotFound(String)
    /// The downloaded asset's SHA-256 does not match the published checksum.
    case checksumMismatch(expected: String, actual: String)
    /// Extraction or the atomic install failed. Names the path.
    case install(String)
    /// The fetched release is not strictly newer than the running version
    /// (review M2): the message names both versions; `--force` is the one way
    /// past the guard.
    case notNewer(String)
    /// The configuration was refused (review M4): the localhost test seam
    /// accepts loopback http(s) bases only.
    case config(String)

    public var description: String {
        switch self {
        case .unsupportedPlatform(let message): return message
        case .network(let detail): return "network failure: \(detail)"
        case .releaseNotFound(let detail): return "no release: \(detail)"
        case .checksumMismatch(let expected, let actual):
            return "SHA-256 mismatch: published \(expected), downloaded \(actual) — refusing to install"
        case .install(let detail): return "install failed: \(detail)"
        case .notNewer(let detail): return "no update: \(detail)"
        case .config(let detail): return "configuration refused: \(detail)"
        }
    }
}

/// One GitHub release: the tag as published, and the version behind it (the
/// leading `v` of `v0.7.0` is presentation, not version).
public struct SelfUpdateRelease: Equatable, Sendable {
    public let tag: String

    public init(tag: String) {
        self.tag = tag
    }

    public var version: String {
        tag.hasPrefix("v") ? String(tag.dropFirst()) : tag
    }
}

/// The cached daily stamp the passive check reads and writes: the UTC day it
/// last checked and the latest release it saw. Absent or stale means one
/// bounded network check; fresh means no network call at all.
public struct UpdateStamp: Codable, Equatable, Sendable {
    public let day: String
    public let latest: String

    public init(day: String, latest: String) {
        self.day = day
        self.latest = latest
    }
}

/// The outcome of one passive check (REQ-core-cli-update-1 AC3): the stamp
/// short-circuited it, the release is newer (a hint renders), the install is
/// current (silent), or the network failed (silent — never a retry loop).
public enum UpdateCheckOutcome: Equatable, Sendable {
    case noCall
    case upToDate(String)
    case newer(String)
    case offline
}

/// Everything `tob update` needs, resolved once. The environment overrides
/// mirror scripts/install.sh (`TOB_REPO`, `TOB_INSTALL_DIR`); `TOB_UPDATE_API_BASE`
/// is the test seam that points both the API and the download base at one
/// localhost fake server.
public struct SelfUpdateConfig: Sendable {
    public var repo: String
    public var apiBaseURL: URL
    public var downloadBaseURL: URL
    public var installDir: URL
    public var timeout: TimeInterval
    public var currentVersion: String
    /// Tests on non-Apple-Silicon hosts (Linux CI) set this to skip the
    /// platform gate; the real \`tob update\` command never does.
    public var skipPlatformGuard: Bool

    public init(
        repo: String,
        apiBaseURL: URL,
        downloadBaseURL: URL,
        installDir: URL,
        timeout: TimeInterval,
        currentVersion: String,
        skipPlatformGuard: Bool = false
    ) {
        self.repo = repo
        self.apiBaseURL = apiBaseURL
        self.downloadBaseURL = downloadBaseURL
        self.installDir = installDir
        self.timeout = timeout
        self.currentVersion = currentVersion
        self.skipPlatformGuard = skipPlatformGuard
    }

    /// The production config: CorvidLabs/tob, the GitHub API, the release
    /// download base, `~/.local/bin` — the install.sh targets — with the
    /// environment overrides above. Throws `SelfUpdateError.config` when the
    /// test seam points anywhere but loopback (review M4).
    public static func make(environment: [String: String] = ProcessInfo.processInfo.environment) throws -> SelfUpdateConfig {
        let repo = Self.trimmed(environment["TOB_REPO"]) ?? "CorvidLabs/tob"
        let installRaw = Self.trimmed(environment["TOB_INSTALL_DIR"]) ?? "~/.local/bin"
        let installDir = URL(fileURLWithPath: (installRaw as NSString).expandingTildeInPath, isDirectory: true)
        let apiBase: URL
        let downloadBase: URL
        if let override = Self.trimmed(environment["TOB_UPDATE_API_BASE"]) {
            // The test seam: one fake server answers both the release API and
            // the tag-pinned asset downloads (the download path hangs off its
            // base). The seam is loopback-only (review M4): a stale dev or CI
            // export can never silently install from a fake channel, because
            // whoever sets this variable supplies the asset AND its checksum.
            guard let url = URL(string: override),
                  let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
                  let host = url.host?.lowercased(),
                  host == "127.0.0.1" || host == "localhost" || host == "::1" else {
                throw SelfUpdateError.config(
                    "TOB_UPDATE_API_BASE is the test seam and accepts loopback http(s) URLs only (127.0.0.1, localhost, ::1) — got \(override)")
            }
            apiBase = url
            downloadBase = url
        } else {
            apiBase = URL(string: "https://api.github.com")!
            // The tag-pinned download channel (review M1): runUpdate appends
            // /download/<tag>/<asset>, so the verified tag and the installed
            // bytes are the same object even if "latest" moves mid-flight.
            downloadBase = URL(string: "https://github.com/\(repo)/releases")!
        }
        return SelfUpdateConfig(
            repo: repo,
            apiBaseURL: apiBase,
            downloadBaseURL: downloadBase,
            installDir: installDir,
            timeout: 60,
            currentVersion: TobKit.version)
    }

    private static func trimmed(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }
}

/// What one successful `tob update` installed: the release version and the
/// path the binary now lives at.
public struct SelfUpdateInstallResult: Equatable, Sendable {
    public let version: String
    public let installedPath: String
}

/// tob's self-update (TOB-19): fetch the latest GitHub release, download the
/// release asset for the running platform, verify its SHA-256 against the
/// published checksum, and replace the binary only after verification — the
/// install.sh logic, in the binary. Network use is explicit only: every
/// failure is a plain `SelfUpdateError`, nothing retries silently, and oMLX is
/// never touched (no oMLX host, key or admin endpoint appears in this file).
public enum SelfUpdate {
    /// The passive check's bounded network timeout: a hint may never block a
    /// command path by more than this (AC3).
    public static let passiveTimeout: TimeInterval = 5

    /// The bounded extraction timeout (review N2): a hung tar cannot block
    /// `tob update` forever.
    public static let tarTimeoutSeconds: TimeInterval = 120

    /// The release asset name for Apple Silicon macOS (install.sh parity).
    public static let assetName = "tob-aarch64-apple-darwin.tar.gz"

    // MARK: - Platform guard

    /// The NUL-terminated C string inside one of `utsname`'s fixed-size
    /// tuples (the tuple's bytes are the string).
    private static func cString<T>(of field: T) -> String {
        withUnsafeBytes(of: field) { raw in
            guard let base = raw.baseAddress else { return "" }
            return String(cString: base.assumingMemoryBound(to: CChar.self))
        }
    }

    /// The install.sh platform gate, in-binary: release assets are Apple
    /// Silicon macOS only; every other platform is told plainly to build from
    /// source. The uname values are injectable so the guard is pinned without
    /// faking the host.
    public static func platformGuard(repo: String, system: String? = nil, machine: String? = nil, skip: Bool = false) throws {
        guard !skip else { return }
        var info = utsname()
        _ = withUnsafeMutablePointer(to: &info) { uname($0) }
        let sys = system ?? Self.cString(of: info.sysname)
        let mach = machine ?? Self.cString(of: info.machine)
        guard sys == "Darwin", mach == "arm64" else {
            if sys == "Darwin" {
                throw SelfUpdateError.unsupportedPlatform("""
                tob release assets are built for Apple Silicon macOS only.
                On an Intel Mac with macOS 15 or later, build from source: git clone https://github.com/\(repo).git && cd tob && swift build -c release
                """)
            }
            throw SelfUpdateError.unsupportedPlatform("""
            tob release assets are built for Apple Silicon macOS only.
            On Linux, build from source: git clone https://github.com/\(repo).git && cd tob && swift build -c release
            """)
        }
    }

    // MARK: - Fetch and download

    /// Fetch the latest release tag from the GitHub API. One bounded request,
    /// no retries: a non-200 or an unreachable host is a plain named failure.
    public static func fetchLatestRelease(config: SelfUpdateConfig) async throws -> SelfUpdateRelease {
        let url = config.apiBaseURL.appendingPathComponent("repos/\(config.repo)/releases/latest")
        var request = URLRequest(url: url)
        request.timeoutInterval = config.timeout
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("tob/\(config.currentVersion)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await getData(request, naming: url)
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let tag = json["tag_name"] as? String, !tag.isEmpty else {
            throw SelfUpdateError.releaseNotFound("the release JSON at \(url.absoluteString) carries no tag_name")
        }
        return SelfUpdateRelease(tag: tag)
    }

    /// One GET with the config's timeout and User-Agent, mapped to the plain
    /// network failure: transport errors and non-2xx both name the host.
    static func getData(_ request: URLRequest, naming url: URL) async throws -> (Data, Int) {
        let host = url.host ?? url.absoluteString
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw SelfUpdateError.network("cannot reach \(host): \(error.localizedDescription)")
        }
        guard let http = response as? HTTPURLResponse else {
            throw SelfUpdateError.network("no HTTP response from \(host)")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw SelfUpdateError.network("HTTP \(http.statusCode) from \(host)")
        }
        return (data, http.statusCode)
    }

    // MARK: - Verify and install

    /// The SHA-256 of `data` as lowercase hex (the published checksum form).
    public static func sha256Hex(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    /// The full update: platform guard, fetch, download the asset and its
    /// published checksum, verify, extract, and atomically replace the binary
    /// (stage beside the destination, chmod 755, rename over — the `install
    /// -m 755` parity of install.sh, minus the in-place-overwrite trap).
    /// The old binary stays in place until the rename, so every failure path
    /// leaves it untouched.
    public static func runUpdate(config: SelfUpdateConfig, force: Bool = false) async throws -> SelfUpdateInstallResult {
        try platformGuard(repo: config.repo, skip: config.skipPlatformGuard)
        let release = try await fetchLatestRelease(config: config)
        // M2: an update must be strictly newer. A retracted, rolled-back or
        // behind-tag release refuses with a plain message naming both
        // versions; `--force` is the one way past the guard.
        guard force || SelfUpdate.isNewerVersion(release.version, config.currentVersion) else {
            throw SelfUpdateError.notNewer(
                "tob \(config.currentVersion) is at or ahead of the latest release (\(release.version)) — an update must be strictly newer (re-run with --force for an intentional downgrade)")
        }
        // M1: the tag-pinned channel — the bytes verified are the bytes of the
        // tag the command reports, even if "latest" moves mid-flight.
        let assetURL = config.downloadBaseURL
            .appendingPathComponent("download")
            .appendingPathComponent(release.tag)
            .appendingPathComponent(assetName)
        let (assetData, _) = try await getData(
            getRequest(assetURL, config: config), naming: assetURL)
        guard let checksumURL = URL(string: assetURL.absoluteString + ".sha256") else {
            throw SelfUpdateError.install("cannot build the checksum URL for \(assetName)")
        }
        let (checksumData, _) = try await getData(
            getRequest(checksumURL, config: config), naming: checksumURL)

        let published = String(decoding: checksumData, as: UTF8.self)
            .split(whereSeparator: { $0.isWhitespace || $0 == "*" })
            .first
            .map { String($0) }?
            .lowercased() ?? ""
        let actual = sha256Hex(assetData)
        guard !published.isEmpty, published == actual else {
            throw SelfUpdateError.checksumMismatch(
                expected: published.isEmpty ? "(no checksum published)" : published,
                actual: actual)
        }

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-update-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }
        let assetPath = tmp.appendingPathComponent(assetName)
        try assetData.write(to: assetPath)
        // N2: the extraction is bounded — a hung tar cannot block forever.
        let tar: Shell.Result
        do {
            tar = try Shell.run("/usr/bin/tar", arguments: ["-xzf", assetPath.path, "-C", tmp.path], timeout: Self.tarTimeoutSeconds)
        } catch {
            throw SelfUpdateError.install("tar could not extract \(assetName): \(error)")
        }
        guard tar.exitCode == 0 else {
            throw SelfUpdateError.install("tar could not extract \(assetName) (exit \(tar.exitCode))")
        }
        // B1: the only structural check on the extracted member used to be
        // "something named tob exists" — fileExists follows symlinks and is
        // true for a directory, so a mis-packaged asset (a `tob/` prefix, a
        // universal-bundle layout) was renamed over the working binary with
        // no rollback. Require a regular file, not a link, and a Mach-O image:
        // the published checksum proves the bytes, not that they are a binary
        // this machine can run.
        let extracted = tmp.appendingPathComponent("tob")
        let resourceValues = try? extracted.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard resourceValues?.isSymbolicLink != true, resourceValues?.isRegularFile == true else {
            throw SelfUpdateError.install("the release asset's 'tob' member is not a regular file — refusing to replace the installed binary")
        }
        guard Self.isMachOArm64Image(at: extracted) else {
            throw SelfUpdateError.install("the release asset's 'tob' member is not an arm64 Mach-O image — refusing to replace the installed binary")
        }

        try FileManager.default.createDirectory(at: config.installDir, withIntermediateDirectories: true)
        let finalURL = config.installDir.appendingPathComponent("tob")
        // B1: a bad release stays survivable — the outgoing binary is kept as
        // tob.prev beside the install before the rename consumes it.
        if FileManager.default.fileExists(atPath: finalURL.path) {
            let prevURL = config.installDir.appendingPathComponent("tob.prev")
            do {
                try? FileManager.default.removeItem(at: prevURL)
                try FileManager.default.copyItem(at: finalURL, to: prevURL)
            } catch {
                throw SelfUpdateError.install("cannot keep the outgoing binary as tob.prev: \(error.localizedDescription)")
            }
        }
        let stagingURL = config.installDir.appendingPathComponent(".tob-\(UUID().uuidString).new")
        do {
            try FileManager.default.copyItem(at: extracted, to: stagingURL)
            try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: stagingURL.path)
        } catch {
            // Every failure speaks: the staging copy and the mode fix are
            // mapped to a plain .install, never a raw escaping Cocoa error.
            try? FileManager.default.removeItem(at: stagingURL)
            throw SelfUpdateError.install("cannot stage the verified binary for install: \(error.localizedDescription)")
        }
        do {
            if FileManager.default.fileExists(atPath: finalURL.path) {
                // install.sh parity: install(1) unlinks the destination and
                // renames the new file in. FileManager's replaceItemAt does
                // this on Darwin but is not portable (the Linux corelibs
                // implementation fails on an existing destination), and the
                // outgoing binary is already kept as tob.prev above, so the
                // unlink-rename pair loses nothing.
                try FileManager.default.removeItem(at: finalURL)
                try FileManager.default.moveItem(at: stagingURL, to: finalURL)
            } else {
                // First install on this machine: no outgoing binary to
                // replace, so the staged file just moves into place.
                try FileManager.default.moveItem(at: stagingURL, to: finalURL)
            }
        } catch {
            try? FileManager.default.removeItem(at: stagingURL)
            throw SelfUpdateError.install("cannot replace \(finalURL.path): \(error.localizedDescription)")
        }
        return SelfUpdateInstallResult(version: release.version, installedPath: finalURL.path)
    }

    private static func getRequest(_ url: URL, config: SelfUpdateConfig) -> URLRequest {
        var request = URLRequest(url: url)
        request.timeoutInterval = config.timeout
        request.setValue("tob/\(config.currentVersion)", forHTTPHeaderField: "User-Agent")
        return request
    }

    /// Whether the file at `url` is a Mach-O image THIS machine can run:
    /// a fat (universal) binary carries every architecture and passes on its
    /// magic alone; a thin image must carry CPU_TYPE_ARM64 (the asset name is
    /// aarch64-apple-darwin only). The "wrong artifact" sanity check of
    /// review B1, extended with the round-3 arch guard: the published
    /// checksum proves the bytes, not that they are a binary this machine
    /// can run. A wrong-arch image is recoverable via tob.prev, but a plain
    /// refusal beats a broken install.
    static func isMachOArm64Image(at url: URL) -> Bool {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return false }
        defer { try? handle.close() }
        guard let head = try? handle.read(upToCount: 8), head.count == 8 else { return false }
        func word(_ offset: Int, bigEndian: Bool) -> UInt32 {
            let b = bigEndian
                ? [head[offset], head[offset + 1], head[offset + 2], head[offset + 3]]
                : [head[offset + 3], head[offset + 2], head[offset + 1], head[offset]]
            return UInt32(b[0]) << 24 | UInt32(b[1]) << 16 | UInt32(b[2]) << 8 | UInt32(b[3])
        }
        switch word(0, bigEndian: true) {
        case 0xCAFEBABE, 0xBEBAFECA:
            return true // fat binary: carries every architecture
        case 0xCFFAEDFE, 0xCEFAEDFE:
            return word(4, bigEndian: false) == Self.cpuTypeArm64 // MH_MAGIC_64 / MH_MAGIC, LE
        case 0xFEEDFACF, 0xFEEDFACE:
            return word(4, bigEndian: true) == Self.cpuTypeArm64 // thin, big-endian
        default:
            return false
        }
    }

    /// CPU_TYPE_ARM64 — the cputype of the only architecture this asset name
    /// ships (tob-aarch64-apple-darwin.tar.gz).
    private static let cpuTypeArm64: UInt32 = 0x0100000C

    // MARK: - Daily stamp and the passive hint

    /// The stamp file location: `update-stamp.json` in the tob config
    /// directory (`TOB_CONFIG_HOME`, else `~/.config/tob`).
    public static func stampURL(configHome: URL) -> URL {
        configHome.appendingPathComponent("update-stamp.json", isDirectory: false)
    }

    /// Read the stamp; a missing, unreadable or malformed file is nil — the
    /// caller treats nil as stale, never as fresh.
    public static func readStamp(at url: URL) -> UpdateStamp? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(UpdateStamp.self, from: data)
    }

    /// Write the stamp (creating the config directory when needed). A failed
    /// write is the caller's silence, not a crash: the check already ran.
    public static func writeStamp(_ stamp: UpdateStamp, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        try encoder.encode(stamp).write(to: url, options: .atomic)
    }

    /// The UTC day string the stamp carries (`yyyy-MM-dd`).
    public static func utcDayString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    /// The passive check (AC3): a fresh stamp short-circuits with no network
    /// call; an absent, malformed or stale stamp means exactly one bounded
    /// call through `fetch`, whose release refreshes the stamp. A failed fetch
    /// is silent and leaves the stamp stale — a failed check is not a checked
    /// day, and nothing retries within this call.
    public static func passiveCheck(
        stampURL: URL,
        today: String,
        currentVersion: String,
        fetch: @Sendable () async throws -> SelfUpdateRelease
    ) async -> UpdateCheckOutcome {
        if let stamp = readStamp(at: stampURL), stamp.day == today {
            return .noCall
        }
        do {
            let release = try await fetch()
            try? writeStamp(UpdateStamp(day: today, latest: release.version), to: stampURL)
            return isNewerVersion(release.version, currentVersion)
                ? .newer(release.version)
                : .upToDate(release.version)
        } catch {
            return .offline
        }
    }

    /// The non-blocking hint line, rendered only when a newer release exists.
    public static func hintLine(latest: String) -> String {
        "ℹ️ tob \(latest) is available — run `tob update`"
    }

    /// The hint as the command surfaces use it: nil when the stamp is fresh,
    /// the release is current, or the network failed — the hint is silent in
    /// every case but a confirmed newer release. The fetch is injectable for
    /// tests; the default is one bounded call at `passiveTimeout`.
    public static func passiveHintLine(
        environment: [String: String] = ProcessInfo.processInfo.environment,
        today: String = utcDayString(Date()),
        fetch: (@Sendable () async throws -> SelfUpdateRelease)? = nil
    ) async -> String? {
        let configHome = SeatsConfig.configHome(in: environment)
        let url = stampURL(configHome: configHome)
        let outcome: UpdateCheckOutcome
        if let fetch {
            outcome = await passiveCheck(
                stampURL: url, today: today, currentVersion: TobKit.version, fetch: fetch)
        } else {
            let base: SelfUpdateConfig
            do {
                base = try SelfUpdateConfig.make(environment: environment)
            } catch {
                // A bad seam must not SILENTLY disable the hint: one stderr
                // line says the hint is off and why; stdout stays clean and
                // no check runs (round-3 minor).
                FileHandle.standardError.write(Data("tob: update hint disabled — \(error)\n".utf8))
                return nil
            }
            let config = SelfUpdateConfig(
                repo: base.repo,
                apiBaseURL: base.apiBaseURL,
                downloadBaseURL: base.downloadBaseURL,
                installDir: base.installDir,
                timeout: SelfUpdate.passiveTimeout,
                currentVersion: base.currentVersion)
            outcome = await passiveCheck(
                stampURL: url, today: today, currentVersion: config.currentVersion) {
                try await SelfUpdate.fetchLatestRelease(config: config)
            }
        }
        guard case .newer(let latest) = outcome else { return nil }
        return hintLine(latest: latest)
    }

    /// Whether `candidate` is a newer version than `current`: dotted
    /// components compared numerically (missing components read as zero), so
    /// 0.10.0 beats 0.9.0. A pre-release suffix is OLDER than the bare
    /// version (semver: 0.6.0-rc1 < 0.6.0, review N1) — never a string-compare
    /// win that would tell the user to "update" to an rc they already have.
    /// Two prereleases compare by suffix; a non-numeric core falls back to
    /// string comparison; equal versions are not newer.
    public static func isNewerVersion(_ candidate: String, _ current: String) -> Bool {
        let left = candidate.split(separator: ".").map(String.init)
        let right = current.split(separator: ".").map(String.init)
        for index in 0..<max(left.count, right.count) {
            let leftPart = index < left.count ? left[index] : "0"
            let rightPart = index < right.count ? right[index] : "0"
            let (leftCore, leftSuffix) = Self.splitVersionPart(leftPart)
            let (rightCore, rightSuffix) = Self.splitVersionPart(rightPart)
            if let leftNumber = leftCore, let rightNumber = rightCore {
                if leftNumber != rightNumber { return leftNumber > rightNumber }
                // Equal cores: the bare version beats its prerelease, and two
                // prereleases compare by suffix.
                if leftSuffix.isEmpty != rightSuffix.isEmpty { return leftSuffix.isEmpty }
                if leftSuffix != rightSuffix { return leftSuffix > rightSuffix }
            } else if leftPart != rightPart {
                return leftPart > rightPart
            }
        }
        return false
    }

    /// Split one dotted component into its numeric core and pre-release
    /// suffix: "1-rc1" → (1, "rc1"), "0" → (0, "").
    private static func splitVersionPart(_ part: String) -> (Int?, String) {
        guard let dash = part.firstIndex(of: "-") else { return (Int(part), "") }
        let core = String(part[part.startIndex..<dash])
        let suffix = String(part[part.index(after: dash)...])
        return (Int(core), suffix)
    }
}
