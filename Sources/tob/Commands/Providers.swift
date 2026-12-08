import ArgumentParser
import Foundation
import TobKit

// MARK: - providers

/**
 * The provider registry (REQ-core-50, slice 1): profiles in
 * `~/.config/tob/providers.toml` resolved by explicit name, probed per
 * docs/DESIGN-provider-layer.md §6/§12 as amended by the 2026-12-04 council
 * round. Additive slice: the shared Pi registry, `tob omlx status` and every
 * Herdr template stay authoritative and unchanged.
 *
 * `list` is read-only over the config file and never touches the Keychain;
 * `test <name>` probes with a 5s timeout, refuses cross-origin redirects,
 * runs the `/health` pre-probe only for the built-in omlx profile, sends no
 * Authorization header for a keyless profile, and never prints a key or a
 * 401 body.
 */
struct Providers: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "providers",
        abstract: "Provider profiles (providers.toml): list them, probe one.",
        subcommands: [ProvidersList.self, ProvidersKey.self, ProvidersTest.self]
    )
}

/// `tob providers list` — print configured profiles (config-only, no Keychain).
struct ProvidersList: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list",
        abstract: "List provider profiles with base URLs, key refs and model counts."
    )

    @Flag(help: "Print one JSON array instead of the aligned table.")
    var json: Bool = false

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let url = ProviderRegistry.defaultURL(env: env)
        let registry: ProviderRegistry
        do {
            registry = try ProviderRegistry.load(url: url)
        } catch let error as ProviderRegistryError {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        }
        if json {
            let entries: [[String: Any]] = registry.profiles.map { profile in
                var entry: [String: Any] = [
                    "name": profile.name,
                    "base_url": profile.baseURL.absoluteString,
                    "models": profile.models.sorted { $0.key < $1.key }.map { id, model in
                        ["id": id, "context_window": model.contextWindow, "max_tokens": model.maxTokens]
                    },
                    "model_count": profile.models.count,
                ]
                if let ref = profile.apiKeyRef { entry["api_key_ref"] = ref }
                return entry
            }
            let data = try JSONSerialization.data(withJSONObject: entries, options: [.prettyPrinted, .sortedKeys])
            print(String(decoding: data, as: UTF8.self))
            return
        }
        guard !registry.profiles.isEmpty else {
            print("providers: no profiles configured in \(url.path)")
            return
        }
        let nameWidth = max("NAME".count, registry.profiles.map(\.name.count).max() ?? 0)
        let baseWidth = max("BASE URL".count, registry.profiles.map { $0.baseURL.absoluteString.count }.max() ?? 0)
        print("\(pad("NAME", nameWidth))  \(pad("BASE URL", baseWidth))  KEY REF  MODELS")
        for profile in registry.profiles {
            let ref = profile.apiKeyRef ?? "(keyless)"
            print("\(pad(profile.name, nameWidth))  \(pad(profile.baseURL.absoluteString, baseWidth))  \(ref)  \(profile.models.count)")
        }
    }

    private func pad(_ s: String, _ width: Int) -> String {
        s.count >= width ? s : s + String(repeating: " ", count: width - s.count)
    }
}

