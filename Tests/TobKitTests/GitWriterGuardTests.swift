import XCTest
@testable import TobKit

/// REQ-core-56 (one writer per checkout) + REQ-core-54 socket hardening
/// (Grok audit 2026-12-07).
final class GitWriterGuardTests: XCTestCase {

    /// The unix-socket path is bounded (108 bytes); the seam tests bind under
    /// /tmp with a short name.
    private func shortSocketURL() -> URL {
        // /tmp itself is 1777. The daemon refuses a group- or world-writable
        // parent, so the socket lives in a private 0700 directory with a
        // short path (sun_path is 108 bytes).
        let dir = URL(fileURLWithPath: "/tmp/tw-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: dir.path)
        return dir.appendingPathComponent("s.sock")
    }

    private func tempRoot() -> URL {
        URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("tob-writer-guard-\(UUID().uuidString)", isDirectory: true)
    }

    /// A real git repo: the guard checks the git directory, so the test uses
    /// an actual `git init` checkout, not a fake dir.
    private func makeCheckout() throws -> URL {
        let root = tempRoot()
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let result = try Shell.run("git", arguments: ["init", "-q"], currentDirectory: root,
                                   environment: ProcessInfo.processInfo.environment, timeout: 15)
        XCTAssertEqual(result.exitCode, 0, "git init failed: \(result.standardError)")
        return root
    }

    private func holderJSON(pid: Int32, cwd: String, bootID: String? = nil) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(GitWriterGuard.Holder(pid: pid, cwd: cwd, recordedAt: Date(), bootID: bootID))
    }

    func testClaimThenSecondLiveHolderRefuses() throws {
        let checkout = try makeCheckout()
        let env = ProcessInfo.processInfo.environment

        // First writer claims.
        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: 400001)

