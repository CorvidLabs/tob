import Foundation

// MARK: - Screen

/**
 * Swift port of `rune/parsers/screen.rb` — the grid and cursor a terminal
 * would maintain, extracted from `ScreenRenderer` so the parser and the state
 * it mutates stay separable. One cell per array slot: an empty cell is never
 * written, a String holds one graphic plus any combining marks, and the
 * continuation marker holds the right half of a wide glyph.
 */
public enum RuneScreenCell: Equatable {
    case empty
    case glyph(String)
    case continuation
}

public final class RuneScreen {
    public static let defaultRows = 40
    public static let defaultColumns = 120
    public static let maxRows = 1000
    public static let maxColumns = 2000
    public static let tabWidth = 8
    public static let defaultTailBytes = 512 * 1024
    public static let resyncScanBytes = 256
    public static let maxCarryBytes = 64 * 1024

    public static let alternateModes: [Int: Bool] = [1049: true, 1047: false, 47: false]

    var rows: Int
    var columns: Int
    var grid: [[RuneScreenCell]]
    var row: Int
    var column: Int
    var wrapPending = false
    var saved: (row: Int, column: Int, wrapPending: Bool)? = nil
    var top: Int
    var bottom: Int
    var alternateGrid: [[RuneScreenCell]]? = nil
    var autowrap = true
    var insert = false
    var charsets: [String: Bool] = ["G0": false, "G1": false]
    var gl = "G0"

    public init(rows: Int? = nil, columns: Int? = nil) {
        self.rows = Self.effectiveDimension(rows, fallback: Self.defaultRows, ceiling: Self.maxRows)
        self.columns = Self.effectiveDimension(columns, fallback: Self.defaultColumns, ceiling: Self.maxColumns)
        self.grid = Array(repeating: Array(repeating: RuneScreenCell.empty, count: self.columns), count: self.rows)
        self.top = 0
        self.bottom = self.rows - 1
        self.row = 0
        self.column = 0
        self.wrapPending = false
        self.saved = nil
        self.autowrap = true
        self.insert = false
        self.charsets = ["G0": false, "G1": false]
        self.gl = "G0"
    }

    func fullReset() {
        alternateGrid = nil
        autowrap = true
        charsets = ["G0": false, "G1": false]
        gl = "G0"
        grid = Array(repeating: Array(repeating: RuneScreenCell.empty, count: columns), count: rows)
        saved = nil
        softReset()
    }

    func softReset() {
        insert = false
        top = 0
        bottom = rows - 1
        saved = nil
        wrapPending = false
        row = 0
        column = 0
    }

    func scrollRegion(top: Int, bottom: Int) {
        let newTop = Swift.max(0, Swift.min(top, rows - 1))
        let newBottom = Swift.min(Swift.max(bottom, 0), rows - 1)
        guard newTop < newBottom else { return }
        self.top = newTop
        self.bottom = newBottom
        moveTo(row: 0, column: 0)
    }

    func ansiModes(_ parameters: [Int], enable: Bool) {
        for mode in parameters where mode == 4 { insert = enable }
    }

    func privateModes(_ parameters: [Int], enable: Bool) {
        for mode in parameters { privateMode(mode, enable: enable) }
    }

    func privateMode(_ mode: Int, enable: Bool) {
        if let saves = Self.alternateModes[mode] { alternateBuffer(mode: mode, enable: enable, savesCursor: saves) }
        else if mode == 1048 { enable ? saveCursor() : restoreCursor() }
        else if mode == 7 { autowrap = enable }
    }

    func alternateBuffer(mode: Int, enable: Bool, savesCursor: Bool) {
        let savesCursorState = Self.alternateModes[mode] ?? savesCursor
        if enable { enterAlternateBuffer(save: savesCursorState) }
        else { leaveAlternateBuffer(restore: savesCursorState) }
    }

    private func enterAlternateBuffer(save: Bool) {
        guard alternateGrid == nil else { return }
        if save { saveCursor() }
        alternateGrid = grid
        grid = Array(repeating: Array(repeating: RuneScreenCell.empty, count: columns), count: rows)
    }

