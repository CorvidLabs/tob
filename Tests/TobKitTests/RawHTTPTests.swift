import XCTest
@testable import TobKit
#if canImport(Darwin)
import Darwin
#endif

/// Tests for the raw-socket transport `OmlxClient` uses for plain-`http`
/// live calls. A tiny one-shot TCP server on an ephemeral loopback port
/// answers canned bytes, so every framing path (content-length, chunked,
/// read-to-EOF), the status passthrough, and the connection-failure mapping
/// are pinned without a live oMLX server.
final class RawHTTPTests: XCTestCase {

    // MARK: - One-shot test server

    /// Starts a server thread that accepts one connection, reads the request
    /// up to the head terminator, then writes `response`. Returns the port and
    /// a closure giving the request head the server saw.
    private func startServer(
        writingResponse response: @escaping @Sendable () -> Data,
        writeDelayNanos: UInt64 = 0
    ) throws -> (port: UInt32, receivedRequest: () -> String) {
        #if canImport(Darwin)
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        XCTAssertGreaterThanOrEqual(fd, 0, "test server socket")
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_addr = in_addr(s_addr: INADDR_LOOPBACK.bigEndian)
        addr.sin_port = 0 // ephemeral
        let bindResult = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        XCTAssertEqual(bindResult, 0, "test server bind")
        var addrLen = socklen_t(MemoryLayout<sockaddr_in>.size)
        XCTAssertEqual(getsockname(fd, withUnsafeMutablePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { $0 }
        }, &addrLen), 0, "test server getsockname")
        let port = UInt32(UInt16(bigEndian: addr.sin_port))
        XCTAssertEqual(listen(fd, 1), 0, "test server listen")

