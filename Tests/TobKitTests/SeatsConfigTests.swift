import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

/// agent-safety-1 scope 2 (w-toml): the one seats file `~/.config/tob/tob.toml`
/// (`TOB_SEATS` override) plus the roster de-hardcoding — empty-roster honesty,
/// the optional `role` field, the leftover-`seats.toml` migration refusal, seat
/// resolution and the character mapping (no built-in names, no glyph table).
final class SeatsConfigTests: XCTestCase {

    // MARK: - empty roster

    func testSeatsConfigMissingFileYieldsEmptyRoster() throws {
        let home = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-missing-\(UUID().uuidString)", isDirectory: true)
        let seats = try SeatsConfig.seats(inHome: home, env: nil)
        XCTAssertEqual(seats, [], "a missing seats config is an honest empty roster, never a built-in example roster")
    }

    func testSeatsConfigEmptyFileYieldsEmptyRoster() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-empty-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try "".write(to: url, atomically: true, encoding: .utf8)
        let seats = try SeatsConfig.seats(inHome: dir, env: nil)
        XCTAssertEqual(seats, [])
    }

    // MARK: - parsing: the one seats file is tob.toml

    func testSeatsConfigReadsRosterFromTobToml() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-roster-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        # the user's agent team
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        role = "worker"

        [seats.qwen38]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-mtp"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)

        let seats = try SeatsConfig.seats(inHome: dir, env: url.path)
        XCTAssertEqual(seats.count, 2)
        XCTAssertEqual(seats.map { $0.name }, ["flint", "qwen38"])
        XCTAssertEqual(seats[0].harness, "herdr")
        XCTAssertEqual(seats[0].template, "flint-worker")
        XCTAssertEqual(seats[0].model, "omlx/flint-oQ4e")
        XCTAssertEqual(seats[0].provider, "omlx")
        XCTAssertEqual(seats[0].role, "worker", "the optional role field is read from the seats config")
    }

    /// The `TOB_SEATS` override points the roster reader at one file.
    func testSeatsConfigReadsRosterFromTheTOBSEATSOverride() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-override-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("my-seats.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        let seats = try SeatsConfig.seats(inHome: dir, env: url.path)
        XCTAssertEqual(seats.map { $0.name }, ["flint"])
    }

    /// A leftover `seats.toml` is refused with a plain migration hint — never
    /// silently ignored (agent-safety-1 scope 2).
    func testSeatsConfigRefusesLeftoverSeatsTomlWithMigrationHint() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-legacy-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("seats.toml", isDirectory: false)
        try """
        [seats.flint]
        harness = "herdr"
        """.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.seats(inHome: dir, env: nil)
            return XCTFail("a leftover seats.toml must be refused with a migration hint, not read as the roster")
        } catch let error as SeatsError {
            guard case .movedSeatsFile(let path) = error else { return XCTFail("\(error)") }
            XCTAssertTrue(path.hasSuffix("seats.toml"), "the refusal names the moved file: \(path)")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    // MARK: - errors

    func testSeatsConfigUnreadableRosterRefuses() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-unreadable-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        do {
            _ = try SeatsConfig.seats(inHome: dir, env: dir.path)
            XCTFail("an unreadable seats config must refuse, not render a roster")
        } catch let error as SeatsError {
            guard case .unreadableRoster(let path) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(path, dir.path, "the unreadable path is the config path itself")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    func testSeatsConfigInvalidLineRefusesAndNamesTheLine() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-invalid-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try "this is not a key value line\n".write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.seats(inHome: dir, env: url.path)
            XCTFail("a malformed seats config must refuse")
        } catch let error as SeatsError {
            guard case .invalidLine(let line, let detail) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(line, 1)
            XCTAssertTrue(detail.contains("key value"))
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    // MARK: - resolution

    func testSeatsConfigResolvesOneSeatByName() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-resolve-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        """.write(to: url, atomically: true, encoding: .utf8)
        let seat = try SeatsConfig.seat(name: "flint", inHome: dir, env: url.path)
        XCTAssertEqual(seat.name, "flint")
        XCTAssertEqual(seat.model, "omlx/flint-oQ4e")
        XCTAssertEqual(seat.harness, "herdr")
    }

    func testSeatsConfigUnknownSeatRefusesWithPlainError() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-unknown-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.flint]
        harness = "herdr"
        """.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.seat(name: "qwen38", inHome: dir, env: url.path)
            XCTFail("resolving an unconfigured seat must refuse")
        } catch let error as SeatsError {
            guard case .unknownSeat(let name) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(name, "qwen38")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    // MARK: - harness-side resolution (explicit binding only)

    func testSeatsConfigResolveRefusesIncompleteSeat() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-incomplete-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.half]
        runtime = "pi"
        """.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.resolve(name: "half", inHome: dir, env: url.path)
            return XCTFail("an incomplete seat must refuse")
        } catch let error as SeatsError {
            guard case .incompleteSeat(let name) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(name, "half")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    func testSeatsConfigResolveRefusesUnknownHarness() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-harness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.flint]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        harness = "does-not-exist"
        """.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.resolve(name: "flint", inHome: dir, env: url.path)
            return XCTFail("an unknown harness must refuse")
        } catch let error as SeatsError {
            guard case .unknownHarness(let name) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(name, "does-not-exist")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    func testSeatsConfigResolveRefusesUnknownProvider() throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
            .appendingPathComponent("seats-provider-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        try """
        [seats.flint]
        runtime = "pi"
        model = "omlx/flint-oQ4e"
        provider = "nope"
        harness = "herdr"
        """.write(to: url, atomically: true, encoding: .utf8)
        do {
            _ = try SeatsConfig.resolve(name: "flint", inHome: dir, env: url.path)
            return XCTFail("an unknown provider must refuse")
        } catch let error as SeatsError {
            guard case .unknownProvider(let name) = error else { return XCTFail("\(error)") }
            XCTAssertEqual(name, "nope")
        } catch {
            XCTFail("expected SeatsError, got \(error)")
        }
    }

    // MARK: - character mapping

    func testSeatsConfigCharacterMapsSeatToCharacter() {
        let seat = SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx", role: "worker")
        let character = SeatsConfig.character(for: seat)
        XCTAssertEqual(character.id, "flint")
        XCTAssertEqual(character.modelId, "omlx/flint-oQ4e")
        XCTAssertEqual(character.seat, "flint")
        XCTAssertEqual(character.displayName, "Flint")
    }
}