    private func leaveAlternateBuffer(restore: Bool) {
        guard let alternate = alternateGrid else { return }
        grid = alternate
        alternateGrid = nil
        if restore { restoreCursor() }
    }

    func moveTo(row: Int, column: Int) {
        self.row = Swift.max(0, Swift.min(row, rows - 1))
        self.column = Swift.max(0, Swift.min(column, columns - 1))
        wrapPending = false
    }

    func cursorUp(_ count: Int) { moveTo(row: row - count, column: column) }
    func cursorDown(_ count: Int) { moveTo(row: row + count, column: column) }
    func cursorRight(_ count: Int) { moveTo(row: row, column: column + count) }
    func cursorLeft(_ count: Int) { moveTo(row: row, column: column - count) }
    func cursorNextLine(_ count: Int) { moveTo(row: row + count, column: 0) }
    func cursorPreviousLine(_ count: Int) { moveTo(row: row - count, column: 0) }
    func cursorColumn(_ count: Int) { moveTo(row: row, column: count - 1) }
    func cursorRow(_ count: Int) { moveTo(row: count - 1, column: column) }
    func cursorPosition(_ numbers: [Int]) { moveTo(row: RuneScreen.count(numbers) - 1, column: RuneScreen.count(numbers.count > 1 ? Array(numbers[1...]) : []) - 1) }

    func eraseDisplay(_ numbers: [Int]) {
        wrapPending = false
        switch numbers.first ?? 0 {
        case 0:
            eraseLine([0])
            for index in (row + 1)..<rows { grid[index] = Array(repeating: RuneScreenCell.empty, count: columns) }
        case 1:
            eraseLine([1])
            for index in 0..<row { grid[index] = Array(repeating: RuneScreenCell.empty, count: columns) }
        case 2:
            grid = Array(repeating: Array(repeating: RuneScreenCell.empty, count: columns), count: rows)
        default:
            break
        }
    }

    func eraseLine(_ numbers: [Int]) {
        wrapPending = false
        let line = grid[row]
        let mode = numbers.first ?? 0
        var newLine: [RuneScreenCell] = []
        switch mode {
        case 0:
            let keep = RuneScreen.slice(line, lower: 0, upper: column)
            newLine = keep + Array(repeating: RuneScreenCell.empty, count: line.count - keep.count)
        case 1:
            let blanks = Array(repeating: RuneScreenCell.empty, count: Swift.min(column + 1, line.count))
            newLine = blanks + RuneScreen.suffix(line, from: column + 1)
        case 2:
            newLine = Array(repeating: RuneScreenCell.empty, count: line.count)
        default:
            newLine = line
        }
        grid[row] = newLine
    }

    func insertBlanks(_ numbers: [Int]) {
        let line = grid[row]
        let blanks = Array(repeating: RuneScreenCell.empty, count: RuneScreen.span(numbers, bound: columns))
        var newLine = RuneScreen.slice(line, lower: 0, upper: column) + blanks + RuneScreen.suffix(line, from: column)
        newLine = Array(newLine.prefix(min(newLine.count, columns)))
        grid[row] = newLine
        wrapPending = false
    }

    func deleteCharacters(_ numbers: [Int]) {
        let line = grid[row]
        let span = RuneScreen.span(numbers, bound: columns)
        grid[row] = RuneScreen.slice(line, lower: 0, upper: column) + RuneScreen.suffix(line, from: column + span)
        wrapPending = false
    }

    func eraseCharacters(_ numbers: [Int]) {
        let line = grid[row]
        let blanks = Array(repeating: RuneScreenCell.empty, count: RuneScreen.span(numbers, bound: columns))
        grid[row] = RuneScreen.slice(line, lower: 0, upper: column) + blanks + RuneScreen.suffix(line, from: column + blanks.count)
        wrapPending = false
    }

    func insertLines(_ numbers: [Int]) {
        wrapPending = false
        guard row >= top && row <= bottom else { return }
        let span = RuneScreen.span(numbers, bound: rows)
        for _ in 0..<span { grid.insert(Array(repeating: RuneScreenCell.empty, count: columns), at: row); grid.removeLast() }
    }

