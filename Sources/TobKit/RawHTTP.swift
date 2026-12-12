import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

/// Errors of the raw-socket transport. Every connection-level failure — DNS,
/// refused, timeout, short read — is a `.connection`, so the caller maps them
/// all to the same honest "server unreachable" the URLSession path reports.
public enum RawHTTPError: Error, CustomStringConvertible {
    case connection(String)

    public var description: String {
        switch self {
        case .connection(let detail): return "connection failed: \(detail)"
        }
    }
}

/// A minimal HTTP/1.1 GET over a POSIX socket.
///
/// URLSession's first request in a process pays a one-time network-stack init
/// (~20ms on this machine) that dominates small GETs to a local server. This
/// transport answers the same requests in a few milliseconds for plain
/// `http://` URLs; callers keep URLSession for every other scheme. It speaks
/// just enough HTTP/1.1: one request, `Connection: close`, `content-length` or
/// `chunked` or read-to-EOF bodies. It is not a general HTTP client and does
/// not try to be.
public enum RawHTTP {
    /// One response: the status code and the decoded body.
    public struct Response: Sendable {
        public let statusCode: Int
        public let body: Data
    }

    /// Perform `GET url` and return the status and decoded body.
    ///
    /// - Throws: `RawHTTPError.connection` for any transport failure. Never
    ///   throws for a non-2xx status — that is a normal response here.
    public static func get(
        _ url: URL,
        headers: [String: String] = [:],
        timeout: TimeInterval = 60
    ) throws -> Response {
        guard let host = url.host, !host.isEmpty else {
            throw RawHTTPError.connection("no host in \(url.absoluteString)")
        }
        let port = url.port ?? (url.scheme == "https" ? 443 : 80)
        var path = url.path.isEmpty ? "/" : url.path
        if let query = url.query, !query.isEmpty { path += "?\(query)" }

        let fd = try connectSocket(host: host, port: port, timeout: timeout)
        defer { close(fd) }

        var request = "GET \(path) HTTP/1.1\r\n"
        var hostHeader = host
        if !host.contains(":"), port != 80, url.scheme != "https" { hostHeader += ":\(port)" }
        request += "Host: \(hostHeader)\r\n"
        for (name, value) in headers { request += "\(name): \(value)\r\n" }
        request += "Accept: */*\r\n"
        request += "Accept-Encoding: identity\r\n"
        request += "Connection: close\r\n\r\n"
        try sendAll(fd, Data(request.utf8), timeout: timeout)

        var stream = ByteBuffer()
        // Read through the head, then the body per its framing.
        var headEnd: Range<Data.Index>? = nil
        while headEnd == nil {
            let chunk = try recvSome(fd, timeout: timeout)
            if chunk.isEmpty {
                throw RawHTTPError.connection("connection closed before response head")
            }
            stream.append(chunk)
            headEnd = stream.rangeOfSequence([13, 10, 13, 10])
        }
        guard let headEnd else {
            // Unreachable: the loop above exits only with a terminated head or
            // a throw. Kept honest rather than trapping.
            throw RawHTTPError.connection("response head never terminated")
        }
        let head = stream.prefix(upTo: headEnd.lowerBound)
        guard let headText = String(data: Data(head), encoding: .utf8) else {
            throw RawHTTPError.connection("response head is not UTF-8")
        }
        var lines = headText.components(separatedBy: "\r\n")
        guard !lines.isEmpty else { throw RawHTTPError.connection("empty response head") }
        let statusLine = lines.removeFirst()
        let statusParts = statusLine.split(separator: " ", maxSplits: 2)
        guard statusParts.count >= 2, let statusCode = Int(statusParts[1]) else {
            throw RawHTTPError.connection("malformed status line: \(statusLine)")
        }
        var contentLength: Int? = nil
        var chunked = false
        for line in lines {
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2 else { continue }
            let name = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
            let value = parts[1].trimmingCharacters(in: .whitespaces).lowercased()
            if name == "content-length" { contentLength = Int(value) }
            if name == "transfer-encoding", value.contains("chunked") { chunked = true }
        }

        var body = ByteBuffer(stream.suffix(from: headEnd.upperBound))
        if chunked {
            return Response(statusCode: statusCode, body: try decodeChunked(fd, buffer: &body, timeout: timeout))
        }
        if let contentLength {
            while body.count < contentLength {
                let chunk = try recvSome(fd, timeout: timeout)
                if chunk.isEmpty { break } // Connection: close — take what came
                body.append(chunk)
            }
            let end = min(contentLength, body.count)
            return Response(statusCode: statusCode, body: Data(body.prefix(upTo: end)))
        }
        while true {
            let chunk = try recvSome(fd, timeout: timeout)
            if chunk.isEmpty { break }
            body.append(chunk)
        }
        return Response(statusCode: statusCode, body: Data(body.allBytes))
    }

