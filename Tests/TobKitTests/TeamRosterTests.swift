import XCTest
@testable import TobKit

/**
 The team roster config file (the approved change that moved the model-team
 roster out of product code into `team.toml` in the tob config directory):
 round-trip through the TOML writer and parser, a missing file renders the
 shipped default, a malformed row refuses loudly with a plain message (fail
 closed, like the rest of tob's config handling), an unserved model is marked
 unseated through an injected server checker, and the shipped default constant
 equals the served team (the delta's default-constant test).
 */
final class TeamRosterTests: XCTestCase {

    // MARK: - helpers

    /// A temp config directory with one `team.toml` written into it.
    private func makeConfigDir(teamToml: String? = nil) throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-team-roster-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let teamToml {
            try teamToml.write(to: dir.appendingPathComponent("team.toml"), atomically: true, encoding: .utf8)
        }
        return dir
    }

    private let fixtureRoster = TeamRoster(
        members: [
            TeamMember(
                key: "atlas", label: "Atlas-70B", modelID: "Atlas-70B-oQ4e",
                seat: "worker · fixture", template: "atlas-worker", role: "worker"),
            TeamMember(
                key: "hera", label: "Hera-9B", modelID: "Hera-9B-oQ8e",
                seat: "checker · fixture · default", template: "hera-checker", role: "checker"),
        ],
        retired: "Nothing retired yet"
    )

    // MARK: - round-trip

    /// A roster written to TOML parses back equal — including values with
    /// quotes, backslashes and the `·` seat separator (the writer escapes,
    /// the parser unescapes).
    func testRoundTripThroughTOML() throws {
        let tricky = TeamRoster(
            members: [
                TeamMember(
                    key: "quote", label: "Quote\"-7B", modelID: "Quote-7B\\oQ4e",
                    seat: "orchestrator · \"2nd\" review", template: "quote-orchestrator", role: "orchestrator"),
                TeamMember(
                    key: "mix", label: "Mix\\\"-7B", modelID: "Mix-7B-oQ4e",
                    seat: "worker", template: "mix-worker", role: "worker"),
            ],
            retired: "Flint (2026-12-06); \"deep\" review seat removed"
        )
        let parsed = try TeamRoster.parse(tricky.tomlString(), source: "team.toml")
        XCTAssertEqual(parsed, tricky)
        // The shipped default round-trips too (the onboard writer's output).
        let shipped = try TeamRoster.parse(TeamRoster.shippedDefault.tomlString(), source: "team.toml")
        XCTAssertEqual(shipped, TeamRoster.shippedDefault)
    }

    /// A loaded file follows the file, not the shipped constant: the fixture
    /// rows replace the default team, keys preserved (the dashboard indexes
    /// agents by key).
    func testLoadFollowsTheFile() throws {
        let dir = try makeConfigDir(teamToml: fixtureRoster.tomlString())
        defer { try? FileManager.default.removeItem(at: dir) }
        let roster = try TeamRoster.load(configDirectory: dir)
        XCTAssertEqual(roster, fixtureRoster)
        XCTAssertEqual(roster.members.map(\.key), ["atlas", "hera"])
    }

    // MARK: - missing file

    /// A missing file renders the shipped default team and its default
    /// retired line — never an empty roster, never a refusal.
    func testMissingFileRendersTheShippedDefault() throws {
        let dir = try makeConfigDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let roster = try TeamRoster.load(configDirectory: dir)
        XCTAssertEqual(roster.members, TeamRoster.defaultTeam)
        XCTAssertEqual(roster.retired, TeamRoster.defaultRetired)
        XCTAssertEqual(TeamRoster.loadOrShippedDefault(configDirectory: dir), TeamRoster.shippedDefault)
    }

    // MARK: - malformed refusal (fail closed)

    /// Every malformed shape refuses with a plain message naming the line and
    /// the fix — never a silent fallback to the default.
    func testMalformedRowsRefuseLoudly() throws {
        let cases: [(name: String, text: String, check: (TeamRosterError) -> Bool)] = [
            ("not a key-value line", "this is not toml\n", {
                if case .invalidLine(1, let detail) = $0 { return detail.contains("key = value") } else { return false }
            }),
            ("stray key-value", "key = \"x\"\n", {
                if case .invalidLine(1, let detail) = $0 { return detail.contains("outside") } else { return false }
            }),
            ("unknown section", "[teams]\nretired = \"x\"\n", {
                if case .invalidLine(1, let detail) = $0 { return detail.contains("\"[teams]\"") && !detail.contains("[[teams]") } else { return false }
            }),
            ("unknown array section", "[[people]]\nkey = \"x\"\n", {
                if case .invalidLine(1, _) = $0 { return true } else { return false }
            }),
            ("missing role field", """
            [[member]]
            key = "a"
            label = "A-1B"
            modelID = "A-1B-oQ4e"
            seat = "worker"
            template = "a-worker"
            """, {
                if case .missingField(1, "role") = $0 { return true } else { return false }
            }),
            ("empty required field", """
            [[member]]
            key = ""
            label = "A-1B"
            modelID = "A-1B-oQ4e"
            seat = "worker"
            template = "a-worker"
            role = "worker"
            """, {
                if case .missingField(1, "key") = $0 { return true } else { return false }
            }),
            ("unknown member field", """
            [[member]]
            key = "a"
            label = "A-1B"
            modelID = "A-1B-oQ4e"
            seat = "worker"
            template = "a-worker"
            role = "worker"
            colour = "blue"
            """, {
                if case .unknownField(8, "colour") = $0 { return true } else { return false }
            }),
            ("unknown meta field", "[meta]\nretired = \"x\"\nowner = \"me\"\n", {
                if case .unknownField(3, "owner") = $0 { return true } else { return false }
            }),
            ("duplicate member key", """
            [[member]]
            key = "a"
            label = "A-1B"
            modelID = "A-1B-oQ4e"
            seat = "worker"
            template = "a-worker"
            role = "worker"

            [[member]]
            key = "a"
            label = "A-9B"
            modelID = "A-9B-oQ4e"
            seat = "checker"
            template = "a-checker"
            role = "checker"
            """, {
                if case .duplicateKey("a", 9) = $0 { return true } else { return false }
            }),
            ("duplicate field inside one row", """
            [[member]]
            key = "a"
            key = "b"
            label = "A-1B"
            modelID = "A-1B-oQ4e"
            seat = "worker"
            template = "a-worker"
            role = "worker"
            """, {
                if case .invalidLine(3, let detail) = $0 { return detail.contains("duplicate field \"key\"") } else { return false }
            }),
            ("no members", "[meta]\nretired = \"x\"\n", {
                if case .noMembers = $0 { return true } else { return false }
            }),
        ]
        for (name, text, check) in cases {
            let dir = try makeConfigDir(teamToml: text)
            defer { try? FileManager.default.removeItem(at: dir) }
            XCTAssertThrowsError(
                try TeamRoster.load(configDirectory: dir),
                "\(name) must refuse"
            ) { error in
                guard let rosterError = error as? TeamRosterError else {
                    return XCTFail("\(name): refused with \(error), not a TeamRosterError")
                }
                XCTAssertTrue(check(rosterError), "\(name): refusal was \(rosterError.description)")
                // The plain message names the file and carries the fix.
                XCTAssertTrue(
                    rosterError.description.contains("team.toml") || rosterError.description.contains("team roster"),
                    "\(name): the refusal is not plain: \(rosterError.description)"
                )
            }
        }
    }

    /// `loadOrShippedDefault` never throws: a malformed file lands on the
    /// shipped default there (the command surfaces refuse first, through the
    /// throwing `load`).
    func testLoadOrShippedDefaultNeverThrows() throws {
        let dir = try makeConfigDir(teamToml: "garbage line\n")
        defer { try? FileManager.default.removeItem(at: dir) }
        XCTAssertEqual(TeamRoster.loadOrShippedDefault(configDirectory: dir), TeamRoster.shippedDefault)
    }

    // MARK: - unseated marking (injected checker)

    /// A row the server does not serve is marked unseated through the injected
    /// checker — never silently dropped; a fully-served roster marks nothing.
    func testUnseatedMarkingWithAnInjectedChecker() {
        let servedOnlyAtlas = fixtureRoster.unseatedKeys { $0 == "Atlas-70B-oQ4e" }
        XCTAssertEqual(servedOnlyAtlas, ["hera"], "the unserved member is marked, the served one is not")
        XCTAssertEqual(fixtureRoster.members.count, 2, "the unserved member is never dropped from the roster")
        let allServed = fixtureRoster.unseatedKeys { _ in true }
        XCTAssertTrue(allServed.isEmpty)
        let noneServed = fixtureRoster.unseatedKeys { _ in false }
        XCTAssertEqual(noneServed, ["atlas", "hera"])
    }

    // MARK: - the shipped default constant

    /// The default-constant test (the delta's replacement for the team
    /// constant test): the shipped default equals the served team — the
    /// current seats, templates and the full Ternary-Bonsai id — with no
    /// retired member.
    func testShippedDefaultIsTheServedTeam() {
        XCTAssertEqual(
            TeamRoster.defaultTeam.map(\.modelID),
            ["GLM-5.3-Flash-oQ4e-mtp", "Qwen4-35B-A3B-oQ6e-mtp", "Ternary-Bonsai-2.5-27B-mlx-2bit"]
        )
        XCTAssertEqual(TeamRoster.defaultTeam.map(\.key), ["glm", "qwen", "bonsai"])
        XCTAssertEqual(TeamRoster.defaultTeam.map(\.template), ["glm53-orchestrator", "qwen4-worker", "bonsai-worker"])
        XCTAssertEqual(TeamRoster.defaultTeam.map(\.seat), [
            "orchestrator · 2nd review",
            "general agent · reviewer · checker · default",
            "worker",
        ])
        XCTAssertFalse(
            TeamRoster.defaultTeam.map(\.modelID).contains {
                $0.lowercased().contains("flint") || $0.contains("Qwen3.8") || $0.lowercased().contains("inkling")
                    || $0.lowercased().contains("deepseek") || $0.lowercased().contains("qwen3-coder")
            },
            "the shipped default carries no retired member"
        )
        // Every default role is one the party cast knows (the canonical
        // vocabulary), so onboard-generated seats cast without refusal.
        for member in TeamRoster.defaultTeam {
            XCTAssertNotNil(PartyCasting.normalizedRole(member.role), "default role \(member.role) must be a party role")
        }
    }

    // MARK: - label prefix + scorecard tokens

    /// The family token is the label's first hyphen-separated segment, and
    /// the scorecard tokens carry each member's label and prefix.
    func testLabelPrefixAndScorecardTokens() {
        XCTAssertEqual(TeamMember(key: "k", label: "GLM-5.3-Flash", modelID: "m", seat: "s", template: "t", role: "r").labelPrefix, "GLM")
        XCTAssertEqual(TeamMember(key: "k", label: "Qwen4-35B-A3B", modelID: "m", seat: "s", template: "t", role: "r").labelPrefix, "Qwen4")
        XCTAssertEqual(TeamMember(key: "k", label: "Ternary-Bonsai-2.5-27B", modelID: "m", seat: "s", template: "t", role: "r").labelPrefix, "Ternary")
        XCTAssertEqual(TeamMember(key: "k", label: "NoHyphens", modelID: "m", seat: "s", template: "t", role: "r").labelPrefix, "NoHyphens")
        XCTAssertEqual(TeamRoster.shippedDefault.scorecardTokens, [
            "GLM-5.3-Flash", "GLM", "Qwen4-35B-A3B", "Qwen4", "Ternary-Bonsai-2.5-27B", "Ternary",
        ])
    }

    // MARK: - the guide render

    /// The guide summary renders one line per member from the roster
    /// (seat: model — template) plus the roster's retired line — pure over
    /// the roster, so the fixture pins it.
    func testOrchestraSummaryRendersFromTheRoster() {
        let summary = TobKit.orchestraSummary(for: fixtureRoster)
        XCTAssertTrue(summary.contains("orchestra (oMLX at http://127.0.0.1:8000/v1; 2 models;"))
        XCTAssertTrue(summary.contains("  worker · fixture: omlx/Atlas-70B-oQ4e — template atlas-worker"))
        XCTAssertTrue(summary.contains("  checker · fixture · default: omlx/Hera-9B-oQ8e — template hera-checker"))
        XCTAssertTrue(summary.contains("  retired: Nothing retired yet"))
        let shipped = TobKit.orchestraSummary(for: TeamRoster.shippedDefault)
        XCTAssertTrue(shipped.contains("  worker: omlx/Ternary-Bonsai-2.5-27B-mlx-2bit — template bonsai-worker"))
        XCTAssertTrue(shipped.contains("  retired: Qwen3-Coder-Next (2026-12-07); Flint (2026-12-06);"))
    }
}