    func deleteLines(_ numbers: [Int]) {
        wrapPending = false
        guard row >= top && row <= bottom else { return }
        let span = RuneScreen.span(numbers, bound: rows)
        for _ in 0..<span {
            grid.removeSubrange(row..<Swift.min(row + 1, grid.count))
            grid.insert(Array(repeating: RuneScreenCell.empty, count: columns), at: bottom)
        }
    }

    func scrollUp(_ numbers: [Int]) {
        wrapPending = false
        scrollRegionUp(RuneScreen.span(numbers, bound: rows))
    }

    func scrollDown(_ numbers: [Int]) {
        wrapPending = false
        scrollRegionDown(RuneScreen.span(numbers, bound: rows))
    }

    func scrollRegionUp(_ lines: Int) {
        for _ in 0..<lines {
            grid.removeSubrange(top..<Swift.min(top + 1, grid.count))
            grid.insert(Array(repeating: RuneScreenCell.empty, count: columns), at: bottom)
        }
    }

    func scrollRegionDown(_ lines: Int) {
        for _ in 0..<lines {
            grid.removeSubrange(bottom..<Swift.min(bottom + 1, grid.count))
            grid.insert(Array(repeating: RuneScreenCell.empty, count: columns), at: top)
        }
    }

    func saveCursor() { saved = (row, column, wrapPending) }

    func restoreCursor() {
        guard let state = saved else { return }
        row = state.row
        column = state.column
        wrapPending = state.wrapPending
    }

    func carriageReturn() { column = 0; wrapPending = false }

    func backspace() { if column > 0 { column -= 1 }; wrapPending = false }

    func tab() { column = Swift.min((Swift.max(0, (column / RuneScreen.tabWidth) + 1) * RuneScreen.tabWidth), columns - 1); wrapPending = false }

    func newline() {
        wrapPending = false
        if row < bottom { row += 1 }
        else if row > bottom && row < rows - 1 { row += 1 }
        else if row > bottom { return }
        else { scrollRegionUp(1) }
    }

    func index() { newline() }

    func nextLine() { newline(); column = 0 }

    func reverseIndex() {
        wrapPending = false
        if row > top || (row > 0 && row < top) { row -= 1 }
        else if row != top { return }
        else { scrollRegionDown(1) }
    }

    func shiftOut() { gl = "G1" }
    func shiftIn() { gl = "G0" }

    func write(_ chunk: String) { for char in chunk { writeChar(char) } }

    func writeChar(_ char: Swift.Character) {
        let glyph = "\(char)"
        let width = RuneCharacterWidth.of(glyph)
        if width == 0 { combine(char: char); return }
        settleWrap(width: width)
        if insert { insertBlanks([width]) }
        place(char: char, width: width, glyph: glyph)
    }

    func toString() -> String {
        var rendered = grid.map { row in Self.renderRow(row) }
        rendered = rendered.map { row in Self.rstrip(row) }
        while let last = rendered.last, last.isEmpty { rendered.removeLast() }
        return rendered.joined(separator: "\n")
    }

    // MARK: - private helpers

    private func place(char: Swift.Character, width: Int, glyph: String) {
        var line = grid[row]
        if line.count <= column { line.append(contentsOf: Array(repeating: RuneScreenCell.empty, count: column - line.count + 1)) }
        line[column] = .glyph(glyph)
        if width == 2 { line.append(contentsOf: Array(repeating: RuneScreenCell.empty, count: 1)); line[column + 1] = .continuation }
        grid[row] = line
        heal(row: line)
        for _ in 0..<width { advance() }
    }

    private func combine(char: Swift.Character) {
        var line = grid[row]
        var target = column > 0 ? column - 1 : 0
        let targetCell = RuneScreen.cell(in: line, at: target) ?? .empty
        if case .continuation = targetCell, target > 0 { target -= 1 }
        let finalCell = RuneScreen.cell(in: line, at: target) ?? .empty
        guard case .glyph(let g) = finalCell, !g.isEmpty else { return }
        RuneScreen.set(in: &line, at: target, to: .glyph(g + "\(char)"))
        grid[row] = line
    }

    private func settleWrap(width: Int) {
        guard autowrap else { wrapPending = false; return }
        if wrapPending || (width == 2 && column + 1 >= columns) { wrap() }
    }