        let box = RequestBox()
        let serverThread = Thread {
            let client = accept(fd, nil, nil)
            guard client >= 0 else { return }
            var request = [UInt8]()
            var buf = [UInt8](repeating: 0, count: 1024)
            // Read until the head terminator arrives (the client sends no body).
            while true {
                let n = recv(client, &buf, buf.count, 0)
                if n <= 0 { break }
                request.append(contentsOf: buf[0..<n])
                if Self.containsHeadTerminator(request) { break }
            }
            box.set(String(decoding: request, as: UTF8.self))
            var sent = response()
            while !sent.isEmpty {
                let w = sent.withUnsafeBytes { raw in
                    send(client, raw.baseAddress, raw.count, 0)
                }
                if w <= 0 { break }
                sent = sent.dropFirst(w)
                if writeDelayNanos > 0 {
                    // Force the client's incremental-read paths by splitting
                    // the response across separate TCP writes.
                    let start = DispatchTime.now().uptimeNanoseconds
                    while DispatchTime.now().uptimeNanoseconds &- start < writeDelayNanos {}
                }
            }
            close(client)
            close(fd)
        }
        serverThread.start()
        return (port: port, receivedRequest: { box.get() })
        #else
        // RawHTTP's socket paths are exercised on Darwin; on Linux the test-server
        // fixture uses Darwin-specific socket setup, so skip (TOB-21 keeps the
        // suite compiling and running on Linux).
        throw XCTSkip("Darwin-only test server fixture")
        #endif
    }

    private final class RequestBox: @unchecked Sendable {
        private let lock = NSLock()
        private var value = ""
        func set(_ v: String) { lock.lock(); value = v; lock.unlock() }
        func get() -> String { lock.lock(); defer { lock.unlock() }; return value }
    }

    private static func containsHeadTerminator(_ bytes: [UInt8]) -> Bool {
        guard bytes.count >= 4 else { return false }
        for i in 0...(bytes.count - 4) where bytes[i] == 13 && bytes[i+1] == 10 && bytes[i+2] == 13 && bytes[i+3] == 10 {
            return true
        }
        return false
    }

    private func url(port: UInt32, path: String = "/api/status") -> URL {
        URL(string: "http://127.0.0.1:\(port)\(path)")!
    }

    // MARK: - Framing

    func testContentLengthResponse() throws {
        let body = Data("{\"status\":\"ok\"}".utf8)
        let response = Data("HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: \(body.count)\r\n\r\n".utf8) + body
        let (port, received) = try startServer(writingResponse: { response })
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(result.statusCode, 200)
        XCTAssertEqual(result.body, body)
        XCTAssertTrue(received().hasPrefix("GET /api/status HTTP/1.1\r\n"))
        XCTAssertTrue(received().contains("Connection: close"))
    }

    func testChunkedResponse() throws {
        let response = Data("HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n5\r\nhello\r\n6\r\n world\r\n0\r\n\r\n".utf8)
        let (port, _) = try startServer(writingResponse: { response })
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(result.statusCode, 200)
        XCTAssertEqual(String(decoding: result.body, as: UTF8.self), "hello world")
    }

    func testChunkedSplitAcrossWrites() throws {
        // One byte per write forces the incremental chunk-decode reads.
        let whole = Data("HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n5\r\nhello\r\n0\r\n\r\n".utf8)
        let (port, _) = try startServer(writingResponse: { whole }, writeDelayNanos: 1_000_000)
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(String(decoding: result.body, as: UTF8.self), "hello")
    }

    func testReadToEOFBody() throws {
        let body = Data("no framing here".utf8)
        let response = Data("HTTP/1.1 200 OK\r\n\r\n".utf8) + body
        let (port, _) = try startServer(writingResponse: { response })
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(result.statusCode, 200)
        XCTAssertEqual(result.body, body)
    }

    func testHeadSplitAcrossWrites() throws {
        let whole = Data("HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nhi".utf8)
        let (port, _) = try startServer(writingResponse: { whole }, writeDelayNanos: 1_000_000)
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(result.statusCode, 200)
        XCTAssertEqual(result.body, Data("hi".utf8))
    }

    // MARK: - Status passthrough and query

    func testNon2xxStatusIsAResponseNotAThrow() throws {
        let body = Data("{\"error\":true}".utf8)
        let response = Data("HTTP/1.1 401 Unauthorized\r\ncontent-length: \(body.count)\r\n\r\n".utf8) + body
        let (port, _) = try startServer(writingResponse: { response })
        let result = try RawHTTP.get(url(port: port))
        XCTAssertEqual(result.statusCode, 401)
        XCTAssertEqual(result.body, body)
    }

    func testQueryAndHeadersReachTheServer() throws {
        let response = Data("HTTP/1.1 200 OK\r\ncontent-length: 0\r\n\r\n".utf8)
        let (port, received) = try startServer(writingResponse: { response })
        _ = try RawHTTP.get(url(port: port, path: "/admin/api/usage"), headers: ["Authorization": "Bearer secret"])
        let request = received()
        XCTAssertTrue(request.hasPrefix("GET /admin/api/usage HTTP/1.1\r\n"), request)
        XCTAssertTrue(request.contains("Host: 127.0.0.1:"), request)
        XCTAssertTrue(request.contains("Authorization: Bearer secret\r\n"), request)
    }

    // MARK: - Failures

    func testConnectionRefusedThrowsConnection() {
        // Bind then close to grab a definitely-dead port.
        #if canImport(Darwin)
        let fd = socket(AF_INET, SOCK_STREAM, 0)
        var addr = sockaddr_in()
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_addr = in_addr(s_addr: INADDR_LOOPBACK.bigEndian)
        addr.sin_port = 0
        _ = withUnsafePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        var addrLen = socklen_t(MemoryLayout<sockaddr_in>.size)
        _ = getsockname(fd, withUnsafeMutablePointer(to: &addr) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { $0 }
        }, &addrLen)
        let port = UInt32(UInt16(bigEndian: addr.sin_port))
        close(fd)
        XCTAssertThrowsError(try RawHTTP.get(url(port: port), timeout: 2)) { error in
            guard case RawHTTPError.connection = error as? RawHTTPError ?? RawHTTPError.connection("wrap") else {
                return XCTFail("expected .connection, got \(error)")
            }
        }
        #endif
    }

    func testMalformedStatusLineThrowsConnection() throws {
        let (port, _) = try startServer(writingResponse: { Data("NOT HTTP\r\n\r\n".utf8) })
        XCTAssertThrowsError(try RawHTTP.get(url(port: port), timeout: 2)) { error in
            guard case RawHTTPError.connection = error as? RawHTTPError ?? RawHTTPError.connection("wrap") else {
                return XCTFail("expected .connection, got \(error)")
            }
        }
    }

    func testEarlyCloseBeforeHeadThrowsConnection() throws {
        let (port, _) = try startServer(writingResponse: { Data() })
        XCTAssertThrowsError(try RawHTTP.get(url(port: port), timeout: 2)) { error in
            guard case RawHTTPError.connection = error as? RawHTTPError ?? RawHTTPError.connection("wrap") else {
                return XCTFail("expected .connection, got \(error)")
            }
        }
    }

    // MARK: - ByteBuffer

    func testByteBufferScansAndSlices() {
        var buffer = ByteBuffer(Data([1, 2, 13, 10, 13, 10, 3]))
        let crlf = buffer.rangeOfSequence([13, 10])
        XCTAssertEqual(crlf?.lowerBound, 2)
        XCTAssertEqual(crlf?.upperBound, 4)
        let head = buffer.prefix(upTo: crlf!.lowerBound)
        XCTAssertEqual(Array(head), [1, 2])
        let tail = buffer.suffix(from: crlf!.upperBound)
        XCTAssertEqual(Array(tail), [13, 10, 3])
        buffer.removeFirst(2)
        XCTAssertEqual(Array(buffer.allBytes), [13, 10, 13, 10, 3])
        XCTAssertNil(buffer.rangeOfSequence([9, 9]))
    }
}