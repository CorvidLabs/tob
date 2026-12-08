import ArgumentParser
import Foundation
import TobKit
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/**
 * `tob providers` — the provider-layer commands of docs/DESIGN-provider-layer.md §7.
 *
 * Council F12 of the v0.4.0 review (the "F12 residual"), fixed here: a key is stored by
 * a command that reads the secret from stdin into its origin-namespaced Keychain item
 * (`tob providers key <name>`) — the key never touches argv, the environment or a config
 * file — and `tob providers test <name>` reports a 401 with the masked key only, so no
 * secret reaches output (TOB-4).
 */
struct Providers: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "providers",
        abstract: "Manage OpenAI-compatible provider profiles (keys stay off argv).",
        discussion: """
        Profiles live in ~/.config/tob/providers.toml as [providers.<name>] tables. A key
        is stored with `tob providers key <name>`, which reads the secret from stdin into
        the origin-namespaced Keychain item tob.<host>:<port>/<profile>; the key never
        touches argv, the environment or the config file. `tob providers test <name>`
        probes the profile with the generic OpenAI-compatible /models probe and reports a
        401 with the masked key only — no secret reaches output.
        """,
        subcommands: [ProvidersKey.self, ProvidersTest.self]
    )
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
            let home = configHomeOverride ?? SeatsConfig.homeDirectory
            // Load the profile from providers.toml directly (base_url validation only) —
            // NOT a Keychain-resolving resolve: this command is what creates the item on
            // first run, so resolving the key here would be circular (design §7 sketch,
            // Astra delta round 4).
            let profile = try ProviderRegistry.loadFromFile(name: name, inHome: home)
            // Refuse a declared api_key_ref that does not match the profile's own origin
            // (§3.2), and a keyless profile — the message names the ref line to add.
            let ref = try ProviderRegistry.validatedKeyRef(profile)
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

/// `tob providers test <name>` — probe the named profile with the generic
/// OpenAI-compatible `/models` probe (design §6, F12): exit 0 ok, 1 unreachable or
/// unauthenticated. A 401 reports the MASKED key only; the response body — which may
/// echo the key — is never printed (TOB-4).
struct ProvidersTest: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "test",
        abstract: "Probe a provider profile (generic /models); exit 0 ok, 1 unreachable or unauthenticated."
    )

    @Argument(help: "Provider profile name.")
    var name: String

    // Test seams: the session seam is the URLProtocol-level fake the design calls for
    // (§12: no live server, no mock server process).
    var securityExecutableOverride: String?
    var configHomeOverride: URL?
    var sessionOverride: URLSession?

    mutating func run() async throws {
        var failure: ExitCode?
        do {
            let home = configHomeOverride ?? SeatsConfig.homeDirectory
            let profile = try ProviderRegistry.loadFromFile(name: name, inHome: home)
            var key: String?
            if let declared = profile.apiKeyRef, !declared.isEmpty {
                // The declared ref must be the profile's own origin ref (§3.2/§4: the
                // pair is indivisible), and the Keychain must resolve it — a declared ref
                // that names no item fails loudly here, never silently (TOB-2).
                let ref = try ProviderRegistry.validatedKeyRef(profile)
                switch try ProviderRegistry.lookupKey(ref: ref, securityExecutable: securityExecutableOverride) {
                case .value(let stored):
                    key = stored
                case .empty:
                    throw ProviderRegistryError.emptyStoredKey(ref)
                case .missing:
                    throw ProviderRegistryError.noKeyStored(profile.name, ref)
                }
            }
            let outcome = await ProviderProbe.probe(profile: profile, key: key, session: sessionOverride)
            let line = ProviderProbe.reportLine(outcome: outcome, profile: profile)
            switch outcome {
            case .ok:
                print(line)
            case .unauthenticated, .unexpectedStatus, .unreachable:
                // Failure lines ride stderr, keeping stdout clean (Q6-5); the masked key
                // is the only key material this line can carry (TOB-4, F12).
                FileHandle.standardError.write(Data((line + "\n").utf8))
                failure = ExitCode(1)
            }
        } catch {
            FileHandle.standardError.write(Data("tob providers test: \(String(describing: error))\n".utf8))
            failure = ExitCode(1)
        }
        if let failure { throw failure }
    }
}

extension ProvidersTest: Decodable {
    /// `ParsableArguments: Decodable`, but the `sessionOverride` seam is not an argv
    /// input and not decodable — so the conformance is spelled out: the decoder fills
    /// the parsed argument, and the test seams keep their nil defaults.
    private enum CodingKeys: String, CodingKey {
        case name
    }

    init(from decoder: Decoder) throws {
        let containers = try decoder.container(keyedBy: CodingKeys.self)
        name = try containers.decode(String.self, forKey: .name)
        securityExecutableOverride = nil
        configHomeOverride = nil
        sessionOverride = nil
    }
}
