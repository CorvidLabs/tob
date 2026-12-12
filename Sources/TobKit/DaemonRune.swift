#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif
import Foundation

/// `socket()` wants an Int32. Darwin's `SOCK_STREAM` already is one. Glibc's is an enum.
private let posixStreamSocket: Int32 = {
#if canImport(Darwin)
    SOCK_STREAM
#else
    Int32(SOCK_STREAM.rawValue)
#endif
}()

/// The uid and gid on the other end of a unix socket. Darwin has
/// `getpeereid`. Linux reports the same fact through `SO_PEERCRED`.
func peerCredentials(_ fd: Int32) -> (uid_t, gid_t)? {
#if canImport(Darwin)
    var uid: uid_t = 0
    var gid: gid_t = 0
    guard getpeereid(fd, &uid, &gid) == 0 else { return nil }
    return (uid, gid)
#elseif canImport(Glibc)
    // Glibc's Swift overlay does not import `struct ucred`. The layout is
    // pid, uid, gid, which is what SO_PEERCRED writes.
    struct LinuxPeerCred { var pid: pid_t; var uid: uid_t; var gid: gid_t }
    var cred = LinuxPeerCred(pid: 0, uid: 0, gid: 0)
    var len = socklen_t(MemoryLayout<LinuxPeerCred>.size)
    let rc = withUnsafeMutablePointer(to: &cred) { pointer in
        getsockopt(fd, SOL_SOCKET, SO_PEERCRED, pointer, &len)
    }
    guard rc == 0 else { return nil }
    return (cred.uid, cred.gid)
#else
    return nil
#endif
}

// Daemon-owned rune sessions (REQ-daemon-1, REQ-core-52), split out of
// Daemon.swift at the 800-line file ceiling (fledge lint). Same module:
// DaemonCore and the Harness / HarnessSessionStore / RuneHarness types this
// seam uses stay in Daemon.swift.

// MARK: - daemon-owned rune sessions (REQ-daemon-1, REQ-core-52)

/**
 The tob daemon owns the live rune sessions (Leif's scope approval, 2026-12-06:
 "The tob daemon process owns the live rune session (it holds the RuneHarness
 and rune PTY children). A later tob command reads/stops a rune session by
 asking the daemon. The HarnessSessionStore file is the RECORD, not the living
 session."):

 - `DaemonRuneSessions` is the daemon-side OWNER: it holds the backend (the
   `RuneHarness` in production — wired with the `HarnessSessionStore` so the
   outcome record persists — and the rune PTY children it spawns) and serves
   the six trait operations on one Unix-domain socket in the daemon's state
   directory (`<state-dir>/daemon-rune.sock`), line-delimited JSON in both
   directions. Generic over the backend so tests drive the real seam with a
   stub (no PTY needed).
 - `DaemonRuneProxy` is the conductor-side handle: a `Harness` that forwards
   the six trait operations to the daemon, so a party round launched through
   it has its rune sessions owned by the daemon — they survive the conductor
   process that requested them, and a later tob process reads or stops them
   through the same seam.
 - `DaemonRuneClient` is the ask-the-daemon read/stop surface for later tob
   commands (`tob daemon rune read|stop <session>`): a bounded transcript
   read and a kill, by asking the daemon — never by touching the PTY.

 The HarnessSessionStore file remains the outcome record, not the living
 session. Every client call is bounded (connect, write and read deadlines):
 when the daemon is absent the failure is plain and names the daemon and the
 fix, never a hang.
 */

// MARK: errors

public enum DaemonRuneError: Error, Equatable, CustomStringConvertible {
    /// The daemon is not there: the socket is missing, stale, or the connect
    /// timed out. The message names the daemon and the fix — never a hang.
    case daemonAbsent(socketPath: String, reason: String)
    /// The daemon is there and refused, or did not answer in time.
    case requestFailed(String)
    /// The daemon answered unreadably.
    case badResponse(String)

    public var description: String {
        switch self {
        case .daemonAbsent(let path, let reason):
            return "the tob daemon is not running (\(reason): \(path)) — rune sessions are daemon-owned; start the daemon with: tob daemon run"
        case .requestFailed(let reason):
            return "daemon rune request failed: \(reason)"
        case .badResponse(let reason):
            return "the tob daemon answered unreadably: \(reason)"
        }
    }
}

// MARK: wire

