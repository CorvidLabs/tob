import Foundation

/// Shared agent-driving helpers: the backend is picked from the seat's
/// `harness` field (an explicit `rune`/`rune-shell` binding resolves through the
/// Swift rune backend; a Herdr-bound seat resolves through Herdr when the Herdr
/// install is present and falls back to the rune backend when it is absent —
/// REQ-core-42: the rune backend is the default when no Herdr install is
/// present, so there is no default-backend hard failure), the seat's live
/// session is found by the backend terminal's name (the spawn-time name is the
/// seat's template or seat name), and the wait default is one place.
public enum AgentCommandHarness {
    public static let defaultWaitSeconds: Double = 600

    /// The dispatch-specific marker the off-cooperative-pool queue carries: the
    /// deterministic proof that a backend operation ran on the pool's own thread
    /// — the thread the async conductors hop backend operations onto — rather
    /// than on a Swift-concurrency cooperative thread. A raw pthread_t handle
    /// cannot be compared for thread identity across thread lifecycle events (or
    /// after thread reuse), so the queue's dispatch specific is the marker a
    /// backend operation — or a test reading the marker — checks.
    private final class OffCooperativePoolMarker: NSObject, @unchecked Sendable {}

    private static let offCooperativePoolMarker = OffCooperativePoolMarker()
    private static let offCooperativePoolSpecificKey = DispatchSpecificKey<OffCooperativePoolMarker>()
    private static let offCooperativePoolQueue = {
        let queue = DispatchQueue(label: "tob.agent-command-harness.off-cooperative-pool", qos: .userInitiated)
        queue.setSpecific(key: offCooperativePoolSpecificKey, value: offCooperativePoolMarker)
        return queue
    }()

    public static func waitSeconds(_ override: Double?) -> TimeInterval {
        guard let override, override > 0 else { return defaultWaitSeconds }
        return override
    }

    /// Whether the CURRENT thread is the off-cooperative-pool queue's thread —
    /// the thread the async conductors' backend operations run on after the hop
    /// (the pre-fix conductor ran the blocking backend call on a
    /// Swift-concurrency cooperative thread instead, which is what wedged the
    /// runner mid-suite). Read through the queue's dispatch specific: a raw
    /// pthread_t handle is not comparable for identity across thread lifecycle
    /// events, so the marker is the deterministic proof.
    public static func isOffCooperativePoolThread() -> Bool {
        DispatchQueue.getSpecific(key: offCooperativePoolSpecificKey) != nil
    }

