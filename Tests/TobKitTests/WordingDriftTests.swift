import Foundation
import XCTest
import TobKit

/**
 F14 (v0.4.0 review, the F13 class): wording drift in the shipped help, hint and
 panel surfaces. Each test here drives the REAL built binary the way a user
 does and pins the string the surface must print, so a help text or hint that
 drifts from the documented surface fails the suite instead of shipping.

 - Known-panel wording: the unknown-panel refusal lists the configured roster's
   panels, separated — never concatenated into one unreadable run (the F13 fix
   derived the list from the roster; the join lost its separator).
 - `tob guide models`: the guide output is byte-derived from the loaded team
   roster file (`team.toml` in the tob config directory) — a fixture roster
   replaces the seats in the output, and the shipped default (pinned without
   a file) names only the current team's seats: the Ternary-Bonsai worker
   seat with its full model id, and no flint seat as current (Flint retired
   and deleted 2026-12-06; the retired list may still name "Flint" with a
   capital F, seat names are lowercase).
 - Seat examples in `--help`: `tob harness run` and `tob seat show` name a
   current seat, not the retired flint-worker.
 - Front-door docs: README.md and docs/OMLX.md name the shipped default
   roster's served ids and templates and present no retired seat or template
   as current (Grok dogfood round 2, 2026-12-08, found the drift; this test
   reads the repo's docs rather than driving the binary).
 */
final class WordingDriftTests: XCTestCase {

    // MARK: - real-path helper

    /// The built `tob` binary sits next to the xctest bundle in SwiftPM's build
    /// directory (the same lookup TobCommandTests and ProviderKeysTests use).
    private var tobBinaryURL: URL? {
        var url = Bundle(for: WordingDriftTests.self).bundleURL
        url.deleteLastPathComponent()
        let binary = url.appendingPathComponent("tob")
        return FileManager.default.isExecutableFile(atPath: binary.path) ? binary : nil
    }

    private struct TobRun {
        let status: Int32
        let stdout: String
        let stderr: String
    }

    /// Run the real `tob` binary with the given arguments and environment
    /// additions, capturing both streams; bounded so a hung command fails the
    /// test instead of the suite.
    private func runTob(
        _ arguments: [String],
        extraEnv: [String: String] = [:]
    ) throws -> TobRun {
        guard let binary = tobBinaryURL else {
            fatalError("the built tob binary is not next to the xctest bundle (\(Bundle(for: WordingDriftTests.self).bundleURL.path)); build before testing — the real-path suite must not silently skip")
        }
        var env = ProcessInfo.processInfo.environment
        for (key, value) in extraEnv { env[key] = value }

        let task = Process()
        task.executableURL = binary
        task.arguments = arguments
        task.environment = env
        let outPipe = Pipe()
        let errPipe = Pipe()
        task.standardOutput = outPipe
        task.standardError = errPipe
        try task.run()
        let deadline = Date().addingTimeInterval(30)
        while task.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if task.isRunning {
            task.terminate()
            XCTFail("tob \(arguments.joined(separator: " ")) did not finish within 30s")
        }
        let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
        let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return TobRun(
            status: task.terminationStatus,
            stdout: String(data: outData, encoding: .utf8) ?? "",
            stderr: String(data: errData, encoding: .utf8) ?? ""
        )
    }

    /// A temp seats file with two known seats (alpha, beta), isolated from the
    /// machine's real config: TOB_SEATS pins the seats file, HOME and
    /// TOB_WORKSPACE keep the ledger, quest store and default scorecard out of
    /// the machine's real state. `teamToml` optionally writes a fixture team
    /// roster into the isolated config home (the guide renders from it).
    private func makeIsolatedEnv(teamToml: String? = nil) throws -> [String: String] {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-f14-wording-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let seats = root.appendingPathComponent("tob.toml")
        let text = """
        [seats.alpha]
        harness = "herdr"
        template = "alpha-worker"
        model = "omlx/alpha-model"
        provider = "omlx"

        [seats.beta]
        harness = "herdr"
        template = "beta-worker"
        model = "omlx/beta-model"
        provider = "omlx"
        """
        try text.write(to: seats, atomically: true, encoding: .utf8)
        let configHome = root.appendingPathComponent("config", isDirectory: true)
        if let teamToml {
            try FileManager.default.createDirectory(at: configHome, withIntermediateDirectories: true)
            try teamToml.write(to: configHome.appendingPathComponent("team.toml"), atomically: true, encoding: .utf8)
        }
        return [
            "HOME": root.appendingPathComponent("home", isDirectory: true).path,
            "TOB_WORKSPACE": root.appendingPathComponent("workspace", isDirectory: true).path,
            "TOB_SEATS": seats.path,
            "TOB_CONFIG_HOME": configHome.path,
        ]
    }

