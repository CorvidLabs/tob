import Foundation
#if canImport(Darwin)
import Darwin
#elseif canImport(Glibc)
import Glibc
#endif

// MARK: - Text-to-image workflow

/// One model wired into the ComfyUI text-to-image backend, with its loader, latent size, steps and CFG.
public struct ComfyUITextToImageModel: @unchecked Sendable {
    /// The `--model` token, e.g. `"sd15"`.
    public let model: String
    /// The ComfyUI loader class type that loads this model.
    public let loaderClassType: String
    /// The model file (checkpoint) or diffusers repo name the loader points at.
    public let modelName: String
    /// The square latent size, in pixels, the workflow starts from.
    public let latentWidth: Int
    public let latentHeight: Int
    /// The inference steps.
    public let steps: Int
    /// The classifier-free guidance.
    public let cfg: Double

    public init(model: String, loaderClassType: String, modelName: String, latentWidth: Int, latentHeight: Int, steps: Int, cfg: Double) {
        self.model = model
        self.loaderClassType = loaderClassType
        self.modelName = modelName
        self.latentWidth = latentWidth
        self.latentHeight = latentHeight
        self.steps = steps
        self.cfg = cfg
    }
}

// MARK: - Local subprocess

/// Errors from running a local helper subprocess (e.g. the shaded 3D-toy restyle renderer).
public enum LocalSubprocessError: Error, CustomStringConvertible, @unchecked Sendable {
    /// The child exited with a non-zero status — e.g. the watchdog killed it.
    case nonzeroExit(Int)

    public var description: String {
        switch self {
        case .nonzeroExit(let status):
            return "local subprocess exited with status \(status)"
        }
    }
}

/// Run one local helper subprocess, draining both pipes at the same time and killing the child at
/// `timeout` seconds.
///
/// The watchdog starts before the pipes are drained, so a child that hangs cannot stall the drain
/// forever. Returns the child's stdout and stderr; throws `LocalSubprocessError.nonzeroExit` when
/// the child exited with a non-zero status (e.g. the watchdog killed it).
///
/// - `onChildStarted`: called once with the child's pid after it is spawned, so a caller can
///   register it for signal forwarding; nil by default (the child's pid stays private).
public func runLocalSubprocess(executable: String, arguments: [String], timeout: Int, onChildStarted: (@Sendable (Int32) -> Void)? = nil) async throws -> (String, String) {
    let task = Process()
    task.executableURL = URL(fileURLWithPath: executable)
    task.arguments = arguments
    let outPipe = Pipe()
    let errPipe = Pipe()
    task.standardOutput = outPipe
    task.standardError = errPipe
    try task.run()
    onChildStarted?(task.processIdentifier)

    let drainQueue = DispatchQueue(label: "tob.comfyui.subprocess-drain", qos: .userInitiated, attributes: .concurrent)
    // The kill timer must not share the queue that blocks in waitUntilExit.
    // A concurrent queue that cannot start another thread never runs the timer,
    // the child lives, and xctest sits in waitUntilExit until CI kills it.
    let watchdogQueue = DispatchQueue(label: "tob.comfyui.subprocess-watchdog")

    // Watchdog: kill the child when it runs past the timeout. Dispatch-based,
    // NOT a cooperative Task.sleep: on a loaded runner the concurrency pool can
    // be fully occupied by other tests, the sleep never resumes, the child is
    // never killed, and the whole xctest wedges past the CI watchdog (caught
    // live on the CI runner at PR-#114: main parked in waitUntilExit forever).
    let pid = task.processIdentifier
    let deadline = max(timeout, 1)
    // Signal the pid directly and NEVER touch task.isRunning in the watchdog:
    // Foundation's isRunning polls waitpid(WNOHANG), which can REAP the child —
    // and a waitUntilExit that runs after someone else reaped it never gets the
    // exit notification and parks forever (sampled locally: the drain thread
    // sat in NSConcreteTask waitUntilExit for minutes while the child was long
    // gone — the same class wedged the Linux CI exit). An unconditional kill is
    // safe: signalling a dead or already-reaped pid is a harmless ESRCH, and
    // the drain thread below stays the single waitUntilExit owner.
    let watchdog = DispatchWorkItem { _ = kill(pid, SIGTERM) }
    let killHard = DispatchWorkItem { _ = kill(pid, SIGKILL) }
    watchdogQueue.asyncAfter(deadline: .now() + .seconds(deadline), execute: watchdog)
    watchdogQueue.asyncAfter(deadline: .now() + .seconds(deadline + 5), execute: killHard)

    // Drain both pipes at the same time, so a chatty child cannot fill one pipe and deadlock.
    // The blocking reads and waitUntilExit run OFF the Swift-concurrency
    // cooperative pool (a dedicated dispatch queue, the same hop the council
    // conductor uses): a blocking read parking a cooperative thread starves the
    // pool under load, and the watchdog's sleep then never runs — the drain
    // deadlocks and the whole process freezes (the CI-runner xctest hangs).
    func hop<T: Sendable>(_ operation: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { continuation in
            drainQueue.async { continuation.resume(returning: operation()) }
        }
    }
    async let outRead: Data = hop { outPipe.fileHandleForReading.readDataToEndOfFile() }
    async let errRead: Data = hop { errPipe.fileHandleForReading.readDataToEndOfFile() }
    let outData = await outRead
    let errData = await errRead
    // The raw reap replaces waitUntilExit: Foundation's runloop-based exit
    // event can be MISSED when the child dies just before the wait (sampled
    // live — the PR #157 run-1 wedge: this drain thread parked in
    // NSConcreteTask waitUntilExit for minutes with the child long dead and
    // reaped). The bounded raw waitpid poll asks the kernel directly and
    // cannot miss. Its backstop sits past the watchdog's own schedule (SIGTERM
    // at deadline, SIGKILL at deadline+5) as the last-resort kill; after a
    // normal exit the poll reaps immediately and the cancelled work items
    // never fire.
    let reap = await hop { reapChild(task, backstop: Double(deadline) + 10) }
    watchdog.cancel()
    killHard.cancel()

    let output = String(decoding: outData, as: UTF8.self)
    let errorOutput = String(decoding: errData, as: UTF8.self)
    guard reap.exitCode == 0 else {
        throw LocalSubprocessError.nonzeroExit(Int(reap.exitCode))
    }
    return (output, errorOutput)
}

// MARK: - Upload MIME type

/// The upload MIME type for an image, from its file extension: png, jpg/jpeg or webp.
/// Returns nil for anything else, so the caller can reject with the accepted list.
public func comfyMIMEType(forFileName fileName: String) -> String? {
    switch (fileName as NSString).pathExtension.lowercased() {
    case "png":
        return "image/png"
    case "jpg", "jpeg":
        return "image/jpeg"
    case "webp":
        return "image/webp"
    default:
        return nil
    }
}

// MARK: - GLB output naming

/// The `.glb` filename for a 3D run: `<name>.glb`, or the next free `<name>-2.glb`, `<name>-3.glb`,
/// and so on when an earlier model already exists at `<out>/<name>.glb`. Never overwrite an
/// earlier model.
public func glbFilename(forName name: String, existingFilenames: Set<String>) -> String {
    var candidate = "\(name).glb"
    var suffix = 2
    while existingFilenames.contains(candidate) {
        candidate = "\(name)-\(suffix).glb"
        suffix += 1
    }
    return candidate
}
