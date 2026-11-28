import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit
@testable import tob

/// Party-cast-1 build step 3: the pinned party file, the shipped roles with
/// their hard requirements, and the `tob party cast` command that writes it.
final class PartyCastTests: XCTestCase {

    // MARK: - cast: solo and trio

    func testCastSoloShapeAssignsTheWorkerSeat() throws {
        let file = try PartyCasting.cast(name: "solo", shape: "solo", seats: try self.flintRoster())
        XCTAssertEqual(file.name, "solo")
        XCTAssertEqual(file.seats.map { $0.role }, ["worker"])
        XCTAssertEqual(file.seats.map { $0.seat }, ["flint"])
    }

    func testCastThreeShapeAssignsTheTrio() throws {
        let file = try PartyCasting.cast(name: "main-three", shape: "three", seats: try self.flintRoster())
        XCTAssertEqual(file.name, "main-three")
        XCTAssertEqual(file.seats.map { $0.role }, ["orchestrator", "primary-reviewer", "worker"])
        XCTAssertEqual(file.seats.map { $0.seat }, ["glm53", "qwen38", "flint"])
        XCTAssertFalse(file.seats.map { $0.bindingDigest }.contains(""))
    }

    func testCastRefusesUnknownShape() {
        XCTAssertThrowsError(try PartyCasting.cast(name: "x", shape: "nope", seats: try self.flintRoster())) { error in
            guard let partyError = error as? PartyError, case .castRefused = partyError else {
                return XCTFail("expected PartyError.castRefused, got \(error)")
            }
        }
    }

    // MARK: - cast: the hard requirement (reviewer independence)

    /// A reviewer bound to the same model family as the worker cannot satisfy
    /// the level-1 independence hard requirement: the cast refuses loudly and
    /// names what is missing (TOB-6).
    func testCastRefusesWhenReviewerIsSameFamilyAsWorker() {
        let seats = [
            SeatsSeat(name: "glm53", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx"),
            SeatsSeat(name: "qwen38", harness: "herdr", template: "qwen38-reviewer", model: "omlx/flint-oQ4e", provider: "omlx"),
            SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx"),
        ]
        XCTAssertThrowsError(try PartyCasting.cast(name: "main-three", shape: "three", seats: seats)) { thrown in
            guard let partyError = thrown as? PartyError, case .castRefused = partyError else {
                return XCTFail("expected PartyError.castRefused, got \(thrown)")
            }
            XCTAssertTrue(partyError.description.contains("independence"), "the refusal names the missing independence: \(partyError.description)")
        }
    }

    // MARK: - the pinned party file

    func testPartyFileRoundTripsThroughTOML() throws {
        let file = PartyFile(name: "main-three", seats: [
            PartySeatAssignment(role: "orchestrator", character: "glm53", seat: "glm53", bindingDigest: "aa"),
            PartySeatAssignment(role: "primary-reviewer", character: "qwen38", seat: "qwen38", bindingDigest: "bb"),
            PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "cc"),
        ])
        let text = file.toTOML()
        XCTAssertTrue(text.contains("name = \"main-three\""))
        XCTAssertTrue(text.contains("[[seat]]"))
        XCTAssertTrue(text.contains("binding_digest = \"aa\""))

        let parsed = try PartyFile.parseTOML(text)
        XCTAssertEqual(parsed.name, "main-three")
        XCTAssertEqual(parsed.seats.count, 3)
        XCTAssertEqual(parsed.seats[0].role, "orchestrator")
        XCTAssertEqual(parsed.seats[2].seat, "flint")
    }

    func testPartyFileStoreRoundTripsThroughTheFileStore() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-store-\(UUID().uuidString)", isDirectory: true)
        let store = PartyFileStore(root: root)
        let file = PartyFile(name: "main-three", seats: [
            PartySeatAssignment(role: "worker", character: "flint", seat: "flint", bindingDigest: "cc"),
        ])
        try store.save(file)
        let reloaded = try store.load(name: "main-three")
        XCTAssertEqual(reloaded?.name, "main-three")
        XCTAssertEqual(reloaded?.seats.count, 1)
        XCTAssertEqual(reloaded?.seats[0].bindingDigest, "cc")
        XCTAssertNil(try store.load(name: "never-cast"))
    }

    // MARK: - the real command path: `tob party cast` writes the pinned file

    func testPartyCastCommandWritesThePinnedPartyFile() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-cli-\(UUID().uuidString)", isDirectory: true)
        let output = try await withEnv(["TOB_PARTIES": root.path, "TOB_SEATS": try self.flintSeatsConfig()]) {
            try await Self.runPartyCastCapture(["main-three", "--shape", "three"])
        }
        XCTAssertTrue(output.contains("pinned"), "the cast report prints the pinned marker: \(output)")
        let written = try PartyFileStore(root: root).load(name: "main-three")
        XCTAssertEqual(written?.name, "main-three")
        XCTAssertEqual(written?.seats.map { $0.role }, ["orchestrator", "primary-reviewer", "worker"])
    }

    // MARK: - helpers

    /// A flint + glm53 + qwen38 seat roster in a temp `seats.toml`, resolved
    /// through the real seats reader (`TOB_SEATS`).
    private func flintRoster() throws -> [SeatsSeat] {
        try self.flintSeatsConfigRoster()
    }

    private func flintSeatsConfig() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("seats.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"

        [seats.glm53]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"

        [seats.qwen38]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-mtp"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    private func flintSeatsConfigRoster() throws -> [SeatsSeat] {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("seats.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"

        [seats.glm53]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"

        [seats.qwen38]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-mtp"
        provider = "omlx"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return try SeatsConfig.seats(inHome: dir, env: url.path)
    }

    // MARK: - helpers: run the command with env pinned and stdout captured

    private func withEnv(_ vars: [String: String?], _ body: () async throws -> String) async throws -> String {
        var saved: [String: String?] = [:]
        for (name, value) in vars {
            saved[name] = getenv(name).map { String(cString: $0) }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in saved {
                if let value { setenv(name, value, 1) } else { unsetenv(name) }
            }
        }
        return try await body()
    }

    private static func runPartyCastCapture(_ arguments: [String]) async throws -> String {
        var command = try PartyCast.parseAsRoot(arguments)
        if var asyncCommand = command as? AsyncParsableCommand {
            return try await captureStdout { try await asyncCommand.run() }
        }
        return ""
    }

    private static func captureStdout(_ body: () async throws -> Void) async throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        let pipeResult = fds.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) }
        precondition(pipeResult == 0, "could not create the capture pipe")
        fflush(stdout)
        let savedStdout = dup(STDOUT_FILENO)
        precondition(savedStdout >= 0, "could not save stdout")
        defer {
            dup2(savedStdout, STDOUT_FILENO)
            close(savedStdout)
            if fds[1] != -1 { close(fds[1]) }
            if fds[0] != -1 { close(fds[0]) }
        }
        let dupResult = dup2(fds[1], STDOUT_FILENO)
        precondition(dupResult >= 0, "could not redirect stdout into the capture pipe")
        do {
            try await body()
            fflush(stdout)
            // readDataToEndOfFile only reaches EOF when every writer of the pipe
            // is closed — and both fd 1 (dup2'd above) and fds[1] are writers in
            // this very process. Restore the real stdout and close the write
            // ends before reading, or the read blocks forever.
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            fds[1] = -1 // already closed: the defer must not close it a second time
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }
}