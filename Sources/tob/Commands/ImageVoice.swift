import ArgumentParser
import Foundation
import TobKit

// MARK: - image

/// Resolve an executable name by searching PATH (so activated venvs are honored).
private func resolveExecutable(_ name: String) -> String? {
    guard let pathEnv = ProcessInfo.processInfo.environment["PATH"] else { return nil }
    for dir in pathEnv.components(separatedBy: ":") where !dir.isEmpty {
        let candidate = URL(fileURLWithPath: dir).appendingPathComponent(name).path
        if FileManager.default.isExecutableFile(atPath: candidate) {
            return candidate
        }
    }
    return nil
}

/**
 * Local image generation on this Mac.
 *
 * Shells out to a Python/diffusers backend (see research/image-gen.md).
 * Install Python + diffusers + a model, then drop a script at
 * `_tob/tools/image-gen.py` and wire this command to it.
 */
struct Image: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "image",
        abstract: "Local image generation on this Mac.",
        subcommands: [GenerateImage.self, ListModels.self, Image3D.self, StatusImage.self]
    )
}

/// `tob image generate <prompt>` — generate an image via Python/diffusers.
struct GenerateImage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Generate an image from a prompt (Python/diffusers shell-out or local ComfyUI)."
    )

    @Argument(help: "Image prompt (multi-word input is joined automatically).")
    var prompt: [String]

    @Option(name: .shortAndLong, help: "Model name (sd15, sdxl, sdxl-turbo, flux-schnell, flux-dev, qwen-image, qwen-image-2.1; see `tob image list-models`).")
    var model: String?

    @Option(name: .shortAndLong, help: "Output directory (default ~/Pictures/TOB/image).")
    var out: String?

    @Option(name: .shortAndLong, help: "Backend: diffusers (Python/diffusers shell-out; default behaviour unchanged) or comfyui (local ComfyUI server). Default: diffusers.")
    var backend: ComfyUIBackend?

    @Option(name: .long, help: "ComfyUI server base URL (default: http://127.0.0.1:8188).")
    var server: String?

    @Option(name: .shortAndLong, help: "Timeout in seconds for the comfyui backend wait (default: 1800); the diffusers backend has no timeout.")
    var timeout: Int?

    @Option(name: .shortAndLong, help: "Seed for the sampler (default: random; forwarded to the backend only when given).")
    var seed: Int?

    mutating func run() async throws {
        let kit = TobKit()
        let fm = FileManager.default
        let outDir = out.map { URL(fileURLWithPath: $0) }
            ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/image", isDirectory: true)
        try fm.createDirectory(at: outDir, withIntermediateDirectories: true, attributes: nil)

        let promptValue = prompt.joined(separator: " ")
        let script = kit.tobWorkspace.appendingPathComponent("tools/image-gen.py", isDirectory: false)

        if backend == .comfyui {
            try await runComfyUIImageGeneration(prompt: promptValue, model: model, outDir: outDir, seed: seed, server: server, timeout: timeout)
        } else if fm.fileExists(atPath: script.path) {
            var args: [String] = [promptValue]
            if let model { args += ["--model", model] }
            if let seed { args += ["--seed", "\(seed)"] }
            args += ["--out", outDir.path]
            // Resolve python3 from the local image venv when present, else from PATH.
            // SIGTERM/SIGINT are forwarded to the child so a cancel that reaches the
            // command stops the generation (REQ-core-33); the child decides how it
            // dies, and the parent maps the signal exit below.
            let pythonPath = TobKit.ImageBackend.resolvePython()
            let run = try Shell.runForwardingSignals(executable: pythonPath, arguments: [script.path] + args)
            if run.process.terminationReason == .uncaughtSignal {
                let signum = Int(run.process.terminationStatus)
                FileHandle.standardError.write(Data("[tob image] generation stopped by \(Shell.signalName(Int32(signum))) (forwarded to image-gen.py)\n".utf8))
                throw ExitCode(Int32(128 + signum))
            }
            if run.forwardedSignum != 0 {
                // A signal reached the command while the child ran, so the
                // command exits 128 + signum with one plain line naming the
                // signal (REQ-core-33), whatever the child did with it.
                let signum = Int(run.forwardedSignum)
                FileHandle.standardError.write(Data("[tob image] generation stopped by \(Shell.signalName(run.forwardedSignum)) (forwarded to image-gen.py)\n".utf8))
                throw ExitCode(Int32(128 + signum))
            }
            if run.process.terminationStatus != 0 {
                print("image-gen.py exited with status \(run.process.terminationStatus) using \(pythonPath)")
            }
            throw ExitCode(run.process.terminationStatus)
        } else {
            print("🖼️  image generate — Python/diffusers backend not yet set up.")
            print("   prompt: \(promptValue)")
            if let model { print("   model: \(model)") }
            print("   out: \(outDir.path)")
            print()
            print("   Set up locally, then drop a script at:")
            print("     \(script.path)")
            print()
            print("   Recommended local models (see research/image-gen.md):")
            print("     sd15      Stable Diffusion 1.5     ~2 GB   fast baseline")
            print("     sdxl      SDXL                     ~7 GB   quality default")
            print("     flux-schnell  FLUX.1 [schnell]    ~10-12 GB 4-step, fast+good")
            print("     flux-dev    FLUX.1 [dev]          ~24 GB  top quality (HF token)")
            print("     qwen-image  Qwen/Qwen-Image       ~20 GB  Qwen image gen (HF token)")
            print("     qwen-image-2.1  Qwen/Qwen-Image-2.1 ~31 GB  Qwen 7B t2i+edit/RGBA (HF token)")
            print("     sdxl-turbo  SDXL Turbo/Lightning  ~2.5-7 GB ultra-fast")
            print()
            print("     Gating: flux-schnell, flux-dev, qwen-image and qwen-image-2.1 are HF-gated — they need")
            print("     a Hugging Face login and the terms accepted; none are installed yet.")
            print("     sd15 / sdxl / sdxl-turbo are un-gated and download directly.")
            print()
            print("   On a unified-memory Mac these are all feasible; disk/download size is the")
            print("   binding constraint, not RAM.")
            print()
            print("   Install: pip install diffusers (in a venv), then download a model.")
            print("   Example: python3 tools/image-gen.py \"a cyberpunk cat\" --model sdxl --out ~/Pictures/TOB/image")
        }
    }

    /// `tob image generate --backend comfyui` — drive the local ComfyUI text-to-image workflow.
    private func runComfyUIImageGeneration(prompt: String, model: String?, outDir: URL, seed: Int?, server: String?, timeout: Int?) async throws {
        guard let baseURL = ComfyUIClient.baseURLOrNil(from: server) else {
            // An unparseable `--server` is a usage error, never a silent fallback to the default.
            FileHandle.standardError.write(Data("[tob image] invalid --server: \(server ?? "")\n".utf8))
            throw ExitCode(1)
        }
        let client = ComfyUIClient(baseURL: baseURL)
        do {
            _ = try await client.systemStats()
        } catch {
            // Failure diagnostics go to stderr; stdout carries data only
            // (quest q-6-5 follow-up, tob#40 block — REQ-core-29's general SHALL).
            FileHandle.standardError.write(Data("\(ComfyUIClient.unavailableMessage(baseURL: baseURL))\n".utf8))
            throw ExitCode(1)
        }
        let modelValue = model ?? "sdxl"
        let nodes: [String: ComfyUIWorkflowNode]
        do {
            nodes = try ComfyUIWorkflow.textToImage(model: modelValue, prompt: prompt, negative: "", seed: seed, filenamePrefix: "tob/image")
        } catch let error as ComfyUIWorkflowError {
            FileHandle.standardError.write(Data("[tob image] \(error)\n".utf8))
            throw ExitCode(1)
        }
        let saveNodeId = try ComfyUIWorkflow.saveNodeId(ofClassType: "SaveImage", in: nodes)
        // Arm the signal watch around the queue+wait: a SIGTERM/SIGINT on the command is
        // recorded (and, for the child, forwarded) so the wait can stop the own job and exit
        // 128+signum (REQ-core-35). Disarmed on every exit path.
        let watchToken = SignalWatch.arm()
        defer { watchToken.disarm() }
        let queue = try await client.queuePrompt(workflow: nodes, clientId: "tob")
        if let nodeErrors = queue.nodeErrors, !nodeErrors.isEmpty {
            for (nodeId, error) in nodeErrors.sorted(by: { $0.key < $1.key }) {
                let reason = error.errors?.first
                FileHandle.standardError.write(Data("[tob image] ComfyUI rejected the workflow: node \(nodeId) (\(error.classType ?? "?")) — \(reason?.message ?? "unknown error")\n".utf8))
            }
            throw ExitCode(1)
        }
        guard let promptId = queue.promptId else {
            FileHandle.standardError.write(Data("[tob image] ComfyUI queue reply had no prompt id\n".utf8))
            throw ExitCode(1)
        }
        let entry: ComfyUIHistoryEntry
        do {
            entry = try await client.waitForPrompt(
                promptId: promptId,
                timeoutSeconds: max(timeout ?? 1800, 1),
                onProgress: { elapsed in
                    print("[tob image] waiting for ComfyUI… \(Int(elapsed.rounded(.toNearestOrAwayFromZero)))s elapsed")
                },
                clientId: "tob",
                shouldStop: { watchToken.current() != 0 }
            )
        } catch let error as ComfyUIClient.ComfyUIClientError {
            // One plain line naming the next action, then exit; never a bare ArgumentParser error.
            switch error {
            case .cancelled(_, let note):
                // The command was signalled: one plain line naming the signal and the stop
                // outcome, then 128+signum (130 for SIGINT, 143 for SIGTERM).
                let signum = watchToken.current()
                FileHandle.standardError.write(Data("[tob image] cancelled by \(Shell.signalName(signum)); \(note ?? "ComfyUI job \(promptId) stop unknown")\n".utf8))
                throw ExitCode(Int32(128 + signum))
            case .timedOut(_, let note):
                // The existing line, extended with the stop outcome; still exit 1.
                let line = "[tob image] timed out after \(max(timeout ?? 1800, 1)) seconds waiting for ComfyUI" + (note.map { "; \($0)" } ?? "")
                FileHandle.standardError.write(Data("\(line).\n".utf8))
                throw ExitCode(1)
            case .unreachable(let url):
                FileHandle.standardError.write(Data("ComfyUI isn't running at \(url); start it in the comfyui terminal\n".utf8))
                throw ExitCode(1)
            case .httpError(let code, let body):
                FileHandle.standardError.write(Data("ComfyUI returned HTTP \(code): \(body)\n".utf8))
                throw ExitCode(1)
            }
        } catch {
            FileHandle.standardError.write(Data("[tob image] timed out after \(max(timeout ?? 1800, 1)) seconds waiting for ComfyUI.\n".utf8))
            throw ExitCode(1)
        }
        // The wait is over: the watch's job (stop the own job on a signal) is done, so a signal
        // in the save phase gets the pre-change default behaviour.
        watchToken.disarm()
        let state = comfyHistoryState(for: entry)
        guard state == .success else {
            if state == .failed {
                let reason = comfyFailureReason(for: entry.status?.messages) ?? "unknown error"
                print("[tob image] ComfyUI job failed: \(reason)")
            }
            throw ExitCode(1)
        }
        guard let saved = comfySavedImageOutput(in: entry, saveNodeId: saveNodeId), let filename = saved.filename, let subfolder = saved.subfolder else {
            FileHandle.standardError.write(Data("[tob image] ComfyUI reported no saved image.\n".utf8))
            throw ExitCode(1)
        }
        let data = try await client.downloadOutput(filename: filename, subfolder: subfolder, type: saved.type ?? "output")
        let destination = outDir.appendingPathComponent(TobKit.comfyImageFilename(forPrompt: prompt, date: Date()), isDirectory: false)
        try data.write(to: destination)
        print("[tob image] saved: \(destination.path)")
    }
}

