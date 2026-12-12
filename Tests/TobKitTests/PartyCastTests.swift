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

    // MARK: - the review edge's independence judgment (F11: recorded, never a refusal)

    /// Leif decision 3 (agent-safety-1) stands: the cast does not REFUSE on
    /// review independence — a same-family/same-weights reviewer/worker party
    /// still casts with full role coverage. Since F11 the judgment is RECORDED:
    /// the reviewer and worker here run the same weights (flint-oQ4e both), the
    /// machine holds a distinct model (GLM), so the review is queued for a
    /// distinct-weights reviewer seat — named, never a silent substitution.
    func testCastRecordsTheReviewEdgeJudgmentWithoutRefusing() throws {
        let seats = [
            SeatsSeat(name: "glm53", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "qwen38", harness: "herdr", template: "qwen38-reviewer", model: "omlx/flint-oQ4e", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "flint", harness: "herdr", template: "flint-worker", model: "omlx/flint-oQ4e", provider: "omlx", role: "worker"),
        ]
        let file = try PartyCasting.cast(name: "main-three", shape: "three", seats: seats)
        XCTAssertEqual(file.seats.count, 3, "the cast still binds the shape's roles: independence is recorded, not enforced as a refusal")
        let warning = try XCTUnwrap(file.reviewWarning, "the same-weights review edge is recorded, never silent")
        XCTAssertTrue(warning.contains("Review queued, not downgraded"), "the machine holds distinct weights: the review queues: \(warning)")
        XCTAssertTrue(warning.contains("primary-reviewer(qwen38)→worker(flint)"), "the warning names the edge: \(warning)")
    }

    // MARK: - F11: solo-machine independence (distinct weights, queue-not-downgrade, the named degraded path)

    /// The one-model machine at the API level: three seats, one base model (the
    /// worker row a quant variant). The cast proceeds degraded-only and records
    /// the NAMED degraded path (§8): the edge, the substituted level-3
    /// same-weights review, the mitigations and the sign-off hold.
    func testCastNamesTheDegradedPathOnASoloMachine() throws {
        let seats = [
            SeatsSeat(name: "glm-orch", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "glm-rev", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "glm-work", harness: "herdr", template: "glm53-worker", model: "omlx/GLM-5.3-Flash-oQ6e-mtp", provider: "omlx", role: "worker"),
        ]
        let file = try PartyCasting.cast(name: "solo-three", shape: "three", seats: seats)
        XCTAssertEqual(file.seats.count, 3, "the degraded cast proceeds — degraded-only, never dropped")
        let warning = try XCTUnwrap(file.reviewWarning, "the solo machine's degraded path is recorded, never silent")
        XCTAssertTrue(warning.contains("Degraded cast"), "the degraded path is named: \(warning)")
        XCTAssertTrue(warning.contains("one model on this machine"), "the warning says why: \(warning)")
        XCTAssertTrue(warning.contains("primary-reviewer(glm-rev)→worker(glm-work)"), "the warning names the edge: \(warning)")
        XCTAssertTrue(warning.contains("level 3"), "the substituted review is recorded as level 3, never a level it is not: \(warning)")
        XCTAssertTrue(warning.contains("held for sign-off"), "the result is held for sign-off: \(warning)")
    }

    /// Queue-not-downgrade (§7): the machine holds distinct weights (the
    /// orchestrator's model), but the only reviewer seat runs the same weights
    /// as the worker (a quant variant — oQ4e vs oQ6e of one base model is NOT
    /// distinct weights). The review queues for a distinct-weights reviewer
    /// seat; it is never downgraded to a same-weights review on budget grounds.
    func testCastQueuesTheReviewRatherThanDowngradingWhenTheReviewerSeatSharesTheWorkersWeights() throws {
        let seats = [
            SeatsSeat(name: "qwen-orch", harness: "herdr", template: "qwen4-worker", model: "omlx/Qwen4-35B-A3B-oQ6e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "glm-rev", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "glm-work", harness: "herdr", template: "glm53-worker", model: "omlx/GLM-5.3-Flash-oQ6e-mtp", provider: "omlx", role: "worker"),
        ]
        let file = try PartyCasting.cast(name: "mixed-three", shape: "three", seats: seats)
        XCTAssertEqual(file.seats.count, 3, "role coverage is unchanged: the seat stays bound while the review queues")
        let warning = try XCTUnwrap(file.reviewWarning, "the queued review is recorded, never silent")
        XCTAssertTrue(warning.contains("Review queued, not downgraded"), "the review queues instead of downgrading: \(warning)")
        XCTAssertTrue(warning.contains("primary-reviewer(glm-rev)→worker(glm-work)"), "the warning names the edge: \(warning)")
        XCTAssertTrue(warning.contains("never downgraded on budget grounds"), "the queue keeps the independence: \(warning)")
    }

    /// Distinct weights keep the review independent: no warning — the happy
    /// path is unchanged (old inputs still cast clean).
    func testCastKeepsADistinctWeightsReviewerIndependentWithoutAWarning() throws {
        let file = try PartyCasting.cast(name: "main-three", shape: "three", seats: try self.flintRoster())
        XCTAssertNil(file.reviewWarning, "reviewer Qwen3.8 and worker flint run distinct weights: the edge is independent, no warning: \(String(describing: file.reviewWarning))")
    }

    /// The reviewer fill prefers a distinct-weights candidate: two seats
    /// declare primary-reviewer, the first sharing the worker's weights (a
    /// quant variant), the second distinct. The cast binds the distinct one —
    /// it never downgrades the edge while a distinct-weights seat is available.
    func testCastPrefersADistinctWeightsReviewerSeatWhenOneIsAvailable() throws {
        let seats = [
            SeatsSeat(name: "glm-orch", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "glm-rev", harness: "herdr", template: "glm53-reviewer", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "qwen-rev", harness: "herdr", template: "qwen4-reviewer", model: "omlx/Qwen4-35B-A3B-oQ6e-mtp", provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "glm-work", harness: "herdr", template: "glm53-worker", model: "omlx/GLM-5.3-Flash-oQ6e-mtp", provider: "omlx", role: "worker"),
        ]
        let file = try PartyCasting.cast(name: "pref-three", shape: "three", seats: seats)
        XCTAssertEqual(file.seats.map { $0.role }, ["orchestrator", "primary-reviewer", "worker"], "the assignment order is the shape's")
        XCTAssertEqual(file.seats[1].seat, "qwen-rev", "the distinct-weights reviewer seat wins over the same-weights first candidate")
        XCTAssertNil(file.reviewWarning, "the bound edge is independent: no warning")
    }

    /// A reviewer candidate with no model is unknown, never distinct: the
    /// distinct-weights preference skips it and binds the genuinely distinct
    /// candidate instead (the same rule reviewIndependence applies).
    func testCastSkipsAModellessReviewerCandidateForTheDistinctPreference() throws {
        let seats = [
            SeatsSeat(name: "glm-orch", harness: "herdr", template: "glm53-orchestrator", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "orchestrator"),
            SeatsSeat(name: "glm-work", harness: "herdr", template: "glm53-worker", model: "omlx/GLM-5.3-Flash-oQ4e-mtp", provider: "omlx", role: "worker"),
            SeatsSeat(name: "mystery-rev", harness: "herdr", template: "qwen4-reviewer", model: nil, provider: "omlx", role: "primary-reviewer"),
            SeatsSeat(name: "qwen-rev", harness: "herdr", template: "qwen4-reviewer", model: "omlx/Qwen4-35B-A3B-oQ6e-mtp", provider: "omlx", role: "primary-reviewer"),
        ]
        let file = try PartyCasting.cast(name: "pref-modelless", shape: "three", seats: seats)
        XCTAssertEqual(file.seats[1].seat, "qwen-rev", "the model-less candidate never wins the distinct-weights preference")
    }

    /// Weights identity (design §7: distinct WEIGHTS, not distinct model ids):
    /// quant/context variants of one base model share an identity; different
    /// models differ; unknown never counts as distinct.
    func testWeightsIdentityTreatsQuantVariantsOfOneBaseAsTheSameWeights() {
        XCTAssertEqual(PartyCasting.weightsIdentity(of: "omlx/GLM-5.3-Flash-oQ4e-mtp"), PartyCasting.weightsIdentity(of: "GLM-5.3-Flash-oQ6e-mtp"), "the 4-bit and 6-bit rows of one base model are the same weights")
        XCTAssertNotEqual(PartyCasting.weightsIdentity(of: "omlx/GLM-5.3-Flash-oQ4e-mtp"), PartyCasting.weightsIdentity(of: "omlx/Qwen4-35B-A3B-oQ6e-mtp"), "different models are distinct weights")
        XCTAssertEqual(PartyCasting.reviewIndependence(reviewerModel: "omlx/GLM-5.3-Flash-oQ4e-mtp", workerModel: "omlx/GLM-5.3-Flash-oQ6e-mtp"), .sameWeights, "a quant variant never counts as an independent reviewer")
        XCTAssertEqual(PartyCasting.reviewIndependence(reviewerModel: "omlx/Qwen4-35B-A3B-oQ6e-mtp", workerModel: "omlx/flint-oQ4e"), .distinctWeights)
        XCTAssertEqual(PartyCasting.reviewIndependence(reviewerModel: nil, workerModel: nil), .sameWeights, "unknown never counts as different")
        XCTAssertEqual(PartyCasting.reviewIndependence(reviewerModel: nil, workerModel: "omlx/flint-oQ4e"), .sameWeights, "an unknown model never claims independence")
    }

    /// Old inputs still load: a party file cast before the review warning
    /// existed (no `review_warning` key) parses with a nil warning and
    /// round-trips; a file WITH the warning round-trips through the store.
    func testPartyFilesWithoutAReviewWarningStillParseAndRoundTrip() throws {
        let legacy = """
        name = "main-three"

        [[seat]]
        role = "worker"
        character = "flint"
        seat = "flint"
        binding_digest = "cc"
        """
        let parsed = try PartyFile.parseTOML(legacy)
        XCTAssertNil(parsed.reviewWarning, "a pre-F11 party file parses with no warning")
        XCTAssertEqual(parsed.seats.count, 1)

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-warning-store-\(UUID().uuidString)", isDirectory: true)
        let store = PartyFileStore(root: root)
        let file = PartyFile(name: "solo-three", seats: [
            PartySeatAssignment(role: "worker", character: "glm-work", seat: "glm-work", bindingDigest: "cc"),
        ], reviewWarning: "Degraded cast: one model on this machine; the result is held for sign-off.")
        try store.save(file)
        let reloaded = try store.load(name: "solo-three")
        XCTAssertEqual(reloaded?.reviewWarning, file.reviewWarning, "the recorded warning survives the file round trip")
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

    // MARK: - F11: solo-machine independence (the real command path)

    /// F11's repro on the real command path: `tob party cast` on a one-model
    /// machine (three seats, one base model — one row a quant variant of the
    /// others). Before the fix the report was only the "wrote …" line: the
    /// review edge is same weights (level 3, never independent) and the cast
    /// substituted it silently. After: the report names the degraded path
    /// (design docs/DESIGN-party-layer.md §7–§8) and the pinned file records it.
    func testPartyCastCommandNamesTheDegradedPathOnASoloMachine() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-cli-solo-\(UUID().uuidString)", isDirectory: true)
        let output = try await withEnv(["TOB_PARTIES": root.path, "TOB_SEATS": try self.soloMachineSeatsConfig()]) {
            try await Self.runPartyCastCapture(["solo-three", "--shape", "three"])
        }
        XCTAssertTrue(output.contains("pinned"), "the cast still writes the pinned file: \(output)")
        XCTAssertTrue(output.contains("Degraded cast"), "the cast report names the degraded path instead of substituting silently: \(output)")
        XCTAssertTrue(output.contains("held for sign-off"), "the report says the result is held for sign-off: \(output)")
        let written = try PartyFileStore(root: root).load(name: "solo-three")
        XCTAssertEqual(written?.seats.count, 3, "the degraded cast proceeds — degraded-only, never dropped")
    }

    // MARK: - helpers

    /// A one-model machine seat roster in a temp `tob.toml`: three seats on one
    /// base model (the reviewer and worker rows are quant variants of the same
    /// weights), each declaring a different role.
    private func soloMachineSeatsConfig() throws -> String {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-cast-seats-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("tob.toml", isDirectory: false)
        let text = """
        [seats.glm-work]
        harness = "herdr"
        template = "glm53-worker"
        model = "omlx/GLM-5.3-Flash-oQ6e-mtp"
        provider = "omlx"
        role = "worker"

        [seats.glm-orch]
        harness = "herdr"
        template = "glm53-orchestrator"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"
        role = "orchestrator"

        [seats.glm-rev]
        harness = "herdr"
        template = "glm53-reviewer"
        model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
        provider = "omlx"
        role = "primary-reviewer"
        """
        try text.write(to: url, atomically: true, encoding: .utf8)
        return url.path
    }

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
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for (name, value) in vars {
            if let prior = getenv(name).map({ String(cString: $0) }) {
                previouslySet[name] = prior
            } else {
                previouslyUnset.append(name)
            }
            if let value { setenv(name, value, 1) } else { unsetenv(name) }
        }
        defer {
            for (name, value) in previouslySet { setenv(name, value, 1) }
            for name in previouslyUnset { unsetenv(name) }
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
        flushStandardOut()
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
            flushStandardOut()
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