    private func advance() {
        if column >= columns - 1 { wrapPending = true }
        else { column += 1 }
    }

    private func wrap() {
        wrapPending = false
        column = 0
        newline()
    }

    private func heal(row: [RuneScreenCell]) -> [RuneScreenCell] {
        var result = row
        for index in 0..<result.count {
            if case .continuation = result[index] {
                if !(index > 0 && Self.isWide(result[index - 1])) { result[index] = .empty }
            }
            else if Self.isWide(result[index]), RuneScreen.cell(in: result, at: index + 1) != .continuation { result[index] = .empty }
        }
        return result
    }

    private static func renderRow(_ row: [RuneScreenCell]) -> String {
        var result = ""
        for (index, cell) in row.enumerated() { result += renderCell(cell, row: row, index: index) }
        return result
    }

    private static func renderCell(_ cell: RuneScreenCell, row: [RuneScreenCell], index: Int) -> String {
        switch cell {
        case .empty: return " "
        case .continuation: return index > 0 && Self.isWide(RuneScreen.cell(in: row, at: index - 1) ?? .empty) ? "" : " "
        case .glyph(let g): return g
        }
    }

    private static func isWide(_ cell: RuneScreenCell?) -> Bool {
        if case .glyph(let g) = cell { return RuneCharacterWidth.of(g) == 2 }
        return false
    }

    private static func rstrip(_ text: String) -> String {
        var result = text
        while let last = result.last, last.isWhitespace { result.removeLast() }
        return result
    }

    static func effectiveDimension(_ value: Int?, fallback: Int, ceiling: Int) -> Int {
        guard let value, value > 0 else { return fallback }
        return Swift.min(value, ceiling)
    }

    static func count(_ numbers: [Int]) -> Int {
        let value = numbers.first ?? 0
        return value > 0 ? value : 1
    }

    static func span(_ numbers: [Int], bound: Int) -> Int { Swift.min(count(numbers), bound) }

    static func slice(_ line: [RuneScreenCell], lower: Int, upper: Int) -> [RuneScreenCell] {
        let lo = Swift.max(0, lower)
        let hi = Swift.min(upper, line.count)
        return lo < hi ? Array(line[lo..<hi]) : []
    }

    static func suffix(_ line: [RuneScreenCell], from index: Int) -> [RuneScreenCell] {
        let lo = Swift.max(0, index)
        return lo < line.count ? Array(line[lo...]) : []
    }

    static func cell(in line: [RuneScreenCell], at index: Int) -> RuneScreenCell? {
        guard index >= 0, index < line.count else { return nil }
        return line[index]
    }

    static func set(in line: inout [RuneScreenCell], at index: Int, to value: RuneScreenCell) {
        if index >= 0 && index < line.count { line[index] = value }
        else if index >= 0 { line.append(contentsOf: Array(repeating: RuneScreenCell.empty, count: index - line.count + 1)); line[index] = value }
    }
}

// MARK: - ScreenRenderer

/**
 * Swift port of `rune/parsers/screen_renderer.rb` — replays a terminal byte
 * stream onto a retained grid and returns what a terminal would actually be
 * showing: trailing blank rows dropped, each line right-trimmed. An escape
 * split across chunks is held back in a bounded carry instead of being dropped.
 */
public final class RuneScreenRenderer {
    public static let defaultRows = 40
    public static let defaultColumns = 120
    public static let maxRows = 1000
    public static let maxColumns = 2000
    public static let defaultTailBytes = 512 * 1024
    public static let resyncScanBytes = 256
    public static let maxCarryBytes = 64 * 1024
    public static let tabWidth = 8

    private let screen: RuneScreen
    private var carry = ""

    public init(rows: Int? = nil, columns: Int? = nil) { screen = RuneScreen(rows: rows, columns: columns) }

    public static func render(_ text: String?, rows: Int? = nil, columns: Int? = nil, tailBytes: Int? = nil) -> String {
        let renderer = RuneScreenRenderer(rows: rows, columns: columns)
        return renderer.render(text, tailBytes: tailBytes)
    }