    // MARK: - known-panel wording

    /// The unknown-panel refusal lists the configured roster's panels separated
    /// by ", " — the F13 fix derived the list from the roster, and the join
    /// must keep the panels readable (`alpha, beta`, never `alphabeta`).
    func testKnownPanelErrorListsRosterPanelsSeparated() throws {
        let env = try makeIsolatedEnv()
        let run = try runTob(["agent", "--panel", "zzz-not-a-seat"], extraEnv: env)
        XCTAssertEqual(run.status, 1, "an unknown panel refuses with exit 1; stderr: \(run.stderr)")
        XCTAssertTrue(
            run.stderr.contains("unknown character panel: zzz-not-a-seat"),
            "the refusal names the unknown panel; stderr: \(run.stderr)"
        )
        XCTAssertTrue(
            run.stderr.contains("(known panels: alpha, beta)"),
            "the refusal lists the roster's panels separated by \", \"; stderr: \(run.stderr)"
        )
    }

    // MARK: - guide models launch block

    /// `tob guide models` without a team.toml renders the shipped default:
    /// the worker seat is the full Ternary-Bonsai id (the short name
    /// `Ternary-Bonsai-2.5-27B` returns 404) with the `bonsai-worker`
    /// template, and no flint seat is presented as current — Flint was
    /// retired and its weights deleted 2026-12-06. The retired list still
    /// names "Flint" with a capital F; seat names are lowercase, so the
    /// absence check is on lowercase "flint". The retired intern-worker seat
    /// (Qwen3-Coder-Next, removed 2026-12-07) must not appear either.
    /// Assertions stay on seat names, not full sentences, so the wording can
    /// evolve.
    func testGuideModelsRendersTheShippedDefaultWithoutAFile() throws {
        let env = try makeIsolatedEnv()
        let run = try runTob(["guide", "models"], extraEnv: env)
        XCTAssertEqual(run.status, 0, "guide models succeeds; stderr: \(run.stderr)")
        XCTAssertFalse(
            run.stdout.contains("intern-worker"),
            "the retired intern-worker seat is not a current seat; output: \(run.stdout)"
        )
        XCTAssertTrue(
            run.stdout.contains("Ternary-Bonsai-2.5-27B-mlx-2bit"),
            "the worker seat names the full Ternary-Bonsai id (the short name 404s); output: \(run.stdout)"
        )
        XCTAssertTrue(
            run.stdout.contains("bonsai-worker"),
            "the Bonsai worker seat is a current seat; output: \(run.stdout)"
        )
        XCTAssertTrue(
            run.stdout.contains("qwen4-worker"),
            "the Qwen4 general seat is the launch example; output: \(run.stdout)"
        )
        XCTAssertFalse(
            run.stdout.contains("flint"),
            "no flint seat is presented as current (the retired list names Flint capitalized); output: \(run.stdout)"
        )
    }

    /// `tob guide models` is byte-derived from the loaded roster file: a
    /// fixture team.toml replaces the seats in the output (REQ-core-52 AC1 —
    /// edit the file, the output follows), and the retired line comes from
    /// the file's `[meta] retired`.
    func testGuideModelsFollowsAFixtureRosterFile() throws {
        let env = try makeIsolatedEnv(teamToml: """
        [[member]]
        key = "atlas"
        label = "Atlas-70B"
        modelID = "Atlas-70B-oQ4e"
        seat = "worker · fixture seat"
        template = "atlas-worker"
        role = "worker"

        [[member]]
        key = "hera"
        label = "Hera-9B"
        modelID = "Hera-9B-oQ8e"
        seat = "checker · fixture seat · default"
        template = "hera-checker"
        role = "checker"

        [meta]
        retired = "Nothing retired yet"
        """)
        let run = try runTob(["guide", "models"], extraEnv: env)
        XCTAssertEqual(run.status, 0, "guide models succeeds; stderr: \(run.stderr)")
        XCTAssertTrue(run.stdout.contains("Atlas-70B-oQ4e"), "the fixture's served id renders; output: \(run.stdout)")
        XCTAssertTrue(run.stdout.contains("atlas-worker"), "the fixture's template renders; output: \(run.stdout)")
        XCTAssertTrue(run.stdout.contains("worker · fixture seat"), "the fixture's seat line renders; output: \(run.stdout)")
        XCTAssertTrue(run.stdout.contains("hera-checker"), "the second fixture member renders; output: \(run.stdout)")
        XCTAssertTrue(run.stdout.contains("omlx/Hera-9B-oQ8e"), "the fixture's default seat is Pi's chat model; output: \(run.stdout)")
        XCTAssertTrue(run.stdout.contains("Nothing retired yet"), "the retired line comes from the file's [meta]; output: \(run.stdout)")
        XCTAssertFalse(
            run.stdout.contains("Ternary-Bonsai-2.5-27B-mlx-2bit"),
            "the output follows the file, not the shipped constant; output: \(run.stdout)"
        )
        XCTAssertFalse(run.stdout.contains("flint"), "no flint seat is presented as current; output: \(run.stdout)")
        XCTAssertFalse(run.stdout.contains("intern-worker"), "the retired intern-worker seat is not a current seat; output: \(run.stdout)")
    }

