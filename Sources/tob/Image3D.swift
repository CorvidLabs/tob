import ArgumentParser
import Foundation
import TobKit

/**
 * `tob image 3d <image>` — turn a picture into a 3D model (.glb).
 *
 * Drives the local ComfyUI image-to-3D workflow (`3d_pixal3d_trellis2_image_to_model`,
 * ComfyUI 0.46) through the ComfyUI HTTP API at `http://127.0.0.1:8188`, then downloads
 * the saved `.glb` into `--out`.
 */
struct Image3D: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "3d",
        abstract: "Turn a picture into a 3D model (.glb) with the local ComfyUI image-to-3D workflow."
    )

    @Argument(help: "Path to the input image.")
    var image: String

    @Option(name: .shortAndLong, help: "3D engine: pixal3d (follow the picture closely; best after --restyle) or trellis2 (invent a full 3D shape; an option to try — on flat pixel art it came out flatter than pixal3d). Default: pixal3d.")
    var engine: ComfyUIEngine?

    @Option(name: .shortAndLong, help: "Output model name prefix (default: the image file's base name).")
    var name: String?

    @Option(name: .shortAndLong, help: "Shaded 3D-toy render (qwen-image-2.1) before the 3D step; for flat art like pixel art, icons and logos. Describe the subject; the render is made from your description.")
    var restyle: String?

    @Option(name: .shortAndLong, help: "Seed for the samplers (default: the workflow's own seeds).")
    var seed: Int?

    @Option(name: .shortAndLong, help: "Output directory (default: ~/Pictures/TOB/3d).")
    var out: String?

    @Option(name: .long, help: "ComfyUI server base URL (default: http://127.0.0.1:8188).")
    var server: String?

    @Option(name: .shortAndLong, help: "Timeout in seconds (default: 1800).")
    var timeout: Int?

    @Flag(help: "Open the saved .glb with Finder.")
    var open: Bool = false

    mutating func run() async throws {
        // Arm the signal watch for the whole run so a SIGTERM/SIGINT stops the own ComfyUI job
        // (and the restyle child, while it runs) and the command exits 128+signum (REQ-core-28).
        let watchToken = SignalWatch.arm()
        defer { watchToken.disarm() }

        let kit = TobKit()
        let fm = FileManager.default
        let imageURL = URL(fileURLWithPath: image)
        guard fm.fileExists(atPath: imageURL.path) else {
            FileHandle.standardError.write(Data("tob image 3d: no such image at \(imageURL.path)\n".utf8))
            throw ExitCode(1)
        }

        let engineValue = engine ?? .pixal3d

        let stem = (imageURL.lastPathComponent as NSString).deletingPathExtension
        let namePrefix = name ?? stem
        let outDir = URL(fileURLWithPath: out ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/3d", isDirectory: true).path)
        try fm.createDirectory(at: outDir, withIntermediateDirectories: true, attributes: nil)

        guard let mimeType = comfyMIMEType(forFileName: imageURL.lastPathComponent) else {
            FileHandle.standardError.write(Data("tob image 3d: unsupported image type '\(imageURL.pathExtension)'; accepted types: png, jpg/jpeg, webp.\n".utf8))
            throw ExitCode(1)
        }

        let timeoutSeconds = max(timeout ?? 1800, 1)

        // Probe the server before the expensive restyle render, so a down
        // ComfyUI fails fast instead of after the minutes-long `image generate`
        // subprocess has finished.
        let baseURL = ComfyUIClient.baseURL(from: server)
        let client = ComfyUIClient(baseURL: baseURL)
        do {
            _ = try await client.systemStats()
        } catch {
            FileHandle.standardError.write(Data("ComfyUI isn't running at \(baseURL.absoluteString); start it in the comfyui terminal\n".utf8))
            throw ExitCode(1)
        }

        var restyledImage: URL?
        var restyleTempDir: URL?
        defer {
            if let tempDir = restyleTempDir, fm.fileExists(atPath: tempDir.path) {
                try? fm.removeItem(at: tempDir)
            }
        }
        if let restyle, !restyle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let tempDir = fm.temporaryDirectory.appendingPathComponent("tob-restyle-\(UUID().uuidString)", isDirectory: true)
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true, attributes: nil)
            restyleTempDir = tempDir
            let restyledURL = try await restyleImage(description: restyle, in: tempDir, timeout: timeoutSeconds, signalToken: watchToken)
            print("[tob image 3d] restyled: \(restyledURL.path)")
            restyledImage = restyledURL
        }

        let sourceURL = restyledImage ?? imageURL
        let fileData = try Data(contentsOf: sourceURL)
        let upload = try await client.uploadImage(fileData: fileData, fileName: sourceURL.lastPathComponent, mimeType: comfyMIMEType(forFileName: sourceURL.lastPathComponent) ?? mimeType, subfolder: "tob")
        let imageName = "\(upload.subfolder)/\(upload.name)"

        let nodes = try ComfyUIWorkflow.nodes()
        let patched = try ComfyUIWorkflow.patched(nodes: nodes, engine: engineValue, imageName: imageName, filenamePrefix: "3d/\(namePrefix)", seed: seed)
        let saveNodeId = try ComfyUIWorkflow.saveNodeId(in: patched)
        let queue = try await client.queuePrompt(workflow: patched, clientId: "tob")
        if let nodeErrors = queue.nodeErrors, !nodeErrors.isEmpty {
            for (nodeId, error) in nodeErrors.sorted(by: { $0.key < $1.key }) {
                let reason = error.errors?.first
                FileHandle.standardError.write(Data("[tob image 3d] ComfyUI rejected the workflow: node \(nodeId) (\(error.classType ?? "?")) — \(reason?.message ?? "unknown error")\n".utf8))
            }
            throw ExitCode(1)
        }
        guard let promptId = queue.promptId else {
            FileHandle.standardError.write(Data("[tob image 3d] ComfyUI queue reply had no prompt id\n".utf8))
            throw ExitCode(1)
        }

        let deadline = Date().addingTimeInterval(TimeInterval(timeoutSeconds))
        let startedAt = Date()
        var lastProgressAt: Double = 0
        var entry: ComfyUIHistoryEntry?
        var state = ComfyUIHistoryState.notDone
        var consecutiveFailures = 0
        while state == .notDone {
            // A signal on the command ends the run after stopping the own job: one plain line
            // naming the signal and the stop outcome, then 128+signum.
            let signum = watchToken.current()
            if signum != 0 {
                let note = await client.stopOutcomeNote(for: promptId, clientId: "tob")
                FileHandle.standardError.write(Data("[tob image 3d] cancelled by \(Shell.signalName(signum)); \(note)\n".utf8))
                throw ExitCode(Int32(128 + signum))
            }
            var history: ComfyUIHistoryResponse?
            do {
                history = try await client.fetchHistory(promptId: promptId)
                consecutiveFailures = 0
            } catch {
                // One transient error should not abort a job that is minutes into rendering.
                consecutiveFailures += 1
                if consecutiveFailures >= 5 || Date() >= deadline {
                    FileHandle.standardError.write(Data("[tob image 3d] stopped waiting for ComfyUI after \(consecutiveFailures) failed history polls.\n".utf8))
                    throw ExitCode(1)
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
                continue
            }
            entry = comfyHistoryEntry(forPromptId: promptId, in: history ?? [:])
            state = comfyHistoryState(for: entry)
            if state == .notDone {
                let now = Date()
                let elapsed = now.timeIntervalSince(startedAt)
                if elapsed - lastProgressAt >= 30 {
                    print("[tob image 3d] waiting for ComfyUI… \(Int(elapsed.rounded(.toNearestOrAwayFromZero)))s elapsed")
                    lastProgressAt = elapsed
                }
                if now >= deadline {
                    // The existing line, extended with the stop outcome; still exit 1.
                    let note = await client.stopOutcomeNote(for: promptId, clientId: "tob")
                    FileHandle.standardError.write(Data("[tob image 3d] timed out after \(timeoutSeconds) seconds waiting for ComfyUI; \(note).\n".utf8))
                    throw ExitCode(1)
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
        // The wait is over: the watch's job (stop the own job on a signal) is done, so a signal
        // in the download/save phase gets the pre-change default behaviour.
        watchToken.disarm()

        guard state == .success, let entry else {
            if state == .failed {
                let reason = comfyFailureReason(for: entry?.status?.messages) ?? "unknown error"
                print("[tob image 3d] ComfyUI job failed: \(reason)")
            }
            throw ExitCode(1)
        }

        guard let saved = comfySavedOutput(in: entry, saveNodeId: saveNodeId), let filename = saved.filename, let subfolder = saved.subfolder else {
            FileHandle.standardError.write(Data("[tob image 3d] ComfyUI reported no saved 3D model.\n".utf8))
            throw ExitCode(1)
        }
        let data = try await client.downloadOutput(filename: filename, subfolder: subfolder, type: saved.type ?? "output")
        let existingFilenames = Set((try? fm.contentsOfDirectory(at: outDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]))?.map { $0.lastPathComponent } ?? [])
        let destination = outDir.appendingPathComponent(glbFilename(forName: namePrefix, existingFilenames: existingFilenames), isDirectory: false)
        try data.write(to: destination)
        print("[tob image 3d] saved: \(destination.path)")
        if let restyledImage {
            let restyledCopy = outDir.appendingPathComponent("\(namePrefix)-restyled.png", isDirectory: false)
            try fm.copyItem(at: restyledImage, to: restyledCopy)
        }
        if open {
            _ = try Shell.run("/usr/bin/open", arguments: [destination.path])
        }
    }

    /// This binary's own executable path, from the bundle instead of the
    /// invocation string (which may be relative or a symlink). The result is
    /// never resolved, and that is safe HERE because the path is only ever
    /// exec'd — the restyle subprocess — and exec follows symlinks, so a
    /// shim or `~/.local/bin` launch still spawns the real binary. Do not
    /// reuse this helper to locate resources next to the binary; that use
    /// would need a resolved path (the main bundle is not documented as
    /// symlink-resolved).
    internal static func tobExecutablePath() -> String {
        Bundle.main.executableURL?.path ?? CommandLine.arguments[0]
    }

    /// Run this binary's own `image generate --model qwen-image-2.1` as a subprocess in `tempDir`,
    /// producing a shaded 3D-toy render; return the saved PNG path.
<<<<<<< HEAD
    private func restyleImage(description: String, in tempDir: URL, timeout: Int) async throws -> URL {
        let executable = URL(fileURLWithPath: Self.tobExecutablePath()).standardizedFileURL
=======
    ///
    /// The child's pid is registered with the signal watch while it runs, so a SIGTERM/SIGINT on
    /// the command reaches the child (which forwards it to its own Python child). A child that
    /// dies by the forwarded signal exits 128+signum — or the raw signum, when the signal lands
    /// in the child's startup window, before the child has armed its own forwarding (Foundation
    /// then reports the uncaught signal with the raw signum as status); the command propagates
    /// the 128+signum exit with one plain line instead of the generic restyle-failure line.
    private func restyleImage(description: String, in tempDir: URL, timeout: Int, signalToken: SignalWatch.Token) async throws -> URL {
        let executable = URL(fileURLWithPath: CommandLine.arguments[0]).standardizedFileURL
>>>>>>> 39126e4 (chore(lifecycle): materialize comfyui-backed-image-commands-stop-their-own-queued-prompt-on-cancel-or-timeout-and-never-touch-another-client-s-job)
        let prompt = RestylePrompt.prompt(for: description)
        do {
            let (output, errorOutput) = try await runLocalSubprocess(
                executable: executable.path,
                arguments: ["image", "generate", "--model", "qwen-image-2.1", "--out", tempDir.path, prompt],
                timeout: timeout,
                onChildStarted: { pid in signalToken.forward(to: pid) }
            )
            signalToken.forward(to: nil)
            let savedPrefix = "[tob image] saved: "
            let savedLine = output.split(separator: "\n").first { $0.hasPrefix(savedPrefix) }
            guard let savedLine, !String(savedLine).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                if !output.isEmpty { print(output, terminator: "\n") }
                if !errorOutput.isEmpty { FileHandle.standardError.write(Data(errorOutput.utf8)) }
                FileHandle.standardError.write(Data("[tob image 3d] image generate printed no saved line for the restyle prompt.\n".utf8))
                throw ExitCode(1)
            }
            let savedPath = String(savedLine.dropFirst(savedPrefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !savedPath.isEmpty else {
                FileHandle.standardError.write(Data("[tob image 3d] image generate printed an empty saved path for the restyle prompt.\n".utf8))
                throw ExitCode(1)
            }
            return URL(fileURLWithPath: savedPath)
        } catch let error as LocalSubprocessError {
            signalToken.forward(to: nil)
            if case .nonzeroExit(let status) = error {
                let signum = signalToken.current()
                if let exit = SignalWatch.exitCodeForSignalledChild(status: Int32(status), signum: signum) {
                    // The child died by the forwarded signal: 128+signum when the child's own
                    // handling mapped it, the raw signum when the signal landed in the child's
                    // startup window. Either way the command exits 128+signum with one plain line.
                    FileHandle.standardError.write(Data("[tob image 3d] restyle stopped by \(Shell.signalName(Int32(signum)))\n".utf8))
                    throw ExitCode(exit)
                }
            }
            throw error
        }
    }
}
