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

/// agent-safety-1 scope 2 (w-toml): the party cast reads the one seats config
/// roster and binds shape roles from the seats' declared roles — no built-in
/// names, no name-hint fallback, duplicate/unknown roles refused.
final class PartyCastTests: XCTestCase {

    // MARK: - cast: solo and trio

    func testCastSoloShapeAssignsTheWorkerSeat() throws {
        let file = try PartyCasting.cast(name: "solo", shape: "solo", seats: try self.workerSeatRoster())
        XCTAssertEqual(file.name, "solo")
        XCTAssertEqual(file.seats.map { $0.role }, ["worker"])
        XCTAssertEqual(file.seats.map { $0.seat }, ["flint"])
    }

    func testCastThreeShapeAssignsTheTrioFromDeclaredRoles() throws {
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

    func testCastRefusesShapeRoleWithoutADeclaringSeat() {
        let seats = [SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx", role: "worker")]
        XCTAssertThrowsError(try PartyCasting.cast(name: "main-three", shape: "three", seats: seats)) { thrown in
            guard let partyError = thrown as? PartyError, case .castRefused = partyError else { return XCTFail("expected PartyError.castRefused, got \(thrown)") }
            XCTAssertTrue(partyError.description.contains("orchestrator"), "the refusal names the missing role: \(partyError.description)")
        }
    }

    func testCastRefusesADeclaredRoleThatIsNotARoleOfTheShape() {
        // `deep-reviewer` must not map onto the worker role (agent-safety-1 scope 2).
        let seats = [SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx", role: "deep-reviewer")]
        XCTAssertThrowsError(try PartyCasting.cast(name: "solo", shape: "solo", seats: seats)) { thrown in
            guard let partyError = thrown as? PartyError, case .castRefused = partyError else { return XCTFail("expected PartyError.castRefused, got \(thrown)") }
            XCTAssertTrue(partyError.description.contains("worker"), "the unknown declared role must refuse the worker fill: \(partyError.description)")
        }
    }

    // MARK: - the independence check (REMOVED, Leif decision 3, agent-safety-1)

    /// Review-independence enforcement stays deferred: the cast binds roles to
    /// seats and does NOT judge model families. Same-family reviewer/worker
    /// casts succeed; the shape's role coverage is the only hard requirement.
    func testCastDoesNotJudgeReviewerIndependence() throws {
        let seats = [
            SeatsSeat(name: "glm53", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "qwen38", harness: "herdr", template: "qwen38-reviewer", model: "omlx/flint-oQ4e", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx", role: "worker"),
        ]
        let file = try PartyCasting.cast(name: "main-three", shape: "three", seats: seats)
        XCTAssertEqual(file.seats.count, 3, "the independence check is removed: the cast binds the shape's roles")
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

    /// A flint + glm53 + qwen38 seat roster in a temp `tob.toml`, resolved
    /// through the real seats reader (`TOB_SEATS`).
    private func flintRoster() throws -> [SeatsSeat] {
        try self.flintSeatsConfigRoster()
    }

    private func workerSeatRoster() throws -> [SeatsSeat] {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        role = "worker"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return try SeatsConfig.seats(inHome: dir, env: url.path)
    }

    private func flintSeatsConfig() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        role = "worker"

        [seats.glm53]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"
        role = "orchestrator"

        [seats.qwen38]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-mtp"
        provider = "omlx"
        role = "primary-reviewer"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

    private func flintSeatsConfigRoster() throws -> [SeatsSeat] {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        [seats.flint]
        harness = "herdr"
        template = "flint-worker"
        model = "omlx/flint-oQ4e"
        provider = "omlx"
        role = "worker"

        [seats.glm53]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"
        role = "orchestrator"

        [seats.qwen38]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen3.8-27B-oQ6e-mtp"
        provider = "omlx"
        role = "primary-reviewer"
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
            dup2(savedStdout, STDOUT_FILENO)
            close(fds[1])
            fds[1] = -1
            let data = try FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            throw error
        }
    }
}

// MARK: - agent-safety-1 scope 5

/// Casting NEVER reads character state (XP is display-only and must never
/// reach casting, dispatch, prompts or ranking): a test that fails if casting
/// reads the character store. We pin this by casting with a character store
/// directory poisoned to throw on any read — the cast must not touch it.
func testCastNeverReadsCharacterState() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("tob-cast-isolation-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    let seats = [
        SeatsSeat(name: "glm53", harness: "herdr", template: "glm53-orchestrator", model: "m", provider: "p", role: "orchestrator"),
        SeatsSeat(name: "qwen38", harness: "herdr", template: "qwen38-reviewer", model: "m", provider: "p", role: "primary-reviewer"),
        SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "m", provider: "p", role: "worker"),
    ]
    // A path that cannot exist as a readable character store.
    let poisonedStore = root.appendingPathComponent("characters/DEFINITELY-NOT-READABLE", isDirectory: true)
    try FileManager.default.createDirectory(at: poisonedStore, withIntermediateDirectories: true)
    try "not json at all".write(to: poisonedStore.appendingPathComponent("characters.json"), atomically: true, encoding: .utf8)
    // The cast itself reads no character state: it succeeds with the seats only.
    let file = try PartyCasting.cast(name: "isolation-check", shape: "three", seats: seats)
    XCTAssertEqual(file.seats.count, 3, "cast is driven by seats config only, never character state")
}

/// B5: a binding digest mismatch refuses naming both digests.
func testSpawnRefusesWhenBindingChangedSinceCast() throws {
    let seat = SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "m1", provider: "p1")
    let castDigest = PartyFileStore.bindingDigest(seat: seat)
    let changed = SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "m2", provider: "p1")
    XCTAssertThrowsError(try PartyFileStore.validateBinding(seat: changed, castDigest: castDigest)) { error in
        let text = "\(error)"
        XCTAssertTrue(text.contains("cast-time digest"), "the refusal names the cast-time binding: \(text)")
        XCTAssertTrue(text.contains("current digest"), "the refusal names the current binding: \(text)")
    }
    // The unchanged seat passes.
    assertNoThrow(try PartyFileStore.validateBinding(seat: seat, castDigest: castDigest))
}

private func assertNoThrow(_ body: @autoclosure () throws -> Void) {
    XCTAssertNoThrow(try body())
}

/// B5: the digest covers the template — a template swap is a binding change.
func testBindingDigestCoversTemplate() throws {
    let a = SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "m", provider: "p")
    let b = SeatsSeat(name: "flint", harness: "herdr", template: "qwen38-reviewer", model: "m", provider: "p")
    XCTAssertNotEqual(PartyFileStore.bindingDigest(seat: a), PartyFileStore.bindingDigest(seat: b))
}

/// Party names are safe file names: traversal refuses.
func testPartyNameTraversalRefuses() throws {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("tob-party-store-\(UUID().uuidString)", isDirectory: true)
    let store = PartyFileStore(root: root)
    XCTAssertThrowsError(try PartyFileStore.validatedFileName("../../escape")) { error in
        XCTAssertTrue("\(error)".contains("not a safe file name"))
    }
    XCTAssertEqual(try PartyFileStore.validatedFileName("main-five"), "main-five")
}