/// `tob providers key <name>` — store the named profile's API key in its
/// origin-namespaced Keychain item, reading the secret from stdin (no echo); the key
/// never touches argv, env or a config file (design §7, F12 residual).
struct ProvidersKey: ParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "key",
        abstract: "Store the named profile's API key, read from stdin, in its origin-namespaced Keychain item (the key never touches argv)."
    )

    @Argument(help: "Provider profile name.")
    var name: String

    // Test seams: real-path tests point these at fakes without touching the machine's
    // real Keychain (the binary real-path test drives the built `tob` with a fake
    // `security` on PATH and a piped stdin — the way the command is really called).
    var securityExecutableOverride: String?
    var configHomeOverride: URL?

    mutating func run() throws {
        do {
            // Load the profile from providers.toml directly (base_url validation only) —
            // NOT a Keychain-resolving resolve: this command is what creates the item on
            // first run, so resolving the key here would be circular (design §7 sketch,
            // Astra delta round 4).
            let url = configHomeOverride?.appendingPathComponent("providers.toml")
                ?? ProviderRegistry.defaultURL(env: ProcessInfo.processInfo.environment)
            let registry = try ProviderRegistry.load(url: url)
            guard let profile = registry.profiles.first(where: { $0.name == name }) else {
                throw ProviderRegistryError.unknownProfile(name, url.path)
            }
            // Refuse a declared api_key_ref that does not match the profile's own origin
            // (§3.2), and a keyless profile — the message names the ref line to add.
            guard let declared = profile.apiKeyRef, !declared.isEmpty else {
                let expected = ProviderRegistry.originNamespace(baseURL: profile.baseURL, profile: profile.name)
                throw ProviderRegistryError.invalidProfile(profile.name, "api_key_ref missing — add \(expected) under [providers.\(profile.name)] (§3.2)")
            }
            let expected = ProviderRegistry.originNamespace(baseURL: profile.baseURL, profile: profile.name)
            guard declared == expected else {
                throw ProviderRegistryError.invalidProfile(profile.name, "api_key_ref \(declared) is not origin-namespaced for this profile — expected \(expected) (§3.2)")
            }
            let ref = declared
            // The secret arrives on stdin, never argv (F12).
            let secret = Self.readSecretFromStdin()
            _ = try ProviderRegistry.storeKey(
                ref: ref,
                account: profile.name,
                secret: secret,
                securityExecutable: securityExecutableOverride
            )
            print("stored key for profile \(profile.name) at Keychain item \(ref) (\(ProviderRegistry.maskKey(secret)))")
        } catch {
            FileHandle.standardError.write(Data("tob providers key: \(String(describing: error))\n".utf8))
            throw ExitCode(1)
        }
    }

    /// Read the secret from stdin — never argv (F12). Echo is suppressed only when
    /// stdin is a terminal (the design's "no echo"); a pipe or redirect is not echoed by
    /// the terminal anyway. Surrounding whitespace (including the trailing newline of
    /// `echo`) is trimmed; a key is one line.
    static func readSecretFromStdin() -> String {
        #if canImport(Darwin)
        var original: termios?
        if isatty(STDIN_FILENO) == 1 {
            var settings = termios()
            if tcgetattr(STDIN_FILENO, &settings) == 0 {
                original = settings
                var quiet = settings
                quiet.c_lflag &= ~tcflag_t(ECHO)
                tcsetattr(STDIN_FILENO, TCSAFLUSH, &quiet)
            }
        }
        let data = FileHandle.standardInput.readDataToEndOfFile()
        if var original {
            tcsetattr(STDIN_FILENO, TCSAFLUSH, &original)
            FileHandle.standardError.write(Data("\n".utf8))
        }
        let text = String(data: data, encoding: .utf8) ?? ""
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
        #else
        let data = FileHandle.standardInput.readDataToEndOfFile()
        let text = String(data: data, encoding: .utf8) ?? ""
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
        #endif
    }
}

/// `tob providers test <name>` — probe one profile (§6/§12 council rules).
struct ProvidersTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "test",
        abstract: "Probe one provider profile: reachability, auth, model availability."
    )

    @Argument(help: "The profile name to probe (resolve is by explicit name; no built-in default).")
    var name: String

    mutating func run() async throws {
        let env = ProcessInfo.processInfo.environment
        let url = ProviderRegistry.defaultURL(env: env)
        do {
            let registry = try ProviderRegistry.load(url: url)
            let (profile, key) = try ProviderRegistry.resolve(name: name, in: registry)
            let result = try await ProviderProbe.run(profile: profile, key: key)
            print(result.summary)
            if result.ok { return }
            throw ExitCode(1)
        } catch let error as ProviderRegistryError {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        } catch let error as ProviderProbeFailure {
            FileHandle.standardError.write(Data("\(error)\n".utf8))
            throw ExitCode(1)
        }
    }
}