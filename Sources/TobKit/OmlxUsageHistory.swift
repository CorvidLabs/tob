import Foundation

// MARK: - The daily row

/**
 * One daily usage row (REQ-omlx-10): `tob omlx usage` records the local oMLX
 * usage report as one row per (day, model) in the history file. The row carries
 * only usage numbers — never a key, a token or a server credential (TOB-4).
 */
public struct OmlxUsageRow: Codable, Equatable, @unchecked Sendable {
    /// The local calendar day the snapshot ran, `yyyy-MM-dd`.
    public let date: String
    /// The oMLX model id the numbers belong to.
    public let model: String
    /// Requests the server counted for this model in the range.
    public let requests: Int
    /// Completion tokens.
    public let completionTokens: Int
    /// Prompt tokens.
    public let promptTokens: Int
    /// Total tokens (prompt + completion as the server reports them).
    public let totalTokens: Int
    /// Generation throughput in tokens per second.
    public let generationTps: Double
    /// Seconds spent generating.
    public let generationSeconds: Double
    /// Cache efficiency as the server reports it (a fraction).
    public let cacheEfficiency: Double

    public init(
        date: String,
        model: String,
        requests: Int,
        completionTokens: Int,
        promptTokens: Int,
        totalTokens: Int,
        generationTps: Double,
        generationSeconds: Double,
        cacheEfficiency: Double
    ) {
        self.date = date
        self.model = model
        self.requests = requests
        self.completionTokens = completionTokens
        self.promptTokens = promptTokens
        self.totalTokens = totalTokens
        self.generationTps = generationTps
        self.generationSeconds = generationSeconds
        self.cacheEfficiency = cacheEfficiency
    }

    /// Map one reported model onto the row. A field the server omits is a zero:
    /// the row never invents a number the server did not report.
    public init(usage: OmlxUsageModel, date: String) {
        self.init(
            date: date,
            model: usage.modelId ?? "",
            requests: usage.requests ?? 0,
            completionTokens: Int((usage.completionTokens ?? 0).rounded()),
            promptTokens: Int((usage.promptTokens ?? 0).rounded()),
            totalTokens: Int((usage.totalTokens ?? 0).rounded()),
            generationTps: usage.generationTps ?? 0,
            generationSeconds: usage.generationSeconds ?? 0,
            cacheEfficiency: usage.cacheEfficiency ?? 0
        )
    }

    /// The merge key: one row per (day, model).
    var key: String { "\(date)/\(model)" }

    enum CodingKeys: String, CodingKey {
        case date
        case model
        case requests
        case completionTokens = "completion_tokens"
        case promptTokens = "prompt_tokens"
        case totalTokens = "total_tokens"
        case generationTps = "generation_tps"
        case generationSeconds = "generation_seconds"
        case cacheEfficiency = "cache_efficiency"
    }
}

// MARK: - The history file

/**
 * The daily usage history: one JSON object per line at
 * `~/.local/share/tob/usage/daily.jsonl`, overridable with `TOB_USAGE` (tests
 * pass a temp directory) exactly the way the evidence ledger honors `TOB_LEDGER`.
 *
 * Recording is idempotent: rows are merged on (date, model), so re-running the
 * command on the same day updates that day's rows instead of appending another
 * copy, and every other day's rows are left untouched.
 */
public enum OmlxUsageHistory {
    /// The history file's name inside the usage directory.
    public static let fileName = "daily.jsonl"

    /// The history file: `$TOB_USAGE/daily.jsonl`, else
    /// `<home>/.local/share/tob/usage/daily.jsonl`.
    public static func fileURL(env: String? = nil, home: URL) -> URL {
        var raw = home.appendingPathComponent(".local/share/tob/usage", isDirectory: true).path
        if let env, !env.trimmingCharacters(in: .whitespaces).isEmpty { raw = env }
        return URL(fileURLWithPath: (raw as NSString).expandingTildeInPath, isDirectory: false)
            .appendingPathComponent(fileName, isDirectory: false)
    }

    /// The local calendar day a snapshot is filed under, `yyyy-MM-dd`.
    public static func today(now: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: now)
    }

    /// Map a usage report onto one row per reported model, in payload order.
    public static func rows(from usage: OmlxUsage, date: String) -> [OmlxUsageRow] {
        (usage.models ?? []).map { OmlxUsageRow(usage: $0, date: date) }
    }

    /// Merge fresh rows into the rows already on file: an existing (date, model)
    /// keeps its place and takes the fresh numbers; a new key is appended; a row
    /// that is neither is preserved as it was.
    public static func merge(existing: [OmlxUsageRow], with fresh: [OmlxUsageRow]) -> [OmlxUsageRow] {
        var merged = existing
        var indexBy = Dictionary(uniqueKeysWithValues: merged.enumerated().map { ($0.element.key, $0.offset) })
        for row in fresh {
            if let position = indexBy[row.key] {
                merged[position] = row
            } else {
                indexBy[row.key] = merged.count
                merged.append(row)
            }
        }
        return merged
    }

    /// Read the history file. A blank line is nothing; a line that is not a row
    /// is counted and reported by the caller, never dropped in silence.
    public static func read(at url: URL) throws -> (rows: [OmlxUsageRow], skipped: Int) {
        guard FileManager.default.fileExists(atPath: url.path) else { return ([], 0) }
        let text = try String(contentsOf: url, encoding: .utf8)
        let decoder = JSONDecoder()
        var rows: [OmlxUsageRow] = []
        var skipped = 0
        for line in text.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty { continue }
            if let row = try? decoder.decode(OmlxUsageRow.self, from: Data(trimmed.utf8)) {
                rows.append(row)
            } else {
                skipped += 1
            }
        }
        return (rows, skipped)
    }

    /// One row as one line of JSON.
    public static func line(for row: OmlxUsageRow) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(row)
        guard let text = String(data: data, encoding: .utf8) else {
            throw OmlxClientError.httpError(0, "could not encode the usage row for \(row.model)")
        }
        return text
    }

    /// Write the whole history file (the directory is created when missing).
    public static func write(_ rows: [OmlxUsageRow], to url: URL) throws {
        let directory = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let text = try rows.map { try line(for: $0) }.joined(separator: "\n")
        try (text.isEmpty ? "" : text + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    /// Record one usage report for `date`: merge it into the file and write it
    /// back. Returns the rows just recorded and the count of unreadable lines
    /// found on file.
    @discardableResult
    public static func record(usage: OmlxUsage, date: String, at url: URL) throws -> (rows: [OmlxUsageRow], skipped: Int) {
        let fresh = rows(from: usage, date: date)
        let existing = try read(at: url)
        try write(merge(existing: existing.rows, with: fresh), to: url)
        return (fresh, existing.skipped)
    }
}