    // MARK: - seat examples in help

    /// `tob harness run` and `tob seat show` resolve a configured seat name
    /// (`~/.config/tob/tob.toml` `[seats.<name>]`), so their example must be a
    /// current seat name — flint-worker is a retired seat (Flint retired
    /// 2026-12-06; the guide's own retired list and the live herdr templates
    /// agree) and was never a tob.toml seat name in the first place.
    func testSeatExamplesInHelpNameACurrentSeat() throws {
        for arguments in [["harness", "run", "--help"], ["seat", "show", "--help"]] {
            let run = try runTob(arguments)
            XCTAssertEqual(run.status, 0, "\(arguments.joined(separator: " ")) succeeds; stderr: \(run.stderr)")
            XCTAssertFalse(
                run.stdout.contains("flint-worker"),
                "\(arguments.joined(separator: " ")) does not name the retired flint-worker seat; output: \(run.stdout)"
            )
            XCTAssertTrue(
                run.stdout.contains("qwen4"),
                "\(arguments.joined(separator: " ")) names a current seat as its example; output: \(run.stdout)"
            )
        }
    }


    /// Grok round 4 flagged REQ-core-18's stale worker clause ("qwen, flint,
    /// or none") while the shipped quest help names the real seat vocabulary.
    /// The spec text is shipped surface too: the REQ-core-18 worker clause
    /// must name any configured seat (never a retired one) — the same
    /// vocabulary the quest commands resolve against.
    func testQuestWorkerSpecClauseNamesConfiguredSeatsNotRetired() throws {
        let spec = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent() // TobKitTests
                .deletingLastPathComponent() // Tests
                .deletingLastPathComponent() // repo root
                .appendingPathComponent("specs/core/requirements.md"),
            encoding: .utf8
        )
        guard let clauseStart = spec.range(of: "A subquest records its worker as") else {
            return XCTFail("REQ-core-18's worker clause is present in the spec")
        }
        let clause = String(spec[clauseStart.lowerBound..<spec.index(clauseStart.lowerBound, offsetBy: 300, limitedBy: spec.endIndex)!])
        XCTAssertFalse(clause.contains("`flint`"), "the worker clause never names the retired flint seat: \(clause.prefix(160))")
        XCTAssertTrue(clause.contains("seats-config seat name"), "the worker clause names the seats-config vocabulary: \(clause.prefix(160))")
        // The clause and the shipped help must agree (corvid-agent, PR #118):
        // the clause's example seats appear in Quest's help text, and the
        // retired `qwen` roster key does not.
        let help = try String(
            contentsOf: URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .appendingPathComponent("Sources/tob/Commands/Quest.swift"),
            encoding: .utf8
        )
        XCTAssertTrue(help.contains("e.g. qwen4 | bonsai | none"), "the sub help's seat examples match the spec clause: the help must carry the same vocabulary")
        XCTAssertFalse(help.contains("e.g. qwen |"), "the help never names the retired roster key `qwen` as a seat")
    }

    // MARK: - front-door docs

    /// Grok dogfood round 2 (2026-12-08, MAJOR-1): the front-door docs carried
    /// present-tense retired-seat text — the README quickstart and the
    /// docs/OMLX.md opening seated Flint/Qwen3.8/DeepSeek-era teams while the
    /// binary rendered the loaded roster correctly. The docs are shipped
    /// surface: pin the shipped default roster (REQ-core-52) in both files —
    /// every member's served id and template — and pin that no retired seat
    /// or template is presented as current. Dated historical sections
    /// (measurement tables, the doc's own review record) may still name
    /// retired models; docs/OMLX.md's retired note is the roster's own retired
    /// list, which is required, not drift.
    func testFrontDoorDocsSeatTheCurrentTeam() throws {
        let repoRoot = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // TobKitTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // repo root
        let readme = try String(
            contentsOf: repoRoot.appendingPathComponent("README.md"), encoding: .utf8)
        let omlxDoc = try String(
            contentsOf: repoRoot.appendingPathComponent("docs/OMLX.md"), encoding: .utf8)

        for (name, text) in [("README.md", readme), ("docs/OMLX.md", omlxDoc)] {
            for member in TeamRoster.defaultTeam {
                XCTAssertTrue(
                    text.contains(member.modelID),
                    "\(name) names the served model \(member.modelID) (REQ-core-52)")
                XCTAssertTrue(
                    text.contains(member.template),
                    "\(name) names the current template \(member.template) (REQ-core-52)")
            }
            XCTAssertTrue(text.contains("team.toml"), "\(name) names team.toml as the roster file")
            // The xp.toml `[names]` sample (Leif's XP change, REQ-core-38)
            // deliberately names the legacy evidence names its alias rows pay
            // through; the alias-definition lines are exempt from the drift
            // guard, everything else stays retired-name-free.
            let aliasExempt = Set(readme.components(separatedBy: "\n")
                .filter { line in
                    // Round-1 review finding L3: exempt ONLY real alias
                    // lines — name = "current-seat-id" (an optional trailing
                    // comment is stripped first) — so a line like
                    // `flint = deepseek-worker` cannot smuggle a retired
                    // name past the guard.
                    var t = line.trimmingCharacters(in: .whitespaces)
                    if let hash = t.range(of: "  #") { t = String(t[..<hash.lowerBound]).trimmingCharacters(in: .whitespaces) }
                    // Round-2 review finding L3: pair-aware — qwen38 aliases
                    // only qwen4, flint only bonsai, so a crossed line like
                    // `flint = "qwen4"` stays checked.
                    if t.hasPrefix("qwen38 =") { return t.hasSuffix("\"qwen4\"") }
                    if t.hasPrefix("flint =") { return t.hasSuffix("\"bonsai\"") }
                    return false
                })
            let lower = text
                .components(separatedBy: "\n")
                .filter { !aliasExempt.contains($0) }
                .joined(separator: "\n")
                .lowercased()
            XCTAssertFalse(lower.contains("flint-worker"), "\(name) presents no retired flint-worker seat")
            XCTAssertFalse(lower.contains("qwen38"), "\(name) presents no retired qwen38 template")
            XCTAssertFalse(lower.contains("deepseek-worker"), "\(name) presents no retired deepseek-worker seat")
            XCTAssertFalse(lower.contains("deepseek-reviewer"), "\(name) presents no retired deepseek-reviewer seat")
        }

        // The README carries no historical sections: it names no retired model
        // at all (the retired list lives in the roster's retired line and in
        // docs/MODELS.md's history) — EXCEPT the xp.toml `[names]` sample
        // (Leif's XP change, REQ-core-38), whose alias lines deliberately name
        // the legacy evidence names their rows pay through.
        let readmeLower = readme
            .components(separatedBy: "\n")
            .filter { line in
                var t = line.trimmingCharacters(in: .whitespaces)
                if let hash = t.range(of: "  #") { t = String(t[..<hash.lowerBound]).trimmingCharacters(in: .whitespaces) }
                // Pair-aware (round-2 L3): qwen38 aliases only qwen4, flint
                // only bonsai; a crossed line stays checked. A real alias line
                // is EXEMPT: drop it from the checked text.
                if t.hasPrefix("qwen38 =") { return !t.hasSuffix("\"qwen4\"") }
                if t.hasPrefix("flint =") { return !t.hasSuffix("\"bonsai\"") }
                return true
            }
            .joined(separator: "\n")
            .lowercased()
        XCTAssertFalse(readmeLower.contains("flint"), "README names no retired Flint")
        XCTAssertFalse(readmeLower.contains("qwen3.8"), "README names no retired Qwen3.8")
        XCTAssertFalse(readmeLower.contains("deepseek"), "README names no retired DeepSeek")
    }
}
