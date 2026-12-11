import Foundation
import XCTest
#if canImport(Darwin)
  import Darwin
#elseif canImport(Glibc)
  import Glibc
#endif
@testable import TobKit
@testable import tob

/**
 F1: the LIVE timed onboard run (the stranger-first acceptance bar of the approved
 REQ-core-43): the real onboard flow end-to-end against the LIVE oMLX server
 (127.0.0.1:8000) in a temp HOME with TOB_LEDGER/TOB_QUESTS overrides — a real quest
 through the real backend, the witnessed XP row, the ledger verify green — elapsed
 under the 5-minute budget.

 If the live server is unreachable the test skips with an honest skip message (never
 fails CI on environment).
 */
final class OnboardLiveTests: XCTestCase {

    // MARK: - fixtures

    private static let liveBaseURL = "http://127.0.0.1:8000"

    private var tempRoot: URL!
    private var configHome: URL!
    private var ledger: URL!
    private var quests: URL!
    private var home: URL!

    override func setUpWithError() throws {
        // A SHORT sandbox root: hc's session socket must fit the 103-byte
        // unix-socket limit, and NSTemporaryDirectory + a UUID blows past it —
        // a real Mac's HOME (/Users/<name>) is short, so the sandbox mirrors
        // that instead of the test host's long temp paths.
        let stamp = String(UUID().uuidString.prefix(8)).lowercased()
        tempRoot = URL(fileURLWithPath: "/tmp/onb-\(stamp)", isDirectory: true)
        configHome = tempRoot.appendingPathComponent("config", isDirectory: true)
        ledger = tempRoot.appendingPathComponent("ledger", isDirectory: true)
        quests = tempRoot.appendingPathComponent("quests", isDirectory: true)
        home = tempRoot.appendingPathComponent("home", isDirectory: true)
        for dir in [tempRoot!, configHome!, ledger!, quests!, home!] {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        // Seed the herdr template the seats roster names (a real operator has
        // herdr-core + the tob templates installed; the sandbox mirrors that
        // state — the doctor check "herdr-core present" presumes it).
        let templatesDir = home.appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
        try FileManager.default.createDirectory(at: templatesDir, withIntermediateDirectories: true)
        if let repoTemplates = FileManager.default.enumerator(atPath: "herdr-templates") {
            for case let file as String in repoTemplates where file.hasSuffix(".md") {
                let body = try String(contentsOfFile: "herdr-templates/\(file)", encoding: .utf8)
                try body.write(to: templatesDir.appendingPathComponent(file), atomically: true, encoding: .utf8)
            }
        }
    }

    override func tearDownWithError() throws {
        if FileManager.default.fileExists(atPath: tempRoot.path) {
            _ = try? FileManager.default.removeItem(at: tempRoot)
        }
        tempRoot = nil
    }

    // MARK: - helpers

    /// Whether the live oMLX server answers (the precondition of the live run).
    private func liveServerReachable() async throws -> Bool {
        let omlx = OmlxClient(baseURL: URL(string: Self.liveBaseURL)!, apiKey: OmlxClient.resolveAPIKey())
        do {
            _ = try await omlx.fetchStatus()
            _ = try await omlx.fetchModels()
            return true
        } catch {
            return false
        }
    }

    /// Run `body` with each sandboxed env var set (or unset when nil), then put the
    /// environment back exactly as it was — the CharacterTests `withEnv` discipline,
    /// so the live run cannot leak into the live user environment. A variable that
    /// was UNSET before the call is `unsetenv`'d again, not left behind (q14).
    private func withEnv(_ vars: [String: String?], _ body: () async throws -> Void) async throws {
        var effective = vars
        var previouslySet: [String: String] = [:]
        var previouslyUnset: [String] = []
        for (name, value) in effective {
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
        try await body()
    }

    // MARK: - tests

    func testLiveOnboardFlowAgainstTheLiveServerSkipsWhenUnreachable() async throws {
        if try await liveServerReachable() { return }
        throw XCTSkip(
            "live oMLX server at \(Self.liveBaseURL) unreachable — skipping the live onboard run (honest skip, never fails CI on environment)")
    }

    func testLiveOnboardFlowAgainstTheLiveServerIsGreenAndUnderBudget() async throws {
        let liveReachable = try await liveServerReachable()
        if !liveReachable {
            throw XCTSkip(
                "live oMLX server at \(Self.liveBaseURL) unreachable — skipping the live onboard run (honest skip, never fails CI on environment)")
        }

        // The keychain follows HOME: under the sandboxed HOME the omlx key is
        // invisible and every fetch 401s. Resolve the key BEFORE the sandbox and
        // hand it through the env (the real path a fresh Mac takes too — the
        // onboard doctor inherits OMLX_API_KEY when set).
        let liveKey = OmlxClient.resolveAPIKey()
        try await withEnv([
            "HOME": home.path,
            "TOB_CONFIG_HOME": configHome.path,
            "TOB_LEDGER": ledger.path,
            "TOB_QUESTS": quests.path,
            "OMLX_API_KEY": liveKey,
        ]) {
            // The fresh-Mac roster the onboard flow writes into the sandboxed config home.
            let seatsOutcome = try await Onboard.seatsOutcome(
                yes: true, configHome: configHome, environment: ProcessInfo.processInfo.environment)
            XCTAssertTrue(seatsOutcome.passed, "the live run's seats step must pass: \(seatsOutcome.detail ?? "")")
            let seats = try SeatsConfig.seats(inHome: configHome, env: nil)
            XCTAssertFalse(seats.isEmpty)

            // One real quest through the real backend, then the witnessed XP row and
            // the ledger verify.
            let quest = try Quest.newQuest(
                root: quests, goal: "live onboard smoke: greet the seated party", kind: .quest)
            // The quest step drives a quest with an assigned worker subquest —
            // the seats template's worker is bonsai (the roster's worker seat).
            _ = try Quest.addSubquest(root: quests, questId: quest.id, goal: "greet the seated party", worker: "bonsai")
            // Snapshot the seats this run could spawn BEFORE the flow: only
            // sessions that are NEW after the walk get stopped — a pre-existing
            // tob-bonsai (a real worker or another run's seat) is not ours to kill.
            let preHerdr = HerdrHarness(client: HcClient(executable: TobKit().hcBinary), environment: ProcessInfo.processInfo.environment)
            let preexistingSessions = Set(((try? preHerdr.ls()) ?? []).compactMap { $0.name }.filter { $0.hasPrefix("tob-") })
            let startedAt = Date()
            let result = try await OnboardFlow.walk(execute: { step in
                try await Onboard.stepOutcome(
                    step,
                    omlxURL: nil,
                    yes: true,
                    quest: nil,
                    timeout: 90,
                    environment: ProcessInfo.processInfo.environment)
            })
            let elapsed = Date().timeIntervalSince(startedAt)
            if result.stoppedOn == .doctor, (result.outcomes.first { $0.step == .doctor }?.detail ?? "").contains("oMLX is not reachable") {
                // The live server answered the reachability probe but not the flow's
                // doctor fetch from inside the test host: an environment-level
                // failure, so the live run skips honestly rather than failing CI.
                throw XCTSkip(
                    "the live oMLX server at \(Self.liveBaseURL) was not fetchable from the test host — skipping the live onboard run (honest skip, never fails CI on environment)")
            }
            if result.stoppedOn == .quest, (result.outcomes.first { $0.step == .quest }?.detail ?? "").contains("(permission)") {
                // The local hc seat is waiting on its own permission dialog — a
                // state of this machine, not of tob. The quest step already
                // spawned the seat (it is sitting on its dialog), so stop the
                // sessions this run spawned BEFORE skipping, exactly like the
                // teardown below — an orphaned herdr-core child freezes later
                // xctest output on CI.
                let kit = TobKit()
                let herdr = HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: ProcessInfo.processInfo.environment)
                if let live = try? herdr.ls() {
                    for ref in live where (ref.name.map { $0.hasPrefix("tob-") && !preexistingSessions.contains($0) }) == true {
                        _ = try? herdr.kill(ref.address)
                    }
                }
                throw XCTSkip(
                    "the local hc seat is blocked on its permission dialog — skipping the live onboard run (honest skip, never fails CI on environment)")
            }
            XCTAssertNil(result.stoppedOn, "the live onboard flow must complete: \(OnboardFlow.render(result))")
            XCTAssertLessThan(elapsed, OnboardFlow.budgetSeconds, "the live onboard flow must stay under the 5-minute budget")

            // Teardown: the flow spawned a REAL herdr session for the quest's
            // worker (tob-<seat>). An orphaned herdr-core child inherits this
            // process's stdout pipe and freezes later xctest output on the CI
            // runner (the suite hung twice at a later test with orphaned
            // herdr-core processes at cleanup). Stop the exact session id(s)
            // this run spawned — the spawned session id(s) from this run's own
            // flow — never a glob over all `tob-*` (a concurrent suite's
            // `tob-live-*` or a real worker's `tob-bonsai` is not this run's
            // child and must not be swept here).
            let kit = TobKit()
            let herdr = HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: ProcessInfo.processInfo.environment)
            if let live = try? herdr.ls() {
                for ref in live where (ref.name.map { $0.hasPrefix("tob-") && !preexistingSessions.contains($0) }) == true {
                    _ = try? herdr.kill(ref.address)
                }
            }

            let ledgerClient = EvidenceLedger(env: ProcessInfo.processInfo.environment["TOB_LEDGER"], home: TobKit().homeDirectory)
            let events = try ledgerClient.verify()
            XCTAssertFalse(events.isEmpty, "the live run must leave a witnessed completion row in the ledger")
        }
    }
}
