import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/**
 * REQ-core-morning-lessons-1 (TOB-20, Leif 2026-12-12): the morning sweep
 * turns recorded failure into standing instruction — open process bugs and
 * the week's learned journal posts appear as a "process lessons in force"
 * block in the morning facts, read by every agent that day.
 *
 * The block assembles from the repository's own records, through lenient
 * parsing (AC4): one rule line per open process-classification bug in
 * `.chough/bugs/` — the bug's symptom and its expected behavior, the
 * detection rule, not the story (AC1, AC2) — and one line per `learned`-kind
 * journal post from the trailing week in `knowledge/journal/`. A lesson line
 * carrying a local path or a host name is omitted (AC2; the 2026-11-22
 * leak-guard lesson). Absent inputs mean the block is absent entirely —
 * never an empty header (AC3). The rest of the morning facts and the daemon's
 * other jobs are unchanged (AC5): the block is data for the morning sweep's
 * output, never a change to what the daemon records.
 *
 * `block(repoRoot:now:calendar:)` is the seam `tob morning-lessons` prints:
 * the morning-facts seat's task calls the command, and a nil answer means the
 * morning facts carry no lessons section at all. The daemon core is
 * deliberately untouched (REQ-daemon-1: jobs are config, the daemon knows no
 * domain), so the seam lives beside the collector and the command exposes it.
 */
public enum MorningLessons {

    /// The block's header, exactly as the criterion names it; the block's
    /// first line is `header + ":"`.
    public static let header = "process lessons in force"

    /// The trailing window for learned journal posts: seven days, by day.
    public static let learnedWindowDays = 7

    /// The "process lessons in force" block for the morning facts, or nil when
    /// the inputs are absent (AC3): no qualifying bug and no qualifying post
    /// means no block at all, never an empty header.
    public static func block(
        repoRoot: URL,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> String? {
        let hostName = currentHostName()
        var lines = bugLessons(
            bugsDirectory: repoRoot.appendingPathComponent(".chough/bugs", isDirectory: true),
            hostName: hostName)
        lines += learnedLessons(
            journalDirectory: repoRoot.appendingPathComponent("knowledge/journal", isDirectory: true),
            now: now, calendar: calendar, hostName: hostName)
        guard !lines.isEmpty else { return nil }
        return ([header + ":"] + lines).joined(separator: "\n")
    }

    // MARK: - bugs

    /// One rule line per open process-classification bug: its symptom and its
    /// expected behavior — the detection rule, not the story. A bug whose
    /// front matter or body is malformed, or whose line would carry local
    /// material, is skipped (AC2, AC4), never a crash.
    static func bugLessons(bugsDirectory: URL, hostName: String) -> [String] {
        guard let contents = markdownFiles(in: bugsDirectory) else { return [] }
        var lines: [String] = []
        for url in contents {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let fields = frontMatter(of: text)
            guard isProcessBug(fields) else { continue }
            guard let symptom = bodyField(text, named: "What happened"),
                  let expected = bodyField(text, named: "Expected") else { continue }
            appendLesson(&lines, "- \(symptom) -> \(expected)", hostName: hostName)
        }
        return lines
    }

    /// The bug qualifies when its front matter says `status: open` and its
    /// classification is a process one (AC1).
    static func isProcessBug(_ fields: [String: String]) -> Bool {
        fields["status"]?.trimmingCharacters(in: .whitespaces).lowercased() == "open"
            && isProcessClassification(fields["classification"] ?? "")
    }

    /// The classification the sweep recognizes as "process". Chough's own bug
    /// vocabulary carries no `process` value today; the change's context
    /// records the pair to read (`status: open`, `classification: process`),
    /// so the match is exact and a bug recorded outside the vocabulary is
    /// simply not a process lesson (absent inputs mean an absent block, AC3).
    static func isProcessClassification(_ value: String) -> Bool {
        value.trimmingCharacters(in: .whitespaces).lowercased() == "process"
    }

    // MARK: - journal

    /// One line per `learned`-kind journal post from the trailing week: the
    /// post's title — the lesson it learned — and its date. A post with
    /// malformed front matter, an unparseable date, or no title is skipped
    /// (AC4); a line carrying local material is omitted (AC2).
    static func learnedLessons(journalDirectory: URL, now: Date, calendar: Calendar, hostName: String) -> [String] {
        guard let contents = markdownFiles(in: journalDirectory) else { return [] }
        guard let cutoff = calendar.date(byAdding: .day, value: -learnedWindowDays, to: now) else { return [] }
        let cutoffDay = calendar.startOfDay(for: cutoff)
        var lines: [String] = []
        for url in contents {
            guard let text = try? String(contentsOf: url, encoding: .utf8) else { continue }
            let fields = frontMatter(of: text)
            guard fields["kind"]?.trimmingCharacters(in: .whitespaces).lowercased() == "learned" else { continue }
            guard let postDay = postDate(fields, calendar: calendar), postDay >= cutoffDay else { continue }
            guard let title = fields["title"]?.trimmingCharacters(in: .whitespaces), !title.isEmpty else { continue }
            appendLesson(&lines, "- \(title) (\(dayString(postDay, calendar: calendar)))", hostName: hostName)
        }
        return lines
    }

    /// The post's day from its front matter: `date` when it parses, else the
    /// leading day of `time`. Nil when neither parses (AC4: skip, never crash).
    static func postDate(_ fields: [String: String], calendar: Calendar) -> Date? {
        if let raw = fields["date"]?.trimmingCharacters(in: .whitespaces),
           let day = dayFormatter(calendar).date(from: raw) {
            return day
        }
        if let raw = fields["time"], raw.count >= 10 {
            return dayFormatter(calendar).date(from: String(raw.prefix(10)))
        }
        return nil
    }

    private static func dayFormatter(_ calendar: Calendar) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }

