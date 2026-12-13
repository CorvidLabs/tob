import ArgumentParser
import Foundation
import TobKit

#if canImport(Darwin)
  import Darwin
#elseif canImport(Glibc)
  import Glibc
#endif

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
  /// The quest the step ran — the artifact the quest step proves — nil for the
  /// other steps.
  let questID: String?

  init(step: OnboardStep, passed: Bool, detail: String?, questID: String? = nil) {
    self.step = step
    self.passed = passed
    self.detail = detail
    self.questID = questID
  }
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

  /// The accepted onboard budget in seconds (the 5-minute stranger-first bar of
  /// the approved requirement REQ-core-43).
  static let budgetSeconds: Double = 300

  /// The end-of-pass summary lines (F3 / REQ-core-43): what was proven, where
  /// every artifact lives (the seats file, the quest id, the ledger path), and
  /// the elapsed time against the budget. Printed at the end of the flow, after
  /// the per-step lines.
  static func summaryLines(
    result: OnboardPassResult,
    seatsFilePath: String?,
    questID: String?,
    ledgerPath: String?,
    elapsedSeconds: Double,
    budgetSeconds: Double = OnboardFlow.budgetSeconds
  ) -> [String] {
    var lines: [String] = []
    let proven = result.outcomes.filter { $0.passed }.map { $0.step.rawValue }
    let provenList = proven.isEmpty ? "nothing yet" : proven.joined(separator: ", ")
    if let stoppedOn = result.stoppedOn {
      lines.append("onboard: summary — stopped at \(stoppedOn.rawValue)")
      lines.append("onboard: summary — proven before the stop: \(provenList)")
    } else {
      lines.append("onboard: summary — proven: \(provenList)")
    }
    if let seatsFilePath, !seatsFilePath.isEmpty { lines.append("onboard: summary — seats file: \(seatsFilePath)") }
    if let questID, !questID.isEmpty { lines.append("onboard: summary — quest id: \(questID)") }
    if let ledgerPath, !ledgerPath.isEmpty { lines.append("onboard: summary — ledger: \(ledgerPath)") }
    let elapsed = Int(elapsedSeconds.rounded())
    let budget = Int(budgetSeconds.rounded())
    lines.append("onboard: summary — elapsed \(elapsed)s of the \(budget)s five-minute budget")
    return lines
  }
}

// MARK: - the command