    public func render(_ text: String?, tailBytes: Int? = nil) -> String {
        guard let text, !text.isEmpty else { return "" }
        var chunk = Self.scrub(text)
        if !carry.isEmpty { chunk = carry + chunk }
        carry = ""
        let toScan = Self.tail(chunk, tailBytes: tailBytes)
        scan(chunk: toScan)
        return screen.toString()
    }

    public static func dimensions(_ rows: Int?, _ columns: Int?) -> (Int, Int) {
        (
            RuneScreen.effectiveDimension(rows, fallback: RuneScreen.defaultRows, ceiling: RuneScreen.maxRows),
            RuneScreen.effectiveDimension(columns, fallback: RuneScreen.defaultColumns, ceiling: RuneScreen.maxColumns)
        )
    }

    // MARK: - regexes

    /// Anchored pattern matchers for the ANSI-sequence shapes the renderer
    /// scans. Each is built through this helper and kept optional: a pattern
    /// that does not compile must read as "no match", never trap — the stage-2
    /// port crashed on the first invalid pattern through a forced `try!`.
    private static func makeRegex(_ pattern: String) -> NSRegularExpression? {
        try? NSRegularExpression(pattern: pattern)
    }

    private static let csiRegex: NSRegularExpression? = makeRegex("\\[[0-9:;<=>?]*[ -/]*[@-~]")

    private static let escapeRegex: NSRegularExpression? = makeRegex("[DEM78c]")

    private static let oscRegex: NSRegularExpression? = makeRegex("\(RuneTextSanitizer.escapeSequenceStart)\\][^\u{7}\u{1B}]*(?:\u{7}|\(RuneTextSanitizer.escapeSequenceStart)\\\\)")

    private static let dcsRegex: NSRegularExpression? = makeRegex("[PX^_][^\u{1B}]*\(RuneTextSanitizer.escapeSequenceStart)\\\\)")

    private static let charsetRegex: NSRegularExpression? = makeRegex("[()*+][A-Za-z0-9<>\"&./:?-]")

    private static let decRegex: NSRegularExpression? = makeRegex("[#%][@A-Za-z0-9]")

    private static let keypadRegex: NSRegularExpression? = makeRegex("[=><HNOZlmno|}~]")

    private static let conformanceRegex: NSRegularExpression? = makeRegex(" [FGLMN]")

    private static let incompleteRegex: NSRegularExpression? = makeRegex("\\A(?:\\[[0-9:;<=>?]*[ -/]*|\\][^\u{7}\u{1B}]*\(RuneTextSanitizer.escapeSequenceStart)?|[PX^_][^\u{1B}]*\(RuneTextSanitizer.escapeSequenceStart)?|[()*+#% ])\\z")


    private static let ignoredRegexes: [NSRegularExpression?] = [
        RuneScreenRenderer.oscRegex,
        RuneScreenRenderer.dcsRegex,
        RuneScreenRenderer.charsetRegex,
        RuneScreenRenderer.decRegex,
        RuneScreenRenderer.keypadRegex,
        RuneScreenRenderer.conformanceRegex,
    ]

    private static let controls: Set<String> = [
        "A", "B", "C", "D", "E", "F", "G", "d", "H", "f", "J", "K",
        "@", "P", "X", "L", "M", "S", "T", "r", "s", "u",
    ]

    // MARK: - scanning