    private static func dayString(_ date: Date, calendar: Calendar) -> String {
        dayFormatter(calendar).string(from: date)
    }

    // MARK: - lenient record parsing

    /// The directory's `.md` files, name-sorted so a block is deterministic,
    /// or nil when the directory is absent (absent inputs, AC3).
    static func markdownFiles(in directory: URL) -> [URL]? {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return nil }
        return contents
            .filter { $0.pathExtension == "md" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    /// Lenient front matter: the `key: value` lines between the opening `---`
    /// and its closing `---`. A file without front matter, or with an unclosed
    /// fence, yields nothing (AC4: malformed entries are skipped, never a
    /// crash). Surrounding quotes are stripped; list items, comments, and
    /// lines without a colon are ignored.
    static func frontMatter(of text: String) -> [String: String] {
        let lines = text.components(separatedBy: "\n")
        guard let first = lines.first, first.trimmingCharacters(in: .whitespaces) == "---" else { return [:] }
        var fields: [String: String] = [:]
        for line in lines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed == "---" { return fields }
            if trimmed.isEmpty || trimmed.hasPrefix("#") || trimmed.hasPrefix("-") { continue }
            guard let colon = trimmed.firstIndex(of: ":") else { continue }
            let key = String(trimmed[..<colon]).trimmingCharacters(in: .whitespaces)
            guard !key.isEmpty else { continue }
            fields[key] = unquote(String(trimmed[trimmed.index(after: colon)...]).trimmingCharacters(in: .whitespaces))
        }
        return [:]
    }

    /// Strip one layer of matching surrounding quotes (the vault index rule:
    /// `title: "X"` indexes as X).
    static func unquote(_ value: String) -> String {
        guard value.count >= 2 else { return value }
        if value.hasPrefix("\""), value.hasSuffix("\"") { return String(value.dropFirst().dropLast()) }
        if value.hasPrefix("'"), value.hasSuffix("'") { return String(value.dropFirst().dropLast()) }
        return value
    }

    /// A body field the bug record writes as `**Name:** value`: the text after
    /// the marker on its line, or — when the marker line carries no text — the
    /// next non-empty line. Nil when the field is absent (the caller skips the
    /// record; a rule must be citable to become a lesson).
    static func bodyField(_ text: String, named name: String) -> String? {
        let marker = "**\(name):**"
        let lines = text.components(separatedBy: "\n")
        for (index, rawLine) in lines.enumerated() {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            guard line.hasPrefix(marker) else { continue }
            let inline = line.dropFirst(marker.count).trimmingCharacters(in: .whitespaces)
            if !inline.isEmpty { return fold(inline) }
            for candidate in lines.dropFirst(index + 1) {
                let next = candidate.trimmingCharacters(in: .whitespaces)
                if !next.isEmpty { return fold(next) }
            }
            return nil
        }
        return nil
    }