/// One request line on the daemon rune socket: the op plus the fields it
/// carries (unused fields are nil on the wire).
public struct DaemonRuneRequest: Codable, Sendable {
    public var op: String
    public var name: String?
    public var task: String?
    public var cwd: String?
    public var background: Bool?
    public var timeout: Double?
    public var template: String?
    public var runtime: [String]?
    public var sessionTag: String?
    public var session: String?
    public var text: String?
    public var turnSession: String?
    public var turnNumber: Int?

    public init(op: String) {
        self.op = op
    }
}

/// One session ref on the wire (`ls`).
public struct DaemonRuneSessionWire: Codable, Sendable {
    public var address: String
    public var state: String
    public var name: String?
    public var template: String?
}

/// One daemon-owned rune session on the wire (`status`): the name, the
/// activity state, whether it is idle, and the spawn's cwd and start time
/// (the inputs of the per-session tok/s sample the unified party view runs —
/// facts only the daemon knows, since it is the owner).
public struct DaemonRuneStatusWire: Codable, Sendable {
    public var name: String
    public var state: String
    public var idle: Bool
    public var cwd: String?
    public var startedAt: Date?
}

/// One response line on the daemon rune socket: `ok` plus the fields the op
/// answers with (unused fields are nil on the wire).
public struct DaemonRuneResponse: Codable, Sendable {
    public var ok: Bool
    public var error: String?
    public var session: String?
    public var turnSession: String?
    public var turnNumber: Int?
    public var outcome: Outcome?
    public var transcriptSession: String?
    public var transcriptStatus: String?
    public var transcriptText: String?
    public var transcriptComplete: Bool?
    public var transcriptHow: String?
    public var transcriptWhy: String?
    public var sessions: [DaemonRuneSessionWire]?
    public var statuses: [DaemonRuneStatusWire]?

    public init(
        ok: Bool = false,
        error: String? = nil,
        session: String? = nil,
        turnSession: String? = nil,
        turnNumber: Int? = nil,
        outcome: Outcome? = nil,
        transcriptSession: String? = nil,
        transcriptStatus: String? = nil,
        transcriptText: String? = nil,
        transcriptComplete: Bool? = nil,
        transcriptHow: String? = nil,
        transcriptWhy: String? = nil,
        sessions: [DaemonRuneSessionWire]? = nil,
        statuses: [DaemonRuneStatusWire]? = nil
    ) {
        self.ok = ok
        self.error = error
        self.session = session
        self.turnSession = turnSession
        self.turnNumber = turnNumber
        self.outcome = outcome
        self.transcriptSession = transcriptSession
        self.transcriptStatus = transcriptStatus
        self.transcriptText = transcriptText
        self.transcriptComplete = transcriptComplete
        self.transcriptHow = transcriptHow
        self.transcriptWhy = transcriptWhy
        self.sessions = sessions
        self.statuses = statuses
    }
}

// MARK: transport (the client side of the seam)

/**
 The bounded transport behind every ask-the-daemon call: connect with a
 deadline, write the request line, read the answer line with a deadline. When
 the daemon is absent the failure is `DaemonRuneError.daemonAbsent` — a plain
 message naming the daemon and the fix, never a hang.
 */
public enum DaemonRuneTransport {
    /// Send one request and return the daemon's answer. Every phase is
    /// bounded: connect, write, read.
    public static func send(
        _ request: DaemonRuneRequest,
        to socketURL: URL,
        connectTimeout: TimeInterval = 5,
        writeTimeout: TimeInterval = 30,
        readTimeout: TimeInterval = 60
    ) throws -> DaemonRuneResponse {
        let fd = try connect(socketURL: socketURL, timeout: connectTimeout)
        defer { close(fd) }
        try writeAll(fd, encoded(request), timeout: writeTimeout)
        let line = try readLine(fd: fd, timeout: readTimeout, socketURL: socketURL)
        guard let response = try? JSONDecoder().decode(DaemonRuneResponse.self, from: line) else {
            throw DaemonRuneError.badResponse("the answer was not a daemon rune response")
        }
        guard response.ok else {
            throw DaemonRuneError.requestFailed(response.error ?? "the daemon refused the request")
        }
        return response
    }

