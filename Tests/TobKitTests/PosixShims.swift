import Foundation
#if canImport(Darwin)
import Darwin

func posixStreamSocketType() -> Int32 { SOCK_STREAM }

func flushStandardOut() { fflush(stdout) }

func flushStandardError() { fflush(stderr) }
#elseif canImport(Glibc)
import Glibc

func posixStreamSocketType() -> Int32 { Int32(SOCK_STREAM.rawValue) }

// Glibc's Swift overlay exports stdout and stderr as mutable globals, which
// Swift 6 rejects. The C symbols are the same streams.
@_silgen_name("stdout")
nonisolated(unsafe) let cStdout: UnsafeMutablePointer<FILE>
@_silgen_name("stderr")
nonisolated(unsafe) let cStderr: UnsafeMutablePointer<FILE>

func flushStandardOut() { fflush(cStdout) }

func flushStandardError() { fflush(cStderr) }
#endif

/// The built `tob` executable. On macOS the XCTest bundle is a directory and
/// `tob` is its sibling. On Linux the bundle URL is sometimes that directory
/// itself, and sometimes the `.xctest` executable file.
func builtTobExecutable(anchor: AnyClass) -> URL? {
    let bundleURL = Bundle(for: anchor).bundleURL
    let candidates = [
        bundleURL.deletingLastPathComponent().appendingPathComponent("tob"),
        bundleURL.appendingPathComponent("tob"),
        bundleURL.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("tob"),
    ]
    var seen: Set<String> = []
    for url in candidates where seen.insert(url.path).inserted {
        if FileManager.default.isExecutableFile(atPath: url.path) {
            return url
        }
    }
    return nil
}

/// `bind`/`listen` shims for test fixtures: Darwin and Glibc export the same
/// POSIX names, so the call sites stay one spelling (SelfUpdateTests' fake
/// release server, RawHTTPTests' fixture).
#if canImport(Darwin)
func posixBind(_ fd: Int32, _ addr: UnsafePointer<sockaddr>, _ len: socklen_t) -> Int32 { Darwin.bind(fd, addr, len) }
func posixListen(_ fd: Int32, _ backlog: Int32) -> Int32 { Darwin.listen(fd, backlog) }
#elseif canImport(Glibc)
func posixBind(_ fd: Int32, _ addr: UnsafePointer<sockaddr>, _ len: socklen_t) -> Int32 { Glibc.bind(fd, addr, len) }
func posixListen(_ fd: Int32, _ backlog: Int32) -> Int32 { Glibc.listen(fd, backlog) }
#endif
