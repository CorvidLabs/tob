import ArgumentParser
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
@testable import TobKit

/**
 * F12 (v0.4.0 review, provider layer): off-argv keys and the masked-key 401 report
 * (docs/DESIGN-provider-layer.md §6–§7, the "F12 residual": there must be a command to
 * store a key off argv, and a 401 must report a masked key so no secret reaches output;
 * TOB-4: tob never prints a secret).
 *
 * The real-path tests drive the BUILT tob binary the way a user does: a temp HOME with
 * providers.toml, a fake `security` on PATH that records every argv line (proof the
 * secret never rides argv) and stands in for the Keychain, and the secret piped on
 * stdin. They fail before the fix — the binary answers "unexpected arguments" for
 * `providers` — and pass after. Every key here is a fake (TOB-4: tests never use a
 * real secret, and none is ever committed).
 */
final class ProviderKeysTests: XCTestCase {

    // MARK: - real-path helpers

    /// The built `tob` binary sits next to the xctest bundle in SwiftPM's build
    /// directory (the same lookup TobCommandTests uses).
    private var tobBinaryURL: URL? {
        var url = Bundle(for: ProviderKeysTests.self).bundleURL
        url.deleteLastPathComponent()
        let binary = url.appendingPathComponent("tob")
        return FileManager.default.isExecutableFile(atPath: binary.path) ? binary : nil
    }

    /// A fake `security` executable plus its argv log and Keychain state directory.
    ///
    /// The script mimics the real tool's measured behaviour (macOS 15, 2026-12-07):
    /// `add-generic-password -w` with no value prompts twice (password, then retype),
    /// it exits 0 even when the two prompts disagree, and a single piped line can
    /// leave it storing an EMPTY password. `find-generic-password -w` prints the value
    /// plus a newline, and exits 44 when the item is missing.
    private struct FakeSecurity {
        let directory: URL
        let executable: URL
        let logPath: URL
        let statePath: URL

        /// The state file name the fake uses for a service name (slashes cannot be
        /// file-name safe; the origin-namespaced ref `tob.<host>:<port>/<profile>` carries one).
        func stateFile(forService service: String) -> URL {
            statePath.appendingPathComponent(service.replacingOccurrences(of: "/", with: "_"), isDirectory: false)
        }
    }

    private func makeFakeSecurity() throws -> FakeSecurity {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-f12-security-\(UUID().uuidString)", isDirectory: true)
        let state = root.appendingPathComponent("state", isDirectory: true)
        try FileManager.default.createDirectory(at: state, withIntermediateDirectories: true)
        let executable = root.appendingPathComponent("security", isDirectory: false)
        let logPath = root.appendingPathComponent("argv.log", isDirectory: false)
        let script = """
        #!/bin/sh
        # Fake `security` for the F12 real-path tests: records argv, stands in for the
        # Keychain with a state directory, mimics the real tool's measured quirks.
        log="${FAKE_SECURITY_LOG:?FAKE_SECURITY_LOG not set}"
        state="${FAKE_SECURITY_STATE:?FAKE_SECURITY_STATE not set}"
        mkdir -p "$state"
        printf 'ARGV:%s\\n' "$*" >> "$log"
        cmd="$1"
        service=""
        while [ $# -gt 0 ]; do
          case "$1" in
            -s) service="$2"; shift 2 ;;
            *) shift ;;
          esac
        done
        safe=$(printf '%s' "$service" | tr '/' '_')
        case "$cmd" in
          add-generic-password)
            input=$(cat)
            pw=$(printf '%s' "$input" | sed -n '1p')
            retype=$(printf '%s' "$input" | sed -n '2p')
            if [ -z "$pw" ] || [ "$pw" != "$retype" ]; then
              echo "passwords don't match" >&2
              exit 0
            fi
            printf '%s' "$pw" > "$state/$safe"
            ;;
          find-generic-password)
            if [ -f "$state/$safe" ]; then
              cat "$state/$safe"
              echo
            else
              echo "security: SecKeychainSearchCopyNext: The specified item could not be found in the keychain." >&2
              exit 44
            fi
            ;;
          *)
            exit 0
            ;;
        esac
        """
        try script.write(to: executable, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: executable.path)
        return FakeSecurity(directory: root, executable: executable, logPath: logPath, statePath: state)
    }