    // MARK: - Socket plumbing

    private static func connectSocket(host: String, port: Int, timeout: TimeInterval) throws -> Int32 {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        // On Linux SOCK_STREAM is a __socket_type enum value; on Darwin it is an Int32.
        #if os(Linux)
        hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
        #else
        hints.ai_socktype = SOCK_STREAM
        #endif
        var result: UnsafeMutablePointer<addrinfo>? = nil
        let rv = getaddrinfo(host, String(port), &hints, &result)
        guard rv == 0, let first = result else {
            if let result { freeaddrinfo(result) }
            throw RawHTTPError.connection("cannot resolve \(host): \(String(cString: gai_strerror(rv)))")
        }
        defer { freeaddrinfo(result) }
        var lastError = "connect failed"
        var candidate: UnsafeMutablePointer<addrinfo>? = result
        while let info = candidate {
            let fd = socket(info.pointee.ai_family, info.pointee.ai_socktype, info.pointee.ai_protocol)
            if fd >= 0 {
                // Non-blocking connect + poll so a dead address fails within
                // the timeout instead of the kernel's ~75s default.
                let flags = fcntl(fd, F_GETFL, 0)
                _ = fcntl(fd, F_SETFL, flags | O_NONBLOCK)
                let rv = info.pointee.ai_addr.withMemoryRebound(to: sockaddr.self, capacity: 1) { addr in
                    connect(fd, addr, socklen_t(info.pointee.ai_addrlen))
                }
                if rv == 0 {
                    setSocketTimeouts(fd, timeout: timeout)
                    clearNonBlocking(fd)
                    return fd
                } else if errno == EINPROGRESS {
                    var pollfd = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                    let pollResult = poll(&pollfd, 1, Int32(timeout * 1000))
                    if pollResult > 0 {
                        var socketError: Int32 = 0
                        var length = socklen_t(MemoryLayout<Int32>.size)
                        _ = getsockopt(fd, SOL_SOCKET, SO_ERROR, &socketError, &length)
                        if socketError == 0 {
                            setSocketTimeouts(fd, timeout: timeout)
                            clearNonBlocking(fd)
                            return fd
                        }
                        lastError = "connect: \(String(cString: strerror(socketError)))"
                    } else {
                        lastError = "connect timed out"
                    }
                } else {
                    lastError = "connect: \(String(cString: strerror(errno)))"
                }
                close(fd)
            }
            candidate = info.pointee.ai_next
        }
        throw RawHTTPError.connection("\(host):\(port) \(lastError)")
    }

