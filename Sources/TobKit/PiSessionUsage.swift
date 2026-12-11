import Foundation

// MARK: - Per-session generation rate from the driven agent's own session record
// (REQ-core-59: the bench's tok/s comes from the session itself, never from the
// oMLX machine-wide usage counter.)

/**
 One session's generation usage, sampled from the pi session JSONL the driven
 agent writes for its own session (`~/.pi/agent/sessions/<cwd-slug>/<ts>_<uuid>.jsonl`).
 Every assistant message in that record carries `usage.output`,
 `usage.reasoning` and `durationMs`, so the session's own generation rate is
 sum(output + reasoning) / sum(durationMs) — the session's tokens over the
 session's own generation time. This is per-session by construction: it never
 reads oMLX's machine-wide usage, and a run with its own scratch cwd has its
 own session file, so the rate belongs to that run alone.
 */
public struct PiSessionUsage: Codable, Sendable, Equatable {
    /// The session record the sample came from.
    public let sessionFile: String
    /// Assistant messages counted.
    public let assistantMessages: Int
    /// Generated tokens (output + reasoning) across those messages.
    public let generatedTokens: Int
    /// The messages' own generation time, in milliseconds.
    public let generationMs: Int
    /// Generated tokens per second over the generation time; nil when the
    /// session recorded no generation time (a missing rate stays missing).
    public let generationTps: Double?
    /// The first line of each errored tool result (a malformed tool call
    /// surfaces here as the agent's own error record).
    public let toolErrors: [String]

    public init(
        sessionFile: String,
        assistantMessages: Int,
        generatedTokens: Int,
        generationMs: Int,
        generationTps: Double?,
        toolErrors: [String]
    ) {
        self.sessionFile = sessionFile
        self.assistantMessages = assistantMessages
        self.generatedTokens = generatedTokens
        self.generationMs = generationMs
        self.generationTps = generationTps
        self.toolErrors = toolErrors
    }
}

public enum PiSessionUsageError: Error, Equatable, CustomStringConvertible {
    case sessionFileNotFound(String)
    case unreadableSessionFile(String)

    public var description: String {
        switch self {
        case .sessionFileNotFound(let path):
            return "pi session record not found: \(path)"
        case .unreadableSessionFile(let path):
            return "pi session record was not readable JSONL: \(path)"
        }
    }
}

/**
 The per-session sampler behind the bench (and, later, the party view): it
 reads one pi session's own record the way `tob agent status` will, so the rate
 it reports is the session's, not the server's.
 */
public enum PiSessionUsageSampler {

    /// The sessions root the driven agent writes under (overridable for tests).
    public static func sessionsRoot(environment: [String: String] = ProcessInfo.processInfo.environment) -> URL {
        if let override = environment["PI_SESSIONS_ROOT"], !override.isEmpty {
            return URL(fileURLWithPath: override, isDirectory: true)
        }
        let home = TobKit.resolvedHomeDirectory(in: environment)
        return home.appendingPathComponent(".pi/agent/sessions", isDirectory: true)
    }

    /// The directory name pi derives from a cwd path: the path terminated
    /// with `/`, then every `/` replaced by `-`, then wrapped in `-` on both
    /// sides (`/Users/example/Development/CorvidLabs` →
    /// `--Users-example-Development-CorvidLabs--`, `/private/tmp` →
    /// `--private-tmp--`), pinned against pi's real session directories.
    public static func slug(forCwdPath path: String) -> String {
        "-" + (path.hasSuffix("/") ? path : path + "/").replacingOccurrences(of: "/", with: "-") + "-"
    }

