import Foundation

/**
 The thin client side of the daemon-rune seam, used by the `tob daemon rune
 spawn|read|stop|status` commands (REQ-core-54): it sends one request over the
 daemon-rune socket and returns the higher-level answer types, never the wire
 structs. When the daemon is absent the failure is `DaemonRuneError.daemonAbsent`
 — a plain message naming the daemon and the fix, never a hang.
 */
public enum DaemonRuneClient {
    /// Spawn a daemon-owned rune session by asking the daemon: the daemon keeps
    /// the session alive after this command exits.
    public static func spawn(
        name: String,
        task: String,
        cwd: String,
        options: HarnessSpawnOptions,
        socketURL: URL
    ) throws -> (String, HarnessTurn) {
        var request = DaemonRuneRequest(op: "spawn")
        request.name = name
        request.task = task
        request.cwd = cwd
        request.background = options.background ?? false
        request.timeout = options.timeout
        request.template = options.template
        request.runtime = options.runtime
        request.sessionTag = options.sessionTag
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 120)
        guard let session = response.session, !session.isEmpty else {
            throw DaemonRuneError.badResponse("the daemon answered a spawn without a session")
        }
        return (session, HarnessTurn(session: response.turnSession ?? session, turn: response.turnNumber))
    }

    /// Read one daemon-owned rune session's bounded transcript by asking the
    /// daemon.
    public static func read(session: String, socketURL: URL) throws -> HarnessTranscript {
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

    /// Stop one daemon-owned rune session by asking the daemon (kill).
    public static func stop(session: String, socketURL: URL) throws {
        var request = DaemonRuneRequest(op: "kill")
        request.session = session
        _ = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 60)
    }

    /// List the daemon-owned rune sessions (name, state, idle, cwd, start time)
    /// by asking the daemon.
    public static func status(socketURL: URL) throws -> [DaemonRuneStatus] {
        var request = DaemonRuneRequest(op: "status")
        let response = try DaemonRuneTransport.send(request, to: socketURL, readTimeout: 30)
        return (response.statuses ?? []).map {
            DaemonRuneStatus(
                name: $0.name,
                state: $0.state,
                idle: $0.idle,
                cwd: $0.cwd,
                startedAt: $0.startedAt
            )
        }
    }
}

/// One daemon-owned rune session as the party view and status command see it:
/// the name, the activity state, whether it is idle, and the spawn's cwd and
/// start time (the inputs of the per-session tok/s sample the unified party
/// view runs — facts only the daemon knows, since it is the owner).
public struct DaemonRuneStatus: Sendable {
    public let name: String
    public let state: String
    public let idle: Bool
    public let cwd: String?
    public let startedAt: Date?

    public init(name: String, state: String, idle: Bool, cwd: String?, startedAt: Date?) {
        self.name = name
        self.state = state
        self.idle = idle
        self.cwd = cwd
        self.startedAt = startedAt
    }
}
