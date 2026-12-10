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

/// The generated-surface half of the approved change (T2, REQ-core-44 / R3): help
/// text, usage strings and error hints derive from the registered ArgumentParser
/// command tree, which is the single source — the documented surface cannot drift
/// from behaviour (the F3/F12/F13 drift class).
final class TobHelpSurfaceTests: XCTestCase {

  // MARK: - the registered surface

  func testRegisteredSurfaceKnowsTheOnboardCommandPath() {
    XCTAssertTrue(TobSurface.knows(["onboard"]), "the onboard command must be registered")
    XCTAssertTrue(TobSurface.knows(["quest", "new"]), "a nested registered command must resolve")
    XCTAssertFalse(
      TobSurface.knows(["onboard", "does-not-exist"]), "an unregistered path must not resolve")
  }

  func testRegisteredSurfaceListsTheRootAndItsTopLevelCommands() throws {
    let entries = TobSurface.registeredEntries()
    XCTAssertEqual(entries.first?.path, [])
    let topLevel = entries.filter { $0.path.count == 1 }.map { $0.path[0] }
    XCTAssertTrue(
      topLevel.contains("onboard"),
      "the registered surface must name the onboard command: \(topLevel)")
    XCTAssertEqual(
      topLevel.count, Tob.self.configuration.subcommands.count,
      "the registry must walk exactly the registered tree")
  }

  /// REQ-core-60 shipped `up` in #113 but never registered it on Tob's
  /// subcommand list — `tob up` died with "Unexpected argument" while all
  /// 674 tests exercised UpRun.boot() directly. The CLI surface must expose
  /// every shipped top-level command; this pin fails if `up` ever falls off.
  func testRegisteredSurfaceExposesTheUpCommand() {
    let topLevel = TobSurface.registeredEntries()
      .filter { $0.path.count == 1 }
      .map { $0.path[0] }
    XCTAssertTrue(
      topLevel.contains("up"),
      "REQ-core-60's `tob up` must be registered on the root surface: \(topLevel)")
  }

  // MARK: - F4 — every hint names a registered command

  func testEveryHintInTheRegisteredSurfaceNamesARegisteredCommand() {
    let hints = TobSurface.allHints()
    XCTAssertFalse(hints.isEmpty, "the registered surface must carry hints")
    for hint in hints {
      XCTAssertTrue(TobSurface.knows(hint.path), "the hint for \(hint.path) must name a registered command")
      XCTAssertEqual(TobSurface.render(hint), "run 'tob \(hint.path.joined(separator: " "))' \(hint.action)")
    }
  }

  func testHintForAnUnregisteredCommandIsNil() {
    XCTAssertNil(TobSurface.hint(path: ["onboard", "does-not-exist"], action: "run"))
  }

  // MARK: - rendered help == the registered surface

  func testRootHelpRendersTheRegisteredSurfaceIncludingOnboard() throws {
    let help = TobSurface.helpMessage(for: Tob.self)
    XCTAssertFalse(help.isEmpty)
    XCTAssertTrue(help.contains("USAGE: tob"), "the root help must render a usage line: \(help)")
    XCTAssertTrue(
      help.contains("onboard"),
      "the rendered root help must list the registered onboard command: \(help)")
  }

  func testOnboardHelpRendersFromTheRegisteredCommandTree() throws {
    let help = TobSurface.helpMessage(for: Onboard.self)
    let flatHelp = help.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    XCTAssertFalse(help.isEmpty)
    XCTAssertTrue(
      flatHelp.contains(
        "Take a fresh Apple Silicon Mac with a local model server to a verified seated party in under five minutes."
      ), "the onboard help must render the registered abstract: \(help)")
    let usage = TobSurface.usage(for: Onboard.self)
    XCTAssertTrue(
      usage.contains("onboard"), "the onboard usage must render from the registered tree: \(usage)")
  }

  func testEveryRegisteredTopLevelCommandRendersHelpFromTheTree() throws {
    let commands: [ParsableCommand.Type] = [
      Env.self, Doctor.self, Status.self, VaultCommand.self, QuestCommand.self, Guide.self,
      Image.self, Voice.self, Hc.self, Harness.self, SeatCommand.self, Omlx.self, Dashboard.self,
      Agent.self, AgentCouncil.self, Party.self, Ledger.self, Onboard.self, Context.self,
      State.self, Log.self, Projects.self,
    ]
    for command in commands {
      let help = TobSurface.helpMessage(for: command)
      XCTAssertFalse(help.isEmpty, "\(command) rendered no help")
      XCTAssertTrue(help.contains("USAGE:"), "\(command) rendered no usage: \(help)")
    }
  }
}