    private func scan(chunk: String) {
        let characters = Array(chunk)
        var utf16Starts: [Int] = []
        var offset = 0
        for c in characters { utf16Starts.append(offset); offset += String(c).unicodeScalars.count <= 1 ? 1 : 2 }
        var index = 0
        while index < characters.count {
            let c = characters[index]
            let startUTF16 = utf16Starts[index]
            if "\(c)" == RuneTextSanitizer.escapeSequenceStart {
                if let range = Self.firstMatch(Self.csiRegex, at: startUTF16 + 1, in: chunk) {
                    handleCsi(Self.substring(from: range.location, length: range.length, in: chunk))
                    index = Self.characterIndex(convertedFromUTF16: range.location + range.length, characters: characters, utf16Starts: utf16Starts)
                    continue
                }
                if let range = Self.firstMatch(Self.escapeRegex, at: startUTF16 + 1, in: chunk) {
                    handleEscape(Self.substring(from: range.location, length: 1, in: chunk))
                    index = Self.characterIndex(convertedFromUTF16: range.location + range.length, characters: characters, utf16Starts: utf16Starts)
                    continue
                }
                var ignoredEnd: Int? = nil
                for regex in Self.ignoredRegexes {
                    if let range = Self.firstMatch(regex, at: startUTF16 + 1, in: chunk) { ignoredEnd = range.location + range.length; break }
                }
                if let end = ignoredEnd {
                    index = Self.characterIndex(convertedFromUTF16: end, characters: characters, utf16Starts: utf16Starts)
                    continue
                }
                if Self.isIncomplete(in: chunk, at: startUTF16 + 1) {
                    carry = Self.substring(from: startUTF16, in: chunk)
                    break
                }
                index += 1
                continue
            }
            if Self.isControl(c) { handleControl(c); index += 1; continue }
            var end = index
            while end < characters.count {
                let next = characters[end]
                if "\(next)" == RuneTextSanitizer.escapeSequenceStart || Self.isControl(next) { break }
                end += 1
            }
            var text = ""
            for i in index..<end { text.append("\(characters[i])") }
            screen.write(text)
            index = end
        }
    }

    private static func firstMatch(_ regex: NSRegularExpression?, at startUTF16: Int, in text: String) -> NSRange? {
        guard let regex, let result = regex.firstMatch(in: text, range: NSRange(location: startUTF16, length: text.utf16.count - startUTF16)) else { return nil }
        guard result.range.location == startUTF16 else { return nil }
        return result.range
    }

    private static func substring(from location: Int, length: Int, in text: String) -> String {
        let ns = text as NSString
        return ns.substring(with: NSRange(location: location, length: length))
    }

    private static func substring(from startUTF16: Int, in text: String) -> String {
        return substring(from: startUTF16, length: text.utf16.count - startUTF16, in: text)
    }

    private static func characterIndex(convertedFromUTF16 position: Int, characters: [Swift.Character], utf16Starts: [Int]) -> Int {
        for (index, start) in utf16Starts.enumerated() where start == position { return index }
        return characters.count
    }

    private static func isIncomplete(in text: String, at startUTF16: Int) -> Bool {
        let range = NSRange(location: startUTF16, length: text.utf16.count - startUTF16)
        guard let regex = Self.incompleteRegex, let match = regex.firstMatch(in: text, range: range) else { return false }
        return match.range.location == startUTF16 && match.range.length == range.length
    }

    private static func isControl(_ char: Swift.Character) -> Bool {
        let value = "\(char)".unicodeScalars.first.map { $0.value } ?? 0x20
        switch value {
        case 0x07, 0x00, 0x09, 0x0A, 0x0B, 0x0C, 0x0D, 0x08, 0x0E, 0x0F, 0x7F: return true
        default: return false
        }
    }

    private static func scrub(_ text: String) -> String {
        let data = text.data(using: .utf8) ?? Data(text.utf8)
        return String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
    }

    private static func tail(_ text: String, tailBytes: Int?) -> String {
        guard let tailBytes, let data = text.data(using: .utf8), data.count > tailBytes else { return text }
        let window = Array(data.suffix(tailBytes))
        let limit = Swift.min(window.count, RuneScreen.resyncScanBytes)
        var escapeIndex: Int? = nil
        for (offset, byte) in window.enumerated() where offset < limit && byte == 0x1B { escapeIndex = offset; break }
        guard let found = escapeIndex, found > 0 else { return text }
        let prefixBytes = Array(window[..<found])
        let aheadLen = Swift.min(RuneScreen.resyncScanBytes, Swift.max(0, data.count - found))
        var ahead = Data()
        if aheadLen > 0 { ahead = Data(Array(data[found..<Swift.min(found + aheadLen, data.count)])) }
        let whole = prefixBytes + Array(ahead)
        let wholeString = String(data: Data(whole), encoding: .utf8) ?? String(decoding: whole, as: UTF8.self)
        let fullPattern = "\\[0-9:;<=>?]*[ -/]*[@-~].*"
        guard let regex = Self.makeRegex(fullPattern) else { return text }
        let range = NSRange(location: 0, length: (wholeString as NSString).length)
        let matched = regex.firstMatch(in: wholeString, range: range) != nil
        let end = Swift.min(found + aheadLen, whole.count)
        guard matched, end > found else { return text }
        return String(data: Data(Array(whole[..<end])), encoding: .utf8) ?? String(decoding: Data(Array(whole[..<end])), as: UTF8.self)
    }