/// `tob image status` — report on the local ComfyUI server.
struct StatusImage: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "status",
        abstract: "Show whether the local ComfyUI server is up, and a short summary of it."
    )

    @Option(name: .long, help: "ComfyUI server base URL (default: http://127.0.0.1:8188).")
    var server: String?

    @Flag(help: "Print one compact sorted-key JSON object instead of the text summary.")
    var json: Bool = false

    mutating func run() async throws {
        guard let baseURL = ComfyUIClient.baseURLOrNil(from: server) else {
            // An unparseable `--server` is a usage error, never a silent fallback to the default.
            FileHandle.standardError.write(Data("[tob image] invalid --server: \(server ?? "")\n".utf8))
            throw ExitCode(1)
        }
        let client = ComfyUIClient(baseURL: baseURL)
        let stats: ComfyUISystemStats?
        do {
            stats = try await client.fetchSystemStats()
        } catch {
            if json {
                let report = ComfyUIStatusReport(server: ComfyUIClient.baseURLString(base: baseURL), up: false, version: nil, device: nil)
                if let data = try? ComfyUIStatusReport.encode(report), let printed = String(data: data, encoding: .utf8) {
                    print(printed)
                }
            } else {
                // Failure diagnostics go to stderr; stdout carries data only
                // (quest q-6-5 follow-up, tob#40 block — REQ-core-29's general SHALL).
                FileHandle.standardError.write(Data("\(ComfyUIClient.unavailableMessage(baseURL: baseURL))\n".utf8))
            }
            throw ExitCode(1)
        }
        let report = ComfyUIStatusReport.comfyStatusReport(baseURL: baseURL, stats: stats)
        if json {
            let data = try ComfyUIStatusReport.encode(report)
            if let printed = String(data: data, encoding: .utf8) {
                print(printed)
            }
            return
        }
        print("ComfyUI is up at \(baseURL.absoluteString)")
        if let version = report.version {
            print("  version: \(version)")
        }
        if let deviceEntry = stats?.devices?.first {
            var deviceLine = "  device: \(deviceEntry.name ?? "-")"
            if let vramBytes = deviceEntry.vramBytes, vramBytes > 0 {
                deviceLine += " (\(Int((vramBytes / Double(1073741824)).rounded())) GB VRAM)"
            }
            print(deviceLine)
        }
    }
}