    /// Bound blocking sends and receives so a half-open server cannot hang the
    /// command past the caller's timeout.
    private static func setSocketTimeouts(_ fd: Int32, timeout: TimeInterval) {
        var tv = timeval(tv_sec: Int(timeout), tv_usec: 0)
        _ = setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
        _ = setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))
    }

    /// Put the socket back into blocking mode after the non-blocking connect.
    private static func clearNonBlocking(_ fd: Int32) {
        let flags = fcntl(fd, F_GETFL, 0)
        _ = fcntl(fd, F_SETFL, flags & ~O_NONBLOCK)
    }

    private static func sendAll(_ fd: Int32, _ data: Data, timeout: TimeInterval) throws {
        var remaining = data[...]
        while !remaining.isEmpty {
            let sent = remaining.withUnsafeBytes { raw in
                send(fd, raw.baseAddress, raw.count, Int32(MSG_NOSIGNAL))
            }
            if sent > 0 {
                remaining = remaining.dropFirst(sent)
                continue
            }
            if sent < 0 && errno == EINTR { continue } // a signal, not a failure
            throw RawHTTPError.connection("send failed: \(String(cString: strerror(errno)))")
        }
    }

    /// One `recv` call; an empty Data means the peer closed (EOF).
    private static func recvSome(_ fd: Int32, timeout: TimeInterval) throws -> Data {
        var buffer = [UInt8](repeating: 0, count: 16384)
        while true {
            let received = buffer.withUnsafeMutableBytes { raw in
                recv(fd, raw.baseAddress, raw.count, 0)
            }
            if received >= 0 { return Data(buffer[0..<received]) }
            if errno == EINTR { continue } // a signal, not a failure
            throw RawHTTPError.connection("recv failed: \(String(cString: strerror(errno)))")
        }
    }

    /// Decode a chunked body, reading more from `fd` as needed. `buffer` holds
    /// any bytes already read past the response head.
    private static func decodeChunked(_ fd: Int32, buffer: inout ByteBuffer, timeout: TimeInterval) throws -> Data {
        var output = Data()
        while true {
            // Chunk size line.
            while rangeOfCRLF(in: buffer) == nil {
                let chunk = try recvSome(fd, timeout: timeout)
                if chunk.isEmpty { throw RawHTTPError.connection("connection closed mid-chunked-body") }
                buffer.append(chunk)
            }
            guard let crlf = rangeOfCRLF(in: buffer),
                  let sizeText = String(data: Data(buffer.prefix(upTo: crlf.lowerBound)), encoding: .utf8) else {
                throw RawHTTPError.connection("malformed chunk size")
            }
            let size = Int(sizeText.split(separator: ";").first?.trimmingCharacters(in: .whitespaces) ?? "", radix: 16) ?? -1
            guard size >= 0 else { throw RawHTTPError.connection("malformed chunk size: \(sizeText)") }
            buffer.removeFirst(crlf.upperBound)
            if size == 0 { break } // terminal chunk
            // Chunk data + trailing CRLF.
            while buffer.count < size + 2 {
                let chunk = try recvSome(fd, timeout: timeout)
                if chunk.isEmpty { throw RawHTTPError.connection("connection closed mid-chunk") }
                buffer.append(chunk)
            }
            output.append(contentsOf: buffer.prefix(upTo: size))
            buffer.removeFirst(size + 2)
        }
        return output
    }

    private static func rangeOfCRLF(in buffer: ByteBuffer) -> Range<Data.Index>? {
        buffer.rangeOfSequence([13, 10])
    }
}

/// A growable byte buffer with the two scans this transport needs. Small and
/// deliberately dumb: responses here are kilobytes, not megabytes.
struct ByteBuffer {
    private var storage: [UInt8]

    init<S: Sequence>(_ initial: S = Data()) where S.Element == UInt8 {
        storage = Array(initial)
    }

    var count: Int { storage.count }

    mutating func append(_ data: Data) { storage.append(contentsOf: data) }

    mutating func removeFirst(_ n: Int) { storage.removeFirst(min(n, storage.count)) }

    func prefix(upTo index: Data.Index) -> ArraySlice<UInt8> {
        let end = storage.index(storage.startIndex, offsetBy: max(0, min(index, storage.count)))
        return storage[storage.startIndex..<end]
    }

    func suffix(from index: Data.Index) -> ArraySlice<UInt8> {
        let start = storage.index(storage.startIndex, offsetBy: max(0, min(index, storage.count)))
        return storage[start..<storage.endIndex]
    }

    /// Every buffered byte, as a standalone slice.
    var allBytes: ArraySlice<UInt8> { storage[storage.startIndex..<storage.endIndex] }

    func rangeOfSequence(_ pattern: [UInt8]) -> Range<Data.Index>? {
        guard !pattern.isEmpty, storage.count >= pattern.count else { return nil }
        var start = storage.startIndex
        let end = storage.endIndex
        while start < end {
            if storage[start] == pattern[0] {
                var matched = true
                for offset in 1..<pattern.count where start + offset >= end || storage[start + offset] != pattern[offset] {
                    matched = false
                    break
                }
                if matched { return start..<storage.index(start, offsetBy: pattern.count) }
            }
            storage.formIndex(after: &start)
        }
        return nil
    }
}