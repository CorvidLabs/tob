import XCTest
import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import TobKit

// MARK: - stub backend (PTY-free)

/**
 A harness that records every conductor-facing call and replays a scripted
 transcript, so the daemon-owned rune seam, the launch seam and the conductor
 legs are driven end to end without a PTY (the change's testing note: "stub
 where PTY not available"). When given a `HarnessSessionStore`, each send
 records its settled outcome through the store — the daemon-owned record layer
 — so the store round-trip test reads the record back through a LATER store
 instance (the record a subsequent tob process reads; the living session stays
 the daemon's).
 */
final class PartyHarnessStubBackend: Harness, @unchecked Sendable {
    typealias SessionID = String
    typealias TurnHandle = HarnessTurn
    typealias Transcript = HarnessTranscript
    typealias SpawnOptions = HarnessSpawnOptions

    struct SpawnRecord: Equatable {
        let name: String?
        let task: String
        let cwd: URL?
        let template: String?
        let runtime: [String]?
        let sessionTag: String?
        let background: Bool
    }

    private let lock = NSLock()
    private var _spawns: [SpawnRecord] = []
    private var _sends: [(session: String, text: String)] = []
    private var _kills: [String] = []
    private var _waits: [HarnessTurn] = []
    private var turnsBySession: [String: Int] = [:]
    private var live: Set<String> = []
    let transcriptText: String
    let store: HarnessSessionStore?

    init(transcriptText: String = "stub transcript output", store: HarnessSessionStore? = nil) {
        self.transcriptText = transcriptText
        self.store = store
    }

    var spawns: [SpawnRecord] { lock.lock(); defer { lock.unlock() }; return _spawns }
    var sends: [(session: String, text: String)] { lock.lock(); defer { lock.unlock() }; return _sends }
    var kills: [String] { lock.lock(); defer { lock.unlock() }; return _kills }
    var waits: [HarnessTurn] { lock.lock(); defer { lock.unlock() }; return _waits }

    func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        let sessionID = name ?? "stub-session"
        lock.lock()
        _spawns.append(SpawnRecord(
            name: name,
            task: task,
            cwd: cwd,
            template: options?.template,
            runtime: options?.runtime,
            sessionTag: options?.sessionTag,
            background: options?.background ?? false
        ))
        live.insert(sessionID)
        lock.unlock()
        return (sessionID, HarnessTurn(session: sessionID, turn: nil))
    }

    func send(_ session: String, text: String) throws -> TurnHandle {
        lock.lock()
        guard live.contains(session) else {
            lock.unlock()
            throw RuneHarnessError.unknownSession(session)
        }
        _sends.append((session: session, text: text))
        let turn = (turnsBySession[session] ?? 0) + 1
        turnsBySession[session] = turn
        lock.unlock()
        if let store {
            try store.saveTurn(session: session, turn: turn, outcome: .done)
        }
        return HarnessTurn(session: session, turn: turn)
    }

    func read(_ session: String) throws -> Transcript {
        lock.lock(); defer { lock.unlock() }
        guard live.contains(session) else { throw RuneHarnessError.unknownSession(session) }
        return HarnessTranscript(sessionID: session, status: .done, text: transcriptText, complete: true, how: "stub")
    }

    func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        lock.lock(); defer { lock.unlock() }
        _waits.append(turn)
        return .done
    }

    func ls() throws -> [SessionRef] {
        lock.lock(); defer { lock.unlock() }
        return live.sorted().map { SessionRef(address: $0, state: "live", name: $0) }
    }

    func kill(_ session: String) throws {
        lock.lock()
        guard live.contains(session) else {
            lock.unlock()
            throw RuneHarnessError.unknownSession(session)
        }
        _kills.append(session)
        live.remove(session)
        lock.unlock()
    }
}

// MARK: - tests

final class PartyHarnessTests: XCTestCase {

