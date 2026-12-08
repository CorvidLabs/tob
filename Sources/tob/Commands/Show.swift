// Show: read-only session/project inspection (moved verbatim in the
// Tob.swift family split — REQ-core-46).

import ArgumentParser
import Foundation
import TobKit

struct Show: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "show",
        abstract: "Show TOB's cross-project briefing (chough, specsync, vault, all memory domains)."
    )

    @Option(name: .shortAndLong, help: "Memory domain to show (default = all).")
    var domain: String?

    mutating func run() throws {
        let kit = TobKit()
        let fm = FileManager.default

        print("🧠 TOB context — \(kit.tobWorkspace.path)")
        print()

        // --- Chough: open session / health ---
        print("— chough —")
        let choughURL = kit.choughProject
        if fm.fileExists(atPath: choughURL.path) {
            let chough = ChoughClient(executable: kit.choughBinary, root: choughURL)
            do {
                let result = try chough.status()
                renderChoughStatus(result, indent: "  ")
            } catch {
                print("  (chough unavailable: \(error))")
            }
        } else {
            print("  (chough project not found)")
        }
        print()

        // --- SpecSync across projects ---
        print("— specsync —")
        let specProjects: [URL] = [
            kit.homeDirectory.appendingPathComponent("Development/CorvidLabs/chough", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/AppState", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/augur", isDirectory: true),
            kit.homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true),
        ]
        var anySpec = false
        for url in specProjects where fm.fileExists(atPath: url.path) {
            let hasSpec = fm.fileExists(atPath: url.appendingPathComponent(".specsync").path)
            guard hasSpec else { continue }
            anySpec = true
            let spec = SpecSyncClient(executable: kit.specsyncBinary, root: url)
            do {
                let result = try spec.check()
                let ok = result.exitCode == 0
                let status = ok ? "✓" : "✗"
                print("  \(status) \(url.lastPathComponent)")
                let summary = result.standardOutput
                    .components(separatedBy: .newlines)
                    .first { $0.contains("coverage") || $0.contains("unchanged") || $0.contains("failed") }
                    .map { "     \($0)" } ?? ""
                if !summary.isEmpty { print(summary) }
            } catch {
                print("  ✗ \(url.lastPathComponent) (unavailable: \(error))")
            }
        }
        if !anySpec {
            print("  (no projects with specsync records)")
        }
        print()

        // --- Vault: recent notes ---
        print("— vault (\(kit.vaultRoot.lastPathComponent)) —")
        let vaultRoot = Vault.resolvedRoot(kit.vaultRoot)
        if fm.fileExists(atPath: Vault.agentsDirectory(root: vaultRoot).path) {
            let recent = Vault.recentNotes(root: vaultRoot, limit: 5)
            if recent.isEmpty {
                print("  (no notes)")
            } else {
                for url in recent {
                    print("  • \(Vault.relativePath(of: url, root: vaultRoot))")
                }
            }
        } else {
            print("  (vault not found)")
        }
        print()

        // --- TOB memory by domain ---
        print("— memory —")
        let dir = Context.contextDir(kit: kit)
        let domains: [String]
        if let d = domain {
            domains = [d]
        } else {
            domains = Context.existingDomains(kit: kit)
        }

        var anyMemory = false
        for d in domains {
            let file = Context.contextFile(kit: kit, domain: d)
            if fm.fileExists(atPath: file.path) {
                anyMemory = true
                let contents = try String(contentsOf: file, encoding: .utf8)
                let trimmed = contents.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    print("  [\(d)]")
                    print(trimmed)
                    print()
                }
            }
        }

        // Backward-compat: legacy flat context.md
        let legacy = Context.legacyContextFile(kit: kit)
        if fm.fileExists(atPath: legacy.path) && domain == nil {
            anyMemory = true
            let contents = try String(contentsOf: legacy, encoding: .utf8)
            let trimmed = contents.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                print("  [general — legacy context.md]")
                print(trimmed)
                print()
            }
        }

        if !anyMemory {
            print("  (no durable context yet — use `tob context remember <text>` to start)")
        }
        print()
        print("🏁 context briefing complete")
    }
}

/// `tob context remember <text> [--domain <name>]` — append a dated entry to a memory domain.