    /// Run one conductor-facing backend operation OFF the Swift-concurrency
    /// cooperative pool and await its result: the operation executes on a
    /// dedicated serial queue's thread, so a blocking backend call — the rune's
    /// PTY send-and-settle poll loop, its teardown wait — never parks a
    /// cooperative thread. The backend trait stays synchronous and its public
    /// surface is unchanged; the async conductors hop through here instead of
    /// blocking the cooperative pool in the backend.
    public static func offCooperativePool<T>(
        _ operation: @escaping @Sendable () throws -> T
    ) async throws -> T {
        let hop = OffCooperativePoolHop<T>()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                hop.attach(continuation)
                Self.offCooperativePoolQueue.async { [operation] in
                    if hop.isCancelled() {
                        hop.settle(throwing: CancellationError())
                        return
                    }
                    do { try hop.settle(returning: try operation()) }
                    catch { hop.settle(throwing: error) }
                }
            }
        } onCancel: {
            hop.cancel()
        }
    }

    /// Carries a continuation to the hop's queue thread and resolves it exactly
    /// once — including with cancellation when the awaiting task is cancelled.
    private final class OffCooperativePoolHop<T>: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<T, Error>? = nil
        private var cancelled = false
        private var settled = false
        func attach(_ continuation: CheckedContinuation<T, Error>) { lock.lock(); self.continuation = continuation; lock.unlock() }
        func isCancelled() -> Bool { lock.lock(); defer { lock.unlock() }; return cancelled }
        func cancel() { lock.lock(); defer { lock.unlock() }; cancelled = true }
        func settle(returning value: sending T) throws {
            lock.lock(); defer { lock.unlock() }
            guard !settled else { return }
            settled = true
            continuation?.resume(returning: value)
        }
        func settle(throwing error: Error) {
            lock.lock(); defer { lock.unlock() }
            guard !settled else { return }
            settled = true
            continuation?.resume(throwing: error)
        }
    }

    /// The harness backend for a seat's configured backend: the Herdr backend
    /// when the seat is Herdr-bound (or unbound) and the Herdr install is
    /// present, the rune backend when the seat is rune-bound or the Herdr
    /// install is absent (the REQ-core-42 default-backend fallback). The
    /// backend is the seat's `harness` field that decides.
    public static func makeHarness(for seat: SeatsSeat, kit: TobKit, environment: [String: String]) throws -> any Harness {
        let kind = try backendKind(for: seat, environment: environment)
        switch kind {
        case "herdr":
            return try makeHerdrHarness(for: seat, kit: kit, environment: environment)
        case "rune":
            return try makeRuneBackendHarness(for: seat)
        default:
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
    }

    /// The Herdr backend for a seat (the Herdr install is present — the caller
    /// resolves the backend kind first).
    public static func makeHerdrHarness(for seat: SeatsSeat, kit: TobKit, environment: [String: String]) throws -> HerdrHarness {
        return HerdrHarness(client: HcClient(executable: kit.hcBinary), environment: environment)
    }

    /// The rune backend for a seat: an explicit `rune`/`rune-shell` binding, or
    /// the default-backend fallback when Herdr is absent (REQ-core-42). The
    /// templates home the backend resolves seat agent runtimes from is
    /// injectable (tests); the `HOME`-derived default applies in production.
    public static func makeRuneBackendHarness(for seat: SeatsSeat, templatesHome: URL? = nil) throws -> RuneHarness {
        // The backend itself is seat-agnostic once the backend kind resolved: an
        // explicit `rune`/`rune-shell` binding or the Herdr-absent default both
        // land here, so this builder does not re-guard the seat binding (the
        // explicit resolver `makeRuneHarness(for:)` does).
        return RuneHarness(sessionStore: nil, templatesHome: templatesHome)
    }

    /// The backend a seat's agent-driving verbs resolve to, by name: `herdr` or
    /// `rune`. A seat whose binding names `rune`/`rune-shell` resolves to the
    /// rune backend; a Herdr-bound (or unbound) seat resolves to Herdr when the
    /// Herdr install is present and to the rune backend when it is absent (the
    /// default). Any other binding refuses, naming the seat and the value.
    public static func backendKind(for seat: SeatsSeat, environment: [String: String]) throws -> String {
        switch seat.harness {
        case "rune", "rune-shell":
            return "rune"
        case "herdr", "":
            return Self.herdrInstallPresent(in: environment) ? "herdr" : "rune"
        default:
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
    }

    /// The backend one council round's advisors resolve to — the round-level
    /// answer to `backendKind(for:)` over a whole party: every advisor resolves
    /// to the rune backend (an explicit `rune`/`rune-shell` binding, or the
    /// Herdr-absent default — REQ-core-42) or every advisor resolves to the
    /// Herdr backend (the Herdr install present). A mixed party — advisors on
    /// both — refuses honestly, naming the seats and their backends: one harness
    /// per round is the trait's current shape, and a round through two backends
    /// is future work.
    public static func councilBackendKind(for advisors: [CouncilFanout.CouncilAdvisor], environment: [String: String]) throws -> String {
        let kinds = try advisors.map { try backendKind(for: $0.seat, environment: environment) }
        let allRune = kinds.allSatisfy { $0 == "rune" }
        let allHerdr = kinds.allSatisfy { $0 == "herdr" }
        guard allRune || allHerdr else {
            throw AgentDrivingError.mixedCouncilBackend(seats: advisors.map { $0.seatName }, backends: kinds)
        }
        return allRune ? "rune" : "herdr"
    }

    /// Backend selection (rune port stage 4): the `rune` backend for a seat whose
    /// harness binding names one (`rune`, `rune-shell`) — the Swift port's local
    /// PTY child facade (`RuneHarness`). The herdr backend answers `herdr` seats
    /// through `makeHarness` above; a rune seat is answered here, and a seat bound
    /// to any other harness still refuses.
    public static func makeRuneHarness(for seat: SeatsSeat) throws -> RuneHarness {
        guard ["rune", "rune-shell"].contains(seat.harness) else {
            throw AgentDrivingError.unimplementedHarness(seat: seat.name, harness: seat.harness)
        }
        return RuneHarness()
    }

    /// The Herdr-core-style templates directory for one environment: the Herdr
    /// install's own template home (`<home>/.config/herdr-core/templates`, the
    /// same resolution the Herdr backend's `hc run <template>` uses), mirrored in
    /// the tob repo's `herdr-templates/`.
    static func templatesHome(in environment: [String: String]) -> URL {
        TobKit.resolvedHomeDirectory(in: environment).appendingPathComponent(".config/herdr-core/templates", isDirectory: true)
    }

    /// Resolve a seat's agent runtime into the argv a backend launches for a
    /// template-backed agent turn: the seat's Herdr template's `command:`
    /// front-matter line, tokenized into an argv (`pi --model omlx/Qwen4-35B-A3B-oQ6e-mtp:high`
    /// → `["pi", "--model", "omlx/Qwen4-35B-A3B-oQ6e-mtp:high"]`), with the executable
    /// resolved from the environment's PATH when it is not already absolute.
    /// Refuses honestly naming the seat and the template when the template file
    /// is missing or carries no command line — the launch never silently wraps
    /// task prose in a shell.
    public static func runtimeArgv(for seat: SeatsSeat, environment: [String: String]) throws -> [String] {
        guard let template = seat.template, !template.isEmpty else {
            throw AgentDrivingError.seatWithoutTemplate(seat: seat.name)
        }
        let templatesHome = Self.templatesHome(in: environment)
        return try Self.runtimeArgv(forTemplate: template, templatesHome: templatesHome, environment: environment, seat: seat.name)
    }

    /// The agent runtime argv a template launch runs: the template file's
    /// `command:` front-matter line, tokenized, executable resolved from the
    /// environment's PATH when it is not already an absolute path. The template
    /// file resolves the way the body loader does (installed templates home
    /// first, repo mirror `herdr-templates/` fallback). Throws the honest
    /// refusal when the template is missing or carries no command line.
    public static func runtimeArgv(
        forTemplate template: String,
        templatesHome: URL,
        environment: [String: String],
        seat: String
    ) throws -> [String] {
        let trimmedTemplate = template.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTemplate.isEmpty { throw AgentDrivingError.seatWithoutTemplate(seat: seat) }
        let url = try TemplateBodyLoader.resolveTemplateFile(
            template: trimmedTemplate,
            templatesHome: templatesHome,
            mirror: TemplateBodyLoader.mirrorDirectory(in: environment),
            seat: seat
        )
        let contents = (try? String(contentsOfFile: url.path, encoding: .utf8)) ?? ""
        guard let commandLine = Self.templateCommandLine(in: contents) else {
            throw AgentDrivingError.templateUnresolved(seat: seat, template: trimmedTemplate, reason: "the template carries no `command:` line")
        }
        var argv = Self.argvTokens(from: commandLine)
        guard !argv.isEmpty else { throw AgentDrivingError.templateUnresolved(seat: seat, template: trimmedTemplate, reason: "the template's `command:` line is empty") }
        if !argv[0].hasPrefix("/") { argv[0] = Self.absoluteExecutablePath(argv[0], in: environment) ?? argv[0] }
        return argv
    }

    /// The template file's `command:` front-matter line, or nil before the
    /// front matter closes (the YAML front matter opens and closes on a line
    /// that is exactly `---`).
    private static func templateCommandLine(in contents: String) -> String? {
        let lines = contents.components(separatedBy: "\n")
        var index = 0
        if index < lines.count, lines[index].trimmingCharacters(in: .whitespacesAndNewlines) == "---" { index += 1 }
        var commandLine: String?
        var frontMatterClosed = false
        while index < lines.count {
            let line = lines[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if line == "---" { frontMatterClosed = true; break }
            if let colon = line.firstIndex(of: ":") {
                let key = String(line[..<colon]).trimmingCharacters(in: .whitespacesAndNewlines)
                if key == "command" { commandLine = String(line[line.index(after: colon)...]).trimmingCharacters(in: .whitespacesAndNewlines) }
            }
            index += 1
        }
        guard frontMatterClosed, let commandLine, !commandLine.isEmpty else { return nil }
        return commandLine
    }

    /// Tokenize a `command:` line into argv tokens: whitespace-separated
    /// runs, double-quoted runs kept whole.
    static func argvTokens(from commandLine: String) -> [String] {
        commandLine.split(whereSeparator: { $0.isWhitespace }).map { token -> String in
            var value = String(token)
            while value.count > 1, value.hasPrefix("\""), value.hasSuffix("\"") { value = String(value.dropFirst().dropLast()) }
            return value
        }
    }

    /// Resolve an executable name against the environment's `PATH`.
    static func absoluteExecutablePath(_ name: String, in environment: [String: String]) -> String? {
        if let path = environment["PATH"], !path.isEmpty {
            for dir in path.split(separator: ":") {
                let candidate = URL(fileURLWithPath: String(dir)).appendingPathComponent(name).path
                var isDirectory = ObjCBool(false)
                if FileManager.default.fileExists(atPath: candidate, isDirectory: &isDirectory),
                   !isDirectory.boolValue,
                   FileManager.default.isExecutableFile(atPath: candidate) {
                    return candidate
                }
            }
        }
        return nil
    }

    /// Whether the Herdr install this conductor can shell to is present on this
    /// machine (the Herdr backend's own presence precondition; absence is the
    /// state the rune default answers).
    public static func herdrInstallPresent(in environment: [String: String]) -> Bool {
        if let override = environment["TOB_HC"], !override.isEmpty, Self.isExecutableFile(atPath: override) { return true }
        if let path = environment["PATH"], !path.isEmpty, let fromPath = Self.executableOnPath("hc", environment: environment) { return true }
        let home = TobKit.resolvedHomeDirectory(in: environment)
        return Self.isExecutableFile(atPath: home.appendingPathComponent(".local/bin/hc", isDirectory: false).path)
    }

    private static func isExecutableFile(atPath path: String) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else { return false }
        guard !isDirectory.boolValue else { return false }
        return FileManager.default.isExecutableFile(atPath: path)
    }

    private static func executableOnPath(_ name: String, environment: [String: String]) -> String? {
        guard let path = environment["PATH"], !path.isEmpty else { return nil }
        for dir in path.split(separator: ":") {
            let candidate = URL(fileURLWithPath: String(dir)).appendingPathComponent(name)
            var isDirectory: ObjCBool = false
            if FileManager.default.fileExists(atPath: candidate.path, isDirectory: &isDirectory),
               !isDirectory.boolValue,
               FileManager.default.isExecutableFile(atPath: candidate.path) {
                return candidate.path
            }
        }
        return nil
    }

    /// The seat's live session, if any: `hc ls --json` terminals carry the
    /// spawn-time name; a seat's sessions are the live ones whose name matches
    /// the seat's spawn name (template when set, else the seat name).
    public static func liveSession<H: Harness>(for seat: SeatsSeat, harness: H) throws -> String? where H.SessionID == String {
        try liveSessions(for: seat, harness: harness).first
    }

    /// The tob-owned spawn-time terminal name for a seat: namespaced so two
    /// seats sharing a template (and any hand-launched `hc run --name
    /// <template>` terminal) are distinct sessions (corvid-agent #58 finding 2).
    public static func spawnName(for seat: SeatsSeat) -> String {
        return "tob-\(seat.name)"
    }

    /// Every live session belonging to the seat, by the tob-owned spawn name.
    public static func liveSessions<H: Harness>(for seat: SeatsSeat, harness: H) throws -> [String] where H.SessionID == String {
        let spawnName = spawnName(for: seat)
        return try harness.ls().filter {
            $0.state.lowercased() == "live" && $0.name == spawnName
        }.map { $0.address }
    }

    /// The seat's live sessions as backend session refs (identity + state) —
    /// the seat-scoped `ls` the stop verb tears down from.
    public static func liveRefs<H: Harness>(harness: H, seat: SeatsSeat) throws -> [SessionRef] where H.SessionID == String {
        let spawnName = AgentCommandHarness.spawnName(for: seat)
        return try harness.ls().filter {
            $0.state.lowercased() == "live" && $0.name == spawnName
        }
    }

    /// The `tob harness run` launch semantics as one shared seam (REQ-core-52,
    /// party-harness-driving): the seat's `harness` binding decides the backend,
    /// the launch is the Harness trait's spawn plus the launch-turn wait, and
    /// the outcome is the backend's honest answer. The conductor's party,
    /// quest and send legs AND the `tob harness run` command both launch
    /// through here — no conductor path shells out to `hc run` directly; the
    /// herdr backend's own `hc` stays inside HerdrHarness (Leif's scope
    /// approval: the conductor never calls `hc run`, HerdrHarness keeps its
    /// `hc`).
    ///
    /// - `sessionName` is the spawn-time session name (the conductor legs pass
    ///   the tob-owned `tob-<seat>` spawn name; `tob harness run` names the
    ///   session its template or seat name, as it always has). The default is
    ///   the seat's spawn name.
    /// - `runtime` is the resolved agent runtime argv for a template-backed
    ///   launch (the rune backend); a Herdr launch ignores it (the task goes
    ///   through the template itself).
    public static func launchThroughHarnessRun<H: Harness>(
        harness: H,
        seat: SeatsSeat,
        task: String,
        cwd: URL?,
        timeout: TimeInterval?,
        runtime: [String]? = nil,
        sessionName: String? = nil
    ) throws -> (sessionID: String, outcome: Outcome) where H.SessionID == String, H.TurnHandle == HarnessTurn, H.SpawnOptions == HarnessSpawnOptions {
        let name = sessionName ?? spawnName(for: seat)
        let options = HarnessSpawnOptions(
            background: true,
            timeout: timeout,
            template: seat.template,
            runtime: runtime,
            sessionTag: name
        )
        let (sessionID, launchHandle) = try harness.spawn(name: name, task: task, cwd: cwd, options: options)
        let outcome = try harness.wait(launchHandle, timeout: timeout)
        return (sessionID, outcome)
    }

    /// Spawn a named task session through the seat's backend and return the
    /// session id plus its launch handle (the task-less-launch shape returns a
    /// turn-less handle, which the caller waits for the honest `.noTurn`).
    public static func spawn<H: Harness>(
        harness: H,
        name: String,
        task: String,
        cwd: URL?,
        options: HarnessSpawnOptions
    ) throws -> (String, HarnessTurn) where H.SessionID == String, H.TurnHandle == HarnessTurn, H.SpawnOptions == HarnessSpawnOptions {
        return try harness.spawn(name: name, task: task, cwd: cwd, options: options)
    }

    /// Submit one turn's text through the seat's backend and return its turn
    /// handle (the settle lives in the backend's wait).
    public static func send<H: Harness>(
        harness: H,
        session: String,
        text: String
    ) throws -> HarnessTurn where H.SessionID == String, H.TurnHandle == HarnessTurn {
        return try harness.send(session, text: text)
    }

    /// Wait on a turn handle through the seat's backend, honouring the
    /// conductor-side deadline.
    public static func wait<H: Harness>(
        harness: H,
        turn: HarnessTurn,
        timeout: TimeInterval?
    ) throws -> Outcome where H.SessionID == String, H.TurnHandle == HarnessTurn {
        return try harness.wait(turn, timeout: timeout)
    }

    /// Teardown one session through the seat's backend (idempotent at the
    /// backend; a second kill on the same session is a no-op success).
    public static func kill<H: Harness>(harness: H, session: String) throws where H.SessionID == String {
        try harness.kill(session)
    }

    /// The owning-process teardown for ONE council round: wrap the round with a
    /// defer that tears down each advisor the round convened through the seat's
    /// backend — one best-effort kill per advisor's spawn-name session, honest
    /// errors, never masking the round's outcome — so the owning process does not
    /// leave its sessions behind. The defer covers the round's return AND its
    /// throw: a round that failed still reaps the sessions it spawned. The herdr
    /// leg keeps today (the herdr terminals persist and the suite's stop step
    /// owns them).
    public static func runRuneCouncilOwningTeardown<HarnessType: Harness>(
        harness: HarnessType,
        advisors: [CouncilFanout.CouncilAdvisor],
        round: @escaping () async throws -> CouncilFanout.CouncilRoundOutcome
    ) async throws -> CouncilFanout.CouncilRoundOutcome where HarnessType.SpawnOptions == HarnessSpawnOptions, HarnessType.Transcript == HarnessTranscript, HarnessType.SessionID == String {
        defer {
            // ONE FIX (ci-freeze-diagnostic): the owning process tears the round's
            // rune sessions down before it exits; best effort, an error here is
            // honest and never masks the round's result (the defer covers the
            // round's throw path as well).
            for advisor in advisors {
                try? AgentCommandHarness.kill(harness: harness, session: AgentCommandHarness.spawnName(for: advisor.seat))
            }
        }
        return try await round()
    }

    /// The owning-process teardown for ONE driven session: after a drive
    /// settles — done or error — the owning process tears the session it spawned
    /// down through the seat's backend (the rune backend is process-local; the
    /// owning process tears its rune sessions down before it exits), best effort:
    /// an error here is honest and never masks the drive's outcome. The drive's
    /// error path reaps through the seat's live session, since the drive throws
    /// before it returns the session id it spawned.
    public static func reapDrivenSession<H: Harness>(harness: H, session: String?) throws where H.SessionID == String {
        guard let session, !session.isEmpty else { return }
        try kill(harness: harness, session: session)
    }

    /// Spawn-if-needed → consume-the-launch → send → wait, through the seat's
    /// backend: the driven agent's session id and the turn outcome. One shared
    /// flow for every agent-driving verb that sends a turn (send, do quest), so
    /// the backend choice stays in one place.
    public static func driveSend<H: Harness>(
        harness: H,
        seat: SeatsSeat,
        launchTask: String,
        sendText: String,
        timeout: TimeInterval,
        cwd: URL?,
        runtime: [String]? = nil
    ) async throws -> (sessionID: String, outcome: Outcome) where H.SessionID == String, H.TurnHandle == HarnessTurn, H.SpawnOptions == HarnessSpawnOptions {
        // The drive is a spawn → launch-wait → send → send-wait sequence and
        // every backend call in it blocks (the rune's PTY poll loop / teardown
        // wait). It is called from async conductors, so it must not park a
        // cooperative thread: the whole sequence runs off the cooperative pool
        // and the async caller awaits it.
        let driven = try await AgentCommandHarness.offCooperativePool {
            try AgentCommandHarness.driveSendBlocking(harness: harness, seat: seat, launchTask: launchTask, sendText: sendText, timeout: timeout, cwd: cwd, runtime: runtime)
        }
        return driven
    }

    private static func driveSendBlocking<H: Harness>(
        harness: H,
        seat: SeatsSeat,
        launchTask: String,
        sendText: String,
        timeout: TimeInterval,
        cwd: URL?,
        runtime: [String]? = nil
    ) throws -> (sessionID: String, outcome: Outcome) where H.SessionID == String, H.TurnHandle == HarnessTurn, H.SpawnOptions == HarnessSpawnOptions {
        let live = try liveRefs(harness: harness, seat: seat)
        var sessionID = ""
        if let first = live.first {
            sessionID = first.address
        } else {
            guard let template = seat.template, !template.isEmpty else {
                throw AgentDrivingError.seatWithoutTemplate(seat: seat.name)
            }
            // The conductor's spawn-if-needed launch runs through the shared
            // `tob harness run` launch seam: the seat's `harness` binding
            // decides the backend and the launch is the Harness trait's spawn
            // plus the launch-turn wait — no conductor path shells out to
            // `hc run` directly (the herdr backend's own `hc` stays inside
            // HerdrHarness). What the launch runs: the Herdr backend runs the
            // prose launch task through `hc run <template> <task>`; a resolved
            // runtime (the rune backend) takes the launch — the runtime spawns
            // with NO task text and the task text goes out as the session's
            // first send after the launch. A task-less launch (the runtime's)
            // then delivers the task via send.
            let spawnTask: String = runtime != nil ? "" : launchTask
            let launched = try launchThroughHarnessRun(
                harness: harness,
                seat: seat,
                task: spawnTask,
                cwd: cwd,
                timeout: timeout,
                runtime: runtime,
                sessionName: AgentCommandHarness.spawnName(for: seat)
            )
            sessionID = launched.sessionID
        }
        let sendHandle = try send(harness: harness, session: sessionID, text: sendText)
        let outcome = try wait(harness: harness, turn: sendHandle, timeout: timeout)
        return (sessionID, outcome)
    }
}

public enum AgentDrivingError: Error, CustomStringConvertible {
    case unimplementedHarness(seat: String, harness: String)
    case unknownSeat(name: String, seatsFile: String)
    case seatWithoutTemplate(seat: String)
    case templateUnresolved(seat: String, template: String, reason: String)
    case mixedCouncilBackend(seats: [String], backends: [String])
    /// q-14-2 report channel: a rune-bound seat's sessions are daemon-owned —
    /// there is no process-local address space to send an address into when
    /// the daemon is not serving.
    case addressNeedsDaemon(seat: String, address: String)

    public var description: String {
        switch self {
        case .unimplementedHarness(let seat, let harness):
            return "agent: seat \(seat) names harness \(harness), which tob does not implement yet (only herdr) — no session was touched"
        case .unknownSeat(let name, let seatsFile):
            return "agent: unknown agent: \(name) (no seat named \(name) in the seats config — the roster is the one seats file \(seatsFile), overridable with TOB_SEATS)"
        case .seatWithoutTemplate(let seat):
            return "seat \(seat) has no template to launch — set template in its tob.toml table, or send to an already-live session"
        case .templateUnresolved(let seat, let template, let reason):
            return "agent: seat \(seat) cannot launch its agent runtime from template \(template) — \(reason) (no session was started)"
        case .mixedCouncilBackend(let seats, let backends):
            return "mixed council — seats \(seats.joined(separator: ", ")) resolve to backends \(backends.joined(separator: ", ")) — one harness per round is the trait's current shape (a round through two backends is future work)"
        case .addressNeedsDaemon(let seat, let address):
            return "seat \(seat) is rune-bound — its sessions are daemon-owned, so address \(address) cannot be reached from this process (start the daemon with: tob daemon run, or send to a herdr terminal address)"
        }
    }
}
extension AgentCommandHarness {
    /// Resolve a character/agent name onto its configured seat through the one
    /// seats config roster. A name that is not a configured seat refuses plainly
    /// — there is no built-in character fallback (agent-safety-1 scope 2 roster
    /// de-hardcoding; TOB-6).
    public static func seat(forName name: String) throws -> SeatsSeat {
        let kit = TobKit()
        let env = ProcessInfo.processInfo.environment
        let seats = try SeatsConfig.seats(inHome: SeatsConfig.configHome(in: env), env: env["TOB_SEATS"])
        guard let seat = seats.first(where: { $0.name == name }) else {
            throw AgentDrivingError.unknownSeat(name: name, seatsFile: SeatsConfig.configHome(in: env).appendingPathComponent("tob.toml", isDirectory: false).path)
        }
        return seat
    }

}