    /// Whether a daemon is serving this socket right now (a bounded connect
    /// probe): the conductor's daemon-ownership check. Never throws, never
    /// hangs past the probe deadline.
    public static func isAvailable(socketURL: URL) -> Bool {
        guard FileManager.default.fileExists(atPath: socketURL.path) else { return false }
        guard let fd = try? connect(socketURL: socketURL, timeout: 2) else { return false }
        close(fd)
        return true
    }

    static func encoded(_ request: DaemonRuneRequest) -> [UInt8] {
        var data = (try? JSONEncoder().encode(request)) ?? Data("{\"op\":\"invalid\"}".utf8)
        data.append(0x0A)
        return [UInt8](data)
    }

    /// Connect with a deadline: a non-blocking connect plus a bounded poll,
    /// so a stale socket or a wedged listener fails plainly instead of
    /// hanging the caller.
    static func connect(socketURL: URL, timeout: TimeInterval) throws -> Int32 {
        let fd = socket(AF_UNIX, posixStreamSocket, 0)
        guard fd >= 0 else {
            throw DaemonRuneError.requestFailed("socket() failed: \(String(cString: strerror(errno)))")
        }
        var addr: sockaddr_un
        do {
            addr = try makeAddress(socketURL.path)
        } catch {
            close(fd)
            throw error
        }
        let blockingFlags = fcntl(fd, F_GETFL, 0)
        _ = fcntl(fd, F_SETFL, blockingFlags | O_NONBLOCK)
        let rv = withUnsafePointer(to: &addr) { addrPtr in
            addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
#if canImport(Darwin)
                Darwin.connect(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
#else
                Glibc.connect(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
#endif
            }
        }
        if rv < 0 {
            if errno == EINPROGRESS {
                var pfd = pollfd(fd: fd, events: Int16(POLLOUT), revents: 0)
                let pr = poll(&pfd, 1, Int32(max(1, (timeout * 1000).rounded())))
                if pr == 0 {
                    close(fd)
                    throw DaemonRuneError.daemonAbsent(socketPath: socketURL.path, reason: "the connect timed out after \(Int(timeout))s")
                }
                if pr < 0 {
                    let err = errno
                    close(fd)
                    throw absentOrFailed(socketURL, err)
                }
                var soError: Int32 = 0
                var optionLength = socklen_t(MemoryLayout<Int32>.size)
                _ = getsockopt(fd, SOL_SOCKET, SO_ERROR, &soError, &optionLength)
                if soError != 0 {
                    close(fd)
                    throw absentOrFailed(socketURL, soError)
                }
            } else {
                let err = errno
                close(fd)
                throw absentOrFailed(socketURL, err)
            }
        }
        _ = fcntl(fd, F_SETFL, blockingFlags)
        return fd
    }

    static func absentOrFailed(_ socketURL: URL, _ err: Int32) -> DaemonRuneError {
        switch err {
        case ENOENT:
            return .daemonAbsent(socketPath: socketURL.path, reason: "no daemon-rune socket at the path")
        case ECONNREFUSED:
            return .daemonAbsent(socketPath: socketURL.path, reason: "the socket is stale — the daemon that held it is not serving")
        default:
            return .daemonAbsent(socketPath: socketURL.path, reason: String(cString: strerror(err)))
        }
    }

    static func writeAll(_ fd: Int32, _ data: [UInt8], timeout: TimeInterval) throws {
        var sendTimeout = timeval(tv_sec: Int(max(1, timeout.rounded())), tv_usec: 0)
        _ = withUnsafePointer(to: &sendTimeout) { ptr in
            setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
        }
        var offset = 0
        while offset < data.count {
            let n = data.withUnsafeBufferPointer { buffer -> Int in
                guard let base = buffer.baseAddress else { return -1 }
                return write(fd, base.advanced(by: offset), data.count - offset)
            }
            if n > 0 {
                offset += n
            } else if n < 0 {
                if errno == EINTR { continue }
                throw DaemonRuneError.requestFailed("writing the request to the daemon failed: \(String(cString: strerror(errno)))")
            }
        }
    }

    static func readLine(fd: Int32, timeout: TimeInterval, socketURL: URL) throws -> Data {
        var receiveTimeout = timeval(tv_sec: Int(max(1, timeout.rounded())), tv_usec: 0)
        _ = withUnsafePointer(to: &receiveTimeout) { ptr in
            setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, ptr, socklen_t(MemoryLayout<timeval>.size))
        }
        var buffer = Data()
        var scratch = [UInt8](repeating: 0, count: 1 << 20)
        while !buffer.contains(0x0A) {
            let n = read(fd, &scratch, scratch.count)
            if n > 0 {
                buffer.append(contentsOf: scratch[0..<n])
                if buffer.count > 8 * 1024 * 1024 {
                    throw DaemonRuneError.badResponse("the daemon's answer exceeded the 8 MiB bound")
                }
            } else if n == 0 {
                break
            } else {
                if errno == EINTR { continue }
                if errno == EAGAIN || errno == EWOULDBLOCK {
                    throw DaemonRuneError.requestFailed("the daemon did not answer within the \(Int(timeout))s deadline — it may be wedged (check: tob daemon status)")
                }
                throw DaemonRuneError.requestFailed("reading the daemon's answer failed: \(String(cString: strerror(errno))) (socket: \(socketURL.path))")
            }
        }
        guard let newline = buffer.firstIndex(of: 0x0A) else {
            throw DaemonRuneError.badResponse("the daemon closed without answering")
        }
        return Data(buffer[buffer.startIndex..<newline])
    }

