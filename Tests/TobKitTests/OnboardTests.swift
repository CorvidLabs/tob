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
    let outcome = try await Onboard.seatsOutcome(yes: false)
    XCTAssertFalse(outcome.passed)
    XCTAssertEqual(outcome.step, .seats)
    XCTAssertTrue(
      (outcome.detail ?? "").contains("declined"),
      "the refusal must be plain and say what to do next: \(outcome.detail ?? "")")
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
      seats.contains { $0.name == "flint" },
      "the template must seat the worker: \(seats.map { $0.name })")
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
}
