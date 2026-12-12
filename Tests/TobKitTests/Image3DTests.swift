import ArgumentParser
import Foundation
import XCTest
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
@testable import tob

/// q-6-1: `tob image 3d --restyle` probes ComfyUI before starting the restyle
/// render, and the restyle subprocess runs this binary's own executable as
/// resolved by `Bundle.main.executableURL`.
final class Image3DTests: XCTestCase {

    /// The executable the restyle subprocess uses must be this process's own
    /// bundle executable (not the invocation string). Under `swift test` that
    /// is the xctest runner, so the test asserts identity with
    /// `Bundle.main.executableURL`, not that the file is the tob binary.
    func testTobExecutablePathIsTheBundleExecutable() {
        guard let bundleURL = Bundle.main.executableURL else {
            return XCTFail("Bundle.main.executableURL must be set in a CLI or test process")
        }
        let path = Image3D.tobExecutablePath()
        XCTAssertEqual(
            URL(fileURLWithPath: path).standardizedFileURL,
            bundleURL.standardizedFileURL,
            "the restyle subprocess must run the bundle executable, got \(path)"
        )
        var isDirectory: ObjCBool = false
        XCTAssertTrue(FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory))
    }

    /// Real path: with `--restyle` and ComfyUI down, the command must fail at
    /// the probe — before the restyle render starts (no `image generate`
    /// subprocess, no restyle output) — with the isn't-running line and exit 1.
    /// Before the change this failed: the restyle subprocess was started first
    /// and the probe ran after it.
    func testRestyleProbesComfyUIBeforeStartingTheRender() async throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-image3d-test-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }

        let image = tmp.appendingPathComponent("input.png")
        try Image3DTests.png1x1.write(to: image)

        let port = try Image3DTests.freePort()
        let server = "http://127.0.0.1:\(port)"

        // Parse to the concrete type so `run()` dispatches to the async
        // implementation (the `ParsableCommand` existential's synchronous
        // `run()` is the protocol default and throws `CleanExit.help`).
        var command: Image3D = try Image3D.parse([image.path, "--restyle", "a cat", "--server", server])
        let captured = await captureStreams {
            try await command.run()
        }

        guard let error = captured.error else {
            return XCTFail("a down ComfyUI server must fail the command, it succeeded: \(captured.stdout)")
        }
        guard let exitCode = error as? ExitCode else {
            return XCTFail("the probe failure must throw ExitCode, got \(error)")
        }
        XCTAssertEqual(exitCode.rawValue, 1)

        let output = captured.stdout + captured.stderr
        XCTAssertTrue(
            output.contains("ComfyUI isn't running at \(server)"),
            "the isn't-running line must be printed, got: \(output)"
        )
        XCTAssertFalse(
            output.contains("[tob image 3d] restyled:"),
            "the restyle render must not start when the server is down, got: \(output)"
        )
        XCTAssertFalse(
            output.contains("image generate printed no saved line"),
            "the restyle `image generate` subprocess must not have run, got: \(output)"
        )
    }

    // MARK: - helpers

    /// One 1x1 transparent PNG, decoded from base64, so the test writes a real
    /// image file without AppKit.
    static let png1x1: Data = {
        let base64 = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=="
        guard let data = Data(base64Encoded: base64) else { fatalError("embedded PNG is not base64") }
        return data
    }()

    /// Bind a socket to port 0, read the assigned port, and release it: a port
    /// nothing listens on, for the dead-server test input.
    static func freePort() throws -> UInt16 {
        let fd = socket(AF_INET, posixStreamSocketType(), 0)
        guard fd >= 0 else { throw NSError(domain: "Image3DTests", code: 1) }
        defer { close(fd) }
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = 0
        addr.sin_addr.s_addr = inet_addr("127.0.0.1")
        let bound = withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
#if canImport(Darwin)
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
#else
                Glibc.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
#endif
            }
        }
        guard bound == 0 else { throw NSError(domain: "Image3DTests", code: 2) }
        var boundAddr = sockaddr_in()
        var len = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = withUnsafeMutablePointer(to: &boundAddr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                getsockname(fd, $0, &len)
            }
        }
        return UInt16(bigEndian: boundAddr.sin_port)
    }

    struct Captured {
        var stdout = ""
        var stderr = ""
        var error: Error?
    }

    /// Run `body` with stdout and stderr redirected into pipes and return what
    /// it printed plus any error it threw. Restores both fds and closes the
    /// write ends before reading, on every path, so the reads cannot block.
    private func captureStreams(_ body: () async throws -> Void) async -> Captured {
        var outPipe = [Int32](arrayLiteral: -1, -1)
        var errPipe = [Int32](arrayLiteral: -1, -1)
        precondition(outPipe.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) } == 0, "could not create the stdout capture pipe")
        precondition(errPipe.withUnsafeMutableBufferPointer { pipe($0.baseAddress!) } == 0, "could not create the stderr capture pipe")
        flushStandardOut()
        flushStandardError()
        let savedOut = dup(STDOUT_FILENO)
        let savedErr = dup(STDERR_FILENO)
        precondition(savedOut >= 0 && savedErr >= 0, "could not save the stdout/stderr fds")
        defer {
            close(savedOut)
            close(savedErr)
            close(outPipe[1])
            close(outPipe[0])
            close(errPipe[1])
            close(errPipe[0])
        }
        precondition(dup2(outPipe[1], STDOUT_FILENO) >= 0, "could not redirect stdout")
        precondition(dup2(errPipe[1], STDERR_FILENO) >= 0, "could not redirect stderr")
        var captured = Captured()
        do {
            try await body()
        } catch {
            captured.error = error
        }
        flushStandardOut()
        flushStandardError()
        // Both the dup2'd fds and the pipe write ends are writers of the pipes
        // in this process; restore the real fds and close the write ends before
        // reading, or readDataToEndOfFile blocks forever.
        dup2(savedOut, STDOUT_FILENO)
        dup2(savedErr, STDERR_FILENO)
        close(outPipe[1])
        close(errPipe[1])
        let outData = FileHandle(fileDescriptor: outPipe[0], closeOnDealloc: false).readDataToEndOfFile()
        let errData = FileHandle(fileDescriptor: errPipe[0], closeOnDealloc: false).readDataToEndOfFile()
        captured.stdout = String(decoding: outData, as: UTF8.self)
        captured.stderr = String(decoding: errData, as: UTF8.self)
        return captured
    }
}