    /// Fill a `sockaddr_un` for one path (the sun_path buffer bounds the path).
    static func makeAddress(_ path: String) throws -> sockaddr_un {
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < 104 else {
            throw DaemonRuneError.requestFailed("the socket path is too long for a Unix socket (104 bytes): \(path)")
        }
        _ = withUnsafeMutablePointer(to: &addr.sun_path) { sunPathPtr in
            sunPathPtr.withMemoryRebound(to: CChar.self, capacity: bytes.count + 1) { destination in
                bytes.withUnsafeBufferPointer { source in
                    guard let base = source.baseAddress else {
                        destination[0] = 0
                        return
                    }
                    memcpy(destination, base, source.count)
                    destination[source.count] = 0
                }
            }
        }
        return addr
    }
}

// MARK: the daemon-side owner

/**
 The daemon-side owner of the live rune sessions: it holds the backend (the
 RuneHarness in production — the rune PTY children live in this process —
 wired with the HarnessSessionStore so the outcome record persists) and serves
 the conductor-facing operations on its Unix socket. Generic over the backend
 so tests drive the real seam with a stub where a PTY is not available.
 */
public final class DaemonRuneSessions<Backend: Harness>: @unchecked Sendable
where Backend.SessionID == String, Backend.TurnHandle == HarnessTurn, Backend.Transcript == HarnessTranscript, Backend.SpawnOptions == HarnessSpawnOptions {
    public let socketURL: URL
    public let backend: Backend

    /// The transcript bound the seam serves (the tail): the owner never serves
    /// an unbounded transcript across the socket.
    public static var transcriptBoundCharacters: Int { 65_536 }

    /// The daemon's spawn record for one owned session (REQ-core-54): the
    /// spawn's cwd and start time — the inputs of the per-session tok/s sample
    /// the unified party view runs. The daemon is the owner, so it carries the
    /// facts the client cannot get from the backend's `ls`.
    private struct SpawnRecord {
        let cwd: String?
        let startedAt: Date
    }
    private var spawnRecords: [String: SpawnRecord] = [:]

    private var listenerFD: Int32 = -1
    private var serving = false
    private let stateQueue = DispatchQueue(label: "tob.daemon-rune-sessions.state")
    private var acceptThread: Thread?

    public init(backend: Backend, socketURL: URL) {
        self.backend = backend
        self.socketURL = socketURL
    }

    /// Seam for the hardening tests (REQ-core-54 acceptance: "unit test"):
    /// the peer-credential read. Default is the real `getpeereid`; a test
    /// injects nil to stand in for an unverifiable peer.
    var peerIdentity: (Int32) -> (uid_t, gid_t)? = peerCredentials

    /// Seam for the hardening tests: the socket-file permission restrict.
    /// Default is the real `chmod`; a test injects failure to prove the bind
    /// refuses and unlinks (a failed chmod leaves the socket group/other
    /// reachable — the daemon must never serve from it).
    var restrictPermissions: (String, mode_t) -> Bool = { path, mode in
        chmod(path, mode) == 0
    }

    /// Bind the socket and start serving on a background thread. A stale socket
    /// file (a crashed daemon's) is unlinked so the bind succeeds.
    public func start() throws {
        try stateQueue.sync {
            guard !serving else { return }
let dirURL = socketURL.deletingLastPathComponent()
            let dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
            try FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: dirAttrs)
            // Refuse to serve from a state directory another local user could
            // write into: the socket executes commands as this user.
            let perms = (try FileManager.default.attributesOfItem(atPath: dirURL.path))[.posixPermissions] as? Int ?? 0
            guard perms & 0o022 == 0 else {
                throw DaemonRuneError.requestFailed("daemon state directory \(dirURL.path) is group- or world-writable (mode \(String(perms, radix: 8))) — refusing to bind the rune socket there")
            }
            unlink(socketURL.path)
            let fd = socket(AF_UNIX, posixStreamSocket, 0)
            guard fd >= 0 else {
                throw DaemonRuneError.requestFailed("socket() failed: \(String(cString: strerror(errno)))")
            }
            let addr = try DaemonRuneTransport.makeAddress(socketURL.path)
            var mutableAddr = addr
            let rv = withUnsafePointer(to: &mutableAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                    bind(fd, sockaddrPtr, socklen_t(MemoryLayout<sockaddr_un>.size))
                }
            }
            guard rv == 0 else {
                let err = errno
                close(fd)
                throw DaemonRuneError.requestFailed("binding the daemon rune socket failed: \(String(cString: strerror(err))) (\(socketURL.path))")
            }
            // Only this user may talk to the socket: it executes commands. A
            // failed chmod leaves the socket at the umask default (group/other
            // reachable), which this socket must never be: the bind refuses.
            guard restrictPermissions(socketURL.path, 0o600) else {
                let err = errno
                close(fd)
                unlink(socketURL.path)
                throw DaemonRuneError.requestFailed("restricting the daemon rune socket to the owner failed: \(String(cString: strerror(err))) (\(socketURL.path))")
            }
            guard listen(fd, 16) == 0 else {
                let err = errno
                close(fd)
                unlink(socketURL.path)
                throw DaemonRuneError.requestFailed("listening on the daemon rune socket failed: \(String(cString: strerror(err)))")
            }
            listenerFD = fd
            serving = true
        }
        let thread = Thread { [self] in self.acceptLoop() }
        thread.name = "tob.daemon-rune-sessions"
        stateQueue.sync { acceptThread = thread }
        thread.start()
    }

    /// Stop serving and remove the socket file. One self-connect wakes the
    /// blocked accept so the thread exits instead of lingering on a closed fd.
    public func stop() {
        stateQueue.sync {
            guard serving else { return }
            serving = false
            if let wakeup = try? DaemonRuneTransport.connect(socketURL: socketURL, timeout: 1) {
                close(wakeup)
            }
            close(listenerFD)
            listenerFD = -1
            unlink(socketURL.path)
        }
    }

    /// Whether the owner is serving.
    public var isServing: Bool {
        stateQueue.sync { serving }
    }

    private func acceptLoop() {
        while stateQueue.sync(execute: { serving }) {
            var clientAddr = sockaddr_un()
            var clientLen = socklen_t(MemoryLayout<sockaddr_un>.size)
            let clientFD = withUnsafeMutablePointer(to: &clientAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { sockaddrPtr in
                    accept(listenerFD, sockaddrPtr, &clientLen)
                }
            }
            if clientFD < 0 {
                if errno == EINTR { continue }
                return
            }
            DispatchQueue.global().async { [self] in
                self.serve(connectionFD: clientFD)
            }
        }
    }

    private func serve(connectionFD: Int32) {
        defer { close(connectionFD) }
        // Peer check: the socket executes commands as the daemon's user, so a
        // connection from any other local user is closed unread — and so is a
        // connection whose peer identity CANNOT be determined (getpeereid
        // failed): an unverifiable peer gets no service, never the benefit of
        // the doubt (Grok audit 2026-12-07; REQ-core-54).
        guard let (peerUID, peerGID) = peerIdentity(connectionFD) else { return }
        if peerUID != getuid() { return }
        var buffer = Data()
        var scratch = [UInt8](repeating: 0, count: 1 << 20)
        while true {
            let n = read(connectionFD, &scratch, scratch.count)
            if n > 0 {
                buffer.append(contentsOf: scratch[0..<n])
                while let newline = buffer.firstIndex(of: 0x0A) {
                    let line = Data(buffer[buffer.startIndex..<newline])
                    buffer.removeSubrange(buffer.startIndex...newline)
                    handleConnection(line: line, on: connectionFD)
                }
                if buffer.count > 8 * 1024 * 1024 { return }
            } else if n == 0 {
                return
            } else {
                if errno == EINTR { continue }
                return
            }
        }
    }

    private func handleConnection(line: Data, on fd: Int32) {
        guard let request = try? JSONDecoder().decode(DaemonRuneRequest.self, from: line) else {
            writeLine(DaemonRuneResponse(ok: false, error: "the request line was not a daemon rune request"), to: fd)
            return
        }
        writeLine(handle(request), to: fd)
    }

    private func writeLine(_ response: DaemonRuneResponse, to fd: Int32) {
        guard let data = try? JSONEncoder().encode(response) else { return }
        var bytes = [UInt8](data)
        bytes.append(0x0A)
        var offset = 0
        while offset < bytes.count {
            let n = bytes.withUnsafeBufferPointer { buffer -> Int in
                guard let base = buffer.baseAddress else { return -1 }
                return write(fd, base.advanced(by: offset), bytes.count - offset)
            }
            if n > 0 {
                offset += n
            } else if n < 0, errno == EINTR {
                continue
            } else {
                return
            }
        }
    }

    /// Handle one request: the same dispatch the socket handler runs, exposed
    /// so tests drive the seam's real logic without a PTY (and without a
    /// socket). Never throws — the refusal is the answer (`ok: false`).
    public func handle(_ request: DaemonRuneRequest) -> DaemonRuneResponse {
        do {
            switch request.op {
            case "spawn":
                guard let name = request.name, !name.isEmpty else {
                    return DaemonRuneResponse(ok: false, error: "spawn needs a session name")
                }
                let options = HarnessSpawnOptions(
                    background: request.background ?? false,
                    timeout: request.timeout,
                    template: request.template,
                    runtime: request.runtime,
                    sessionTag: request.sessionTag
                )
                let (sessionID, turn) = try backend.spawn(
                    name: name,
                    task: request.task ?? "",
                    cwd: request.cwd.map { URL(fileURLWithPath: $0, isDirectory: true) },
                    options: options
                )
                stateQueue.sync { spawnRecords[sessionID] = SpawnRecord(cwd: request.cwd, startedAt: Date()) }
                return DaemonRuneResponse(ok: true, session: sessionID, turnSession: turn.session, turnNumber: turn.turn)
            case "send":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "send needs a session")
                }
                let turn = try backend.send(session, text: request.text ?? "")
                return DaemonRuneResponse(ok: true, session: session, turnSession: turn.session, turnNumber: turn.turn)
            case "read":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "read needs a session")
                }
                let transcript = try backend.read(session)
                let text = transcript.text
                let bounded = text.count > Self.transcriptBoundCharacters
                    ? String(text.suffix(Self.transcriptBoundCharacters))
                    : text
                return DaemonRuneResponse(
                    ok: true,
                    transcriptSession: transcript.sessionID,
                    transcriptStatus: transcript.status?.rawValue,
                    transcriptText: bounded,
                    transcriptComplete: transcript.complete,
                    transcriptHow: transcript.how,
                    transcriptWhy: transcript.why
                )
            case "wait":
                guard let turnSession = request.turnSession else {
                    return DaemonRuneResponse(ok: false, error: "wait needs a turn session")
                }
                let turn = HarnessTurn(session: turnSession, turn: request.turnNumber)
                let outcome = try backend.wait(turn, timeout: request.timeout)
                return DaemonRuneResponse(ok: true, session: turnSession, outcome: outcome)
            case "ls":
                let refs = try backend.ls()
                return DaemonRuneResponse(
                    ok: true,
                    sessions: refs.map {
                        DaemonRuneSessionWire(address: $0.address, state: $0.state, name: $0.name, template: $0.template)
                    }
                )
            case "status":
                let refs = try backend.ls()
                let statuses = refs.map { ref in
                    // The state is the session's activity from the daemon's own
                    // read (in-process, bounded); the ls() state is the
                    // fallback for a backend that cannot read it.
                    let status = (try? backend.read(ref.address))?.status
                    return DaemonRuneStatusWire(
                        name: ref.name ?? ref.address,
                        state: status?.rawValue ?? ref.state,
                        idle: status?.rawValue == "idle",
                        cwd: self.spawnRecords[ref.address]?.cwd,
                        startedAt: self.spawnRecords[ref.address]?.startedAt
                    )
                }
                return DaemonRuneResponse(ok: true, statuses: statuses)
            case "kill":
                guard let session = request.session else {
                    return DaemonRuneResponse(ok: false, error: "kill needs a session")
                }
                try backend.kill(session)
                stateQueue.sync { spawnRecords.removeValue(forKey: session) }
                return DaemonRuneResponse(ok: true, session: session)
            default:
                return DaemonRuneResponse(ok: false, error: "unknown op '\(request.op)' (the seam serves spawn, send, read, wait, ls, kill)")
            }
        } catch {
            return DaemonRuneResponse(ok: false, error: DaemonCore.plain(error))
        }
    }
}

