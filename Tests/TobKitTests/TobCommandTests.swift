import ArgumentParser
import XCTest
@testable import tob
@testable import TobKit

/// Release 0.3.1 prep: the `tob image` family no longer defaults to `generate`
/// (Leif's call, 'yes all yes', 2026-11-23) and the CLI + TobKit versions moved to
/// 0.3.1 together — the 0.3.0 finding.
final class TobCommandTests: XCTestCase {

    // MARK: - `tob image` subcommand contract

    /// Regression for the 0.3.1 prep: with the default subcommand dropped, an
    /// unknown word after `tob image` must fail the parse as a usage error and
    /// must never reach `GenerateImage`. Before the fix,
    /// `defaultSubcommand: GenerateImage.self` made `tob image statsu` silently
    /// run generate with "statsu" as the prompt.
    func testImageUnknownSubcommandFailsInsteadOfFallingThroughToGenerate() throws {
        do {
            // `tob image <unknown>` — the subparser has subcommands and no default,
            // so an unknown word must be a parse failure (unknown subcommand / usage).
            let resolved = try Image.parseAsRoot(["statsu"])
            XCTFail("`tob image statsu` must fail once the default subcommand is dropped, got \(resolved)")
        } catch {
            // The parse failed: a usage error. GenerateImage's run() is only ever
            // called after a successful parse, so it was never reached.
        }
    }

    /// The legitimate path must keep working now that the default subcommand is
    /// gone: `tob image generate <prompt>` still resolves to GenerateImage.
    func testImageGenerateSubcommandStillResolvesWhenDefaultIsDropped() throws {
        let resolved = try Image.parseAsRoot(["generate", "a cat"])
        XCTAssertTrue(resolved is GenerateImage, "got \(resolved)")
    }

    // MARK: - version agreement

    /// The CLI version literal and the TobKit version must both be 0.3.1 and
    /// must match (the 0.3.0 finding: they drifted to 0.3.0 / 0.2.0).
    func testCLIVersionLiteralAndTobKitVersionAreBothThreePointOneAndMatch() {
        XCTAssertEqual(Tob.configuration.version, "0.3.1", "the `tob --version` literal must be 0.3.1")
        XCTAssertEqual(TobKit().version, "0.3.1", "TobKit.version must be 0.3.1")
    }
}
