import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob
@testable import TobKit

/// q-19 / TOB-19 (REQ-core-cli-update-1): the self-update seam. A localhost
/// fake release server (the RawHTTPTests fixture pattern — a real TCP socket
/// on an ephemeral loopback port, no mocks) answers the release JSON, the
/// release asset and its published SHA-256, so the happy path, the checksum
/// refusal, the offline refusal and the daily-stamp hint logic are all pinned
/// against real sockets and real files.
final class SelfUpdateTests: XCTestCase {

    // MARK: - Fixtures

    /// A one-host fake release server: routes a request path to a canned
    /// status+body, logs every request path it saw, and stops when told.
    private final class FakeReleaseServer: @unchecked Sendable {
        let port: UInt16
        private let listenFD: Int32
        private let lock = NSLock()
        private var requestPaths: [String] = []
        private var running = true
        private let routes: [String: (status: Int, body: Data)]

        init(routes: [String: (status: Int, body: Data)]) throws {
            self.routes = routes
            let fd = socket(AF_INET, Int32(posixStreamSocketType()), 0)
            precondition(fd >= 0, "fake release server socket")
            var addr = sockaddr_in()
            addr.sin_family = sa_family_t(AF_INET)
            addr.sin_addr = in_addr(s_addr: INADDR_LOOPBACK.bigEndian)
            addr.sin_port = 0
            let bindResult = withUnsafePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    posixBind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
            precondition(bindResult == 0, "fake release server bind")
            var addrLen = socklen_t(MemoryLayout<sockaddr_in>.size)
            precondition(getsockname(fd, withUnsafeMutablePointer(to: &addr) {
                $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { $0 }
            }, &addrLen) == 0, "fake release server getsockname")
            self.port = UInt16(bigEndian: addr.sin_port)
            self.listenFD = fd
            precondition(posixListen(fd, 8) == 0, "fake release server listen")

            let server = self
            let thread = Thread {
                while server.shouldRun() {
                    var pollFD = pollfd(fd: fd, events: Int16(POLLIN), revents: 0)
                    let ready = poll(&pollFD, 1, 100)
                    if ready <= 0 { continue }
                    let client = accept(fd, nil, nil)
                    if client < 0 { continue }
                    server.handle(client: client)
                    close(client)
                }
                close(fd)
            }
            thread.start()
        }

        private func shouldRun() -> Bool {
            lock.lock(); defer { lock.unlock() }
            return running
        }

        private func handle(client: Int32) {
            var request = [UInt8]()
            var buf = [UInt8](repeating: 0, count: 4096)
            while true {
                let n = recv(client, &buf, buf.count, 0)
                if n <= 0 { return }
                request.append(contentsOf: buf[0..<n])
                if Self.containsHeadTerminator(request) { break }
            }
            let head = String(decoding: request, as: UTF8.self)
            let path = head.components(separatedBy: "\r\n").first?
                .split(separator: " ").dropFirst().first.map(String.init) ?? ""
            lock.lock()
            requestPaths.append(path)
            lock.unlock()
            let route = routes[path] ?? (404, Data())
            var response = Data("HTTP/1.1 \(route.status) \(route.status == 200 ? "OK" : "Not Found")\r\ncontent-length: \(route.body.count)\r\nconnection: close\r\n\r\n".utf8)
            response.append(route.body)
            while !response.isEmpty {
                let w = response.withUnsafeBytes { raw in
                    send(client, raw.baseAddress, raw.count, Int32(MSG_NOSIGNAL))
                }
                if w <= 0 { return }
                response = response.dropFirst(w)
            }
        }

        private static func containsHeadTerminator(_ bytes: [UInt8]) -> Bool {
            guard bytes.count >= 4 else { return false }
            for i in 0...(bytes.count - 4) where bytes[i] == 13 && bytes[i+1] == 10 && bytes[i+2] == 13 && bytes[i+3] == 10 {
                return true
            }
            return false
        }

        func requests() -> [String] {
            lock.lock(); defer { lock.unlock() }
            return requestPaths
        }

        func stop() {
            lock.lock(); running = false; lock.unlock()
        }
    }