        // A DIFFERENT live pid (this process) is refused while 400001 is held…
        // but 400001 is not a real live pid, so it must be treated as stale.
        // To simulate a LIVE second holder, write a record naming THIS pid as
        // the other writer: the guard must refuse the second claim.
        let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: env)!
        let dir = gitDir.appendingPathComponent("tob-writers", isDirectory: true)
        let me = ProcessInfo.processInfo.processIdentifier
        let holderRecord = dir.appendingPathComponent("\(me).json")
        // Remove the first claim's own record (it was written under 400001,
        // a dead pid, so the guard already pruned it) and install a live
        // foreign holder record.
        try holderJSON(pid: me, cwd: "/some/other/worktree").write(to: holderRecord)

        XCTAssertThrowsError(try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: me + 1)) { error in
            guard case GitWriterGuard.GuardError.held(let holder, let checkoutName) = error else {
                return XCTFail("expected .held, got \(error)")
            }
            XCTAssertEqual(holder.pid, me, "the refusal names the holder's pid")
            XCTAssertEqual(holder.cwd, "/some/other/worktree", "the refusal names the holder's cwd")
            XCTAssertTrue(checkoutName.hasSuffix(checkout.lastPathComponent), "the refusal names the checkout")
            XCTAssertTrue(String(describing: error).contains("own worktree"), "the refusal tells the caller the fix: \(error)")
        }
        let refused = dir.appendingPathComponent("\(me + 1).json")
        XCTAssertFalse(FileManager.default.fileExists(atPath: refused.path),
                       "a refused claim removes the record it wrote before listing holders")
    }

    func testStaleDeadPidHolderDoesNotRefuse() throws {
        let checkout = try makeCheckout()
        let env = ProcessInfo.processInfo.environment
        let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: env)!
        let dir = gitDir.appendingPathComponent("tob-writers", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // A dead pid's record (pid 1 is init — alive; use an absurd pid that
        // cannot be alive on macOS) must be pruned, not refused against.
        let deadPid = 999_999_999
        let record = dir.appendingPathComponent("\(deadPid).json")
        try holderJSON(pid: Int32(deadPid), cwd: "/old/holder").write(to: record)

        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: ProcessInfo.processInfo.processIdentifier)
        XCTAssertFalse(FileManager.default.fileExists(atPath: record.path),
                       "the dead holder's record was pruned")
    }

    /// A record from a PREVIOUS boot whose pid is now reused by a live
    /// process must not refuse (REQ-core-56: records are scoped by pid and
    /// boot id) — the boot-id mismatch prunes it (F8).
    func testPreviousBootPidReuseDoesNotRefuse() throws {
        let checkout = try makeCheckout()
        let env = ProcessInfo.processInfo.environment
        let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: env)!
        let dir = gitDir.appendingPathComponent("tob-writers", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        // A LIVE pid (this process) whose record claims a foreign boot id.
        let livePid = ProcessInfo.processInfo.processIdentifier
        let record = dir.appendingPathComponent("\(livePid).json")
        try holderJSON(pid: livePid, cwd: "/old/boot", bootID: "not-this-boot").write(to: record)

        // claim() succeeds: the previous-boot record is pruned, then this
        // process's own record (same pid, THIS boot) takes the checkout.
        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: livePid)
        let second = try GitWriterGuard.liveHolders(in: dir, selfPid: livePid)
        XCTAssertTrue(second.isEmpty, "after the prune + own-record, no foreign holder remains")
    }

    func testOwnRecordDoesNotRefuseItselfOnRetry() throws {
        let checkout = try makeCheckout()
        let env = ProcessInfo.processInfo.environment
        let me = ProcessInfo.processInfo.processIdentifier
        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: me)
        // The same pid claiming again (a retry within the same process) is fine.
        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: me)
    }

    func testReleaseRemovesTheHolderRecord() throws {
        let checkout = try makeCheckout()
        let env = ProcessInfo.processInfo.environment
        let me = ProcessInfo.processInfo.processIdentifier
        try GitWriterGuard.claim(cwd: checkout, environment: env, selfPid: me)
        GitWriterGuard.release(cwd: checkout, environment: env, selfPid: me)
        let gitDir = GitWriterGuard.gitDirectory(forCwd: checkout, environment: env)!
        let record = gitDir.appendingPathComponent("tob-writers/\(me).json", isDirectory: false)
        XCTAssertFalse(FileManager.default.fileExists(atPath: record.path))
    }

    func testClaimDegradesWhenThereIsNoGitDirectory() throws {
        let plain = tempRoot()
        try FileManager.default.createDirectory(at: plain, withIntermediateDirectories: true)
        // No git dir: the probe fails, the guard degrades (no refusal).
        try GitWriterGuard.claim(cwd: plain, environment: ProcessInfo.processInfo.environment)
    }

    // MARK: - REQ-core-54 socket hardening

    /// A chmod failure on the socket file refuses the bind (real test, F4):
    /// with the permission restrict injected to fail, start() throws the
    /// plain "restricting ... failed" error and the socket file is unlinked —
    /// no group/other-reachable socket is ever left serving.
    func testChmodFailureRefusesTheBindAndUnlinks() throws {
        let owner = DaemonRuneSessions(backend: PartyHarnessStubBackend(transcriptText: "x"), socketURL: shortSocketURL())
        owner.restrictPermissions = { _, _ in false }
        XCTAssertThrowsError(try owner.start()) { error in
            guard case DaemonRuneError.requestFailed(let message) = error else {
                return XCTFail("expected the plain chmod refusal, got \(error)")
            }
            XCTAssertTrue(message.contains("restricting the daemon rune socket"), "the refusal names the failed restrict: \(message)")
        }
        XCTAssertFalse(owner.isServing, "the bind refused: nothing is serving")
        XCTAssertFalse(FileManager.default.fileExists(atPath: owner.socketURL.path), "the socket file is unlinked, never left at the umask default")
    }

    /// A connection whose peer identity cannot be determined is closed unread
    /// (real test, F4): with the peer-identity read injected to fail, a client
    /// that connects and sends gets immediate EOF and never a response — the
    /// unverifiable peer gets no service.
    func testUnverifiablePeerIsClosedUnread() throws {
        let owner = DaemonRuneSessions(backend: PartyHarnessStubBackend(transcriptText: "secret"), socketURL: shortSocketURL())
        owner.peerIdentity = { _ in nil }
        try owner.start()
        defer { owner.stop() }

        let fd = socket(AF_UNIX, posixStreamSocketType(), 0)
        guard fd >= 0 else { return XCTFail("socket() failed") }
        defer { close(fd) }
        let addr = try DaemonRuneTransport.makeAddress(owner.socketURL.path)
        var mutableAddr = addr
        let rv = withUnsafePointer(to: &mutableAddr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sa in
                connect(fd, sa, socklen_t(MemoryLayout<sockaddr_un>.size))
            }
        }
        XCTAssertEqual(rv, 0, "the connect succeeds at the transport level")
        // The unverifiable peer is closed unread: a read returns 0 (EOF) or
        // -1 (ECONNRESET) immediately — never the transcript bytes.
        var byte: UInt8 = 0
        let n = read(fd, &byte, 1)
        XCTAssertLessThanOrEqual(n, 0, "an unverifiable peer must be closed unread — got \(n) byte(s), which would be service")
    }
}
