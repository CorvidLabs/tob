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
        subcommands: [ProvidersList.self, ProvidersTest.self]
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