/// `tob image list-models` — list recommended local image models.
struct ListModels: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-models",
        abstract: "List recommended local image models."
    )

    /// Pad `value` out to `width` with trailing spaces so the table columns align.
    private static func padded(_ value: String, to width: Int) -> String {
        value + String(repeating: " ", count: max(0, width - value.count))
    }

    @Flag(name: .long, help: "Print one JSON object instead of the text table.")
    var json: Bool = false

    mutating func run() {
        if json {
            let report = TobKit.ImageModelsReport(models: TobKit.imageModels.map { m in
                TobKit.ImageModelReport(model: m, installed: TobKit.imageModelInstalled(m))
            })
            if let data = try? TobKit.encodeImageModelsReport(report), let printed = String(data: data, encoding: .utf8) {
                print(printed)
            }
            return
        }
        print("🖼️  Recommended local image models (see research/image-gen.md):")
        print()
        let nameWidth = TobKit.imageModels.map { $0.name.count }.max() ?? 0
        let labelWidth = TobKit.imageModels.map { $0.label.count }.max() ?? 0
        let sizeWidth = TobKit.imageModels.map { $0.size.count }.max() ?? 0
        for m in TobKit.imageModels {
            print("  \(Self.padded(m.name, to: nameWidth))          \(Self.padded(m.label, to: labelWidth))    \(Self.padded(m.size, to: sizeWidth))   \(m.notes)")
            print("                 repo: \(m.repo ?? "-") · gated: \(m.gated ? "yes" : "no") · installed: \(TobKit.imageModelInstalled(m) ? "yes" : "no")")
        }
        print()
        print("  On a unified-memory Mac these are all feasible; disk/download size is the")
        print("  binding constraint, not RAM.")
    }
}

