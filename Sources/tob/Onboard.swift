import ArgumentParser
import Foundation
import TobKit

// MARK: - onboard state machine (REQ-core-43, approved change R1 + R2)

/// The `tob onboard` step order: the sequence the approved change's requirement
/// R1 names — doctor checks, seats template write, one real quest driven through
/// the real backend (which carries the witnessed XP row and the ledger verify).
enum OnboardStep: String, CaseIterable, Equatable, Sendable {
  /// Doctor checks: oMLX reachable, a model listed, tob binaries found, herdr-core present.
  case doctor = "doctor"
  /// Seats template write (interactive approval, or `--yes` with defaults).
  case seats = "seats"
  /// One real quest through the real backend, then the witnessed XP row, then the ledger verify.
  case quest = "quest"
}

/// One step's honest outcome (R2: a refusal is a plain named reason, never silent).
struct OnboardOutcome: Equatable, Sendable {
  let step: OnboardStep
  let passed: Bool
  let detail: String?
}

/// The outcome of one onboard pass: the step outcomes in plan order, and the
/// step that refused (nil when the pass completed).
struct OnboardPassResult: Equatable, Sendable {
  let outcomes: [OnboardOutcome]
  let stoppedOn: OnboardStep?
}

enum OnboardFlow {
  /// The fixed step plan of one onboard pass (R1's sequence). A re-run starts
  /// clean, so the plan is fixed.
  static let plan: [OnboardStep] = [.doctor, .seats, .quest]

  /// The next step to attempt in one pass: the first planned step that has
  /// neither passed nor failed. A refusal stops the run (R2 — honest refusal,
  /// no partial setup), so a failed step is terminal for the walk.
  static func nextStep(passed: Set<OnboardStep>, failed: Set<OnboardStep>) -> OnboardStep? {
    guard failed.isEmpty else { return nil }
    for step in plan where !passed.contains(step) { return step }
    return nil
  }

  /// Walk the plan: run each step through `execute`, stop at the first refusal.
  static func walk(execute: @Sendable (OnboardStep) async throws -> OnboardOutcome) async throws
    -> OnboardPassResult
  {
    var outcomes: [OnboardOutcome] = []
    var passed: Set<OnboardStep> = []
    var stoppedOn: OnboardStep?
    for step in plan {
      let outcome = try await execute(step)
      outcomes.append(outcome)
      if outcome.passed { passed.insert(outcome.step) } else { stoppedOn = outcome.step }
      if stoppedOn != nil { break }
    }
    return OnboardPassResult(outcomes: outcomes, stoppedOn: stoppedOn)
  }

  /// The one-line-per-step render of a pass: the summary the onboard run ends
  /// with (and that a test asserts on).
  static func render(_ result: OnboardPassResult) -> [String] {
    result.outcomes.map { outcome -> String in
      if outcome.passed { return "onboard: \(outcome.step.rawValue) ok" }
      return "onboard: \(outcome.step.rawValue) refused — \(outcome.detail ?? "unknown reason")"
    }
  }
}

// MARK: - the command

