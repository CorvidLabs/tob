import ArgumentParser
import Foundation
import XCTest

@testable import TobKit
@testable import tob

#if canImport(Darwin)
  import Darwin
#elseif canImport(Glibc)
  import Glibc
#endif

/// The `tob onboard` change (T1): the state machine behind the approved
/// requirement REQ-core-43 — doctor checks, seats template write, one real quest
/// driven through the real backend (witnessed XP row + ledger verify) — with
/// honest refusals that stop the run and a re-run that starts clean.
final class OnboardTests: XCTestCase {

  // MARK: - the state machine

  func testOnboardStepPlanIsTheApprovedSequence() {
    XCTAssertEqual(OnboardFlow.plan, [.doctor, .seats, .quest])
  }

  func testOnboardNextStepWalksThePlanAndStopsAtARefusal() {
    XCTAssertEqual(OnboardFlow.nextStep(passed: [], failed: []), .doctor)
    XCTAssertEqual(OnboardFlow.nextStep(passed: [.doctor], failed: []), .seats)
    XCTAssertEqual(OnboardFlow.nextStep(passed: [.doctor, .seats], failed: []), .quest)
    XCTAssertNil(OnboardFlow.nextStep(passed: [.doctor, .seats, .quest], failed: []))
    // R2: a refusal stops the run — nothing past it is next.
    XCTAssertNil(OnboardFlow.nextStep(passed: [], failed: [.doctor]))
  }

  func testOnboardWalkStopsAtTheFirstRefusalAndReportsIt() async throws {
    let result = try await OnboardFlow.walk(execute: {
      (step: OnboardStep) async throws -> OnboardOutcome in
      switch step {
      case .doctor: return OnboardOutcome(step: .doctor, passed: true, detail: nil)
      case .seats:
        return OnboardOutcome(
          step: .seats, passed: false, detail: "seats: the user declined the seats write")
      case .quest: return OnboardOutcome(step: .quest, passed: true, detail: nil)  // never reached
      }
    })
    XCTAssertEqual(result.outcomes.map(\.step), [.doctor, .seats])
    XCTAssertEqual(result.stoppedOn, .seats)
  }

  func testOnboardWalkCompletesWhenEveryStepPasses() async throws {
    let result = try await OnboardFlow.walk(execute: {
      (step: OnboardStep) async throws -> OnboardOutcome in
      switch step {
      case .doctor: return OnboardOutcome(step: .doctor, passed: true, detail: nil)
      case .seats: return OnboardOutcome(step: .seats, passed: true, detail: nil)
      case .quest: return OnboardOutcome(step: .quest, passed: true, detail: nil)
      }
    })
    XCTAssertEqual(result.outcomes.count, OnboardFlow.plan.count)
    XCTAssertNil(result.stoppedOn)
    XCTAssertTrue(OnboardFlow.render(result).contains("onboard: quest ok"))
  }

  // MARK: - the step executors

  func testOnboardDoctorRefusesPlainlyWhenTheServerIsUnreachable() async throws {
    let outcome = try await Onboard.doctorOutcome(baseURL: "http://127.0.0.1:9")
    XCTAssertFalse(outcome.passed, "an unreachable oMLX server must refuse the doctor step")
    XCTAssertEqual(outcome.step, .doctor)
    XCTAssertNotNil(outcome.detail)
    XCTAssertTrue(
      (outcome.detail ?? "").contains("oMLX is not reachable"),
      "the refusal must name the reason: \(outcome.detail ?? "")")
  }

  func testOnboardSeatsRefusalWhenTheUserDeclinesTheWrite() async throws {
    let outcome = try await Onboard.seatsOutcome(yes: false, readApproval: { "n" })
    XCTAssertFalse(outcome.passed)
    XCTAssertEqual(outcome.step, .seats)
    XCTAssertTrue(
      (outcome.detail ?? "").contains("declined"),
      "the refusal must be plain and say what to do next: \(outcome.detail ?? "")")
  }