// MARK: - voice

/**
 * Local text-to-speech on this Mac.
 *
 * Baseline: macOS built-in `say` (zero install, works immediately).
 * Higher-quality paths (Piper / Kokoro / MLX Audio) are documented in
 * research/voice-models.md and can be wired in as shell-outs later.
 */
struct Voice: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "voice",
        abstract: "Local text-to-speech on this Mac.",
        subcommands: [Speak.self, GenerateVoice.self, ListVoices.self, DownloadVoices.self],
        defaultSubcommand: Speak.self
    )
}

/// `tob voice speak <text>` — speak aloud using the macOS built-in `say`.
struct Speak: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "speak",
        abstract: "Speak text aloud using the macOS built-in voice."
    )

    @Argument(help: "Text to speak (multi-word input is joined automatically).")
    var text: [String]

    @Option(name: .shortAndLong, help: "Voice name (e.g. Samantha, Daniel, Alex).")
    var voice: String?

    mutating func run() throws {
#if !os(macOS)
        throw ValidationError("tob voice speak needs macOS (it uses /usr/bin/say). On Linux, tob voice generate writes an audio file when Kokoro is installed.")
#endif
        let textValue = text.joined(separator: " ")
        var args: [String] = []
        if let voice { args += ["-v", voice] }
        args.append(textValue)

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        task.arguments = args
        try task.run()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            print("say exited with status \(task.terminationStatus)")
        }
    }
}

/// `tob voice list-voices` — list available macOS built-in voices.
struct ListVoices: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "list-voices",
        abstract: "List available macOS built-in voices."
    )

    mutating func run() throws {
#if !os(macOS)
        throw ValidationError("tob voice list-voices needs macOS (it uses /usr/bin/say).")
#endif
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/say")
        task.arguments = ["-v", "?"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try task.run()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        print(String(decoding: data, as: UTF8.self))
    }
}