    /// The newest session record in the cwd's slug directory whose last write
    /// is at or after `after`. A run given its own scratch cwd has exactly the
    /// sessions it started there, and each record keeps being written until
    /// the run's turn settles, so "newest record whose last write is inside
    /// the run window" is the run's session. Returns nil when there is
    /// none — never a guess.
    public static func newestSessionFile(
        cwd: URL,
        after: Date,
        sessionsRoot: URL? = nil
    ) -> URL? {
        let root = sessionsRoot ?? Self.sessionsRoot()
        let dir = root.appendingPathComponent(slug(forCwdPath: cwd.standardizedFileURL.path), isDirectory: true)
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: dir, includingPropertiesForKeys: [.contentModificationDateKey]
        ) else { return nil }
        let candidates = entries.filter { $0.pathExtension == "jsonl" }
        guard let newest = candidates
            .compactMap({ url -> (URL, Date)? in
                guard let date = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { return nil }
                return (url, date)
            })
            .filter({ $0.1 >= after })
            .max(by: { $0.1 < $1.1 }) else { return nil }
        return newest.0
    }

    /// Sample one session's own record: every assistant message at or after
    /// `since` contributes its generated tokens (output + reasoning) and its
    /// own `durationMs`; every errored tool result contributes its first line
    /// to `toolErrors`.
    public static func sample(sessionFile: URL, since: Date) throws -> PiSessionUsage {
        guard FileManager.default.fileExists(atPath: sessionFile.path) else {
            throw PiSessionUsageError.sessionFileNotFound(sessionFile.path)
        }
        guard let raw = try? String(contentsOf: sessionFile, encoding: .utf8) else {
            throw PiSessionUsageError.unreadableSessionFile(sessionFile.path)
        }
        var assistantMessages = 0
        var generatedTokens = 0
        var generationMs = 0
        var toolErrors: [String] = []
        for line in raw.split(separator: "\n", omittingEmptySubsequences: true) {
            guard let data = line.data(using: .utf8),
                  let entry = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  entry["type"] as? String == "message",
                  let message = entry["message"] as? [String: Any] else { continue }
            let role = message["role"] as? String
            // The `since` bound: entries carry `timestamp` in epoch milliseconds.
            if let ts = message["timestamp"] as? Double {
                let entryDate = Date(timeIntervalSince1970: ts / 1000.0)
                if entryDate < since { continue }
            }
            if role == "assistant" {
                assistantMessages += 1
                if let usage = message["usage"] as? [String: Any] {
                    let output = (usage["output"] as? Int) ?? 0
                    let reasoning = (usage["reasoning"] as? Int) ?? 0
                    generatedTokens += output + reasoning
                }
                if let duration = message["durationMs"] as? Int {
                    generationMs += duration
                }
            } else if role == "toolResult", message["isError"] as? Bool == true {
                let firstLine = Self.firstTextLine(of: message["content"])
                toolErrors.append(firstLine)
            }
        }
        let tps: Double? = generationMs > 0 ? Double(generatedTokens) / (Double(generationMs) / 1000.0) : nil
        return PiSessionUsage(
            sessionFile: sessionFile.path,
            assistantMessages: assistantMessages,
            generatedTokens: generatedTokens,
            generationMs: generationMs,
            generationTps: tps,
            toolErrors: toolErrors
        )
    }

    /// The first text line of a tool result's content (a string or the
    /// `[{type: "text", text: ...}]` shape), for the error report.
    static func firstTextLine(of content: Any?) -> String {
        switch content {
        case let text as String:
            return firstLine(text)
        case let list as [[String: Any]]:
            for item in list where item["type"] as? String == "text" {
                if let text = item["text"] as? String { return firstLine(text) }
            }
            return ""
        default:
            return ""
        }
    }

    private static func firstLine(_ text: String) -> String {
        let line = text.split(separator: "\n", omittingEmptySubsequences: false).first.map(String.init) ?? ""
        return String(line.prefix(200))
    }
}

extension PiSessionUsageSampler {
    /// The session a terminal created at `anchor` drives (per-terminal
    /// tok/s for terminals that share a cwd; q-3 finding 3): the header
    /// start nearest the anchor within ±5s (clock skew); otherwise the
    /// earliest start after anchor + 5s. Nil when no session started at or
    /// after anchor - 5s (the caller then falls back to newest-writer).
    public static func sessionStartingClosestAfter(
        cwd: URL,
        anchor: Date,
        sessionsRoot: URL? = nil
    ) -> URL? {
        let root = sessionsRoot ?? Self.sessionsRoot()
        let dir = root.appendingPathComponent(slug(forCwdPath: cwd.standardizedFileURL.path), isDirectory: true)
        guard let entries = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return nil }
        // pi writes headers with `new Date().toISOString()` — always
        // fractional seconds (`2026-12-10T17:00:00.123Z`). A default
        // ISO8601DateFormatter returns nil for those, so try the fractional
        // shape first and the plain shape second (corvid-agent, PR #115).
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        // Closest start wins (Grok round 5, q-8): the session whose header
        // timestamp is nearest the terminal's anchor, within the 5-second
        // skew window. The merged #115 predicate kept the EARLIEST header
        // with started >= anchor - 5s, so a session begun up to 5s BEFORE
        // the terminal beat the terminal's own later session — a borrowed
        // rate with the old shape. Nearest-start keeps the skew tolerance
        // (a session starting 1s before its terminal is still its own) while
        // beyond +5s the earliest later start wins (no upper bound: pi may
        // launch long after hc made the terminal).
        var best: (URL, Date)?
        var later: (URL, Date)?
        for entry in entries where entry.pathExtension == "jsonl" {
            // Read only the first line: sessions run to many MB and this
            // runs per pi terminal per party sample (corvid-agent, PR #115).
            guard let line = Self.firstLine(of: entry),
                  let data = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  object["type"] as? String == "session",
                  let stamp = object["timestamp"] as? String else { continue }
            guard let started = fractional.date(from: stamp) ?? plain.date(from: stamp) else { continue }
            let delta = started.timeIntervalSince(anchor)
            if abs(delta) <= 5 {
                // Inside the skew window the NEAREST start wins.
                if best == nil || abs(delta) < abs(best!.1.timeIntervalSince(anchor)) {
                    best = (entry, started)
                }
            } else if delta > 5 {
                // Beyond +5s the earliest still matches (no upper bound): pi
                // may launch long after hc created the terminal, and that
                // session is the terminal's own — dropping it here would fall
                // back to newest-writer in a shared cwd, the borrowed rate
                // #115 removed (corvid-agent, PR #123 round 2).
                if later == nil || started < later!.1 { later = (entry, started) }
            }
        }
        return best?.0 ?? later?.0
    }

    /// The file's first line, bounded: at most one 4 KB chunk, cut at the
    /// first newline (a session header is ~200 bytes). The cut happens on
    /// the newline BYTE before decoding — a message line's multi-byte
    /// character straddling the 4 KB edge must not make the whole chunk
    /// invalid UTF-8 and drop the header (corvid-agent, PR #115).
    private static func firstLine(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        guard let chunk = try? handle.read(upToCount: 4096), !chunk.isEmpty else { return nil }
        let end = chunk.firstIndex(of: UInt8(ascii: "\n")) ?? chunk.endIndex
        return String(data: chunk[chunk.startIndex..<end], encoding: .utf8)
    }
}