    /// A temp config home holding `providers.toml` under `.config/tob` (the binary's
    /// HOME resolution lands there). `home` is the fake HOME for the binary's env; the
    /// API-level tests pass `configHome` as `inHome:` (the seats-config convention: the
    /// config home already ends at `.config/tob`).
    private struct FakeHome {
        let home: URL
        let configHome: URL
    }

    private func makeConfigHome(providersToml: String) throws -> FakeHome {
        let home = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-f12-home-\(UUID().uuidString)", isDirectory: true)
        let config = home.appendingPathComponent(".config/tob", isDirectory: true)
        try FileManager.default.createDirectory(at: config, withIntermediateDirectories: true)
        try providersToml.write(to: config.appendingPathComponent("providers.toml", isDirectory: false), atomically: true, encoding: .utf8)
        return FakeHome(home: home, configHome: config)
    }

    private struct TobRun {
        let status: Int32
        let stdout: String
        let stderr: String
    }

    /// Run the real `tob` binary with a temp HOME, an optional PATH prepend and a
    /// piped stdin; bounded wait (these commands are seconds, never minutes).
    private func runTob(
        _ arguments: [String],
        stdin: String = "",
        home: URL,
        pathPrepend: [URL] = [],
        extraEnv: [String: String] = [:]
    ) throws -> TobRun {
        guard let binary = tobBinaryURL else {
            fatalError("the built tob binary is not next to the xctest bundle (\(Bundle(for: ProviderKeysTests.self).bundleURL.path)); build before testing — the real-path suite must not silently skip")
        }
        var env = ProcessInfo.processInfo.environment
        env["HOME"] = home.path
        // Hermetic against sibling suites' env leaks: the config home is the fake
        // home's own .config/tob, whatever any concurrent test set TOB_CONFIG_HOME to.
        env["TOB_CONFIG_HOME"] = home.appendingPathComponent(".config/tob").path
        if !pathPrepend.isEmpty {
            let dirs = pathPrepend.map(\.path) + [env["PATH"] ?? "/usr/bin:/bin"]
            env["PATH"] = dirs.joined(separator: ":")
        }
        for (key, value) in extraEnv { env[key] = value }

        let task = Process()
        task.executableURL = binary
        task.arguments = arguments
        task.environment = env
        let outPipe = Pipe()
        let errPipe = Pipe()
        let inPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe
        task.standardInput = inPipe
        try task.run()
        if let data = stdin.data(using: .utf8) {
            inPipe.fileHandleForWriting.write(data)
        }
        inPipe.fileHandleForWriting.closeFile()
        let deadline = Date().addingTimeInterval(30)
        while task.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if task.isRunning {
            task.terminate()
            throw NSError(domain: "tob.test", code: 2, userInfo: [NSLocalizedDescriptionKey: "tob \(arguments.joined(separator: " ")) did not exit within 30 s"])
        }
        let stdout = String(data: outPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        let stderr = String(data: errPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        return TobRun(status: task.terminationStatus, stdout: stdout, stderr: stderr)
    }

    // MARK: - F12 real path: the off-argv key store

    /// `tob providers key <name>` stores the piped secret in the origin-namespaced
    /// Keychain item: the secret never rides argv, never reaches output (the masked
    /// form may), and the stored item carries it. Red before the fix — the binary has
    /// no `providers` subcommand, so nothing is stored and the exit is 64.
    func testProvidersKeyStoresThePipedSecretOffArgvAndNeverPrintsIt() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "tob.127.0.0.1:8000/omlx"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }
        let secret = "sk-FAKE-\(UUID().uuidString.prefix(6).lowercased())0123456789abcd"

        let run = try runTob(
            ["providers", "key", "omlx"],
            stdin: secret + "\n",
            home: home.home,
            pathPrepend: [fake.directory],
            extraEnv: ["FAKE_SECURITY_LOG": fake.logPath.path, "FAKE_SECURITY_STATE": fake.statePath.path]
        )

        XCTAssertEqual(run.status, 0, "providers key must store the key; stdout: \(run.stdout) stderr: \(run.stderr)")
        let storedURL = fake.stateFile(forService: "tob.127.0.0.1:8000/omlx")
        guard FileManager.default.fileExists(atPath: storedURL.path) else {
            return XCTFail("the key was not stored under the origin-namespaced item tob.127.0.0.1:8000/omlx; stdout: \(run.stdout) stderr: \(run.stderr)")
        }
        let stored = (try? String(contentsOf: storedURL, encoding: .utf8)) ?? ""
        XCTAssertEqual(stored, secret, "the stored item must carry exactly the piped secret")
        let log = (try? String(contentsOf: fake.logPath, encoding: .utf8)) ?? ""
        XCTAssertFalse(log.contains(secret), "the secret must never ride the security argv (F12/TOB-4): \(log)")
        XCTAssertFalse(run.stdout.contains(secret), "the secret must never reach stdout: \(run.stdout)")
        XCTAssertFalse(run.stderr.contains(secret), "the secret must never reach stderr: \(run.stderr)")
        XCTAssertTrue(run.stdout.contains(String(secret.suffix(4))), "the confirmation reports the masked key (last 4): \(run.stdout)")
    }