    // MARK: - escape handling

    private func handleCsi(_ seq: String) {
        if seq == "[!p" { screen.softReset(); return }
        if let info = Self.modeInfo(of: seq) {
            let enable = seq.last == "h"
            if info.privateForm { screen.privateModes(info.parameters.map { Int($0) ?? 0 }, enable: enable) }
            else { screen.ansiModes(info.parameters.map { Int($0) ?? 0 }, enable: enable) }
            return
        }
        guard let finalChar = seq.last, let operation = Self.controls.first(where: { $0 == "\(finalChar)" }) else { return }
        if seq.contains("<") || seq.contains(">") || seq.contains("=") { return }
        let paramText = String(seq.dropFirst()).dropLast()
        let ints = paramText.split(separator: ";").map { Int($0) ?? 0 }
        switch operation {
        case "A": screen.cursorUp(RuneScreen.count(ints))
        case "B": screen.cursorDown(RuneScreen.count(ints))
        case "C": screen.cursorRight(RuneScreen.count(ints))
        case "D": screen.cursorLeft(RuneScreen.count(ints))
        case "E": screen.cursorNextLine(RuneScreen.count(ints))
        case "F": screen.cursorPreviousLine(RuneScreen.count(ints))
        case "G": screen.cursorColumn(RuneScreen.count(ints))
        case "d": screen.cursorRow(RuneScreen.count(ints))
        case "H", "f": screen.cursorPosition(ints)
        case "J": screen.eraseDisplay(ints)
        case "K": screen.eraseLine(ints)
        case "@": screen.insertBlanks(ints)
        case "P": screen.deleteCharacters(ints)
        case "X": screen.eraseCharacters(ints)
        case "L": screen.insertLines(ints)
        case "M": screen.deleteLines(ints)
        case "S": screen.scrollUp(ints)
        case "T": screen.scrollDown(ints)
        case "r":
            let topParam = ints.first ?? 0
            let bottomParam = ints.count > 1 ? (ints[1] ?? 0) : 0
            let topValue = (topParam > 0 ? topParam : 1) - 1
            let bottomValue = (bottomParam > 0 ? bottomParam : screen.rows) - 1
            screen.scrollRegion(top: topValue, bottom: bottomValue)
        case "s": screen.saveCursor()
        case "u": screen.restoreCursor()
        default: break
        }
    }

    private static func modeInfo(of seq: String) -> (privateForm: Bool, parameters: [String])? {
        guard seq.hasPrefix("["), seq.count >= 3, let last = seq.last else { return nil }
        let finalText = "\(last)"
        guard finalText == "h" || finalText == "l" else { return nil }
        let body = String(seq.dropFirst()).dropLast()
        var digits = String(body)
        var privateForm = false
        if digits.hasPrefix("?") { privateForm = true; digits = String(digits.dropFirst()) }
        guard !digits.isEmpty, digits.allSatisfy({ $0.isNumber || $0 == ";" }) else { return nil }
        return (privateForm, digits.split(separator: ";").map(String.init))
    }

    private func handleEscape(_ char: String) {
        switch char {
        case "D": screen.index()
        case "E": screen.nextLine()
        case "M": screen.reverseIndex()
        case "7": screen.saveCursor()
        case "8": screen.restoreCursor()
        case "c": screen.fullReset()
        default: break
        }
    }

    private func handleControl(_ char: Swift.Character) {
        let control = "\(char)"
        switch control {
        case "\r": screen.carriageReturn()
        case "\n": screen.newline()
        case "\u{0B}": screen.newline()
        case "\u{0C}": screen.newline()
        case "\u{8}": screen.backspace()
        case "\u{0E}": screen.shiftOut()
        case "\u{0F}": screen.shiftIn()
        case "\t": screen.tab()
        default: break
        }
    }
}
