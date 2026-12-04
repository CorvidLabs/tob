import Foundation

// MARK: - TableParser

/**
 * Swift port of `rune/parsers/table_parser.rb`. `format: .auto` (the default)
 * detects pipe vs. space by scanning the header line for `|`; `:pipe` forces
 * markdown-style `| a | b |` parsing and `:space` forces whitespace-column
 * parsing.
 */
public enum RuneTableParser {
    public enum Format: String {
        case auto = "auto"
        case pipe = "pipe"
        case space = "space"
    }

    public enum RuneTableParserError: Error {
        case unknownFormat(String)
    }

    public static func parse(_ text: String?, format: Format = .auto) throws -> [[String: String]] {
        try validate(format)
        let lines = cleanLines(text: text)
        if lines.count < 2 { return [] }
        switch resolve(format: format, lines: lines) {
        case .pipe:
            return parsePipeTable(lines: lines)
        case .space, .auto:
            return parseSpaceTable(lines: lines)
        }
    }

    private static func validate(_ format: Format) throws {
        switch format {
        case .auto, .pipe, .space:
            return
        }
        throw RuneTableParserError.unknownFormat(format.rawValue)
    }

    private static func resolve(format: Format, lines: [String]) -> Format {
        if format == .auto { return lines[0].contains("|") ? .pipe : .space }
        return format
    }

    private static func cleanLines(text: String?) -> [String] {
        guard let text, !text.isEmpty else { return [] }
        var result: [String] = []
        for raw in text.split(separator: "\n") {
            let stripped = RuneTextSanitizer.stripANSI(from: String(raw)).trimmingCharacters(in: .whitespacesAndNewlines)
            if stripped.isEmpty { continue }
            if isSeparatorRow(stripped) { continue }
            result.append(stripped)
        }
        return result
    }

    private static func isSeparatorRow(_ line: String) -> Bool {
        let scalars = line.unicodeScalars
        if scalars.isEmpty { return false }
        for scalar in scalars {
            let value = scalar.value
            let isSeparator = value == 0x7C || value == 0x2D || value == 0x3D || value == 0x3A || value == 0x3B || (value >= 0x09 && value <= 0x0D) || value == 0x20
            if !isSeparator { return false }
        }
        return true
    }