    /// A profile whose declared `api_key_ref` does not match its base_url's origin is
    /// refused before anything is stored: the key may only ever live under
    /// `tob.<host>:<port>/<profile>` derived from the profile's own base_url (§3.2).
    /// Red before the fix — the binary has no `providers` subcommand at all.
    func testProvidersKeyRefusesAKeyRefThatDoesNotMatchTheProfileOrigin() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "omlx-agents"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }
        let secret = "sk-FAKE-\(UUID().uuidString.prefix(6).lowercased())0123456789abcd"

        let run = try runTob(
            ["providers", "key", "omlx"],
            stdin: secret + "\n",
            home: home.home,
            pathPrepend: [fake.directory],
            extraEnv: ["FAKE_SECURITY_LOG": fake.logPath.path, "FAKE_SECURITY_STATE": fake.statePath.path]
        )

        XCTAssertEqual(run.status, 1, "a mismatched key ref must refuse with exit 1; stdout: \(run.stdout) stderr: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("omlx-agents"), "the refusal names the declared ref: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("tob.127.0.0.1:8000/omlx"), "the refusal names the required origin-namespaced ref: \(run.stderr)")
        let log = (try? String(contentsOf: fake.logPath, encoding: .utf8)) ?? ""
        XCTAssertFalse(log.contains("add-generic-password"), "nothing may be stored when the ref does not match the origin: \(log)")
        let entries = (try? FileManager.default.contentsOfDirectory(atPath: fake.statePath.path)) ?? []
        XCTAssertTrue(entries.isEmpty, "the Keychain state must stay empty on refusal: \(entries)")
        XCTAssertFalse(run.stdout.contains(secret), "the secret must never reach stdout: \(run.stdout)")
    }

    /// A keyless profile (no `api_key_ref` — valid old input, §3.2) is refused for key
    /// storage, and the refusal names the exact ref line to add. Red before the fix —
    /// no `providers` subcommand exists.
    func testProvidersKeyRefusesAKeylessProfileAndNamesTheRefToAdd() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        let home = try makeConfigHome(providersToml: """
        [providers.local]
        name = "local"
        base_url = "http://127.0.0.1:8080/v1"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }
        let secret = "sk-FAKE-\(UUID().uuidString.prefix(6).lowercased())0123456789abcd"

        let run = try runTob(
            ["providers", "key", "local"],
            stdin: secret + "\n",
            home: home.home,
            pathPrepend: [fake.directory],
            extraEnv: ["FAKE_SECURITY_LOG": fake.logPath.path, "FAKE_SECURITY_STATE": fake.statePath.path]
        )

        XCTAssertEqual(run.status, 1, "a keyless profile must refuse with exit 1; stdout: \(run.stdout) stderr: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("api_key_ref"), "the refusal names the field to add: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("tob.127.0.0.1:8080/local"), "the refusal names the derived origin ref: \(run.stderr)")
        let log = (try? String(contentsOf: fake.logPath, encoding: .utf8)) ?? ""
        XCTAssertFalse(log.contains("add-generic-password"), "nothing may be stored for a keyless profile: \(log)")
    }

    // MARK: - F12 real path: the probe's failure lines

    /// `tob providers test` on an unreachable provider fails plainly on stderr with
    /// exit 1, keeping stdout clean (the Q6-5 failure-line rule). Red before the fix —
    /// no `providers` subcommand exists.
    func testProvidersTestReportsAnUnreachableProviderPlainly() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        // Port 1 (tcpmux) has nothing listening on this machine: an immediate,
        // deterministic connection refusal without any DNS or server gamble.
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:1/v1"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }

        let run = try runTob(
            ["providers", "test", "omlx"],
            home: home.home,
            pathPrepend: [fake.directory],
            extraEnv: ["FAKE_SECURITY_LOG": fake.logPath.path, "FAKE_SECURITY_STATE": fake.statePath.path]
        )

        XCTAssertEqual(run.status, 1, "an unreachable provider must exit 1; stdout: \(run.stdout) stderr: \(run.stderr)")
        XCTAssertTrue(run.stderr.lowercased().contains("unreachable"), "the failure line says unreachable: \(run.stderr)")
        XCTAssertEqual(run.stdout.trimmingCharacters(in: .whitespacesAndNewlines), "", "failure lines ride stderr; stdout stays clean: \(run.stdout)")
    }

    /// `tob providers test` with no key stored fails loudly and names the command that
    /// stores it (TOB-2: a declared ref that the Keychain cannot resolve fails loudly
    /// at resolve/test time, never silently). Red before the fix — no `providers`
    /// subcommand exists.
    func testProvidersTestFailsLoudlyWhenNoKeyIsStoredAndNamesTheKeyCommand() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "tob.127.0.0.1:8000/omlx"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }

        let run = try runTob(
            ["providers", "test", "omlx"],
            home: home.home,
            pathPrepend: [fake.directory],
            extraEnv: ["FAKE_SECURITY_LOG": fake.logPath.path, "FAKE_SECURITY_STATE": fake.statePath.path]
        )

        XCTAssertEqual(run.status, 1, "a missing key must exit 1; stdout: \(run.stdout) stderr: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("tob providers key omlx"), "the failure names the command that stores the key: \(run.stderr)")
        XCTAssertTrue(run.stderr.contains("tob.127.0.0.1:8000/omlx"), "the failure names the Keychain item: \(run.stderr)")
    }

    // MARK: - masking (TOB-4)

    /// The masked form never contains the secret: a fixed-width mask for short values
    /// (revealing not even the length), the last four characters after a fixed mask for
    /// real keys, "(not set)" for no key.
    func testMaskKeyNeverContainsTheSecret() {
        XCTAssertEqual(ProviderRegistry.maskKey(nil), "(not set)")
        XCTAssertEqual(ProviderRegistry.maskKey(""), "(not set)")
        let short = "abc123"
        let shortMask = ProviderRegistry.maskKey(short)
        XCTAssertEqual(shortMask, "••••••••", "a short value gets a fixed-width mask that leaks nothing")
        XCTAssertFalse(shortMask.contains(short))
        let long = "sk-FAKE-0123456789abcdef"
        let longMask = ProviderRegistry.maskKey(long)
        XCTAssertEqual(longMask, "••••cdef")
        XCTAssertFalse(longMask.contains(long), "the mask must never contain the secret")
        XCTAssertFalse(longMask.contains("0123456789"), "the middle of the key never shows")
    }

    // MARK: - origin-namespaced refs (§3.2)

    /// The ref a profile's key must live under is derived from the profile's own
    /// base_url: `tob.<host>:<port>/<profile>`, the port defaulting from the scheme.
    func testOriginRefDerivesTheNamespacedName() {
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "http://127.0.0.1:8000/v1")!, profile: "omlx"),
            "tob.127.0.0.1:8000/omlx"
        )
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "https://api.openai.com/v1")!, profile: "openai"),
            "tob.api.openai.com:443/openai"
        )
        XCTAssertEqual(
            ProviderRegistry.originNamespace(baseURL: URL(string: "http://127.0.0.1:11434/v1")!, profile: "ollama"),
            "tob.127.0.0.1:11434/ollama"
        )
    }

    /// A legacy or foreign ref is refused before anything is stored; a keyless profile
    /// is refused with the exact ref line to add.
    func testResolveRefusesForeignRefsAndResolvesKeylessAsNil() throws {
        let registry = try ProviderRegistry.parse("[providers.omlx]\nbase_url = \"http://127.0.0.1:8000/v1\"\napi_key_ref = \"tob.127.0.0.1:8000/omlx\"", sourcePath: "providers.toml")
        let (profile, key) = try ProviderRegistry.resolve(name: "omlx", in: registry, keyResolver: { ref in
            XCTAssertEqual(ref, "tob.127.0.0.1:8000/omlx")
            return "resolved-key"
        })
        XCTAssertEqual(profile.name, "omlx")
        XCTAssertEqual(key, "resolved-key")
        let foreign = try ProviderRegistry.parse("[providers.omlx]\nbase_url = \"http://127.0.0.1:8000/v1\"\napi_key_ref = \"omlx-agents\"", sourcePath: "providers.toml")
        XCTAssertThrowsError(try ProviderRegistry.resolve(name: "omlx", in: foreign)) { error in
            guard case ProviderRegistryError.invalidProfile(let name, let message) = error else {
                return XCTFail("expected invalidProfile, got \(error)")
            }
            XCTAssertEqual(name, "omlx")
            XCTAssertTrue(message.contains("not origin-namespaced"))
        }
        let keyless = try ProviderRegistry.parse("[providers.local]\nbase_url = \"http://127.0.0.1:8080/v1\"", sourcePath: "providers.toml")
        let (keylessProfile, keylessKey) = try ProviderRegistry.resolve(name: "local", in: keyless)
        XCTAssertEqual(keylessProfile.name, "local")
        XCTAssertNil(keylessKey, "a keyless profile resolves no key (\u{00A7}4)")
    }

    // MARK: - profile loading (file validation only; old input still parses)

    func testLoadFromFileValidatesTheProfile() throws {
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1/"
        api_key_ref = "tob.127.0.0.1:8000/omlx"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }
        let profile = try ProviderRegistry.load(url: home.configHome.appendingPathComponent("providers.toml")).profiles.first(where: { $0.name == "omlx" })!
        XCTAssertEqual(profile.name, "omlx")
        XCTAssertEqual(profile.baseURL.absoluteString, "http://127.0.0.1:8000/v1", "the trailing slash is trimmed")
        XCTAssertEqual(profile.apiKeyRef, "tob.127.0.0.1:8000/omlx")

        let registry = try ProviderRegistry.load(url: home.configHome.appendingPathComponent("providers.toml"))
        XCTAssertNil(registry.profiles.first(where: { $0.name == "nope" }), "no profile named nope — resolve() would throw .unknownProfile for it")

        // A missing providers.toml is an honest missing-file error, never a crash
        // and never a silent fallback (there is no built-in default, §12).
        let emptyHome = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-f12-empty-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: emptyHome, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: emptyHome) }
        XCTAssertThrowsError(try ProviderRegistry.load(url: emptyHome.appendingPathComponent(".config/tob/providers.toml"))) { error in
            guard let registryError = error as? ProviderRegistryError, case .missingFile = registryError else {
                return XCTFail("expected .missingFile, got \(error)")
            }
        }

        // base_url rules (§3.2): required, http(s), https off loopback.
        let noBase = try makeConfigHome(providersToml: "[providers.x]\nname = \"x\"\n")
        defer { try? FileManager.default.removeItem(at: noBase.home) }
        XCTAssertThrowsError(try ProviderRegistry.load(url: noBase.configHome.appendingPathComponent("providers.toml"))) { error in
            guard case ProviderRegistryError.invalidProfile(let name, let message) = error else {
                return XCTFail("expected invalidProfile, got \(error)")
            }
            XCTAssertEqual(name, "x")
            XCTAssertTrue(message.contains("missing base_url"))
        }
        let remoteHttp = try makeConfigHome(providersToml: "[providers.cloud]\nbase_url = \"http://api.example.com/v1\"\n")
        defer { try? FileManager.default.removeItem(at: remoteHttp.home) }
        XCTAssertThrowsError(try ProviderRegistry.load(url: remoteHttp.configHome.appendingPathComponent("providers.toml"))) { error in
            guard case ProviderRegistryError.invalidProfile(let name, let message) = error else {
                return XCTFail("expected invalidProfile, got \(error)")
            }
            XCTAssertEqual(name, "cloud")
            XCTAssertTrue(message.contains("plain http"))
        }
        let garbage = try makeConfigHome(providersToml: "[providers.bad]\nbase_url = \"not a url\"\n")
        defer { try? FileManager.default.removeItem(at: garbage.home) }
        XCTAssertThrowsError(try ProviderRegistry.load(url: garbage.configHome.appendingPathComponent("providers.toml"))) { error in
            guard case ProviderRegistryError.invalidProfile(let name, let message) = error else {
                return XCTFail("expected invalidProfile, got \(error)")
            }
            XCTAssertEqual(name, "bad")
            XCTAssertTrue(message.contains("http(s) URL"))
        }

        // Old input still parses: a keyless profile (no api_key_ref) and an https remote
        // profile both load — the reader never grew a new required field.
        let keyless = try makeConfigHome(providersToml: "[providers.local]\nname = \"local\"\nbase_url = \"http://127.0.0.1:8080/v1\"\n")
        defer { try? FileManager.default.removeItem(at: keyless.home) }
        let keylessProfile = try ProviderRegistry.load(url: keyless.configHome.appendingPathComponent("providers.toml")).profiles.first(where: { $0.name == "local" })!
        XCTAssertNil(keylessProfile.apiKeyRef, "a keyless profile is valid old input (§3.2)")
        let cloud = try makeConfigHome(providersToml: "[providers.openai]\nbase_url = \"https://api.openai.com/v1\"\napi_key_ref = \"tob.api.openai.com:443/openai\"\n")
        defer { try? FileManager.default.removeItem(at: cloud.home) }
        let cloudProfile = try ProviderRegistry.load(url: cloud.configHome.appendingPathComponent("providers.toml")).profiles.first(where: { $0.name == "openai" })!
        XCTAssertEqual(cloudProfile.baseURL.absoluteString, "https://api.openai.com/v1")
    }

    // MARK: - Keychain store (the secret rides stdin, never argv)

    /// storeKey writes the secret to `security`'s stdin (fed twice: password + retype)
    /// and verifies by reading it back; the argv log proves the secret never rode argv.
    func testStoreKeyFeedsTheSecretOnStdinNeverArgv() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        try withFakeSecurityEnv(fake) {
            let secret = "sk-FAKE-\(UUID().uuidString.prefix(6).lowercased())0123456789abcd"
            let stored = try ProviderRegistry.storeKey(
                ref: "tob.127.0.0.1:8000/omlx", account: "omlx", secret: secret, securityExecutable: fake.executable.path
            )
            XCTAssertEqual(stored, secret)
            let log = (try? String(contentsOf: fake.logPath, encoding: .utf8)) ?? ""
            XCTAssertFalse(log.contains(secret), "the secret must never ride the security argv (F12/TOB-4): \(log)")
            XCTAssertTrue(log.contains("add-generic-password"), "the store went through security add-generic-password: \(log)")
            XCTAssertFalse(log.contains("-w sk-"), "no -w value may follow the flag on argv: \(log)")
            let storedFile = (try? String(contentsOf: fake.stateFile(forService: "tob.127.0.0.1:8000/omlx"), encoding: .utf8)) ?? ""
            XCTAssertEqual(storedFile, secret, "the item carries exactly the entered secret")
        }
    }

    /// Empty and multi-line stdin values are refused before `security` is ever launched
    /// (a key is one line; the double-prompt protocol cannot carry one).
    func testStoreKeyRefusesEmptyAndMultiLineSecrets() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        try withFakeSecurityEnv(fake) {
            XCTAssertThrowsError(
                try ProviderRegistry.storeKey(ref: "r", account: "a", secret: "  \n ", securityExecutable: fake.executable.path)
            ) { error in
                XCTAssertEqual(error as? ProviderRegistryError, .emptyKeyInput)
            }
            XCTAssertThrowsError(
                try ProviderRegistry.storeKey(ref: "r", account: "a", secret: "line1\nline2", securityExecutable: fake.executable.path)
            ) { error in
                XCTAssertEqual(error as? ProviderRegistryError, .multiLineKey)
            }
            XCTAssertFalse(FileManager.default.fileExists(atPath: fake.logPath.path), "security must never be launched for a refused value")
        }
    }

    /// lookupKey tells the three states apart: no item, the measured empty-value trap,
    /// and the stored secret.
    func testLookupKeyDistinguishesMissingEmptyAndValue() throws {
        let fake = try makeFakeSecurity()
        defer { try? FileManager.default.removeItem(at: fake.directory) }
        try withFakeSecurityEnv(fake) {
            XCTAssertEqual(
                try ProviderRegistry.lookupKey(ref: "tob.nothing:80/none", securityExecutable: fake.executable.path),
                .missing
            )
            let secret = "sk-FAKE-\(UUID().uuidString.prefix(6).lowercased())0123456789abcd"
            _ = try ProviderRegistry.storeKey(ref: "tob.value:80/v", account: "v", secret: secret, securityExecutable: fake.executable.path)
            XCTAssertEqual(
                try ProviderRegistry.lookupKey(ref: "tob.value:80/v", securityExecutable: fake.executable.path),
                .value(secret)
            )
            // The empty-value trap: an item that holds nothing reads back as .empty.
            try Data().write(to: fake.stateFile(forService: "tob.empty:80/e"))
            XCTAssertEqual(
                try ProviderRegistry.lookupKey(ref: "tob.empty:80/e", securityExecutable: fake.executable.path),
                .empty
            )
        }
    }

    /// Runs `body` with the fake security's env vars set, restoring the previous values.
    private func withFakeSecurityEnv(_ fake: FakeSecurity, _ body: () throws -> Void) rethrows {
        let keys = ["FAKE_SECURITY_LOG", "FAKE_SECURITY_STATE"]
        var previous: [String: String] = [:]
        for key in keys {
            previous[key] = getenv(key).map { String(cString: $0) }
        }
        setenv("FAKE_SECURITY_LOG", fake.logPath.path, 1)
        setenv("FAKE_SECURITY_STATE", fake.statePath.path, 1)
        defer {
            for key in keys {
                if let old = previous[key] { setenv(key, old, 1) } else { unsetenv(key) }
            }
        }
        try body()
    }

    // MARK: - the command's refusal paths without stdin (the success path is the binary test)

    /// `tob providers key` on a mismatched ref refuses with exit 1 BEFORE reading stdin
    /// (the command must never block a caller that has no key to pipe).
    func testProvidersKeyCommandRefusesMismatchedRefBeforeTouchingStdin() throws {
        let home = try makeConfigHome(providersToml: """
        [providers.omlx]
        name = "omlx"
        base_url = "http://127.0.0.1:8000/v1"
        api_key_ref = "omlx-agents"
        """)
        defer { try? FileManager.default.removeItem(at: home.home) }
        let parsed = try ProvidersKey.parseAsRoot(["omlx"])
        guard var command = parsed as? ProvidersKey else {
            return XCTFail("parseAsRoot did not resolve ProvidersKey, got \(parsed)")
        }
        command.configHomeOverride = home.configHome
        XCTAssertThrowsError(try command.run()) { error in
            XCTAssertTrue(error is ExitCode, "the refusal exits 1, got \(error)")
        }
    }

    // MARK: - CLI shape

    func testProvidersCommandsResolveAndRegisterOnTheRoot() throws {
        XCTAssertTrue(try Providers.parseAsRoot(["key", "omlx"]) is ProvidersKey)
        XCTAssertTrue(try Providers.parseAsRoot(["test", "omlx"]) is ProvidersTest)
        XCTAssertThrowsError(try Providers.parseAsRoot(["bogus"]), "an unknown providers subcommand is a usage error")
        XCTAssertTrue(
            Tob.configuration.subcommands.map { String(describing: $0) }.contains("Providers"),
            "the providers group is registered on the root command"
        )
    }

    // MARK: - the probe (URLProtocol-level fake: no live server, no mock server process — design §12)

    /// A 401 reports the MASKED key: the raw secret never reaches the report line, and
    /// neither does the response body — which in this fake ECHOES the secret, the exact
    /// F12 caution ("on a 401 the response body may echo a masked key … never logged or
    /// printed"). The request path pins the adopted probe: `<base>/models` with the
    /// version prefix `base_url` already carries — no double prefix.
    func testProbe401ReportsTheMaskedKeyAndNeverTheSecretOrTheBody() async throws {
        let secret = "sk-FAKE-401PROBE0123456789zzxy"
        let profile = ProviderProfile(name: "cloud", baseURL: URL(string: "https://f12-401.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        let result = try await ProviderProbe.run(profile: profile, key: secret, sessionConfiguration: makeFakeProbeSessionConfig())
        let line = result.summary
        XCTAssertFalse(result.ok)
        XCTAssertEqual(result.modelAvailability, [:])
        XCTAssertFalse(line.contains(secret), "the raw secret must never reach the report line (TOB-4): \(line)")
        XCTAssertFalse(line.contains("Incorrect API key provided"), "the response body must never reach the report line (F12): \(line)")
        XCTAssertTrue(line.contains(String(secret.suffix(4))), "the masked key identifies the rejected key: \(line)")
        XCTAssertTrue(line.contains("401"), "the line carries the status: \(line)")
    }

    /// A 403 takes the same masked path, and a keyless profile's 401 says plainly that
    /// the profile declares no key — never an invented one.
    func testProbe403AndKeyless401ReportHonestly() async throws {
        let secret = "sk-FAKE-403PROBE0123456789wxyz"
        let profile = ProviderProfile(name: "cloud", baseURL: URL(string: "https://f12-403.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        let result = try await ProviderProbe.run(profile: profile, key: secret, sessionConfiguration: makeFakeProbeSessionConfig())
        XCTAssertFalse(result.summary.contains(secret), "the raw secret must never reach the report line: \(result.summary)")
        XCTAssertTrue(result.summary.contains("403"), "the line carries the status: \(result.summary)")

        let keyless = ProviderProfile(name: "open", baseURL: URL(string: "https://f12-401.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        let keylessResult = try await ProviderProbe.run(profile: keyless, key: nil, sessionConfiguration: makeFakeProbeSessionConfig())
        XCTAssertTrue(keylessResult.summary.contains("401"), "the line carries the status: \(keylessResult.summary)")
        XCTAssertFalse(keylessResult.summary.contains("key ••"), "a profile that sent no key has no key to mask: \(keylessResult.summary)")
    }

    /// A 2xx counts the models (the generic probe's success surface), an unexpected
    /// status is reported as such, and a transport failure is the unreachable case —
    /// with the failure line naming the origin and the profile.
    func testProbeOkUnexpectedAndUnreachable() async throws {
        let profile = ProviderProfile(name: "local", baseURL: URL(string: "http://f12-ok.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        let ok = try await ProviderProbe.run(profile: profile, key: nil, sessionConfiguration: makeFakeProbeSessionConfig())
        XCTAssertTrue(ok.ok)
        XCTAssertEqual(ok.modelAvailability["a"], true)
        XCTAssertEqual(ok.modelAvailability["b"], true)

        let serverError = ProviderProfile(name: "local", baseURL: URL(string: "http://f12-500.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        let bad = try await ProviderProbe.run(profile: serverError, key: nil, sessionConfiguration: makeFakeProbeSessionConfig())
        XCTAssertFalse(bad.ok)
        XCTAssertTrue(bad.summary.contains("500"), "the unexpected status names itself: \(bad.summary)")

        let dead = ProviderProfile(name: "local", baseURL: URL(string: "http://f12-dead.invalid/v1")!, apiKeyRef: nil, models: ["a": ProviderModel(contextWindow: 8192, maxTokens: 4096), "b": ProviderModel(contextWindow: 8192, maxTokens: 4096)])
        do {
            _ = try await ProviderProbe.run(profile: dead, key: nil, sessionConfiguration: makeFakeProbeSessionConfig())
            XCTFail("a transport failure must throw, never return a result")
        } catch let error as ProviderProbeFailure {
            XCTAssertTrue(String(describing: error).contains("unreachable"), "the failure names the origin: \(error)")
            XCTAssertTrue(String(describing: error).contains("f12-dead.invalid"))
        }
    }

    /// The URLProtocol-level fake session (design §12: no live server, no mock server
    /// process). The response is a pure function of the request host, so there is no
    /// shared mutable state; every fake host must be asked for `<base>/models` — the
    /// fake FAILS any other path, pinning the no-double-prefix decision (F12).
    private func makeFakeProbeSessionConfig() -> URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FakeProviderURLProtocol.self]
        return configuration
    }
}

/// The probe fake: keyed purely off the request host (no statics), it fails any path
/// that is not exactly `/v1/models` — the generic probe of design §6 asks `<base>/models`
/// and `base_url` already carries the version prefix, so a double prefix is a test failure.
final class FakeProviderURLProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard request.url?.path == "/v1/models" else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }
        switch request.url?.host {
        case "f12-ok.invalid":
            respond(status: 200, body: Data(#"{"data":[{"id":"a"},{"id":"b"}]}"#.utf8))
        case "f12-401.invalid", "f12-403.invalid":
            // The body echoes the raw key the way a careless server might — tob must
            // never print it (F12/TOB-4). The status carries the case.
            let code = request.url?.host == "f12-401.invalid" ? 401 : 403
            let echoed = (request.value(forHTTPHeaderField: "Authorization") ?? "").replacingOccurrences(of: "Bearer ", with: "")
            respond(status: code, body: Data("{\"error\":{\"message\":\"Incorrect API key provided: \(echoed)\"}}".utf8))
        case "f12-500.invalid":
            respond(status: 500, body: Data(#"{"error":"boom"}"#.utf8))
        default:
            client?.urlProtocol(self, didFailWithError: URLError(.cannotConnectToHost))
        }
    }

    override func stopLoading() {}

    private func respond(status: Int, body: Data) {
        guard let url = request.url else { return }
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": "application/json"])
        if let response {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        client?.urlProtocol(self, didLoad: body)
        client?.urlProtocolDidFinishLoading(self)
    }
}
