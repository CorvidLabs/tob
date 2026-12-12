import ArgumentParser
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import TobKit

// MARK: - omlx usage

/**
 * `tob omlx usage` — the daily usage snapshot (REQ-omlx-10).
 *
 * It reads the same oMLX usage report `tob omlx status` reads and records one
 * JSON row per (day, model) in the daily history file, so a day's numbers are
 * kept after the server's own window moves on. Re-running it on the same day
 * updates that day's rows instead of duplicating them. `--json` prints the rows
 * it wrote. Nothing here prints a key or a token (TOB-4).
 */
struct OmlxUsageSnapshot: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "usage",
        abstract: "Record today's oMLX usage per model into the daily history file (idempotent)."
    )

    @Option(name: .shortAndLong, help: "Base URL of the oMLX server (default: http://127.0.0.1:8000).")
    var url: String?

    @Option(name: .shortAndLong, help: "Usage range: today | yesterday | 7d | 30d | 90d | month (default: today).")
    var range: String?

    @Flag(help: "Print the recorded rows as one JSON object instead of the summary.")
    var json: Bool = false

    mutating func run() async throws {
        do {
            _ = try await Self.record(url: url, range: range, json: json, session: nil, fileURL: nil)
        } catch let error as OmlxClientError {
            if case .unreachable(let target) = error {
                print("oMLX is not reachable at \(target) (start it with: omlx start)")
            } else {
                FileHandle.standardError.write(Data("tob omlx usage failed: \(error)\n".utf8))
            }
            throw ExitCode(1)
        } catch {
            FileHandle.standardError.write(Data("tob omlx usage failed: \(error)\n".utf8))
            throw ExitCode(1)
        }
    }

    /// The snapshot the CLI runs: fetch the usage report, merge it into the
    /// history file and report what was written. `session` and `fileURL` are
    /// the test seams — the command passes nil for both and gets the live
    /// transport and the real history file.
    static func record(
        url: String?,
        range: String?,
        json: Bool,
        session: URLSession?,
        fileURL: URL?
    ) async throws -> [OmlxUsageRow] {
        let baseURL = OmlxClient.baseURL(from: url)
        let client = OmlxClient(
            baseURL: baseURL,
            apiKey: OmlxClient.resolveAPIKey(),
            session: session ?? URLSession(configuration: URLSessionConfiguration.default)
        )
        let rangeValue = normalizeUsageRange(range)
        let usage = try await client.fetchUsage(range: rangeValue)

        let destination = fileURL ?? OmlxUsageHistory.fileURL(
            env: ProcessInfo.processInfo.environment["TOB_USAGE"],
            home: URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        )
        let date = OmlxUsageHistory.today()
        let result = try OmlxUsageHistory.record(usage: usage, date: date, at: destination)
        if result.skipped > 0 {
            FileHandle.standardError.write(Data(
                "warning: \(result.skipped) unreadable line(s) in \(destination.path) were not merged\n".utf8
            ))
        }

        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            if let data = try? encoder.encode(result.rows), let printed = String(data: data, encoding: .utf8) {
                print(printed)
            } else {
                FileHandle.standardError.write(Data("failed to encode the oMLX usage rows\n".utf8))
                throw ExitCode(1)
            }
            return result.rows
        }

        print("📈 tob omlx usage — \(date) (range \(rangeValue))")
        for row in result.rows {
            print(
                "  \(row.model): \(row.requests) req, \(formatTokenCount(Double(row.promptTokens))) prompt, "
                    + "\(formatTokenCount(Double(row.completionTokens))) completion, "
                    + "\(formatTps(row.generationTps)) tok/s"
            )
        }
        if result.rows.isEmpty {
            print("  (the server reported no models for this range)")
        }
        print("🏁 wrote \(result.rows.count) row(s) to \(destination.path)")
        return result.rows
    }
}