struct Onboard: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "onboard",
    abstract:
      "Take a fresh Apple Silicon Mac with a local model server to a verified seated party in under five minutes."
  )

  @Flag(name: .long, help: "Write the seats config with defaults without asking for approval.")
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
    let startedAt = Date()
    let omlxURLValue = omlxURL
    let yesValue = yes
    let questValue = quest
    let timeoutValue = timeout
    let environmentValue = ProcessInfo.processInfo.environment
    let kit = TobKit()
    let seatsFilePath = SeatsConfig.seatsFileURL(
      env: environmentValue["TOB_SEATS"], home: SeatsConfig.configHome(in: environmentValue)).path
    let ledgerPath = EvidenceLedger(env: environmentValue["TOB_LEDGER"], home: kit.homeDirectory).eventsURL().path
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
    for line in OnboardFlow.summaryLines(
      result: result,
      seatsFilePath: seatsFilePath,
      questID: result.outcomes.first { $0.step == .quest }?.questID ?? questValue,
      ledgerPath: ledgerPath,
      elapsedSeconds: Date().timeIntervalSince(startedAt)) { print(line) }
    // The in-binary experience (TOB-19): a machine that only installed tob
    // learns the chough-first cycle from the binary itself.
    for line in Onboard.workflowTeaching() { print(line) }
    if let stoppedOn = result.stoppedOn, let hint = TobSurface.onboardRefusalHint(step: stoppedOn.rawValue) {
      print(TobSurface.render(hint))
    }
    if result.stoppedOn != nil { throw ExitCode(1) }
  }

  /// The session-first teaching lines `tob onboard` prints after the pass
  /// summary (TOB-19, REQ-core-cli-update-1 AC4): the chough-first cycle a
  /// CLI-only machine must learn from the binary — session before any hi
  /// capture, captures inside the session, the checkpoint binds them.
  static func workflowTeaching() -> [String] {
    [
      "onboard: workflow — chough first: open or resume the session before any hi capture (`chough session new <id> --objective \"…\"`; `chough init --objective \"…\" --intent-scope <family>` for a fresh repo)",
      "onboard: workflow — run `hi` captures inside the session: a bare capture is a note an agent must redo; a session capture is a work order any agent can resume",
      "onboard: workflow — bind with `chough checkpoint --criterion <id>`, then `chough next` before the first edit",
    ]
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

  /// The interactive seats approval the run asks for without `--yes` (F5): a
  /// y/n line from stdin, or nil when there is no answer to read (a
  /// non-interactive context). Injectable at the executor boundary for tests.
  static func readSeatsApprovalLine() -> String? {
    guard stdinIsInteractive() else { return nil }
    // N1 (checker): the ask must be visible — a stranger at a real terminal
    // gets the question, not a silent cursor. This is the real-stdin path;
    // tests inject their own approval closure and never see the print.
    FileHandle.standardOutput.write(Data(
      "seats: write the seats config with the working defaults? [y/N] ".utf8))
    FileHandle.standardOutput.synchronizeFile()
    return readLine()?.trimmingCharacters(in: .whitespacesAndNewlines)
  }

  /// Whether stdin is an interactive terminal (F5): the ask only happens on a
  /// terminal; a piped or closed stdin is a non-interactive context.
  static func stdinIsInteractive() -> Bool {
    #if canImport(Darwin) || canImport(Glibc)
    return Self.isInteractive(isatty(STDIN_FILENO))
    #else
    return false
    #endif
  }

  /// The seam the TTY check turns on (corvid-agent PR review): isatty returns
  /// 1 for a terminal and 0 otherwise — the old `== 0` comparison inverted it,
  /// so real terminals got silence and pipes got the prompt.
  static func isInteractive(_ isattyResult: Int32) -> Bool {
    isattyResult != 0
  }

  /// The operator's y/n answer to the seats approval (F5): nil when there was no
  /// answer, true/false for a granted/declined answer.
  static func seatsApproval(from answer: String?) -> Bool? {
    guard let answer, !answer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    let normalized = answer.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    switch normalized {
    case "y", "yes", "yeah", "yep", "ya", "ok", "okay": return true
    case "n", "no", "nah", "nope", "not": return false
    default: return nil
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
    yes: Bool, configHome: URL? = nil, environment: [String: String]? = nil,
    readApproval: @Sendable () -> String? = Onboard.readSeatsApprovalLine
  ) async throws -> OnboardOutcome {
    let effectiveEnvironment = environment ?? ProcessInfo.processInfo.environment
    let configHomeValue = configHome ?? SeatsConfig.configHome(in: effectiveEnvironment)
    if !yes {
      // F5: without `--yes` the run asks the operator a y/n line; a non-interactive
      // context (no terminal to answer on) refuses honestly — approval is required,
      // never a silent write.
      let approved = Self.seatsApproval(from: readApproval())
      guard approved == true else {
        return OnboardOutcome(
          step: .seats, passed: false,
          detail: approved == nil
            ? "seats: approval is required for the seats write — re-run with --yes to take the defaults"
            : "seats: the user declined the seats write — re-run with --yes to take the defaults")
      }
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
      // The roster is the ONE source for both files this step writes: the
      // team roster loads from the config directory (a malformed team.toml
      // refuses the step loudly), the default team.toml is written only when
      // none exists (never overwriting an operator's roster), and the seats
      // section is generated from the same roster.
      let roster = try TeamRoster.load(configDirectory: configHomeValue)
      let teamURL = configHomeValue.appendingPathComponent("team.toml", isDirectory: false)
      if !FileManager.default.fileExists(atPath: teamURL.path) {
        try roster.tomlString().write(to: teamURL, atomically: true, encoding: .utf8)
      }
      // The roster seats name provider "omlx": a fresh install needs the
      // providers table or every seat refuses as unknown-provider. Write the
      // minimal registry only when none exists — never overwrite one.
      let providersURL = configHomeValue.appendingPathComponent(
        "providers.toml", isDirectory: false)
      if !FileManager.default.fileExists(atPath: providersURL.path) {
        try Self.providersTemplate.write(
          to: providersURL, atomically: true, encoding: .utf8)
      }
      try Self.seatsTemplate(roster: roster).write(to: url, atomically: true, encoding: .utf8)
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
    // An explicit --quest that matches nothing refuses naming the id — it never
    // silently runs a different quest (corvid-agent PR review finding 2).
    let quest: Quest?
    if let questID {
      quest = quests.first { $0.id == questID }
    } else {
      quest = quests.first
    }
    guard let quest
    else {
      return OnboardOutcome(
        step: .quest, passed: false,
        detail: questID.map { id in
          "quest: no quest with id \(id) — list them with: tob quest list"
        } ?? "quest: no quest to run — create one with: tob quest new \"<goal>\"")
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
    let backend = try AgentCommandHarness.backendKind(for: seat, environment: environment)
    let goal = "quest \(quest.id): \(quest.goal)"
    let wait = AgentCommandHarness.waitSeconds(timeout)
    let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let driven: (sessionID: String, outcome: Outcome)
    do {
      if backend == "rune" {
        let harness = try AgentCommandHarness.makeRuneBackendHarness(for: seat)
        let runtime = try AgentCommandHarness.runtimeArgv(for: seat, environment: environment)
        driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: "launched by tob onboard for seat \(seat.name)", sendText: goal, timeout: wait, cwd: cwd, runtime: runtime)
      } else {
        let harness = try AgentCommandHarness.makeHerdrHarness(for: seat, kit: kit, environment: environment)
        driven = try await AgentCommandHarness.driveSend(harness: harness, seat: seat, launchTask: "launched by tob onboard for seat \(seat.name)", sendText: goal, timeout: wait, cwd: cwd)
      }
    } catch {
      return OnboardOutcome(
        step: .quest, passed: false, detail: "quest: the harness spawn failed — \(error)")
    }
    let sessionID = driven.sessionID
    let outcome = driven.outcome
    let ledger = EvidenceLedger(env: environment["TOB_LEDGER"], home: kit.homeDirectory)
    return try Self.questSettledOutcome(outcome: outcome, ledger: ledger, seat: seat.name, questId: quest.id)
  }

  /// F2: the quest step's pass — the turn settled done AND the ledger verify held;
  /// a turn that did not settle green refuses with the reason, and a ledger that
  /// fails the verify refuses loudly, so a pass is never claimed on an unverified
  /// chain.
  static func questSettledOutcome(outcome: Outcome, ledger: EvidenceLedger, seat: String, questId: String) throws -> OnboardOutcome {
    guard outcome == .done else {
      return OnboardOutcome(
        step: .quest, passed: false,
        detail: "quest: the driven turn did not settle green — it ended \(Self.settleReason(outcome))",
        questID: questId)
    }
    try QuestAwardRecorder.recordCompletion(
      ledger: ledger, seat: seat, questId: questId,
      claim: "quest \(questId) settled by \(seat)", evidence: "quest \(questId)")
    _ = try ledger.verify()
    return OnboardOutcome(step: .quest, passed: true, detail: nil, questID: questId)
  }

  /// The plain reason a driven turn refused to settle green (F2): the outcome's
  /// own honest word, never an invented one.
  static func settleReason(_ outcome: Outcome) -> String {
    switch outcome {
    case .done: return "done"
    case .blocked: return "blocked — a person is needed"
    case .error(let reason): return "error: \(reason)"
    case .message(let text): return "message: \(text)"
    case .noTurn: return "no turn"
    case .unobserved: return "unobserved"
    }
  }

  /// The providers template the onboard run writes for a fresh Mac: the
  /// minimal registry its roster's provider name resolves against.
  static let providersTemplate: String = """
    # Tob provider registry written by `tob onboard`. Profiles resolve by name
    # from the seats config. No secrets live here: the key is a Keychain ref.
    [providers.omlx]
    name = "omlx"
    base_url = "http://127.0.0.1:8000/v1"
    api_key_ref = "tob.127.0.0.1:8000/omlx"
    """

  /// The team.toml the onboard run writes for a fresh Mac: the loaded roster's
  /// TOML from the ONE source (`TeamRoster`) — never a second hardcoded copy
  /// of the seat rows. Written only when no team.toml exists, so an
  /// operator's roster is never overwritten (the providers-template rule).
  static func teamTemplate(roster: TeamRoster = .shippedDefault) -> String {
    roster.tomlString()
  }

  /// The tob.toml seats section generated from the loaded roster: one
  /// `[seats.<key>]` table per member, from the same source as the team.toml
  /// (no hardcoded seat rows — the stale Flint/Qwen3.8 template is gone).
  /// `harness`, `provider` and `runtime` are the launch conventions every
  /// seat shares; the model is the member's served id under the omlx
  /// provider. A role the party vocabulary does not know passes through to
  /// the seats file and the party cast refuses it loudly there.
  static func seatsTemplate(roster: TeamRoster = .shippedDefault) -> String {
    var out = """
      # Tob seats written by `tob onboard` (REQ-core-43): generated from the team
      # roster (team.toml) — the one source for the seats file and the roster.
      # The lead and the advisors all run the herdr harness against the local oMLX server.
      """
    for member in roster.members {
      out += "\n[seats.\(member.key)]\n"
      out += "template = \(TeamRoster.tomlQuote(member.template))\n"
      out += "harness = \"herdr\"\n"
      out += "model = \"omlx/\(member.modelID)\"\n"
      out += "provider = \"omlx\"\n"
      out += "runtime = \"pi\"\n"
      out += "role = \(TeamRoster.tomlQuote(member.role))\n"
    }
    return out
  }
}