    private var tempRoot: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-party-harness-tests-\(UUID().uuidString)", isDirectory: true)
    }

    /// A short Unix-socket path: `sun_path` bounds a socket path to 104 bytes
    /// and the test temp directories exceed it, so the seam tests bind under
    /// /tmp with a short name (the production path — `<state-dir>/
    /// daemon-rune.sock` under the resolved home — fits comfortably).
    private func shortSocketURL() -> URL {
        // /tmp itself is 1777. The daemon refuses a group- or world-writable
        // parent, so the socket lives in a private 0700 directory with a
        // short path (sun_path is 108 bytes).
        let dir = URL(fileURLWithPath: "/tmp/tp-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)
        return dir.appendingPathComponent("s.sock")
    }

    /// A switch fixture: a parties root with a two-advisor party, a seats file
    /// with two advisor seats, and an environment whose Herdr presence the test
    /// pins (`herdrPresent` decides the `TOB_HC`/PATH/HOME shape).
    private func makeSwitchFixture(
        herdrPresent: Bool,
        fableHarness: String = "herdr"
    ) throws -> (partiesRoot: URL, seatsFile: URL, env: [String: String]) {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let partiesRoot = root.appendingPathComponent("parties", isDirectory: true)
        let seatsFile = root.appendingPathComponent("tob.toml", isDirectory: false)
        let astra = SeatsSeat(name: "astra", harness: "herdr", template: "qwen38-reviewer", model: "omlx/Qwen4", provider: "omlx", role: "advisor")
        let fable = SeatsSeat(name: "fable", harness: fableHarness, template: "glm53-reviewer", model: "omlx/GLM", provider: "omlx", role: "advisor")
        let store = PartyFileStore(root: partiesRoot)
        try store.save(PartyFile(name: "bench-party", seats: [
            PartySeatAssignment(role: "advisor", character: "astra", seat: "astra", bindingDigest: PartyFileStore.bindingDigest(seat: astra)),
            PartySeatAssignment(role: "advisor", character: "fable", seat: "fable", bindingDigest: PartyFileStore.bindingDigest(seat: fable)),
        ]))
        let home = root.appendingPathComponent("home", isDirectory: true)
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        var env: [String: String] = ["HOME": home.path]
        if herdrPresent {
            env["TOB_HC"] = "/bin/sh"
            env["PATH"] = "/usr/bin:/bin"
        } else {
            env["TOB_HC"] = "/nonexistent-path/hc"
            env["PATH"] = "/nonexistent-dir"
        }
        // A [daemon] table that the rewrite must leave untouched.
        let content = """
        [seats.astra]
        harness = "herdr"
        template = "qwen38-reviewer"
        model = "omlx/Qwen4"
        provider = "omlx"
        role = "advisor"

        [seats.fable]
        harness = "\(fableHarness)"
        template = "glm53-reviewer"
        model = "omlx/GLM"
        provider = "omlx"
        role = "advisor"

        [daemon]
        tick_seconds = 30
        """
        try content.write(to: seatsFile, atomically: true, encoding: .utf8)
        return (partiesRoot, seatsFile, env)
    }

    // MARK: 1. the one-command party backend switch

    /// The switch resolves the whole party: every seat's binding is rewritten
    /// to the requested backend, the party file's cast-time digests are
    /// refreshed against the rewritten bindings, the live backend is reported
    /// by name, and the seats file's other tables pass through untouched.
    func testPartyHarnessSwitchRewritesEverySeatBindingAndRefreshesThePartyDigests() throws {
        let fixture = try makeSwitchFixture(herdrPresent: true)
        let result = try PartyHarnessSwitching.switchParty(
            name: "bench-party",
            to: "rune",
            partiesRoot: fixture.partiesRoot,
            seatsFile: fixture.seatsFile,
            environment: fixture.env
        )
        XCTAssertEqual(result.backend, "rune", "the switch must report the live backend by name")
        XCTAssertTrue(result.switched, "a herdr party switched to rune must report a rewrite")
        XCTAssertEqual(result.seats, ["astra", "fable"], "the switch reports the party's seats")

        let rewritten = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertEqual(rewritten.components(separatedBy: "harness = \"rune\"").count - 1, 2, "both seats' bindings must be rewritten to rune")
        XCTAssertTrue(rewritten.contains("[daemon]\ntick_seconds = 30"), "the rewrite must leave the [daemon] table untouched")
        XCTAssertTrue(rewritten.contains("template = \"qwen38-reviewer\""), "the rewrite must leave the other fields untouched")

        // The party file's digests are refreshed: they must match the CURRENT
        // (rewritten) bindings, so the pinned cast stays valid at spawn time.
        let updatedRoster = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: ["HOME": fixture.env["HOME"]!]), env: fixture.seatsFile.path)
        let partyFile = try PartyFileStore(root: fixture.partiesRoot).load(name: "bench-party")
        XCTAssertNotNil(partyFile, "the party file must survive the switch")
        for assignment in partyFile?.seats ?? [] {
            let seat = updatedRoster.first { $0.name == assignment.seat }
            XCTAssertNotNil(seat, "seat \(assignment.seat) must still resolve after the switch")
            XCTAssertEqual(
                assignment.bindingDigest,
                PartyFileStore.bindingDigest(seat: seat!),
                "the refreshed digest must match the rewritten binding of \(assignment.seat)"
            )
            XCTAssertEqual(seat?.harness, "rune", "seat \(assignment.seat) must be rune-bound after the switch")
        }
    }

    /// The switch is idempotent: a party already on the requested backend
    /// reports the live backend without rewriting anything.
    func testPartyHarnessSwitchIsIdempotentAndRewritesNothing() throws {
        let fixture = try makeSwitchFixture(herdrPresent: true)
        _ = try PartyHarnessSwitching.switchParty(name: "bench-party", to: "rune", partiesRoot: fixture.partiesRoot, seatsFile: fixture.seatsFile, environment: fixture.env)
        let afterFirst = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        let result = try PartyHarnessSwitching.switchParty(name: "bench-party", to: "rune", partiesRoot: fixture.partiesRoot, seatsFile: fixture.seatsFile, environment: fixture.env)
        XCTAssertFalse(result.switched, "a party already on rune must not report a rewrite")
        XCTAssertEqual(result.backend, "rune")
        let afterSecond = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertEqual(afterFirst, afterSecond, "the idempotent switch must not touch the seats file")
    }

    /// A herdr switch without the herdr install refuses plainly: every seat
    /// would resolve to rune, so the switch names the absent install and the
    /// fix, and the config is untouched.
    func testPartyHarnessSwitchRefusesHerdrWithoutTheHerdrInstall() throws {
        let fixture = try makeSwitchFixture(herdrPresent: false)
        let before = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertThrowsError(
            try PartyHarnessSwitching.switchParty(name: "bench-party", to: "herdr", partiesRoot: fixture.partiesRoot, seatsFile: fixture.seatsFile, environment: fixture.env)
        ) { error in
            guard let partyError = error as? PartyError else {
                return XCTFail("the herdr-absent refusal must be a PartyError, got \(error)")
            }
            guard case .switchRefused(let detail) = partyError else {
                return XCTFail("the herdr-absent refusal must be a switchRefused, got \(partyError)")
            }
            XCTAssertTrue(detail.contains("herdr install is absent"), "the refusal must name the absent install: \(detail)")
            XCTAssertTrue(detail.contains("tob daemon run") || detail.contains("rune"), "the refusal must offer the fix: \(detail)")
        }
        let after = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertEqual(before, after, "the refused switch must not touch the seats file")
    }

    /// A mixed party refuses with a plain message naming the seats and their
    /// conflicting bindings — the switch never guesses across a conflict, and
    /// the config is untouched.
    func testPartyHarnessSwitchRefusesAMixedPartyNamingTheSeatsAndTheirBindings() throws {
        let fixture = try makeSwitchFixture(herdrPresent: true, fableHarness: "rune")
        let before = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertThrowsError(
            try PartyHarnessSwitching.switchParty(name: "bench-party", to: "rune", partiesRoot: fixture.partiesRoot, seatsFile: fixture.seatsFile, environment: fixture.env)
        ) { error in
            guard let partyError = error as? PartyError else {
                return XCTFail("the mixed refusal must be a PartyError, got \(error)")
            }
            guard case .switchRefused(let detail) = partyError else {
                return XCTFail("the mixed refusal must be a switchRefused, got \(partyError)")
            }
            XCTAssertTrue(detail.contains("mixed"), "the refusal must say the party is mixed: \(detail)")
            XCTAssertTrue(detail.contains("astra"), "the refusal must name the first seat: \(detail)")
            XCTAssertTrue(detail.contains("fable"), "the refusal must name the second seat: \(detail)")
            XCTAssertTrue(detail.contains("herdr") && detail.contains("rune"), "the refusal must name the conflicting bindings: \(detail)")
        }
        let after = try String(contentsOf: fixture.seatsFile, encoding: .utf8)
        XCTAssertEqual(before, after, "the refused mixed switch must not touch the seats file")
    }

    /// The mixed refusal on the real command path lives in TobCommandTests
    /// (`tob party harness` on a mixed party exits 1, the refusal on stderr,
    /// stdout clean) and the success path there prints the live backend by
    /// name; this file pins the contract the command renders: the refusal
    /// names the seats and their conflicting bindings (tested above) and the
    /// switch reports the live backend by name (tested above).

    // MARK: 2. the conductor launch through the `tob harness run` seam

    /// The shared launch seam launches through the Harness trait: the spawn
    /// carries the seat's session name, template, runtime and session tag, and
    /// the launch turn is waited.
    func testLaunchThroughHarnessRunSpawnsThroughTheTraitAndWaitsTheLaunchTurn() throws {
        let stub = PartyHarnessStubBackend()
        let seat = SeatsSeat(name: "bench-seat", harness: "rune", template: "tpl", model: "omlx/M", provider: "omlx")
        let launched = try AgentCommandHarness.launchThroughHarnessRun(
            harness: stub,
            seat: seat,
            task: "do the thing",
            cwd: nil,
            timeout: 30,
            runtime: ["/bin/echo", "hi"],
            sessionName: "tob-bench-seat"
        )
        XCTAssertEqual(launched.sessionID, "tob-bench-seat")
        XCTAssertEqual(launched.outcome, .done)
        let spawn = stub.spawns.first
        XCTAssertNotNil(spawn, "the seam must spawn through the trait")
        XCTAssertEqual(spawn?.name, "tob-bench-seat", "the spawn carries the seat's session name")
        XCTAssertEqual(spawn?.task, "do the thing")
        XCTAssertEqual(spawn?.template, "tpl", "the spawn carries the seat's template")
        XCTAssertEqual(spawn?.runtime, ["/bin/echo", "hi"], "the spawn carries the resolved runtime")
        XCTAssertEqual(spawn?.sessionTag, "tob-bench-seat")
        XCTAssertTrue(spawn?.background == true, "the harness-run launch is a background launch")
        XCTAssertEqual(stub.waits.count, 1, "the seam waits the launch turn")
        XCTAssertEqual(stub.waits.first?.session, "tob-bench-seat")
        XCTAssertNil(stub.waits.first?.turn, "the runtime launch's launch handle is turn-less")
    }

    /// The conductor's drive (the send/quest leg's shape) launches through the
    /// same seam: a runtime launch spawns task-less (the task goes out as the
    /// first send) and the send carries the task text.
    func testDriveSendLaunchesThroughTheHarnessRunSeam() async throws {
        let stub = PartyHarnessStubBackend()
        let seat = SeatsSeat(name: "bench-seat", harness: "rune", template: "tpl", model: "omlx/M", provider: "omlx")
        let driven = try await AgentCommandHarness.driveSend(
            harness: stub,
            seat: seat,
            launchTask: "launched by tob agent send for seat bench-seat",
            sendText: "the task",
            timeout: 30,
            cwd: nil,
            runtime: ["/bin/echo"]
        )
        XCTAssertEqual(driven.outcome, .done)
        XCTAssertEqual(stub.spawns.count, 1, "the drive spawns once")
        XCTAssertEqual(stub.spawns.first?.task, "", "a runtime launch spawns task-less: the task is the first send")
        XCTAssertEqual(stub.spawns.first?.name, "tob-bench-seat", "the conductor's spawn carries the tob-owned spawn name")
        XCTAssertEqual(stub.sends.count, 1)
        XCTAssertEqual(stub.sends.first?.text, "the task", "the task text goes out as the session's first send")

        // The Herdr shape: no runtime — the prose launch task rides the launch.
        let herdrStub = PartyHarnessStubBackend()
        _ = try await AgentCommandHarness.driveSend(
            harness: herdrStub,
            seat: seat,
            launchTask: "launched by tob agent send for seat bench-seat",
            sendText: "the task",
            timeout: 30,
            cwd: nil,
            runtime: nil
        )
        XCTAssertEqual(herdrStub.spawns.first?.task, "launched by tob agent send for seat bench-seat", "a herdr launch carries the prose launch task")
    }

    // MARK: 3. daemon-owned rune sessions: the ask-the-daemon seam

    /// The seam round-trips every conductor-facing operation over a real
    /// socket: the proxy's spawn/send/wait/read/ls/kill reach the owner's
    /// backend, and the owner's answers come back typed.
    func testDaemonRuneSeamRoundTripsEveryOperationOverASocket() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let stub = PartyHarnessStubBackend(transcriptText: "the daemon-side transcript")
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        try owner.start()
        defer { owner.stop() }
        XCTAssertTrue(owner.isServing)
        let proxy = DaemonRuneProxy(socketURL: owner.socketURL)

        let (sessionID, launchTurn) = try proxy.spawn(
            name: "tob-bench",
            task: "the bench task",
            cwd: nil,
            options: HarnessSpawnOptions(background: true, template: "tpl", sessionTag: "tob-bench")
        )
        XCTAssertEqual(sessionID, "tob-bench")
        XCTAssertNil(launchTurn.turn, "the stub's launch is turn-less")
        let sendTurn = try proxy.send(sessionID, text: "the round message")
        XCTAssertEqual(sendTurn.turn, 1)
        let outcome = try proxy.wait(sendTurn, timeout: 5)
        XCTAssertEqual(outcome, .done)
        let transcript = try proxy.read(sessionID)
        XCTAssertEqual(transcript.text, "the daemon-side transcript")
        XCTAssertTrue(transcript.complete)
        let refs = try proxy.ls()
        XCTAssertTrue(refs.contains { $0.address == "tob-bench" && $0.state == "live" }, "the daemon's live set comes back through the seam")
        try proxy.kill(sessionID)
        XCTAssertEqual(stub.kills, ["tob-bench"], "the kill reaches the owner's backend")

        // A second kill on a reaped session is the owner's honest refusal.
        XCTAssertThrowsError(try proxy.kill(sessionID)) { error in
            guard let runeError = error as? DaemonRuneError else {
                return XCTFail("the reaped-session refusal must be a DaemonRuneError, got \(error)")
            }
            guard case .requestFailed(let detail) = runeError else {
                return XCTFail("the reaped-session refusal must be a requestFailed, got \(runeError)")
            }
            XCTAssertTrue(detail.contains("unknown session"), "the refusal must be the backend's honest answer: \(detail)")
        }
        // The spawn/send/wait records reached the backend with the conductor's arguments.
        XCTAssertEqual(stub.spawns.first?.name, "tob-bench")
        XCTAssertEqual(stub.spawns.first?.template, "tpl")
        XCTAssertEqual(stub.sends.first?.text, "the round message")
    }

    /// The ask-the-daemon read/stop surface (the later tob command's view)
    /// reads the bounded transcript and stops the session through the same
    /// seam.
    func testDaemonRuneClientReadsAndStopsThroughTheSeam() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let stub = PartyHarnessStubBackend(transcriptText: "bounded transcript from the daemon")
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        try owner.start()
        defer { owner.stop() }
        _ = try stub.spawn(name: "tob-reader", task: "t", cwd: nil, options: nil)
        let read = try DaemonRuneClient.read(session: "tob-reader", socketURL: owner.socketURL)
        XCTAssertEqual(read.sessionID, "tob-reader")
        XCTAssertEqual(read.text, "bounded transcript from the daemon")
        XCTAssertTrue(read.complete)
        try DaemonRuneClient.stop(session: "tob-reader", socketURL: owner.socketURL)
        XCTAssertEqual(stub.kills, ["tob-reader"], "the stop reaches the daemon's backend")
    }

    /// The REAL second-process persistence proof (REQ-core-54, Grok audit
    /// 2026-12-07): a DIFFERENT process (the tob-daemon-status-helper
    /// executable) spawns the session through the daemon socket and EXITS; the
    /// test process then reads the session's status. The single-process test
    /// below exercises the socket lifecycle, but its comment claimed "the
    /// caller exits" while nothing ever exited — the audit called that out, and
    /// this test is what actually pins the acceptance line.
    func testDaemonOwnsTheSessionSpawnedByADifferentProcessThatExits() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let stub = PartyHarnessStubBackend(transcriptText: "the cross-process transcript")
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        try owner.start()
        defer { owner.stop() }

        // Find the helper executable: the xctest runner lives in .build/debug,
        // but under some runners argv[0] resolves to the Xcode toolchain, so
        // also probe the well-known build-path relative to the package root
        // (this test file → TobKitTests → Tests → root).
        let packageRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let candidates = [
            URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
                .appendingPathComponent("tob-daemon-status-helper"),
            packageRoot.appendingPathComponent(".build/debug/tob-daemon-status-helper"),
            packageRoot.appendingPathComponent(".build/arm64-apple-macosx/debug/tob-daemon-status-helper"),
        ]
        let helperURL = candidates.first { FileManager.default.fileExists(atPath: $0.path) }
        guard let helperURL else {
            XCTFail("the daemon-status helper executable is missing; tried: \(candidates.map(\.path))")
            return
        }

        let sessionName = "xproc-\(UUID().uuidString.prefix(8))"
        let process = Process()
        process.executableURL = helperURL
        process.arguments = [owner.socketURL.path, String(sessionName)]
        let stdoutPipe = Pipe(), stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe
        try process.run()
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        _ = finished.wait(timeout: .now() + 30)
        XCTAssertEqual(process.terminationStatus, 0,
            "the helper process must spawn and exit cleanly: stdout=\(String(data: stdoutPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "") stderr=\(String(data: stderrPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? "")")

        // The helper (the spawning process) is GONE. The session must still be
        // live in the daemon, readable from THIS process.
        let statuses = try DaemonRuneClient.status(socketURL: owner.socketURL)
        let status = statuses.first { $0.name == sessionName }
        XCTAssertNotNil(status, "the session spawned by the exited helper process survives in the daemon: \(statuses)")
        XCTAssertEqual(status?.cwd, "/tmp")

        // And the daemon stops it on request from this later process.
        try DaemonRuneClient.stop(session: String(sessionName), socketURL: owner.socketURL)
        let after = try DaemonRuneClient.status(socketURL: owner.socketURL)
        XCTAssertFalse(after.contains { $0.name == sessionName })
    }

    /// T2 (REQ-daemon-1, REQ-core-54): the daemon owns the live rune sessions —
    /// a session spawned through the seam stays live in the daemon's backend
    /// after the spawning caller is gone (a later process asks the daemon, not
    /// the conductor), answers reads, lists in status with the spawn's cwd and
    /// start time, and is stopped by the daemon's stop. Single-process socket
    /// lifecycle pin; the real cross-process proof is
    /// testDaemonOwnsTheSessionSpawnedByADifferentProcessThatExits above.
    func testDaemonOwnsTheRuneSessionAcrossTheCallerExit() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let stub = PartyHarnessStubBackend(transcriptText: "the daemon-owned transcript")
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        try owner.start()
        defer { owner.stop() }

        // The conductor process spawns through the seam (a real socket call,
        // not a backend call).
        let (sessionID, launchTurn) = try DaemonRuneClient.spawn(
            name: "tob-persistent",
            task: "the persistent task",
            cwd: "/tmp",
            options: HarnessSpawnOptions(background: true, template: "tpl", sessionTag: "tob-persistent"),
            socketURL: owner.socketURL
        )
        XCTAssertEqual(sessionID, "tob-persistent")
        XCTAssertNil(launchTurn.turn, "the launch handle is turn-less (the task is the first send)")

        // The caller exits. The daemon is the owner: a later process asks the
        // daemon for the status and finds the session still live.
        let statuses = try DaemonRuneClient.status(socketURL: owner.socketURL)
        let status = statuses.first { $0.name == "tob-persistent" }
        XCTAssertNotNil(status, "the session survives the caller's exit in the daemon's live set: \(statuses)")
        XCTAssertFalse(status?.idle == true, "the live session is not idle")
        XCTAssertEqual(status?.cwd, "/tmp", "the status carries the spawn's cwd (only the daemon knows it)")
        XCTAssertNotNil(status?.startedAt, "the status carries the spawn's start time (only the daemon knows it)")
        if let startedAt = status?.startedAt {
            XCTAssertGreaterThanOrEqual(Date().timeIntervalSince(startedAt), 0, "the start time is not in the future")
            XCTAssertLessThan(Date().timeIntervalSince(startedAt), 60, "the start time is recent")
        }

        // A later process reads the session through the daemon.
        let read = try DaemonRuneClient.read(session: "tob-persistent", socketURL: owner.socketURL)
        XCTAssertEqual(read.sessionID, "tob-persistent")
        XCTAssertEqual(read.text, "the daemon-owned transcript")

        // And stops it; the daemon reaps the session from the live set.
        try DaemonRuneClient.stop(session: "tob-persistent", socketURL: owner.socketURL)
        XCTAssertEqual(stub.kills, ["tob-persistent"], "the stop reaches the daemon's backend")
        let after = try DaemonRuneClient.status(socketURL: owner.socketURL)
        XCTAssertFalse(after.contains { $0.name == "tob-persistent" }, "the stopped session is gone from the daemon's live set: \(after)")
    }

    /// The daemon-ownership store round-trip (stub where the PTY is not
    /// available): the daemon-side backend records each settled turn through
    /// the HarnessSessionStore, and a LATER store instance — the record a
    /// subsequent tob process reads — reads the outcome back. The store file
    /// is the record, not the living session.
    func testDaemonOwnedStoreRecordRoundTripsToALaterProcess() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let storeRoot = root.appendingPathComponent("sessions", isDirectory: true)
        let daemonStore = HarnessSessionStore(root: storeRoot)
        let stub = PartyHarnessStubBackend(store: daemonStore)
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        try owner.start()
        defer { owner.stop() }
        _ = try stub.spawn(name: "tob-record", task: "t", cwd: nil, options: nil)
        let turn = try stub.send("tob-record", text: "the settled turn")
        XCTAssertEqual(turn.turn, 1)

        // A later process: a fresh store instance over the same root reads the
        // record the daemon-side backend wrote.
        let laterProcessStore = HarnessSessionStore(root: storeRoot)
        let record = try laterProcessStore.load(session: "tob-record")
        XCTAssertNotNil(record, "the daemon-owned record must survive for a later process")
        XCTAssertEqual(record?.outcome(forTurn: 1), .done, "the settled turn's outcome round-trips through the store")
    }

    /// When the daemon is absent, a read or stop fails with a plain message
    /// naming the daemon and the fix — and never hangs (bounded, immediate).
    func testDaemonAbsentReadAndStopFailPlainlyNamingTheDaemonAndNeverHang() throws {
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let missing = shortSocketURL()
        let start = Date()
        XCTAssertThrowsError(try DaemonRuneClient.read(session: "tob-x", socketURL: missing)) { error in
            guard let runeError = error as? DaemonRuneError else {
                return XCTFail("the daemon-absent failure must be a DaemonRuneError, got \(error)")
            }
            guard case .daemonAbsent = runeError else {
                return XCTFail("the daemon-absent failure must be a daemonAbsent, got \(runeError)")
            }
            let description = runeError.description
            XCTAssertTrue(description.contains("tob daemon"), "the failure must name the daemon: \(description)")
            XCTAssertTrue(description.contains("tob daemon run"), "the failure must name the fix: \(description)")
        }
        XCTAssertThrowsError(try DaemonRuneClient.stop(session: "tob-x", socketURL: missing)) { error in
            guard case .daemonAbsent = error as? DaemonRuneError else {
                return XCTFail("the daemon-absent stop must fail with daemonAbsent, got \(error)")
            }
        }
        let elapsed = Date().timeIntervalSince(start)
        XCTAssertLessThan(elapsed, 2.0, "the daemon-absent failure must be immediate, never a hang (took \(elapsed)s)")
        XCTAssertFalse(DaemonRuneTransport.isAvailable(socketURL: missing), "isAvailable must report the absent daemon")
    }

    /// The owner's dispatch is honest without a socket: an unknown session is
    /// the backend's refusal, carried back as `ok: false` (the same code path
    /// the socket handler runs).
    func testDaemonRuneOwnerAnswersAnUnknownSessionHonestly() throws {
        let stub = PartyHarnessStubBackend()
        let root = tempRoot
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let owner = DaemonRuneSessions(backend: stub, socketURL: shortSocketURL())
        var killRequest = DaemonRuneRequest(op: "kill")
        killRequest.session = "tob-never-spawned"
        let response = owner.handle(killRequest)
        XCTAssertFalse(response.ok, "an unknown session must be refused")
        XCTAssertTrue(response.error?.contains("unknown session") == true, "the refusal must be the backend's honest answer: \(String(describing: response.error))")
    }

    // MARK: 4. the bench sampler recording (the PartyDps path)

    /// The bench report records per-seat and combined party tok/s through the
    /// SAME sampler `tob agent status` uses: AgentSample → partyDps →
    /// PartyStatusReport. Working seats contribute their parsed tok/s; a
    /// working seat without one inherits the model's oMLX generation rate; an
    /// idle seat never inflates the party.
    func testBenchReportRecordsPerSeatAndCombinedPartyTokPerSecond() throws {
        let samples = [
            AgentSample(terminal: "t1", name: "seat-a", model: "omlx/A", tokPerSecond: 42.0, status: "working"),
            AgentSample(terminal: "t2", name: "seat-b", model: "omlx/B", tokPerSecond: 28.5, status: "working"),
            AgentSample(terminal: "t3", name: "seat-c", model: "omlx/C", tokPerSecond: nil, status: "working"),
            AgentSample(terminal: "t4", name: "seat-d", model: "omlx/C", tokPerSecond: nil, status: "idle"),
        ]
        let models: [String: TobModelDps] = [
            "omlx/C": TobModelDps(modelId: "omlx/C", generationTps: 10.0, prefillTps: nil, requests: 1, promptTokens: nil, completionTokens: nil),
        ]
        let report = PartyStatusReport(dps: partyDps(seats: samples, models: models))
        XCTAssertEqual(report.dps.combinedGenerationTps, 80.5, accuracy: 0.001, "42.0 + 28.5 + the filled 10.0; the idle seat contributes nothing")
        XCTAssertEqual(report.dps.seats.count, 3, "three live contributing seats")
        XCTAssertEqual(report.dps.perCharacter["seat-a"]?.sessionAverageTps ?? -1, 42.0, accuracy: 0.001, "per-seat tok/s is recorded")
        XCTAssertEqual(report.dps.perCharacter["seat-c"]?.sessionAverageTps ?? -1, 10.0, accuracy: 0.001, "the filled working seat records the model's rate")
        XCTAssertNil(report.dps.perCharacter["seat-d"], "the idle seat must not inflate the party")
        let text = renderPartyDps(report)
        XCTAssertTrue(text.contains("80.5"), "the rendered report carries the combined rate: \(text)")
        let json = try renderPartyDpsJSON(report)
        XCTAssertTrue(json.contains("seat-a") && json.contains("seat-b"), "the JSON report carries the per-seat rows: \(json)")
        XCTAssertTrue(json.contains("combinedGenerationTps"), "the JSON report carries the combined rate")
    }

    // MARK: - stream capture helpers live in TobCommandTests (the command-level
    // tests for `tob party harness` run there, where the command modules are
    // imported alongside the capture helper).

    // MARK: - review hardening (corvid-agent PR #101 blockers)