// MARK: the conductor-side proxy

/**
 The conductor-side handle for daemon-owned rune sessions: a `Harness` that
 forwards the six trait operations to the daemon over the seam's socket. A
 party round launched through this proxy has its rune sessions owned by the
 daemon — the PTY children live in the daemon process, so they survive the
 conductor process that requested them, and a later tob process reads or stops
 them by asking the daemon. Every call is bounded; a missing daemon fails
 plainly (never hangs).
 */
public final class DaemonRuneProxy: Harness, @unchecked Sendable {
    public typealias SessionID = String
    public typealias TurnHandle = HarnessTurn
    public typealias Transcript = HarnessTranscript
    public typealias SpawnOptions = HarnessSpawnOptions

    public let socketURL: URL

    public init(socketURL: URL) {
        self.socketURL = socketURL
    }

    public func spawn(name: String?, task: String, cwd: URL?, options: SpawnOptions?) throws -> (SessionID, TurnHandle) {
        var request = DaemonRuneRequest(op: "spawn")
        request.name = name
        request.task = task
        request.cwd = cwd?.path
        request.background = options?.background ?? false
        request.timeout = options?.timeout
        request.template = options?.template
        request.runtime = options?.runtime
        request.sessionTag = options?.sessionTag
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 120)
        guard let session = response.session, !session.isEmpty else {
            throw DaemonRuneError.badResponse("the daemon answered a spawn without a session")
        }
        return (session, HarnessTurn(session: response.turnSession ?? session, turn: response.turnNumber))
    }

    public func send(_ session: SessionID, text: String) throws -> TurnHandle {
        var request = DaemonRuneRequest(op: "send")
        request.session = session
        request.text = text
        // The daemon-side send settles the turn through the backend's own
        // settle rules (bounded by the backend's default settle window); the
        // read deadline covers the settle plus a margin.
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 300)
        guard let turnSession = response.turnSession else {
            throw DaemonRuneError.badResponse("the daemon answered a send without a turn")
        }
        return HarnessTurn(session: turnSession, turn: response.turnNumber)
    }

    public func read(_ session: SessionID) throws -> Transcript {
        var request = DaemonRuneRequest(op: "read")
        request.session = session
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 60)
        return HarnessTranscript(
            sessionID: response.transcriptSession ?? session,
            status: response.transcriptStatus.flatMap(HarnessStatus.init(rawValue:)),
            text: response.transcriptText ?? "",
            complete: response.transcriptComplete ?? false,
            how: response.transcriptHow ?? "transcript",
            why: response.transcriptWhy
        )
    }

    public func wait(_ turn: TurnHandle, timeout: TimeInterval?) throws -> Outcome {
        var request = DaemonRuneRequest(op: "wait")
        request.turnSession = turn.session
        request.turnNumber = turn.turn
        request.timeout = timeout
        // The daemon-side wait honours the conductor's bound; the read
        // deadline covers it plus a margin.
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: (timeout ?? 240) + 60)
        guard let outcome = response.outcome else {
            throw DaemonRuneError.badResponse("the daemon answered a wait without an outcome")
        }
        return outcome
    }

    public func ls() throws -> [SessionRef] {
        var request = DaemonRuneRequest(op: "ls")
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 30)
        return (response.sessions ?? []).map {
            SessionRef(address: $0.address, state: $0.state, name: $0.name, template: $0.template)
        }
    }

    public func kill(_ session: SessionID) throws {
        var request = DaemonRuneRequest(op: "kill")
        request.session = session
        _ = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 60)
    }
}
