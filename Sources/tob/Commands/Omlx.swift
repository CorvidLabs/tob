import ArgumentParser
import Foundation
import TobKit

// MARK: - omlx

/**
 * Local oMLX model server status.
 *
 * `tob omlx status` reads the local oMLX server (default `http://127.0.0.1:8000`,
 * override with `--url`) and prints a human-readable report with the sections
 * Server, Memory (with a text bar), Models (aligned table, ●/○ for loaded),
 * Usage (`--range`), Live, and SSD cache. `tob omlx status --json` prints one
 * combined JSON object (no secrets). `tob omlx usage` (OmlxUsage.swift) keeps
 * the same report as a daily history file.
 */
struct Omlx: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "omlx",
        abstract: "Local oMLX model server status (server, memory, models, usage, live, SSD cache).",
        subcommands: [OmlxStatus.self, OmlxUsageSnapshot.self]
    )
}

/// `tob omlx status` — report on the local oMLX server.
struct OmlxStatus: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show oMLX server status, memory, models, usage, live requests, and SSD cache."
    )

    @Option(name: .shortAndLong, help: "Base URL of the oMLX server (default: http://127.0.0.1:8000).")
    var url: String?

    @Option(name: .shortAndLong, help: "Usage range: today | yesterday | 7d | 30d | 90d | month (default: today).")
    var range: String?

    @Flag(help: "Print one combined JSON object instead of the pretty report.")
    var json: Bool = false

    mutating func run() async throws {
        let baseURL = OmlxClient.baseURL(from: url)
        // The key resolves lazily inside the client so the keychain probe
        // overlaps the transport warm-up and the local gathers instead of
        // serializing ahead of them.
        let client = OmlxClient(baseURL: baseURL, resolvesKey: { OmlxClient.resolveAPIKey() })
        let rangeValue = normalizeUsageRange(range)

        let status: OmlxServerStatus
        let models: OmlxModelsStatus
        let usage: OmlxUsage
        let cache: OmlxCacheInfo
        let service: OmlxServiceState
        do {
            // The five gathers are independent: run them concurrently. The
            // HTTP trio plus the local cache walk and the brew service probe
            // previously ran sequentially, which stacked their wall times;
            // structured concurrency overlaps them and the call now costs
            // roughly the slowest single gather.
            async let statusTask = client.fetchStatus()
            async let modelsTask = client.fetchModels()
            async let usageTask = client.fetchUsage(range: rangeValue)
            async let cacheTask = client.cacheInfo()
            async let serviceTask = client.serviceState()
            (status, models, usage, cache, service) = try await (
                statusTask, modelsTask, usageTask, cacheTask, serviceTask
            )
        } catch {
            if let clientError = error as? OmlxClientError {
                if case .unreachable(let url) = clientError {
                    print("oMLX is not reachable at \(url) (start it with: omlx start)")
                    throw ExitCode(1)
                }
            }
            FileHandle.standardError.write(Data("oMLX status failed: \(error)\n".utf8))
            throw ExitCode(1)
        }

        if json {
            let report = OmlxStatusReport(server: status, models: models, usage: usage, cache: cache, service: service)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(report), let printed = String(data: data, encoding: .utf8) {
                print(printed)
            } else {
                FileHandle.standardError.write(Data("failed to encode oMLX status JSON\n".utf8))
                throw ExitCode(1)
            }
            return
        }

        print("🖥️  tob omlx status — \(baseURL.absoluteString)")
        print()
        print("── Server ──")
        print("  status:            \(status.status ?? "-")")
        print("  version:           \(status.version ?? "-")")
        print("  uptime:            \(formatUptime(status.uptimeSeconds))")
        print("  models:            \(status.modelsLoaded ?? 0) loaded / \(status.modelsDiscovered ?? 0) discovered / \(status.modelsLoading ?? 0) loading")
        if let defaultModel = status.defaultModel {
            print("  default model:     \(defaultModel)")
        }
        if let kernels = status.customKernels, !kernels.isEmpty {
            let names = kernels.keys.sorted().joined(separator: ", ")
            print("  custom kernels:    \(names)")
        }
        print()

        print("── Memory ──")
        let memoryUsed = status.modelMemoryUsed ?? 0
        let memoryMax = status.modelMemoryMax ?? 0
        print("  model memory:      \(formatGiB(memoryUsed)) GiB / \(formatGiB(memoryMax)) GiB")
        let bar = textBar(used: memoryUsed, maximum: memoryMax, width: 30)
        let memoryPercent = memoryMax > 0 ? (memoryUsed / memoryMax) * 100 : 0
        print("  [\(bar)]  \(String(format: "%.0f", memoryPercent))%")
        print()

        print("── Models ──")
        renderOmlxModels(models.models ?? [])
        print()

        print("── Usage (\(rangeValue)) ──")
        renderOmlxUsage(usage)
        print()

        print("── Live ──")
        print("  active requests:  \(status.activeRequests ?? 0)")
        print("  waiting:          \(status.waitingRequests ?? 0)")
        print()

        print("── SSD cache ──")
        print("  cache dir:         \(cache.directory ?? "-")")
        print("  used:              \(formatGiB(cache.usedBytes)) GiB / \(formatGiB(cache.maxBytes)) GiB")
        print()

        print("🏁 tob omlx status complete")
    }

    /// Render the per-model table from `/v1/models/status`.
    private func renderOmlxModels(_ models: [OmlxModelStatus]) {
        guard !models.isEmpty else {
            print("  (no models reported)")
            return
        }
        var rows: [[String]] = []
        for model in models {
            let sizeBytes = model.actualSize ?? model.estimatedSize ?? 0
            let marker = model.loaded == true ? "●" : "○"
            let contextLength = model.modelContextLength.map { String(format: "%.0f", $0) } ?? "-"
            let efforts = (model.reasoningEfforts ?? model.reasoningLevels ?? []).joined(separator: ",")
            let pinned = model.pinned == true ? "yes" : "no"
            rows.append([
                marker,
                model.id ?? "-",
                "\(formatGiB(sizeBytes)) GiB",
                contextLength,
                efforts.isEmpty ? "-" : efforts,
                pinned,
            ])
        }
        let columnCount = rows.first?.count ?? 0
        var widths = Array(repeating: 0, count: columnCount)
        for row in rows {
            for (index, cell) in row.enumerated() where index < columnCount {
                if cell.count > widths[index] { widths[index] = cell.count }
            }
        }
        for row in rows {
            var line = "  "
            for (index, cell) in row.enumerated() where index < widths.count {
                let width = widths[index]
                var padded = cell
                if padded.count < width { padded += String(repeating: " ", count: width - padded.count) }
                line += padded
                if index < row.count - 1 { line += "  " }
            }
            print(line)
        }
    }

    /// Render the usage section for the requested range.
    private func renderOmlxUsage(_ usage: OmlxUsage) {
        let totals = usage.totals
        print("  requests:          \(totals?.requests ?? 0)")
        print("  prompt tokens:     \(formatTokenCount(totals?.promptTokens))")
        print("  completion tokens: \(formatTokenCount(totals?.completionTokens))")
        print("  cached tokens:     \(formatTokenCount(totals?.cachedTokens))")
        print("  total tokens:      \(formatTokenCount(totals?.totalTokens))")
        print("  cache efficiency:  \(formatPercent(totals?.cacheEfficiency))")
        print("  prefill tok/s:      \(formatTps(totals?.prefillTps))")
        print("  generation tok/s:   \(formatTps(totals?.generationTps))")
        if let models = usage.models, !models.isEmpty {
            print("  per model:")
            for model in models {
                print("    \(model.modelId ?? "-")  requests: \(model.requests ?? 0)  total tokens: \(formatTokenCount(model.totalTokens))")
            }
        }
    }
}