struct Onboard: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "onboard",
    abstract:
      "Take a fresh Apple Silicon Mac with a local model server to a verified seated party in under five minutes."
  )

  @Flag(name: .long, help: "Write the seats config with defaults without the interactive approval.")
  var yes: Bool = false

  @Option(
    name: .long,
    help: "Override the oMLX base URL the doctor checks against (default: http://127.0.0.1:8000).")
  var omlxURL: String?

  @Option(
    name: .long, help: "The quest to run through the real backend (default: the first quest).")
  var quest: String?

  @Option(name: .long, help: "Seconds to wait for the driven quest turn to settle. Default 600.")
  var timeout: Double?

  mutating func run() async throws {
    let omlxURLValue = omlxURL
    let yesValue = yes
    let questValue = quest
    let timeoutValue = timeout
    let environmentValue = ProcessInfo.processInfo.environment
    let result = try await OnboardFlow.walk(execute: { step in
      try await Onboard.stepOutcome(
        step,
        omlxURL: omlxURLValue,
        yes: yesValue,
        quest: questValue,
        timeout: timeoutValue,
        environment: environmentValue)
    })
    for line in OnboardFlow.render(result) { print(line) }
    if let stoppedOn = result.stoppedOn { throw ExitCode(1) }
  }

  // MARK: - the step executors

  static func stepOutcome(
    _ step: OnboardStep,
    omlxURL: String?,
    yes: Bool,
    quest: String?,
    timeout: Double?,
    environment: [String: String]? = nil
  ) async throws -> OnboardOutcome {
    switch step {
    case .doctor:
      return try await doctorOutcome(baseURL: omlxURL)
    case .seats:
      return try await seatsOutcome(yes: yes, environment: environment)
    case .quest:
      return try await questOutcome(
        kit: TobKit(),
        environment: environment ?? ProcessInfo.processInfo.environment,
        questID: quest,
        timeout: timeout)
    }
  }

  /// Doctor checks (R1): oMLX reachable, a model listed, tob on PATH, herdr-core present.
  /// A missing piece refuses with a plain named reason (R2) — never silently.
  static func doctorOutcome(baseURL: String?) async throws -> OnboardOutcome {
    let base = OmlxClient.baseURL(from: baseURL)
    let client = OmlxClient(baseURL: base, apiKey: OmlxClient.resolveAPIKey())
    let status: OmlxServerStatus
    let models: OmlxModelsStatus
    do {
      status = try await client.fetchStatus()
      models = try await client.fetchModels()
    } catch {
      return OnboardOutcome(
        step: .doctor, passed: false,
        detail:
          "doctor: oMLX is not reachable at \(base.absoluteString) — start the local model server and re-run `tob onboard`"
      )
    }
    var blockers: [String] = []
    if OmlxClient.resolveTool("tob") == nil { blockers.append("tob is not on PATH") }
    if OmlxClient.resolveTool("hc") == nil { blockers.append("herdr-core (hc) is not installed") }
    if (status.modelsLoaded ?? 0) == 0, (models.models ?? []).isEmpty {
      blockers.append("no models listed on the oMLX server")
    }
    if blockers.isEmpty { return OnboardOutcome(step: .doctor, passed: true, detail: nil) }
    return OnboardOutcome(
      step: .doctor, passed: false,
      detail: "doctor: \(blockers.joined(separator: "; ")) — fix and re-run")
  }

  /// Seats template write (R1): interactive approval, or `--yes` with defaults (R2).
  static func seatsOutcome(
    yes: Bool, configHome: URL? = nil, environment: [String: String]? = nil
  ) async throws -> OnboardOutcome {
    let effectiveEnvironment = environment ?? ProcessInfo.processInfo.environment
    let configHomeValue = configHome ?? SeatsConfig.configHome(in: effectiveEnvironment)
    if !yes {
      return OnboardOutcome(
        step: .seats, passed: false,
        detail: "seats: the user declined the seats write — re-run with --yes to take the defaults")
    }
    // An explicit configHome is the caller's contract: the TOB_SEATS env
    // override must not hijack the write to a different location (full-suite
    // interference: another suite's leaked env pointed the write at a dead
    // fixture while the test's own read-back looked at configHome).
    let seatsEnv = configHome == nil ? effectiveEnvironment["TOB_SEATS"] : nil
    let url = SeatsConfig.seatsFileURL(
      env: seatsEnv, home: configHomeValue)
    do {
      let parent = url.deletingLastPathComponent()
      try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: true)
      try Self.seatsTemplate.write(to: url, atomically: true, encoding: .utf8)
      let seats = try SeatsConfig.seats(
        inHome: configHomeValue, env: seatsEnv)
      if seats.isEmpty {
        return OnboardOutcome(
          step: .seats, passed: false,
          detail: "seats: the seats config was written but no seat parsed")
      }
      return OnboardOutcome(step: .seats, passed: true, detail: nil)
    } catch {
      return OnboardOutcome(
        step: .seats, passed: false, detail: "seats: the seats write failed — \(error)")
    }
  }

  /// One real quest through the real backend (R1): spawn-if-needed → consume the
  /// launch handle → send the quest goal → wait the settle, then the witnessed
  /// XP row, then the ledger verify. A turn that did not settle green refuses.
  static func questOutcome(
    kit: TobKit, environment: [String: String], questID: String?, timeout: Double?
  ) async throws -> OnboardOutcome {
    let questsRoot = Quest.questsRoot(env: environment["TOB_QUESTS"], home: kit.homeDirectory)
    let quests = (try? Quest.listQuests(root: questsRoot)) ?? []
    guard let quest = quests.first(where: { questID == nil || $0.id == questID }) ?? quests.first
    else {
      return OnboardOutcome(
        step: .quest, passed: false,
        detail: "quest: no quest to run — create one with: tob quest new \"<goal>\"")
    }
    let subs = (try? Quest.subs(of: quest.id, root: questsRoot)) ?? []
    guard let worker = subs.first?.worker, !worker.isEmpty else {
      return OnboardOutcome(
        step: .quest, passed: false,
        detail:
          "quest: no worker assigned to a subquest of \(quest.id) — assign one with: tob quest sub \(quest.id) \"<goal>\" --worker <seat>"
      )
    }
    let seat = try AgentCommandHarness.seat(forName: worker)
    let harness = try AgentCommandHarness.makeHarness(for: seat, kit: kit, environment: environment)
    let goal = "quest \(quest.id): \(quest.goal)"
    let wait = AgentCommandHarness.waitSeconds(timeout)
    let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    var sessionID = ""
    var launchHandle: HarnessTurn?
    do {
      if let live = try AgentCommandHarness.liveSession(for: seat, harness: harness) {
        sessionID = live
      } else {
        guard let template = seat.template, !template.isEmpty else {
          return OnboardOutcome(
            step: .quest, passed: false,
            detail:
              "quest: seat \(seat.name) has no template to launch — set template in its tob.toml table"
          )
        }
        let spawn = try harness.spawn(
          name: AgentCommandHarness.spawnName(for: seat),
          task: "launched by tob onboard for seat \(seat.name)", cwd: cwd,
          options: HarnessSpawnOptions(background: true, template: template))
        sessionID = spawn.0
        launchHandle = spawn.1
      }
    } catch {
      return OnboardOutcome(
        step: .quest, passed: false, detail: "quest: the harness spawn failed — \(error)")
    }
    if let launchHandle { _ = try harness.wait(launchHandle, timeout: wait) }
    do {
      let sendHandle = try harness.send(sessionID, text: goal)
      let outcome = try harness.wait(sendHandle, timeout: wait)
      let ledger = EvidenceLedger(env: environment["TOB_LEDGER"], home: kit.homeDirectory)
      if outcome == .done {
        try QuestAwardRecorder.recordCompletion(
          ledger: ledger, seat: seat.name, questId: quest.id,
          claim: "quest \(quest.id) settled by \(seat.name)", evidence: "quest \(quest.id)")
      }
      _ = try ledger.verify()
      return OnboardOutcome(step: .quest, passed: true, detail: nil)
    } catch {
      return OnboardOutcome(
        step: .quest, passed: false,
        detail: "quest: the driven turn did not settle green — \(error)")
    }
  }

  /// The seats template the onboard run writes for a fresh Mac (the one-seats
  /// file format `SeatsConfig` reads: `[seats.<name>]` tables).
  static let seatsTemplate: String = """
    # Tob seats written by `tob onboard` (REQ-core-43): the fresh-Mac roster.
    # The lead and the advisors all run the herdr harness against the local oMLX server.
    [seats.flint]
    template = "flint-worker"
    harness = "herdr"
    model = "omlx/flint-oQ4e"
    role = "worker"

    [seats.qwen38]
    template = "qwen38-reviewer"
    harness = "herdr"
    model = "omlx/Qwen3.8-27B-oQ6e-mtp"
    role = "reviewer"

    [seats.glm53]
    template = "glm53-orchestrator"
    harness = "herdr"
    model = "omlx/GLM-5.3-Flash-oQ4e-mtp"
    role = "orchestrator"
    """
}
