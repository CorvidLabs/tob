import Foundation

import Foundation

// MARK: - TextSanitizer

/**
 * Swift port of `rune/parsers/text_sanitizer.rb` — the strip step the runner
 * applies to captured output and prompt detection, carrying the full ECMA-48
 * escape grammar: CSI (parameter bytes, then intermediates, then a final byte),
 * OSC (BEL- or ST-terminated), DCS/SOS/PM/APC, charset designations, DEC screen
 * alignment / UTF-8 select, and the two-byte escapes. Behaviour-for-behaviour
 * parity with the Ruby original; the Ruby regex bodies span any byte, so the
 * strip runs over the whole text and then normalises the newlines.
 */
public enum RuneTextSanitizer {
    public static let escapeSequenceStart = "\u{1B}"
    static let escapeScalar: UInt32 = 0x1B
    static let belScalar: UInt32 = 0x07
    static let stringTerminatorScalar: UInt32 = 0x5C

    public static func stripANSI(from text: String?) -> String {
        guard let text else { return "" }
        var stripped = String()
        stripped.reserveCapacity(text.count)
        var characters: [Swift.Character] = []
        characters.reserveCapacity(text.count)
        for character in text { characters.append(character) }
        var index = 0
        while index < characters.count {
            if let length = Self.ansiSequenceLength(in: characters, at: index) {
                index += length
                continue
            }
            stripped.append(characters[index])
            index += 1
        }
        return stripped
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
    }
}

// MARK: - ANSI sequence scanning

extension RuneTextSanitizer {
    /// The length in characters of the escape sequence starting at `start`
    /// (`characters[start]` is the ESC byte), or nil when `start` does not open
    /// a recognised sequence or the sequence has not finished arriving.
    static func ansiSequenceLength(in characters: [Swift.Character], at start: Int) -> Int? {
        guard start < characters.count,
              Self.scalarValue(of: characters[start]) == Self.escapeScalar,
              start + 1 < characters.count else { return nil }
        let kind = Self.scalarValue(of: characters[start + 1])
        switch kind {
        case 0x5B:
            var index = start + 2
            while index < characters.count, Self.isCsiParameter(characters[index]) { index += 1 }
            while index < characters.count, Self.isCsiIntermediate(characters[index]) { index += 1 }
            if index < characters.count, Self.isCsiFinal(characters[index]) { return index - start + 1 }
            return nil
        case 0x5D:
            var index = start + 2
            while index < characters.count {
                let value = Self.scalarValue(of: characters[index])
                if value == Self.belScalar { return index - start + 1 }
                if value == Self.escapeScalar { break }
                index += 1
            }
            if index + 1 < characters.count, Self.scalarValue(of: characters[index + 1]) == Self.stringTerminatorScalar { return index + 2 - start }
            return nil
        case 0x50, 0x58, 0x5E, 0x5F:
            var index = start + 2
            while index < characters.count {
                if Self.scalarValue(of: characters[index]) == Self.escapeScalar { break }
                index += 1
            }
            if index + 1 < characters.count, Self.scalarValue(of: characters[index + 1]) == Self.stringTerminatorScalar { return index + 2 - start }
            return nil
        case 0x28, 0x29:
            if start + 2 < characters.count, Self.isDesignator(characters[start + 2]) { return 2 }
            return nil
        case 0x23, 0x25:
            if start + 2 < characters.count, Self.isDecFinal(characters[start + 2]) { return 2 }
            return nil
        case 0x37, 0x38, 0x44, 0x45, 0x48, 0x4D, 0x4E, 0x4F, 0x5A, 0x63, 0x3C, 0x3D, 0x3E, 0x5C:
            if start + 2 < characters.count, Self.isTwoByteEscape(characters[start + 2]) { return 2 }
            return nil
        default:
            return nil
        }
    }

    static func scalarValue(of char: Swift.Character) -> UInt32 { "\(char)".unicodeScalars.first.map { $0.value } ?? 0x20 }

    static func isCsiParameter(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        return value >= 0x30 && value <= 0x3F
    }

    static func isCsiIntermediate(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        return value >= 0x20 && value <= 0x2F
    }

    static func isCsiFinal(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        return value >= 0x40 && value <= 0x7E
    }

    static func isDesignator(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        return (value >= 0x41 && value <= 0x5A)
            || (value >= 0x61 && value <= 0x7A)
            || (value >= 0x30 && value <= 0x39)
            || value == 0x3C || value == 0x3E || value == 0x22 || value == 0x25 || value == 0x26
            || value == 0x2E || value == 0x2F || value == 0x3A || value == 0x3F || value == 0x2D
    }

    static func isDecFinal(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        return value == 0x40 || (value >= 0x30 && value <= 0x39) || (value >= 0x41 && value <= 0x5A) || (value >= 0x61 && value <= 0x7A)
    }

    static func isTwoByteEscape(_ char: Swift.Character) -> Bool {
        let value = Self.scalarValue(of: char)
        switch value {
        case 0x37, 0x38, 0x44, 0x45, 0x48, 0x4D, 0x4E, 0x4F, 0x5A, 0x63, 0x3C, 0x3D, 0x3E, 0x5C:
            return true
        default:
            return false
        }
    }
}