/// `tob voice download` — open macOS System Settings to download enhanced voices.
struct DownloadVoices: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "download",
        abstract: "Open System Settings to download enhanced macOS voices."
    )

    mutating func run() throws {
#if !os(macOS)
        throw ValidationError("tob voice download needs macOS System Settings.")
#endif
        print("🔊 voice download — opening System Settings → Accessibility → Spoken Content → Voices")
        print("   Look for voices marked 'Enhanced' or 'High Quality' (e.g. Samantha, Daniel, Alex).")
        print("   Download them, then use: tob voice speak \"hello\" --voice Samantha")
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        task.arguments = ["x-apple.systempreferences:com.apple.preference.accessibility"]
        try task.run()
        task.waitUntilExit()
    }
}

/// `tob voice generate <text> --out <file>` — synthesize to file using Kokoro-82M.
/// Shells out to the Python 3.12 venv at ~/venvs/kokoro (kokoro + soundfile).
/// Weights: models/voice/kokoro-v1_0.pth + models/voice/af_heart.pt (hexgrad/Kokoro-82M).
struct GenerateVoice: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "generate",
        abstract: "Synthesize text to an audio file (Kokoro-82M TTS shell-out)."
    )

    @Argument(help: "Text to synthesize (multi-word input is joined automatically).")
    var text: [String]

    @Option(name: .long, help: "Kokoro-82M checkpoint path (default models/voice/kokoro-v1_0.pth).")
    var kokoroModel: String?

    @Option(name: .long, help: "Kokoro voice tensor path (default models/voice/af_heart.pt).")
    var kokoroVoice: String?

    @Option(name: .shortAndLong, help: "Kokoro speaking speed (default 1.0).")
    var speed: String?

    @Option(name: .shortAndLong, help: "Output audio file path (e.g. out.wav).")
    var out: String?

    mutating func run() throws {
        let textValue = text.joined(separator: " ")
        let kit = TobKit()
        let fm = FileManager.default

        let outPath = out.map { URL(fileURLWithPath: $0) }
            ?? kit.homeDirectory.appendingPathComponent("Pictures/TOB/voice/out.wav", isDirectory: false)
        if let dir = outPath.deletingLastPathComponent() as URL? {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
        }

        // Kokoro path: shell out to the Python 3.12 venv at ~/venvs/kokoro.
        let kokoroPython = kit.homeDirectory.appendingPathComponent("venvs/kokoro/bin/python", isDirectory: false)
        guard fm.fileExists(atPath: kokoroPython.path) else {
            print("🔊 voice generate — Kokoro venv not found at \(kokoroPython.path).")
            print("   Create it: /opt/homebrew/opt/python@3.12/bin/python3.12 -m venv ~/venvs/kokoro")
            print("   Then: source ~/venvs/kokoro/bin/activate && pip install kokoro soundfile")
            print("   See research/voice-models.md for setup.")
            return
        }
        let script = kit.tobWorkspace.appendingPathComponent("tools/voice-kokoro.py", isDirectory: false)
        guard fm.fileExists(atPath: script.path) else {
            print("🔊 voice generate — Kokoro helper script not found at \(script.path).")
            return
        }
        let defaultModel = kit.tobWorkspace.appendingPathComponent("models/voice/kokoro-v1_0.pth", isDirectory: false)
        let defaultVoice = kit.tobWorkspace.appendingPathComponent("models/voice/af_heart.pt", isDirectory: false)
        let modelPath = kokoroModel.map { URL(fileURLWithPath: $0) } ?? defaultModel
        let voicePath = kokoroVoice.map { URL(fileURLWithPath: $0) } ?? defaultVoice
        guard fm.fileExists(atPath: modelPath.path) else {
            print("🔊 voice generate — Kokoro model not found at \(modelPath.path).")
            print("   Download hexgrad/Kokoro-82M kokoro-v1_0.pth into models/voice/")
            return
        }
        guard fm.fileExists(atPath: voicePath.path) else {
            print("🔊 voice generate — Kokoro voice not found at \(voicePath.path).")
            print("   Download hexgrad/Kokoro-82M voices/af_heart.pt into models/voice/")
            return
        }

        let speedValue = speed ?? "1.0"
        let task = Process()
        task.executableURL = kokoroPython
        task.arguments = [script.path, textValue, modelPath.path, voicePath.path, outPath.path, speedValue]
        try task.run()
        task.waitUntilExit()
        if task.terminationStatus != 0 {
            print("kokoro exited with status \(task.terminationStatus)")
        } else {
            print("🔊 synthesized (kokoro): \(outPath.path)")
        }
    }
}
