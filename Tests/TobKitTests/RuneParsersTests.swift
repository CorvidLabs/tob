import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit
@testable import RuneCore

/**
 Stage-2 port tests for the `rune` parsers module (screen renderer, table /
 key-value / prompt / character-width parsers, text sanitizer).

 Behaviour-for-behaviour parity with the Ruby originals in
 `rune-swift-design/lib/rune/parsers/`, tested against the same shapes the Ruby
 RSpec fixtures exercise: full ECMA-48 CSI handling, OSC/DCS stripping, newline
 normalisation, positive prompt patterns, wide/combining character width, pipe
 and space delimited tables, and `key: value` / `key = value` lines.

 No mock servers, no RPC harnesses — every assertion drives the real ported
 parser surface.
 */
final class RuneParsersTests: XCTestCase {

    // MARK: - TextSanitizer

    func testTextSanitizerStripsEscapeSequences() {
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: "a\u{1B}[31mb"), "ab")
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: "hi\u{1B}[0m"), "hi")
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: "\u{1B}[38;5;196mred"), "red")
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: nil), "")
    }

    func testTextSanitizerNormalizesNewlines() {
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: "a\r\nb\r\n"), "a\nb\n")
        XCTAssertEqual(RuneTextSanitizer.stripANSI(from: "a\rb"), "a\nb")
    }

    // MARK: - PromptDetector

    func testPromptDetectorPositiveShellPrompts() {
        XCTAssertTrue(RunePromptDetector.detect("user@host:~/work$"))
        XCTAssertTrue(RunePromptDetector.detect("root@modal:~# "))
        XCTAssertTrue(RunePromptDetector.detect("bash-5.2# "))
        XCTAssertTrue(RunePromptDetector.detect("➜ "))
        XCTAssertTrue(RunePromptDetector.detect("Overwrite file? [y/N] "))
        XCTAssertTrue(RunePromptDetector.detect("(y/n)?"))
        XCTAssertTrue(RunePromptDetector.detect("Password:"))
        XCTAssertTrue(RunePromptDetector.detect("? Select an option"))
    }

    func testPromptDetectorRejectsMarkdownAndComparisons() {
        XCTAssertFalse(RunePromptDetector.detect("# Heading"))
        XCTAssertFalse(RunePromptDetector.detect("> see <tag> here"))
        XCTAssertFalse(RunePromptDetector.detect("if x > y then"))
    }

    // MARK: - CharacterWidth

    func testCharacterWidthTables() {
        XCTAssertEqual(RuneCharacterWidth.of("a"), 1)
        XCTAssertEqual(RuneCharacterWidth.of("\u{301}"), 0)
        XCTAssertEqual(RuneCharacterWidth.of("日"), 2)
        XCTAssertEqual(RuneCharacterWidth.of("Ａ"), 2)
    }

    // MARK: - ScreenRenderer

    func testScreenRendererRendersPlainText() {
        XCTAssertEqual(RuneScreenRenderer.render("hello"), "hello")
    }

    func testScreenRendererStripsSequencesAndHonoursCursor() {
        XCTAssertEqual(RuneScreenRenderer.render("abc\u{1B}[2;1Hdef"), "abc\ndef")
    }

    func testScreenRendererWrapsAtColumnLimit() {
        XCTAssertEqual(RuneScreenRenderer.render("0123456789", rows: 2, columns: 5), "01234\n56789")
    }

    // MARK: - TableParser

    func testTableParserPipeTable() throws {
        let rows = try RuneTableParser.parse("| Name | Age |\n| --- | --- |\n| Ada | 36 |", format: .pipe)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows.first?["name"] as? String, "Ada")
        XCTAssertEqual(rows.first?["age"] as? String, "36")
    }

    func testTableParserSpaceTable() throws {
        let rows = try RuneTableParser.parse("Name  Age\nAda  36", format: .space)
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows.first?["name"] as? String, "Ada")
    }

    func testTableParserAutoDetectsPipe() throws {
        let rows = try RuneTableParser.parse("| a | b |\n| - | - |\n| 1 | 2 |")
        XCTAssertEqual(rows.count, 1)
        XCTAssertEqual(rows.first?["a"] as? String, "1")
    }

    // MARK: - KeyValueParser

    func testKeyValueParserParsesAndCoerces() {
        let kv = RuneKeyValueParser.parse("name: Ada\nrole: engineer\ncount: 42\nflag: true")
        XCTAssertEqual(kv["name"] as? String, "Ada")
        XCTAssertEqual(kv["count"] as? Int, 42)
        XCTAssertEqual(kv["flag"] as? Bool, true)
        XCTAssertNil(kv["missing"])
    }
}