    private static func parsePipeTable(lines: [String]) -> [[String: String]] {
        let headers = lines[0].split(separator: "|").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.map { normalizeHeader(String($0)) }
        var rows: [[String: String]] = []
        for line in lines.dropFirst() {
            let values = line.split(separator: "|").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }.map { String($0) }
            rows.append(contentsOf: buildRow(headers: headers, values: values))
        }
        return rows
    }

    private struct Span {
        let name: String
        var start: Int
        var end: Int
    }

    private static func parseSpaceTable(lines: [String]) -> [[String: String]] {
        let headerLine = lines[0]
        let rawHeaders = splitOnRunsOf(headerLine, minRun: 2).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        let spans: [Span]
        let headers: [String]
        if rawHeaders.count > 1 {
            spans = multiSpaceSpans(headerLine: headerLine, rawHeaders: rawHeaders)
            headers = rawHeaders.map { normalizeHeader($0) }
        }
        else {
            let resolved = singleSpaceSpans(headerLine: headerLine)
            spans = resolved.spans
            headers = resolved.headers
        }
        var rows: [[String: String]] = []
        for line in lines.dropFirst() {
            rows.append(contentsOf: buildRow(headers: headers, values: extractValues(line: line, numHeaders: headers.count, spans: spans)))
        }
        return rows
    }

    private static func multiSpaceSpans(headerLine: String, rawHeaders: [String]) -> [Span] {
        var spans: [Span] = []
        var searchStart = 0
        for h in rawHeaders {
            let idx = indexOf(h, in: headerLine, from: searchStart) ?? searchStart
            spans.append(Span(name: h, start: idx, end: 0))
            searchStart = idx + h.count
        }
        if !spans.isEmpty { spans[spans.count - 1].end = headerLine.count }
        for idx in 0..<spans.count where idx < spans.count - 1 { spans[idx].end = spans[idx + 1].start - 1 }
        return spans
    }

    private static func singleSpaceSpans(headerLine: String) -> (headers: [String], spans: [Span]) {
        var spans: [Span] = []
        var position = 0
        var tokenStart: Int? = nil
        var token = ""
        for c in headerLine {
            if c.isWhitespace {
                if !token.isEmpty { spans.append(Span(name: token, start: tokenStart ?? 0, end: 0)); token = "" }
                tokenStart = nil
            }
            else {
                if token.isEmpty { tokenStart = position }
                token.append(c)
            }
            position += 1
        }
        if !token.isEmpty { spans.append(Span(name: token, start: tokenStart ?? 0, end: 0)) }
        if !spans.isEmpty { spans[spans.count - 1].end = headerLine.count }
        for idx in 0..<spans.count where idx < spans.count - 1 { spans[idx].end = spans[idx + 1].start - 1 }
        return (spans.map { normalizeHeader($0.name) }, spans)
    }

    private static func indexOf(_ needle: String, in haystack: String, from: Int) -> Int? {
        let ns = haystack as NSString
        let range = NSRange(location: from, length: ns.length - from)
        let found = ns.range(of: needle, options: [], range: range)
        if found.location == NSNotFound { return nil }
        return Int(found.location)
    }

    private static func splitOnRunsOf(_ text: String, minRun: Int) -> [String] {
        var parts: [String] = []
        var current = ""
        var run = 0
        for c in text {
            if c.isWhitespace {
                run += 1
                if run >= minRun {
                    if !current.isEmpty { parts.append(current) }
                    current = ""
                    run = 0
                }
                else { current.append(c) }
            }
            else {
                run = 0
                current.append(c)
            }
        }
        if !current.isEmpty { parts.append(current) }
        return parts
    }

    private static func extractValues(line: String, numHeaders: Int, spans: [Span]) -> [String] {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        let spaceSplit = splitOnRunsOf(trimmed, minRun: 2).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if spaceSplit.count == numHeaders { return spaceSplit }
        if spaceSplit.count > numHeaders {
            var merged = Array(spaceSplit.prefix(max(0, numHeaders - 1)))
            merged.append(spaceSplit.dropFirst(max(0, numHeaders - 1)).joined(separator: "  "))
            return merged
        }
        var values: [String] = []
        for (idx, span) in spans.enumerated() {
            let upper = idx == spans.count - 1 ? trimmed.utf16.count : Swift.min(spans[idx + 1].start, trimmed.utf16.count)
            let lower = Swift.max(0, span.start)
            if lower < upper {
                let ns = trimmed as NSString
                values.append(ns.substring(with: NSRange(location: lower, length: upper - lower)).trimmingCharacters(in: .whitespacesAndNewlines))
            }
            else { values.append("") }
        }
        while values.count < numHeaders { values.append("") }
        return values
    }

    private static func normalizeHeader(_ header: String) -> String {
        let lowered = header.lowercased()
        let components = lowered.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        return components.joined(separator: "_")
    }

    private static func buildRow(headers: [String], values: [String]) -> [[String: String]] {
        var row: [String: String] = [:]
        for (idx, header) in headers.enumerated() {
            row[header] = idx < values.count ? values[idx] : ""
        }
        return [row]
    }
}

// MARK: - KeyValueParser

/**
 * Swift port of `rune/parsers/key_value_parser.rb` — `key: value` /
 * `key = value` lines become a flat string dictionary; booleans, integers and
 * floats are coerced, unknown values stay strings, comment lines and blanks are
 * skipped, and keys are lower-cased with whitespace runs folded to `_`.
 */
public enum RuneKeyValueParser {
    public static func parse(_ text: String?) -> [String: Any] {
        var result: [String: Any] = [:]
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return result }
        for raw in text.split(separator: "\n") {
            processLine(String(raw).trimmingCharacters(in: .whitespacesAndNewlines), into: &result)
        }
        return result
    }

    private static func processLine(_ line: String, into result: inout [String: Any]) {
        if line.isEmpty { return }
        if line.hasPrefix("#") || line.hasPrefix("//") { return }
        guard let (rawKey, rawValue) = splitKeyValue(line) else { return }
        let components = rawKey.split(whereSeparator: { $0.isWhitespace }).map(String.init)
        if components.isEmpty { return }
        if rawKey.contains("  ") { return }
        let key = components.joined(separator: "_").lowercased()
        result[key] = coerceValue(rawValue)
    }

    private static func splitKeyValue(_ line: String) -> (String, String)? {
        var separatorIndex: Int? = nil
        for (index, char) in line.enumerated() {
            if char == ":" || char == "=" {
                separatorIndex = index
                break
            }
        }
        guard let index = separatorIndex else { return nil }
        let key = String(line[line.startIndex..<line.index(line.startIndex, offsetBy: index)]).trimmingCharacters(in: .whitespacesAndNewlines)
        let value = String(line[line.index(line.startIndex, offsetBy: index + 1)...]).trimmingCharacters(in: .whitespacesAndNewlines)
        return (key, value)
    }

    private static func coerceValue(_ value: String) -> Any {
        if value == "true" { return true }
        if value == "false" { return false }
        if let intValue = Int(value) { return intValue }
        if let floatValue = Float(value) { return floatValue }
        return value
    }
}