    /// A dead loopback port (bind then close), for the offline pins.
    private func deadPort() -> UInt16 {
        #if canImport(Darwin)
        let fd = socket(AF_INET, Int32(posixStreamSocketType()), 0)
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_addr = in_addr(s_addr: INADDR_LOOPBACK.bigEndian)
        addr.sin_port = 0
        _ = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                posixBind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        var addrLen = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = getsockname(fd, withUnsafeMutablePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { $0 }
        }, &addrLen)
        let port = UInt16(bigEndian: addr.sin_port)
        close(fd)
        return port
        #else
        return 1
        #endif
    }

    /// A real tar.gz whose single member is `tob` with the given bytes —
    /// the release asset shape scripts/install.sh expects. Every fixture
    /// binary carries a thin MH_MAGIC_64 arm64 header (magic + CPU_TYPE_ARM64
    /// little-endian): the staged payload must be a Mach-O image for THIS
    /// machine's architecture, not arbitrary bytes (review B1 + round-3 arch
    /// guard).
    private static let machOPrefix = Data([0xCF, 0xFA, 0xED, 0xFE, 0x0C, 0x00, 0x00, 0x01])

    private func makeAssetTarGz(tobContent: Data, prefix: Data? = nil) throws -> Data {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-selfupdate-asset-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let binary = dir.appendingPathComponent("tob")
        try ((prefix ?? Self.machOPrefix) + tobContent).write(to: binary)
        let out = dir.appendingPathComponent("asset.tar.gz")
        let tar = try Shell.run("/usr/bin/tar", arguments: ["-czf", out.path, "-C", dir.path, "tob"])
        XCTAssertEqual(tar.exitCode, 0, "fixture tar must succeed: \(tar.standardError)")
        return try Data(contentsOf: out)
    }

    /// A mis-packaged asset whose `tob` member is a DIRECTORY (a `tob/`
    /// prefix in the packaging step) — review B1's bricking shape.
    private func makeAssetTarGzWithDirectoryMember() throws -> Data {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-selfupdate-assetdir-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(
            at: dir.appendingPathComponent("tob", isDirectory: true), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data("inner".utf8).write(to: dir.appendingPathComponent("tob/inner.txt"))
        let out = dir.appendingPathComponent("asset.tar.gz")
        let tar = try Shell.run("/usr/bin/tar", arguments: ["-czf", out.path, "-C", dir.path, "tob"])
        XCTAssertEqual(tar.exitCode, 0, "fixture tar must succeed: \(tar.standardError)")
        return try Data(contentsOf: out)
    }

    /// A mis-packaged asset whose `tob` member is a SYMLINK — review B1's
    /// other bricking shape (`fileExists` follows links).
    private func makeAssetTarGzWithSymlinkMember() throws -> Data {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-selfupdate-assetsym-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data("target".utf8).write(to: dir.appendingPathComponent("target"))
        let link = try Shell.run("/bin/ln", arguments: ["-s", "target", dir.appendingPathComponent("tob").path])
        XCTAssertEqual(link.exitCode, 0, "fixture symlink must succeed: \(link.standardError)")
        let out = dir.appendingPathComponent("asset.tar.gz")
        let tar = try Shell.run("/usr/bin/tar", arguments: ["-czf", out.path, "-C", dir.path, "tob"])
        XCTAssertEqual(tar.exitCode, 0, "fixture tar must succeed: \(tar.standardError)")
        return try Data(contentsOf: out)
    }

    /// The SHA-256 of a file, computed by python3's hashlib — an independent
    /// implementation, so the fixture checksum is not the code under test's
    /// own output.
    private func sha256OfFile(_ url: URL) throws -> String {
        let script = "import hashlib,sys;print(hashlib.sha256(open(sys.argv[1],'rb').read()).hexdigest(),end='')"
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/env")
        process.arguments = ["python3", "-c", script, url.path]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        try process.run()
        process.waitUntilExit()
        XCTAssertEqual(process.terminationStatus, 0, "sha256 fixture must compute")
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(decoding: data, as: UTF8.self)
    }

    /// A call-counting box for the injectable fetch closure.
    private final class FetchCounter: @unchecked Sendable {
        private let lock = NSLock()
        private var count = 0
        func bump() { lock.lock(); count += 1; lock.unlock() }
        func value() -> Int { lock.lock(); defer { lock.unlock() }; return count }
    }

    private func tempDir(_ label: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-selfupdate-\(label)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    /// Run `body` with stdout and stderr redirected into pipes; return what
    /// each stream printed plus any error it threw (the TobCommandTests
    /// captureBothStreams pattern, local to this file).
    private struct StreamCapture {
        var stdout = ""
        var stderr = ""
        var error: Error?
    }

    private func captureBothStreams(_ body: () async throws -> Void) async -> StreamCapture {
        var outPipe = [Int32](arrayLiteral: -1, -1)
        var errPipe = [Int32](arrayLiteral: -1, -1)
        precondition(pipe(&outPipe) == 0 && pipe(&errPipe) == 0, "capture pipes")
        flushStandardOut()
        flushStandardError()
        let savedOut = dup(STDOUT_FILENO)
        let savedErr = dup(STDERR_FILENO)
        precondition(savedOut >= 0 && savedErr >= 0, "saved fds")
        defer {
            dup2(savedOut, STDOUT_FILENO)
            dup2(savedErr, STDERR_FILENO)
            close(savedOut); close(savedErr)
            close(outPipe[1]); close(outPipe[0])
            close(errPipe[1]); close(errPipe[0])
        }
        precondition(dup2(outPipe[1], STDOUT_FILENO) >= 0 && dup2(errPipe[1], STDERR_FILENO) >= 0, "redirect")
        var capture = StreamCapture()
        do {
            try await body()
        } catch {
            capture.error = error
        }
        flushStandardOut()
        flushStandardError()
        dup2(savedOut, STDOUT_FILENO)
        dup2(savedErr, STDERR_FILENO)
        close(outPipe[1]); close(errPipe[1])
        capture.stdout = String(decoding: FileHandle(fileDescriptor: outPipe[0], closeOnDealloc: false).readDataToEndOfFile(), as: UTF8.self)
        capture.stderr = String(decoding: FileHandle(fileDescriptor: errPipe[0], closeOnDealloc: false).readDataToEndOfFile(), as: UTF8.self)
        return capture
    }

    // MARK: - Happy path: fetch, download, verify, atomic install

    /// AC1: the whole flow against the fake server — latest release fetched,
    /// asset downloaded, SHA-256 verified, binary installed into the local bin
    /// directory with mode 755. Exactly three requests (release, asset,
    /// checksum): no silent retries.
    func testUpdateHappyPathFetchesVerifiesAndInstallsAtomically() async throws {
        let payload = Data("new-binary-bytes".utf8)
        let asset = try makeAssetTarGz(tobContent: payload)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        // M1: the asset is served from the TAG-PINNED channel — the latest
        // channel is not routed, so a latest-channel download 404s.
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        let result = try await SelfUpdate.runUpdate(config: config)

        XCTAssertEqual(result.version, "9.9.9", "the installed release is the fetched tag")
        let installed = installDir.appendingPathComponent("tob")
        XCTAssertTrue(FileManager.default.fileExists(atPath: installed.path), "the binary must be installed at \(installed.path)")
        XCTAssertEqual(try Data(contentsOf: installed), Self.machOPrefix + payload, "the installed binary is the verified asset's tob")
        let attrs = try FileManager.default.attributesOfItem(atPath: installed.path)
        XCTAssertEqual(attrs[.posixPermissions] as? Int, 0o755, "the install must be mode 755 (install.sh parity)")
        // No staging leftovers: the atomic replace left nothing behind.
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: installDir.path)
        XCTAssertEqual(leftovers, ["tob"], "only the installed binary remains, got \(leftovers)")
        // Exactly the three expected requests — no retries, nothing else — and
        // the asset came from the tag-pinned channel (M1: the bytes installed
        // are the bytes of the tag the command reports).
        XCTAssertEqual(server.requests(), [
            "/repos/CorvidLabs/tob/releases/latest",
            "/download/v9.9.9/\(assetName)",
            "/download/v9.9.9/\(assetName).sha256",
        ], "the flow must make exactly one bounded call per artifact, tag-pinned")
    }

    /// B1: a bad release is survivable — the outgoing binary is kept as
    /// `tob.prev` next to the install, with its original bytes.
    func testOutgoingBinaryIsKeptAsPrev() async throws {
        let payload = Data("new-binary-bytes".utf8)
        let asset = try makeAssetTarGz(tobContent: payload)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        try Data("previous-binary-bytes".utf8).write(to: installDir.appendingPathComponent("tob"))
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        _ = try await SelfUpdate.runUpdate(config: config)

        XCTAssertEqual(
            try Data(contentsOf: installDir.appendingPathComponent("tob.prev")),
            Data("previous-binary-bytes".utf8),
            "the outgoing binary must survive as tob.prev")
        XCTAssertEqual(
            try Data(contentsOf: installDir.appendingPathComponent("tob")),
            Self.machOPrefix + payload)
    }

    // MARK: - Checksum mismatch refuses

    /// A published checksum that does not match the downloaded asset refuses
    /// the install and leaves the old binary exactly as it was.
    func testChecksumMismatchRefusesAndLeavesTheOldBinaryInPlace() async throws {
        let asset = try makeAssetTarGz(tobContent: Data("trojan-bytes".utf8))
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let wrongChecksum = String(repeating: "ab", count: 32)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(wrongChecksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a checksum mismatch must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .checksumMismatch(let expected, let actual) = error else {
                return XCTFail("expected .checksumMismatch, got \(error)")
            }
            XCTAssertEqual(expected, wrongChecksum)
            XCTAssertEqual(actual.count, 64, "the actual digest is a SHA-256 hex string")
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
        let entries = try FileManager.default.contentsOfDirectory(atPath: installDir.path)
        XCTAssertEqual(entries, ["tob"], "a refused install leaves no staging files, got \(entries)")
    }

    // MARK: - B1: the staged member must be a regular Mach-O file

    /// A mis-packaged asset whose `tob` member is a directory must refuse
    /// with `.install` and leave the old binary's bytes untouched — the old
    /// code renamed the directory over the working binary (review B1).
    func testDirectoryMemberRefusesAndLeavesTheOldBinaryInPlace() async throws {
        let asset = try makeAssetTarGzWithDirectoryMember()
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a directory member must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .install = error else {
                return XCTFail("expected .install, got \(error)")
            }
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
        let entries = try FileManager.default.contentsOfDirectory(atPath: installDir.path)
        XCTAssertEqual(entries, ["tob"], "a refused install leaves no staging or .prev files, got \(entries)")
    }

    /// A mis-packaged asset whose `tob` member is a symlink must refuse too
    /// (`fileExists` follows links; the regular-file check must not).
    func testSymlinkMemberRefusesAndLeavesTheOldBinaryInPlace() async throws {
        let asset = try makeAssetTarGzWithSymlinkMember()
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a symlink member must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .install = error else {
                return XCTFail("expected .install, got \(error)")
            }
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
    }

    /// A verified asset whose `tob` member is not a Mach-O image (the
    /// "wrong artifact" class — a text file, a script, a data file) must
    /// refuse: the published checksum proves the bytes, not that they are a
    /// binary this machine can run.
    func testNonMachOPayloadRefuses() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-selfupdate-assettext-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data("#!/bin/sh\necho not a binary\n".utf8).write(to: dir.appendingPathComponent("tob"))
        let out = dir.appendingPathComponent("asset.tar.gz")
        let tar = try Shell.run("/usr/bin/tar", arguments: ["-czf", out.path, "-C", dir.path, "tob"])
        XCTAssertEqual(tar.exitCode, 0)
        let asset = try Data(contentsOf: out)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a non-Mach-O payload must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .install = error else {
                return XCTFail("expected .install, got \(error)")
            }
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
    }

    /// A thin Mach-O whose CPU type is NOT arm64 (x86_64) must refuse: the
    /// magic check alone passes it, but the asset name is aarch64-only and
    /// the machine cannot run it (round-3 arch guard). Recoverable via
    /// tob.prev, but a plain refusal beats a broken install.
    func testWrongArchThinMachORefuses() async throws {
        let x86Prefix = Data([0xCF, 0xFA, 0xED, 0xFE, 0x07, 0x00, 0x00, 0x01]) // MH_MAGIC_64 + CPU_TYPE_X86_64
        let asset = try makeAssetTarGz(tobContent: Data("x86-bytes".utf8), prefix: x86Prefix)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a wrong-arch Mach-O must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .install(let detail) = error else {
                return XCTFail("expected .install, got \(error)")
            }
            XCTAssertTrue(detail.contains("arm64"), "the refusal names the architecture, got: \(detail)")
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
    }

    /// A fat (universal) binary carries every architecture — the arch guard
    /// skips it; it installs like any other verified asset.
    func testFatBinaryMagicInstallsWithoutArchCheck() async throws {
        let fatPrefix = Data([0xCA, 0xFE, 0xBA, 0xBE]) // FAT_MAGIC, big-endian
        let payload = Data("fat-binary-bytes".utf8)
        let asset = try makeAssetTarGz(tobContent: payload, prefix: fatPrefix)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        let result = try await SelfUpdate.runUpdate(config: config)

        XCTAssertEqual(result.version, "9.9.9")
        XCTAssertEqual(
            try Data(contentsOf: installDir.appendingPathComponent("tob")),
            fatPrefix + payload,
            "the fat image installs with its original bytes")
    }

    /// Every failure speaks (the every-failure-speaks rule): when the
    /// outgoing binary cannot be kept as tob.prev — here a stale tob.prev
    /// directory blocks the copy — the failure is a plain `.install`, and the
    /// old binary's bytes are untouched.
    func testPrevCopyFailureRefusesWithPlainMessage() async throws {
        let asset = try makeAssetTarGz(tobContent: Data("new-binary-bytes".utf8))
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("old-binary-bytes".utf8).write(to: installed)
        // A read-only install directory: the retention copy of the outgoing
        // binary cannot be written, so the failure must be a plain .install.
        // (A stale tob.prev DIRECTORY is not a failure — removeItem is
        // recursive and clears it; this fixture proves the mapped refusal.)
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: installDir.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installDir.path)
        }
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("a failed tob.prev retention must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .install(let detail) = error else {
                return XCTFail("expected .install, got \(error)")
            }
            XCTAssertTrue(detail.contains("tob.prev"), "the refusal names what failed, got: \(detail)")
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("old-binary-bytes".utf8), "the old binary must be untouched after a refusal")
    }

    /// The staging copy and the mode fix are mapped too: when the install
    /// directory cannot be written, the failure is a plain `.install` — never
    /// a raw escaping Cocoa error (the every-failure-speaks rule).
    func testStagingCopyFailureRefusesWithPlainMessage() async throws {
        let asset = try makeAssetTarGz(tobContent: Data("new-binary-bytes".utf8))
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        // No existing tob (the retention copy is skipped); the directory is
        // read-only, so staging the new binary fails.
        try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: installDir.path)
        defer {
            try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: installDir.path)
        }
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("an unwritable install directory must refuse")
        } catch let error as SelfUpdateError {
            guard case .install = error else {
                return XCTFail("expected a plain .install, got a raw escaping error: \(error)")
            }
        }
    }

    /// A bad TOB_UPDATE_API_BASE must not SILENTLY disable the passive hint:
    /// the seam-config error surfaces as one stderr line (stdout stays clean)
    /// and no hint is rendered (round-3 minor).
    func testBadSeamSurfacesPassiveHintNote() async throws {
        let dir = try tempDir("badseamenv")
        let environment = [
            "TOB_CONFIG_HOME": dir.path,
            "TOB_UPDATE_API_BASE": "https://evil.example",
        ]
        let today = SelfUpdate.utcDayString(Date())

        let capture = await captureBothStreams {
            await UpdateHintSurface.emit(environment: environment, today: today)
        }

        XCTAssertNil(capture.error, "a bad seam never throws out of the hint path")
        XCTAssertEqual(capture.stdout, "", "the note never pollutes stdout")
        XCTAssertTrue(capture.stderr.contains("update hint"), "the note says the hint is off, got: \(capture.stderr)")
        XCTAssertTrue(capture.stderr.contains("loopback"), "the note names the seam rule, got: \(capture.stderr)")
        XCTAssertFalse(
            FileManager.default.fileExists(atPath: SelfUpdate.stampURL(configHome: dir).path),
            "a refused config makes no check and writes no stamp")
    }

    // MARK: - M2: the downgrade guard

    /// An update must be strictly newer: an older (or equal) release refuses
    /// with a plain message naming both versions, and the old binary stays.
    func testDowngradeRefusesWithPlainMessage() async throws {
        let asset = try makeAssetTarGz(tobContent: Data("older-bytes".utf8))
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v0.1.0\"}".utf8)),
            "/download/v0.1.0/\(assetName)": (200, asset),
            "/download/v0.1.0/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let installed = installDir.appendingPathComponent("tob")
        try Data("current-binary-bytes".utf8).write(to: installed)
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "9.9.9",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("an older release must refuse the install")
        } catch let error as SelfUpdateError {
            guard case .notNewer(let detail) = error else {
                return XCTFail("expected .notNewer, got \(error)")
            }
            XCTAssertTrue(detail.contains("9.9.9"), "the refusal names the running version, got: \(detail)")
            XCTAssertTrue(detail.contains("0.1.0"), "the refusal names the latest release, got: \(detail)")
        }
        XCTAssertEqual(try Data(contentsOf: installed), Data("current-binary-bytes".utf8), "the old binary must be untouched after a refusal")
    }

    /// `--force` is the one way past the guard: an intentional downgrade
    /// installs (the bytes verified, the report honest about the version).
    func testForceInstallsAnIntentionalDowngrade() async throws {
        let payload = Data("older-bytes".utf8)
        let asset = try makeAssetTarGz(tobContent: payload)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v0.1.0\"}".utf8)),
            "/download/v0.1.0/\(assetName)": (200, asset),
            "/download/v0.1.0/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(server.port)")!,
            installDir: installDir,
            timeout: 10,
            currentVersion: "9.9.9",
            skipPlatformGuard: true)

        let result = try await SelfUpdate.runUpdate(config: config, force: true)

        XCTAssertEqual(result.version, "0.1.0", "the forced install reports the version it installed")
        XCTAssertEqual(try Data(contentsOf: installDir.appendingPathComponent("tob")), Self.machOPrefix + payload)
    }

    // MARK: - Offline: non-zero, plain message, names the failure

    /// AC2: an unreachable server is a plain network failure naming the host —
    /// never a hang, never a retry loop, never oMLX.
    func testOfflineUpdateThrowsPlainNetworkFailureNamingTheHost() async throws {
        let port = deadPort()
        let installDir = try tempDir("bindir")
        let config = SelfUpdateConfig(
            repo: "CorvidLabs/tob",
            apiBaseURL: URL(string: "http://127.0.0.1:\(port)")!,
            downloadBaseURL: URL(string: "http://127.0.0.1:\(port)")!,
            installDir: installDir,
            timeout: 3,
            currentVersion: "0.6.0",
            skipPlatformGuard: true)

        do {
            _ = try await SelfUpdate.runUpdate(config: config)
            XCTFail("an unreachable server must throw")
        } catch let error as SelfUpdateError {
            guard case .network(let detail) = error else {
                return XCTFail("expected .network, got \(error)")
            }
            XCTAssertTrue(detail.contains("127.0.0.1"), "the message must name the failing host, got: \(detail)")
            XCTAssertTrue(error.description.lowercased().contains("network"), "the description must say it is a network failure, got: \(error.description)")
        }
        XCTAssertTrue(FileManager.default.fileExists(atPath: installDir.appendingPathComponent("tob").path) == false, "nothing is installed on a network failure")
    }

    /// The command surface: `tob update` against a dead server exits non-zero
    /// with a plain message naming the failure on stderr, and prints nothing
    /// on stdout.
    func testUpdateCommandExitsNonZeroWithPlainMessageWhenOffline() async throws {
        let port = deadPort()
        let installDir = try tempDir("bindir")
        setenv("TOB_UPDATE_API_BASE", "http://127.0.0.1:\(port)", 1)
        setenv("TOB_INSTALL_DIR", installDir.path, 1)
        defer {
            setenv("TOB_UPDATE_API_BASE", "", 1)
            setenv("TOB_INSTALL_DIR", "", 1)
        }
        var command = try UpdateCommand.parse([])
        let capture = await captureBothStreams { try await command.run() }
        guard let error = capture.error else {
            return XCTFail("`tob update` against a dead server must exit non-zero")
        }
        guard let exit = error as? ExitCode else {
            return XCTFail("the offline update must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exit.rawValue, 1, "the offline update exits 1")
        XCTAssertEqual(capture.stdout, "", "stdout stays clean on failure")
        XCTAssertTrue(capture.stderr.contains("tob update"), "the stderr message names the command, got: \(capture.stderr)")
        XCTAssertTrue(capture.stderr.contains("127.0.0.1"), "the stderr message names the failing host, got: \(capture.stderr)")
    }

    /// The command surface on the happy path: the fake server through the
    /// command's own environment resolution, printing the installed version.
    func testUpdateCommandHappyPathInstallsAndReportsTheVersion() async throws {
        let payload = Data("command-binary".utf8)
        let asset = try makeAssetTarGz(tobContent: payload)
        let assetName = "tob-aarch64-apple-darwin.tar.gz"
        let assetFile = try tempDir("assetfile").appendingPathComponent(assetName)
        try asset.write(to: assetFile)
        let checksum = try sha256OfFile(assetFile)
        let server = try FakeReleaseServer(routes: [
            "/repos/CorvidLabs/tob/releases/latest": (200, Data("{\"tag_name\":\"v9.9.9\"}".utf8)),
            "/download/v9.9.9/\(assetName)": (200, asset),
            "/download/v9.9.9/\(assetName).sha256": (200, Data("\(checksum)  \(assetName)\n".utf8)),
        ])
        defer { server.stop() }
        let installDir = try tempDir("bindir")
        setenv("TOB_UPDATE_API_BASE", "http://127.0.0.1:\(server.port)", 1)
        setenv("TOB_INSTALL_DIR", installDir.path, 1)
        defer {
            setenv("TOB_UPDATE_API_BASE", "", 1)
            setenv("TOB_INSTALL_DIR", "", 1)
        }
        var command = try UpdateCommand.parse([])
        let capture = await captureBothStreams { try await command.run() }
        XCTAssertNil(capture.error, "the happy path must not throw, got \(String(describing: capture.error))")
        XCTAssertTrue(capture.stdout.contains("Installed tob 9.9.9"), "the command reports the installed version, got: \(capture.stdout)")
        XCTAssertTrue(capture.stdout.contains(installDir.path), "the command names the install directory, got: \(capture.stdout)")
        // M4: the test seam says so, loudly, on stderr — one line, and stdout
        // stays clean for scripts.
        XCTAssertTrue(capture.stderr.contains("test override active"), "the seam must announce itself on stderr, got: \(capture.stderr)")
        XCTAssertTrue(capture.stderr.contains("http://127.0.0.1:\(server.port)"), "the announcement names the source, got: \(capture.stderr)")
        XCTAssertEqual(try Data(contentsOf: installDir.appendingPathComponent("tob")), Self.machOPrefix + payload)
    }

    /// M4: the localhost test seam refuses non-loopback bases — a stale dev
    /// or CI export can never silently install from a fake channel.
    func testTestSeamRefusesNonLoopbackBase() throws {
        XCTAssertThrowsError(
            try SelfUpdateConfig.make(environment: ["TOB_UPDATE_API_BASE": "https://evil.example"]) ) { error in
            guard case SelfUpdateError.config(let detail) = error else {
                return XCTFail("expected .config, got \(error)")
            }
            XCTAssertTrue(detail.contains("loopback"), "the refusal says the seam is loopback-only, got: \(detail)")
        }
        XCTAssertThrowsError(
            try SelfUpdateConfig.make(environment: ["TOB_UPDATE_API_BASE": "http://192.168.1.10:8080"]) ) { error in
            guard case SelfUpdateError.config = error else {
                return XCTFail("expected .config for a non-loopback LAN address, got \(error)")
            }
        }
        // Loopback stays available for the tests.
        XCTAssertNoThrow(try SelfUpdateConfig.make(environment: ["TOB_UPDATE_API_BASE": "http://127.0.0.1:8080"]))
        XCTAssertNoThrow(try SelfUpdateConfig.make(environment: ["TOB_UPDATE_API_BASE": "http://localhost:8080"]))
    }

    // MARK: - Platform guard (install.sh parity)

    func testPlatformGuardMirrorsInstallSh() throws {
        XCTAssertNoThrow(try SelfUpdate.platformGuard(repo: "CorvidLabs/tob", system: "Darwin", machine: "arm64"))
        XCTAssertThrowsError(try SelfUpdate.platformGuard(repo: "CorvidLabs/tob", system: "Darwin", machine: "x86_64")) { error in
            guard case SelfUpdateError.unsupportedPlatform(let message) = error else {
                return XCTFail("expected .unsupportedPlatform, got \(error)")
            }
            XCTAssertTrue(message.contains("Apple Silicon macOS only"), "the Intel Mac message mirrors install.sh, got: \(message)")
            XCTAssertTrue(message.contains("build from source"), "the message points at the source build, got: \(message)")
        }
        XCTAssertThrowsError(try SelfUpdate.platformGuard(repo: "CorvidLabs/tob", system: "Linux", machine: "x86_64")) { error in
            guard case SelfUpdateError.unsupportedPlatform(let message) = error else {
                return XCTFail("expected .unsupportedPlatform, got \(error)")
            }
            XCTAssertTrue(message.contains("build from source"), "the Linux message points at the source build, got: \(message)")
        }
    }

    // MARK: - Daily-stamp hint logic

    /// A fresh stamp (today's day) means NO network call at all.
    func testFreshStampMeansNoNetworkCall() async throws {
        let dir = try tempDir("stamp")
        let stampURL = SelfUpdate.stampURL(configHome: dir)
        try SelfUpdate.writeStamp(UpdateStamp(day: SelfUpdate.utcDayString(Date()), latest: "9.9.9"), to: stampURL)
        let counter = FetchCounter()
        let outcome = await SelfUpdate.passiveCheck(
            stampURL: stampURL,
            today: SelfUpdate.utcDayString(Date()),
            currentVersion: "0.6.0") {
            counter.bump()
            return SelfUpdateRelease(tag: "v9.9.9")
        }
        XCTAssertEqual(outcome, .noCall, "a fresh stamp must short-circuit before any network")
        XCTAssertEqual(counter.value(), 0, "a fresh stamp must not call the network at all")
    }

    /// A stale stamp means exactly one bounded call, and the stamp is refreshed
    /// with the fetched release.
    func testStaleStampMeansExactlyOneBoundedCallAndRefreshesTheStamp() async throws {
        let dir = try tempDir("stamp")
        let stampURL = SelfUpdate.stampURL(configHome: dir)
        try SelfUpdate.writeStamp(UpdateStamp(day: "2020-01-01", latest: "0.1.0"), to: stampURL)
        let counter = FetchCounter()
        let today = SelfUpdate.utcDayString(Date())
        let outcome = await SelfUpdate.passiveCheck(
            stampURL: stampURL, today: today, currentVersion: "0.6.0") {
            counter.bump()
            return SelfUpdateRelease(tag: "v9.9.9")
        }
        XCTAssertEqual(outcome, .newer("9.9.9"), "a newer release must be reported")
        XCTAssertEqual(counter.value(), 1, "a stale stamp means exactly one bounded call")
        let stamp = SelfUpdate.readStamp(at: stampURL)
        XCTAssertEqual(stamp, UpdateStamp(day: today, latest: "9.9.9"), "the stamp must carry today and the fetched release")
    }

    /// A newer release found renders the hint; the current release is silent.
    func testNewerReleaseRendersTheHintAndCurrentReleaseIsSilent() async throws {
        let dir = try tempDir("stamp")
        let today = SelfUpdate.utcDayString(Date())
        let newer = await SelfUpdate.passiveCheck(
            stampURL: SelfUpdate.stampURL(configHome: dir), today: today, currentVersion: "0.6.0") {
            SelfUpdateRelease(tag: "v0.7.0")
        }
        XCTAssertEqual(newer, .newer("0.7.0"))
        let hint = SelfUpdate.hintLine(latest: "0.7.0")
        XCTAssertTrue(hint.contains("0.7.0"), "the hint names the newer release, got: \(hint)")
        XCTAssertTrue(hint.contains("tob update"), "the hint names the update command, got: \(hint)")

        let currentDir = try tempDir("stamp")
        let current = await SelfUpdate.passiveCheck(
            stampURL: SelfUpdate.stampURL(configHome: currentDir), today: today, currentVersion: "0.7.0") {
            SelfUpdateRelease(tag: "v0.7.0")
        }
        XCTAssertEqual(current, .upToDate("0.7.0"), "the current release is silent (no hint)")
    }

    /// Offline means silent: the check swallows the failure, renders nothing,
    /// and keeps the stamp stale (a failed check is not a checked day).
    func testOfflinePassiveCheckIsSilentAndKeepsTheStampStale() async throws {
        let dir = try tempDir("stamp")
        let stampURL = SelfUpdate.stampURL(configHome: dir)
        let outcome = await SelfUpdate.passiveCheck(
            stampURL: stampURL, today: SelfUpdate.utcDayString(Date()), currentVersion: "0.6.0") {
            throw SelfUpdateError.network("cannot reach api.github.com")
        }
        XCTAssertEqual(outcome, .offline, "an offline check is silent")
        XCTAssertNil(SelfUpdate.readStamp(at: stampURL), "a failed check must not write a stamp")
    }

    /// Old input stays honest: a malformed or missing stamp file is treated as
    /// stale (one bounded call), never as fresh and never as a crash.
    func testMalformedOrMissingStampIsTreatedAsStale() async throws {
        let dir = try tempDir("stamp")
        let stampURL = SelfUpdate.stampURL(configHome: dir)
        try Data("this is not json".utf8).write(to: stampURL)
        let counter = FetchCounter()
        let outcome = await SelfUpdate.passiveCheck(
            stampURL: stampURL, today: SelfUpdate.utcDayString(Date()), currentVersion: "0.6.0") {
            counter.bump()
            return SelfUpdateRelease(tag: "v0.7.0")
        }
        XCTAssertEqual(outcome, .newer("0.7.0"), "a malformed stamp must not be trusted as fresh")
        XCTAssertEqual(counter.value(), 1, "a malformed stamp means one bounded call")

        let missingDir = try tempDir("stamp")
        let missingCounter = FetchCounter()
        let missing = await SelfUpdate.passiveCheck(
            stampURL: SelfUpdate.stampURL(configHome: missingDir), today: SelfUpdate.utcDayString(Date()), currentVersion: "0.6.0") {
            missingCounter.bump()
            return SelfUpdateRelease(tag: "v0.7.0")
        }
        XCTAssertEqual(missing, .newer("0.7.0"), "a missing stamp means one bounded call")
        XCTAssertEqual(missingCounter.value(), 1)
    }

    /// The version comparison behind the hint: numeric components, missing
    /// components read as zero.
    func testVersionComparisonPins() {
        XCTAssertTrue(SelfUpdate.isNewerVersion("0.7.0", "0.6.0"))
        XCTAssertFalse(SelfUpdate.isNewerVersion("0.6.0", "0.6.0"))
        XCTAssertFalse(SelfUpdate.isNewerVersion("0.5.0", "0.6.0"))
        XCTAssertTrue(SelfUpdate.isNewerVersion("0.10.0", "0.9.0"), "component compare, not string compare")
        XCTAssertTrue(SelfUpdate.isNewerVersion("1.0", "0.99.99"))
        // N1: a pre-release suffix is OLDER than the bare version (semver),
        // never a string-compare win — the hint must not push an rc the user
        // already has.
        XCTAssertFalse(SelfUpdate.isNewerVersion("0.6.0-rc1", "0.6.0"), "0.6.0-rc1 is older than 0.6.0")
        XCTAssertTrue(SelfUpdate.isNewerVersion("0.6.0", "0.6.0-rc1"), "the bare version is newer than its rc")
        XCTAssertTrue(SelfUpdate.isNewerVersion("0.6.1-rc1", "0.6.0"), "a higher core wins before the suffix matters")
        XCTAssertFalse(SelfUpdate.isNewerVersion("0.6.0-rc1", "0.6.0-rc1"), "equal prereleases are not newer")
        XCTAssertTrue(SelfUpdate.isNewerVersion("0.6.0-rc2", "0.6.0-rc1"), "prereleases compare by suffix")
    }

    /// The hint emission path both `tob --version` and `tob status` use: the
    /// hint rides stderr (stdout stays parseable) and only when a newer
    /// release exists.
    func testHintEmissionRidesStderrOnlyWhenNewer() async throws {
        let dir = try tempDir("hintenv")
        let environment = ["TOB_CONFIG_HOME": dir.path]
        let today = SelfUpdate.utcDayString(Date())

        let newer = await captureBothStreams {
            await UpdateHintSurface.emit(environment: environment, today: today) {
                SelfUpdateRelease(tag: "v9.9.9")
            }
        }
        XCTAssertEqual(newer.stdout, "", "the hint never pollutes stdout")
        XCTAssertTrue(newer.stderr.contains("9.9.9"), "the hint names the newer release, got: \(newer.stderr)")
        XCTAssertTrue(newer.stderr.contains("tob update"), "the hint names the update command, got: \(newer.stderr)")

        // The stamp the first check wrote is fresh: the second emit is silent.
        let again = await captureBothStreams {
            await UpdateHintSurface.emit(environment: environment, today: today) {
                XCTFail("a fresh stamp must not call the network")
                return SelfUpdateRelease(tag: "v9.9.9")
            }
        }
        XCTAssertEqual(again.stdout, "")
        XCTAssertEqual(again.stderr, "", "a fresh stamp is silent")
    }

    // MARK: - In-binary experience: guide + onboard carry the session-first rule

    /// AC4: `tob guide chough` teaches the session-first intent rule — the
    /// session opens before any hi capture, captures run inside the session,
    /// and the checkpoint binds them.
    func testGuideChoughCarriesTheSessionFirstRule() throws {
        var guide = try Guide.parseAsRoot(["chough"])
        let captured = try captureStdout { try guide.run() }
        XCTAssertTrue(captured.contains("Session-first"), "the chough guide must carry the session-first rule, got: \(captured)")
        XCTAssertTrue(captured.contains("chough session new"), "the guide must name the session command, got: \(captured)")
        XCTAssertTrue(captured.contains("chough init --objective"), "the guide must name the fresh-repo init, got: \(captured)")
        XCTAssertTrue(captured.contains("inside the session"), "the guide must say hi captures run inside the session, got: \(captured)")
        XCTAssertTrue(captured.contains("chough checkpoint --criterion"), "the guide must name the binding checkpoint, got: \(captured)")
        XCTAssertTrue(captured.contains("chough next"), "the guide must name chough next before the first edit, got: \(captured)")
    }

    /// AC4: `tob onboard` teaches the same rule. The run is pinned through the
    /// real command with an unreachable oMLX URL (doctor refuses first, so no
    /// live server is touched); the teaching lines print before the refusal.
    func testOnboardCarriesTheSessionFirstRule() async throws {
        var onboard = try Onboard.parse(["--omlx-url", "http://127.0.0.1:1", "--yes"])
        let capture = await captureBothStreams { try await onboard.run() }
        guard let exit = capture.error as? ExitCode else {
            return XCTFail("onboard with an unreachable doctor must exit non-zero, got \(String(describing: capture.error))")
        }
        XCTAssertEqual(exit.rawValue, 1)
        XCTAssertTrue(capture.stdout.contains("chough first"), "onboard must teach the chough-first rule, got: \(capture.stdout)")
        XCTAssertTrue(capture.stdout.contains("chough session new"), "onboard must name the session command, got: \(capture.stdout)")
        XCTAssertTrue(capture.stdout.contains("inside the session"), "onboard must say hi captures run inside the session, got: \(capture.stdout)")
        XCTAssertTrue(capture.stdout.contains("chough checkpoint --criterion"), "onboard must name the binding checkpoint, got: \(capture.stdout)")
    }

    // MARK: - Surface registration and the --version interception

    /// The new command is on the registered surface (the help generator reads
    /// the tree, so registration is what makes `tob help` and the hints know).
    func testUpdateCommandIsRegisteredOnTheSurface() {
        XCTAssertTrue(TobSurface.knows(["update"]), "tob update must be a registered command")
        XCTAssertTrue(TobSurface.helpMessage(for: Tob.self).contains("update"), "the root help must list update")
    }

    /// The `--version` interception is exact: only the bare root `--version`
    /// takes the hint path; every other invocation keeps ASP's parse.
    func testVersionFlagInterceptionIsTheBareRootVersionOnly() {
        XCTAssertTrue(Tob.wantsVersionFlag(["--version"]))
        XCTAssertFalse(Tob.wantsVersionFlag([]))
        XCTAssertFalse(Tob.wantsVersionFlag(["--version", "extra"]))
        XCTAssertFalse(Tob.wantsVersionFlag(["quest", "list"]))
        XCTAssertFalse(Tob.wantsVersionFlag(["-v"]))
        XCTAssertFalse(Tob.wantsVersionFlag(["--help"]))
    }

    // MARK: - Helpers (local copies of the house capture pattern)

    private func captureStdout(_ body: () throws -> Void) throws -> String {
        var fds = [Int32](arrayLiteral: -1, -1)
        precondition(pipe(&fds) == 0, "capture pipe")
        flushStandardOut()
        let saved = dup(STDOUT_FILENO)
        precondition(saved >= 0, "saved stdout")
        defer {
            dup2(saved, STDOUT_FILENO)
            close(saved)
            close(fds[1])
            close(fds[0])
        }
        precondition(dup2(fds[1], STDOUT_FILENO) >= 0, "redirect stdout")
        try body()
        flushStandardOut()
        dup2(saved, STDOUT_FILENO)
        close(fds[1])
        return String(decoding: FileHandle(fileDescriptor: fds[0], closeOnDealloc: false).readDataToEndOfFile(), as: UTF8.self)
    }
}