    /// Fold a field onto one line: newlines become spaces, runs of whitespace
    /// collapse, and the result is trimmed — a lesson is one line.
    static func fold(_ text: String) -> String {
        text
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    // MARK: - leak guard

    /// Append one lesson line, omitting it when it would carry local material
    /// (AC2): the guard runs on the assembled line — the shape that reaches
    /// the morning facts — so a leak in any cited field omits the whole line,
    /// never the block.
    static func appendLesson(_ lines: inout [String], _ line: String, hostName: String) {
        guard !leaksLocalMaterial(line, hostName: hostName) else { return }
        lines.append(line)
    }

    /// The leak guard (AC2; the 2026-11-22 leak-guard lesson): true when the
    /// line carries a local path or a host name — a tilde path (with or
    /// without the slash), a user or temp-directory absolute path (checked
    /// after percent-decoding), an mDNS `.local` name, or the machine's host
    /// name as a whole word (a trailing dot does not mask it). Repo-relative
    /// references (`.chough/bugs/`, `tools/lint_limits.py`) are the rule's own
    /// vocabulary and never leaks. The host name is injected so the guard is a
    /// pure predicate over the records it guards; a host name under four
    /// characters is not matched as a word, because a short host name colliding
    /// with a common word is the known false-positive family (the 2026-11-22
    /// bug: the host name was the project's own directory name).
    static func leaksLocalMaterial(_ line: String, hostName: String) -> Bool {
        // A tilde path: `~/…`, or `~username/…` — a tilde followed by a letter
        // is a home path written without the slash (review M3; round 2 M1: a
        // digit after the tilde is not a username — "~822 tests" is prose).
        let characters = Array(line)
        for (offset, character) in characters.enumerated() where character == "~" {
            let next = offset + 1 < characters.count ? characters[offset + 1] : nil
            if let next, next == "/" || next.isLetter { return true }
        }
        // Percent-decode before the prefix check: %2F is a slash, so an
        // encoded path cannot slip past the prefixes (review M3).
        let decoded = percentDecoded(line.lowercased())
        for prefix in ["/users/", "/home/", "/private/", "/tmp/", "/var/folders/"] {
            if decoded.contains(prefix) { return true }
        }
        let host = hostName.trimmingCharacters(in: .whitespaces).lowercased()
        for token in tokens(of: line) {
            // A trailing dot does not mask a host name or an mDNS suffix
            // (review M3: "build-box." is still build-box).
            var tokenLower = token.lowercased()
            while tokenLower.hasSuffix(".") { tokenLower.removeLast() }
            if tokenLower.hasSuffix(".local") { return true }
            if host.count >= 4, tokenLower == host { return true }
        }
        return false
    }

    /// Percent-decode `%XX` escapes (hex, either case) to their characters, to
    /// a fixpoint: a double-encoded escape (`%252F` → `%2F` → `/`) is decoded
    /// through, bounded at three passes so a chain cannot loop (review L1). A
    /// `%` not followed by two hex digits — or an escape that is not a valid
    /// scalar — stays literal (review M3).
    static func percentDecoded(_ text: String) -> String {
        var current = text
        for _ in 0..<3 {
            let decoded = percentDecodeOnce(current)
            if decoded == current { break }
            current = decoded
        }
        return current
    }

    /// One percent-decoding pass (review L1's fixpoint body).
    private static func percentDecodeOnce(_ text: String) -> String {
        let characters = Array(text)
        var output = ""
        var index = 0
        while index < characters.count {
            if characters[index] == "%", index + 2 < characters.count,
               let hex = Int(String(characters[index + 1 ... index + 2]), radix: 16),
               let scalar = Unicode.Scalar(UInt32(hex)) {
                output.unicodeScalars.append(scalar)
                index += 3
            } else {
                output.append(characters[index])
                index += 1
            }
        }
        return output
    }

    /// The line's tokens: runs of letters, digits, dots and hyphens — the
    /// shape host names take.
    static func tokens(of line: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        for character in line {
            if character.isLetter || character.isNumber || character == "." || character == "-" {
                current.append(character)
            } else if !current.isEmpty {
                tokens.append(current)
                current = ""
            }
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }

    /// This machine's host name, as gethostname reports it — the value the
    /// guard checks lines against (an empty name disables the word match).
    static func currentHostName() -> String {
#if canImport(Darwin)
        let hostCap = Int(MAXHOSTNAMELEN)
#else
        let hostCap = 256
#endif
        var buffer = [CChar](repeating: 0, count: hostCap)
        guard gethostname(&buffer, buffer.count) == 0 else { return "" }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }
}
