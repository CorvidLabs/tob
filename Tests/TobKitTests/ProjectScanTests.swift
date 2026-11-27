import XCTest
@testable import tob
@testable import TobKit

final class ProjectScanTests: XCTestCase {
    private func makeTree() throws -> URL {
        let root = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tob-scan-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        // depth 4 below the root: root/a/b/c/d/exact-four (the pinned geometry)
        let deep4 = root.appendingPathComponent("a/b/c/d/exact-four", isDirectory: true)
        try FileManager.default.createDirectory(at: deep4, withIntermediateDirectories: true)
        try "swift-tools-version:6.0".write(to: deep4.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
        // depth 5: too deep to find
        let deep5 = deep4.appendingPathComponent("deep-five", isDirectory: true)
        try FileManager.default.createDirectory(at: deep5, withIntermediateDirectories: true)
        try "x".write(to: deep5.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
        // depth 1 with chough marker
        let shallow = root.appendingPathComponent("a/shallow", isDirectory: true)
        try FileManager.default.createDirectory(at: shallow, withIntermediateDirectories: true)
        try "state".write(to: shallow.appendingPathComponent(".chough"), atomically: true, encoding: .utf8)
        return root
    }

    /// REQ-core-10: the shared bounded scan finds markers at depth 4 but not 5.
    func testDepthCapFindsExactFourNotFive() throws {
        let root = try makeTree()
        defer { try? FileManager.default.removeItem(at: root) }
        let found = ProjectScan.find(root: root)
        let names = found.map { $0.url.lastPathComponent }
        XCTAssertTrue(names.contains("exact-four"), names.joined(separator: ","))
        XCTAssertFalse(names.contains("deep-five"), names.joined(separator: ","))
        XCTAssertTrue(names.contains("shallow"), names.joined(separator: ","))
    }

    /// The entry cap writes a truncation line to stderr and stops the walk.
    func testEntryCapTruncatesWithStderrLine() throws {
        let root = try makeTree()
        defer { try? FileManager.default.removeItem(at: root) }
        // Pad with 2001+ empty dirs at depth 1 before the marker dirs exist;
        // the walker counts every visited entry.
        for i in 0..<2001 {
            try FileManager.default.createDirectory(at: root.appendingPathComponent("pad-\(i)"), withIntermediateDirectories: true)
        }
        // Capture stderr via a temp file (a pipe deadlocks here: the dup2'd
        // descriptor is held by this very process, so EOF never arrives).
        let orig = dup(STDERR_FILENO)
        let capURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tob-scan-stderr-\(UUID().uuidString)")
        let capFd = open(capURL.path, O_CREAT | O_WRONLY | O_TRUNC, 0o600)
        dup2(capFd, STDERR_FILENO)
        let found = ProjectScan.find(root: root)
        dup2(orig, STDERR_FILENO)
        close(orig); close(capFd)
        let stderr = (try? String(contentsOf: capURL, encoding: .utf8)) ?? ""
        try? FileManager.default.removeItem(at: capURL)
        XCTAssertTrue(stderr.contains("scan truncated at \(ProjectScan.maxEntries) entries"), stderr)
        // The cap stops the walk; entries visited before the pad block (the
        // a/ subtree, visited first alphabetically) are still reported.
        XCTAssertTrue(found.contains { $0.url.lastPathComponent == "exact-four" })
    }

    /// The depth CAP itself is pinned, not just the skipDescendants rule: a
    /// 6-level chain with no markers until the leaf can only be found if the
    /// walker walks (not skips) levels beyond the cap — r-56c F4.
    func testDepthCapPinnedByUnmarkedChain() throws {
        let root = try makeTree()
        defer { try? FileManager.default.removeItem(at: root) }
        // L1..L6: no intermediate markers; Package.swift only at level 6.
        let leaf = root.appendingPathComponent("l1/l2/l3/l4/l5/l6", isDirectory: true)
        try FileManager.default.createDirectory(at: leaf, withIntermediateDirectories: true)
        try "x".write(to: leaf.appendingPathComponent("Package.swift"), atomically: true, encoding: .utf8)
        let found = ProjectScan.find(root: root)
        XCTAssertFalse(found.contains { $0.url.lastPathComponent == "l6" },
                       "depth cap failed — a level-6 marker surfaced: \(found.map(\.url.lastPathComponent))")
    }

    /// Custom markers are respected (status scans only .chough/.specsync).
    func testCustomMarkerSet() throws {
        let root = try makeTree()
        defer { try? FileManager.default.removeItem(at: root) }
        let found = ProjectScan.find(root: root, markers: Set([".chough"]))
        let names = found.map { $0.url.lastPathComponent }
        XCTAssertTrue(names.contains("shallow"), names.joined(separator: ","))
        XCTAssertFalse(names.contains("exact-four"), names.joined(separator: ","))
    }
}