  func testOnboardSeatsWithoutYesAsksAndRefusesWhenApprovalIsRequired() async throws {
    // F5: without `--yes` the run asks the operator a y/n line; a non-interactive
    // context (no terminal to answer on) refuses honestly — approval is required,
    // never a silent write.
    let outcome = try await Onboard.seatsOutcome(yes: false, readApproval: { nil })
    XCTAssertFalse(outcome.passed)
    XCTAssertEqual(outcome.step, .seats)
    XCTAssertTrue(
      (outcome.detail ?? "").contains("approval is required"),
      "the refusal must say approval is required: \(outcome.detail ?? "")")
  }

  func testOnboardSeatsApprovalWritesTheRosterWhenTheAnswerIsYes() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-seats-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    let outcome = try await Onboard.seatsOutcome(
      yes: false, configHome: temp, environment: nil, readApproval: { "y" })
    XCTAssertTrue(outcome.passed, "an approved answer must write the roster: \(outcome.detail ?? "")")
    let seats = try SeatsConfig.seats(inHome: temp, env: nil)
    XCTAssertFalse(seats.isEmpty)
  }

  func testOnboardSeatsWritesTheTemplateAndParsesTheRosterWhenYes() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-seats-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    let outcome = try await Onboard.seatsOutcome(yes: true, configHome: temp, environment: nil)
    XCTAssertTrue(outcome.passed, "the --yes seats write must pass: \(outcome.detail ?? "")")
    let seats = try SeatsConfig.seats(inHome: temp, env: nil)
    XCTAssertFalse(seats.isEmpty)
    XCTAssertTrue(
      seats.contains { $0.name == "bonsai" },
      "the template must seat the roster's worker: \(seats.map { $0.name })")
    // The seats step writes the team roster file too (the one source both
    // files come from), and it carries the shipped default on a fresh Mac.
    XCTAssertTrue(
      FileManager.default.fileExists(atPath: temp.appendingPathComponent("team.toml").path),
      "a fresh install gets the default team.toml")
    XCTAssertEqual(try TeamRoster.load(configDirectory: temp).members, TeamRoster.defaultTeam)
    // The roster names provider omlx; the seats step must also write the
    // providers registry so the fresh roster actually resolves (never
    // overwriting an existing providers.toml).
    for seat in seats {
      let resolved = try SeatConfig.resolve(name: seat.name, inHome: temp, env: nil)
      XCTAssertEqual(resolved.provider, seat.provider)
    }
    XCTAssertTrue(
      FileManager.default.fileExists(atPath: temp.appendingPathComponent("providers.toml").path),
      "a fresh install needs the providers registry to resolve its roster")
  }

  func testOnboardTemplatesResolveThroughProviderRegistryLoad() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-load-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
    try Onboard.providersTemplate.write(
      to: temp.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
    try Onboard.seatsTemplate().write(
      to: temp.appendingPathComponent("tob.toml"), atomically: true, encoding: .utf8)
    try Onboard.teamTemplate().write(
      to: temp.appendingPathComponent("team.toml"), atomically: true, encoding: .utf8)
    // The strict registry loader must accept the template, and the roster
    // seats must resolve through it (the fresh-install contract).
    let registry = try ProviderRegistry.load(url: temp.appendingPathComponent("providers.toml"))
    XCTAssertTrue(registry.profiles.contains { $0.name == "omlx" })
    // The written team.toml parses back to the shipped default (the writer
    // and the loader are one contract).
    XCTAssertEqual(try TeamRoster.load(configDirectory: temp), TeamRoster.shippedDefault)
    let seats = try SeatsConfig.seats(inHome: temp, env: nil)
    XCTAssertFalse(seats.isEmpty)
    for seat in seats {
      let resolved = try SeatConfig.resolve(name: seat.name, inHome: temp, env: nil)
      XCTAssertEqual(resolved.provider, seat.provider)
    }
  }

  func testOnboardSeatsNeverOverwritesAnExistingProvidersRegistry() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-providers-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
    try "[providers.omlx]\nname = \"omlx-custom\"\n".write(
      to: temp.appendingPathComponent("providers.toml"), atomically: true, encoding: .utf8)
    _ = try await Onboard.seatsOutcome(yes: true, configHome: temp, environment: nil)
    let written = try String(
      contentsOf: temp.appendingPathComponent("providers.toml"), encoding: .utf8)
    XCTAssertTrue(written.contains("omlx-custom"), "an existing registry must never be overwritten")
  }

  /// The seats section is generated from the LOADED roster (the one source):
  /// an operator's team.toml drives the seats file, and the step never
  /// overwrites that roster.
  func testOnboardSeatsGenerateFromTheLoadedRoster() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-roster-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
    let custom = TeamRoster(
      members: [
        TeamMember(
          key: "atlas", label: "Atlas-70B", modelID: "Atlas-70B-oQ4e",
          seat: "worker · custom", template: "atlas-worker", role: "worker"),
      ],
      retired: "custom retired line"
    )
    try custom.tomlString().write(to: temp.appendingPathComponent("team.toml"), atomically: true, encoding: .utf8)
    let outcome = try await Onboard.seatsOutcome(yes: true, configHome: temp, environment: nil)
    XCTAssertTrue(outcome.passed, "the seats step must pass on an operator roster: \(outcome.detail ?? "")")
    let seats = try SeatsConfig.seats(inHome: temp, env: nil)
    XCTAssertEqual(seats.map(\.name), ["atlas"], "the seats follow the loaded roster, not a constant")
    XCTAssertEqual(seats.first?.model, "omlx/Atlas-70B-oQ4e")
    XCTAssertEqual(seats.first?.template, "atlas-worker")
    XCTAssertEqual(seats.first?.harness, "herdr")
    XCTAssertEqual(try TeamRoster.load(configDirectory: temp), custom, "the step never overwrites the operator's roster")
  }

  /// A malformed team.toml refuses the seats step loudly with the plain
  /// message — the step never silently writes seats from a roster it could
  /// not read.
  func testOnboardSeatsRefuseAMalformedTeamToml() async throws {
    let temp = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-malformed-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: temp) }
    try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
    try "this is not toml\n".write(to: temp.appendingPathComponent("team.toml"), atomically: true, encoding: .utf8)
    let outcome = try await Onboard.seatsOutcome(yes: true, configHome: temp, environment: nil)
    XCTAssertFalse(outcome.passed, "a malformed roster must refuse the seats step")
    XCTAssertTrue(
      outcome.detail?.contains("team.toml") == true,
      "the refusal names the file: \(outcome.detail ?? "nil")")
  }

  // MARK: - the command, the way it is really called

  func testOnboardCommandResolvesFromTheRegisteredSurface() throws {
    let command = try Onboard.parseAsRoot([])
    XCTAssertTrue(command is Onboard)
    XCTAssertTrue(TobSurface.knows(["onboard"]))
  }

  func testOnboardDoctorRefusalOnAnUnreachableServerStopsTheRunBeforeLaterSteps() async throws {
    // Real command path: the doctor step runs against an unreachable server,
    // refuses with a plain reason, and the run stops (R2) before the seats
    // write — the walk never reaches the seats step.
    var onboardCommand = try Onboard.parse(["--omlx-url", "http://127.0.0.1:9"])
    do {
      try await onboardCommand.run()
      return XCTFail("`tob onboard` against an unreachable server must exit non-zero")
    } catch {
      guard let exit = error as? ExitCode else {
        return XCTFail("the refusal must exit via ExitCode, got \(error)")
      }
      XCTAssertEqual(exit.rawValue, 1)
    }
  }

  // MARK: - F2 + F3 — the quest settle gate, and the end-of-pass summary

  func testOnboardQuestStepRefusesWhenTheTurnDidNotSettleGreen() async throws {
    let tempHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-quest-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: tempHome) }
    let ledger = EvidenceLedger(env: nil, home: tempHome)
    let outcome = try Onboard.questSettledOutcome(outcome: .blocked, ledger: ledger, seat: "flint", questId: "q-1")
    XCTAssertFalse(outcome.passed)
    XCTAssertEqual(outcome.step, .quest)
    XCTAssertEqual(outcome.questID, "q-1")
    XCTAssertTrue((outcome.detail ?? "").contains("did not settle green"))
  }

  func testOnboardQuestStepPassesOnlyWhenTheTurnDoneAndTheLedgerVerified() async throws {
    let tempHome = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-quest-\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: tempHome) }
    let ledger = EvidenceLedger(env: nil, home: tempHome)
    let outcome = try Onboard.questSettledOutcome(outcome: .done, ledger: ledger, seat: "flint", questId: "q-1")
    XCTAssertTrue(outcome.passed)
    XCTAssertEqual(outcome.questID, "q-1")
  }

  func testOnboardFlowSummaryLinesNameProvenArtifactsAndElapsedTime() {
    let result = OnboardPassResult(
      outcomes: [
        OnboardOutcome(step: .doctor, passed: true, detail: nil),
        OnboardOutcome(step: .seats, passed: true, detail: nil),
        OnboardOutcome(step: .quest, passed: false, detail: "quest: no quest", questID: nil),
      ],
      stoppedOn: .quest)
    let lines = OnboardFlow.summaryLines(
      result: result, seatsFilePath: "/tmp/tob.toml", questID: nil, ledgerPath: "/tmp/events.jsonl", elapsedSeconds: 61)
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — stopped at quest" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — proven before the stop: doctor, seats" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — seats file: /tmp/tob.toml" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — ledger: /tmp/events.jsonl" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — elapsed 61s of the 300s five-minute budget" })
  }

  func testOnboardFlowSummaryLinesForACompletePassNameTheProvenSteps() {
    let result = OnboardPassResult(
      outcomes: [
        OnboardOutcome(step: .doctor, passed: true, detail: nil),
        OnboardOutcome(step: .seats, passed: true, detail: nil),
        OnboardOutcome(step: .quest, passed: true, detail: nil, questID: "q-1"),
      ],
      stoppedOn: nil)
    let lines = OnboardFlow.summaryLines(
      result: result, seatsFilePath: "/tmp/tob.toml", questID: "q-1", ledgerPath: "/tmp/events.jsonl", elapsedSeconds: 12.4)
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — proven: doctor, seats, quest" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — quest id: q-1" })
    XCTAssertTrue(lines.contains { $0 == "onboard: summary — elapsed 12s of the 300s five-minute budget" })
  }

  // MARK: - T3 — the stranger-test pass 1: a fresh-install onboard run in a
  // fully sandboxed environment (TOB_CONFIG_HOME + TOB_LEDGER + TOB_QUESTS + HOME).

  private func strangerSandboxPaths() -> (configHome: URL, ledger: URL, quests: URL) {
    let stamp = UUID().uuidString
    let configHome = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(stamp)-config", isDirectory: true)
    let ledger = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(stamp)-ledger", isDirectory: true)
    let quests = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(stamp)-quests", isDirectory: true)
    return (configHome, ledger, quests)
  }

  /// Run `body` with each sandboxed env var set (or unset when nil), then put the
  /// environment back exactly as it was — the CharacterTests `withEnv` discipline,
  /// so the stranger pass cannot leak into the live user environment. A variable
  /// that was UNSET before the call is `unsetenv`'d again, not left behind (q14).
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

  func testOnboardStrangerPassOneFreshInstallRefusalStopsBeforeAnyWrite() async throws {
    let configHome = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-config", isDirectory: true)
    let ledger = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-ledger", isDirectory: true)
    let quests = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-quests", isDirectory: true)
    defer {
      try? FileManager.default.removeItem(at: configHome)
      try? FileManager.default.removeItem(at: ledger)
      try? FileManager.default.removeItem(at: quests)
    }
    let home = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-home", isDirectory: true)
    try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    try await withEnv([
      "HOME": home.path,
      "TOB_CONFIG_HOME": configHome.path,
      "TOB_LEDGER": ledger.path,
      "TOB_QUESTS": quests.path,
    ]) {
      var onboardCommand = try Onboard.parse(["--omlx-url", "http://127.0.0.1:9"])
      do {
        try await onboardCommand.run()
        return XCTFail("`tob onboard` against a dead port must exit non-zero")
      } catch {
        guard let exit = error as? ExitCode else {
          return XCTFail("the refusal must exit via ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1)
      }
    }
    XCTAssertFalse(
      FileManager.default.fileExists(
        atPath: configHome.appendingPathComponent("tob.toml", isDirectory: false).path))
  }

  func testOnboardStrangerPassTwoWritesTheSandboxedRosterWhenTheUserSaysYes() async throws {
    let configHome = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-config", isDirectory: true)
    let ledger = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-ledger", isDirectory: true)
    let quests = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-quests", isDirectory: true)
    defer {
      try? FileManager.default.removeItem(at: configHome)
      try? FileManager.default.removeItem(at: ledger)
      try? FileManager.default.removeItem(at: quests)
    }
    let home = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-home", isDirectory: true)
    try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    try await withEnv([
      "HOME": home.path,
      "TOB_CONFIG_HOME": configHome.path,
      "TOB_LEDGER": ledger.path,
      "TOB_QUESTS": quests.path,
      "TOB_SEATS": "/nonexistent/tob-stray-seats.toml",
    ]) {
      let outcome = try await Onboard.seatsOutcome(
        yes: true, configHome: configHome, environment: ProcessInfo.processInfo.environment)
      XCTAssertTrue(
        outcome.passed, "the sandboxed --yes seats write must pass: \(outcome.detail ?? "")")
    }
    let seats = try SeatsConfig.seats(inHome: configHome, env: nil)
    XCTAssertFalse(seats.isEmpty, "the sandboxed config home must hold the fresh-Mac roster")
  }

  func testOnboardStrangerPassQuestStepInTheSandboxRefusesWhenThereIsNoQuest() async throws {
    let ledger = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-ledger", isDirectory: true)
    let quests = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-quests", isDirectory: true)
    defer {
      try? FileManager.default.removeItem(at: ledger)
      try? FileManager.default.removeItem(at: quests)
    }
    let home = URL(fileURLWithPath: NSTemporaryDirectory())
      .appendingPathComponent("tob-onboard-stranger-\(UUID().uuidString)-home", isDirectory: true)
    try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    try await withEnv(["HOME": home.path, "TOB_QUESTS": quests.path, "TOB_LEDGER": ledger.path]) {
      let outcome = try await Onboard.questOutcome(
        kit: TobKit(),
        environment: ProcessInfo.processInfo.environment,
        questID: nil,
        timeout: nil)
      XCTAssertFalse(outcome.passed)
      XCTAssertEqual(outcome.step, .quest)
      XCTAssertTrue(
        (outcome.detail ?? "").contains("no quest"),
        "the refusal must name the missing quest: \(outcome.detail ?? "")")
    }
  }
}

extension OnboardTests {
  /// corvid-agent PR review finding 1: the TTY seam — isatty 1 means a
  /// terminal. The old `== 0` inverted it, so real terminals got silence.
  func testIsInteractiveReadsTheIsattyConvention() {
    XCTAssertTrue(Onboard.isInteractive(1), "isatty 1 = a terminal: interactive")
    XCTAssertFalse(Onboard.isInteractive(0), "isatty 0 = not a terminal: non-interactive")
  }

  /// corvid-agent PR review finding 2: an explicit --quest that matches
  /// nothing refuses NAMING the id — it never silently runs another quest.
  func testQuestOutcomeRefusesAnUnknownQuestIdByName() async throws {
    let root = FileManager.default.temporaryDirectory
      .appendingPathComponent("tob-onboard-questref-\\(UUID().uuidString)", isDirectory: true)
    defer { try? FileManager.default.removeItem(at: root) }
    _ = try Quest.newQuest(root: root, goal: "the only quest", kind: .quest)
    let outcome = try await Onboard.questOutcome(
      kit: TobKit(),
      environment: ["TOB_QUESTS": root.path, "TOB_LEDGER": NSTemporaryDirectory() + "tob-onboard-ledger-ref"],
      questID: "nope", timeout: 5)
    XCTAssertFalse(outcome.passed)
    XCTAssertTrue(
      (outcome.detail ?? "").contains("nope"),
      "the refusal must name the unknown id: \(outcome.detail ?? String())")
  }
}