/// The conductor must probe the SAME socket path the daemon binds: a custom
/// `[daemon] state_directory` must not silently downgrade a round to
/// process-local rune sessions (REQ-core-52 / REQ-daemon-1).
func testConductorSocketURLMatchesDaemonBindWithCustomStateDirectory() throws {
    let dir = "/tmp/tph-\(UUID().uuidString.prefix(8))"
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(atPath: dir) }
    let configURL = URL(fileURLWithPath: dir).appendingPathComponent("tob.toml")
    try """
    [daemon]
    state_directory = \"\(dir)/daemon-state\"

    [[daemon.jobs]]
    name = "probe"
    seat = "worker"
    schedule = "daily@03:00"
    cwd = "\(dir)"
    task = "noop"
    """.write(to: configURL, atomically: true, encoding: .utf8)
    let env = ["TOB_SEATS": configURL.path]
    let config = try DaemonConfig.load(env: env)
    let conductorURL = DaemonCore.runeSocketURL(env: env, config: config)
    XCTAssertEqual((conductorURL.path as NSString).standardizingPath,
                   (URL(fileURLWithPath: dir).appendingPathComponent("daemon-state/daemon-rune.sock").path as NSString).standardizingPath,
                   "the conductor probes the socket inside the configured state_directory")
    // The nil-config probe (the old bug) points somewhere else:
    let nilProbe = DaemonCore.runeSocketURL(env: env, config: nil)
    XCTAssertNotEqual(nilProbe.path, conductorURL.path,
                      "config-less probing is what broke daemon ownership under a custom state_directory")
}

/// The rune socket executes commands as the daemon's user: after start() the
/// socket file must be owner-only (0600), and the state directory 0700.
func testRuneSocketStartSetsOwnerOnlyModes() throws {
    let dir = "/tmp/tph-\(UUID().uuidString.prefix(8))"
    try FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
    // The sticky /tmp mask bleeds through on macOS; the server itself refuses
    // a writable state directory, so give this one owner-only modes first.
    chmod(dir, 0o700)
    defer { try? FileManager.default.removeItem(atPath: dir) }
    let socketURL = URL(fileURLWithPath: dir).appendingPathComponent("daemon-rune.sock")
    let server = DaemonRuneSessions(backend: PartyHarnessStubBackend(), socketURL: socketURL)
    try server.start()
    defer { server.stop() }
    let dirPerms = (try FileManager.default.attributesOfItem(atPath: dir))[.posixPermissions] as? Int ?? 0
    XCTAssertEqual(dirPerms & 0o077, 0, "the state directory must not be group- or world-accessible")
    let sockPerms = (try FileManager.default.attributesOfItem(atPath: socketURL.path))[.posixPermissions] as? Int ?? 0
    XCTAssertEqual(sockPerms & 0o077, 0, "the socket file must be owner-only (0600 after start)")
}
}
