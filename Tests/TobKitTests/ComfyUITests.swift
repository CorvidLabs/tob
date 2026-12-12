import XCTest
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import TobKit

final class ComfyUITests: XCTestCase {
    // MARK: - Workflow patching

    func testWorkflowTemplateHasExactlyOneNodeOfEachRequiredClass() throws {
        let nodes = try ComfyUIWorkflow.nodes()
        XCTAssertEqual(nodes.count, 63, "the official template carries 63 nodes")
        XCTAssertEqual(nodes.values.filter { $0.classType == "LoadImage" }.count, 1)
        XCTAssertEqual(nodes.values.filter { $0.classType == "PrimitiveBoolean" }.count, 1)
        XCTAssertEqual(nodes.values.filter { $0.classType == "Save3DAdvanced" }.count, 1)
        XCTAssertEqual(nodes.values.filter { $0.classType == "KSampler" }.count, 4)
    }

    func testPixal3DEngineFollowsThePicture() throws {
        let nodes = try ComfyUIWorkflow.nodes()
        let patched = try ComfyUIWorkflow.patched(nodes: nodes, engine: .pixal3d, imageName: "tob/cute_bear_3d.png", filenamePrefix: "3d/cute_bear_3d", seed: nil)
        let boolean = try soleNode(ofClassType: "PrimitiveBoolean", in: patched)
        XCTAssertEqual(boolean.comfyBool("value"), false)
        let loadImage = try soleNode(ofClassType: "LoadImage", in: patched)
        XCTAssertEqual(loadImage.comfyString("image"), "tob/cute_bear_3d.png")
        let save3D = try soleNode(ofClassType: "Save3DAdvanced", in: patched)
        XCTAssertEqual(save3D.comfyString("filename_prefix"), "3d/cute_bear_3d")
    }

    func testTrellis2EngineInventsTheShape() throws {
        let nodes = try ComfyUIWorkflow.nodes()
        let patched = try ComfyUIWorkflow.patched(nodes: nodes, engine: .trellis2, imageName: "tob/cute_bear_3d.png", filenamePrefix: "3d/cute_bear_3d", seed: nil)
        let boolean = try soleNode(ofClassType: "PrimitiveBoolean", in: patched)
        XCTAssertEqual(boolean.comfyBool("value"), true)
    }

    func testPatchedWorkflowUsesTheUploadedImageName() throws {
        let nodes = try ComfyUIWorkflow.nodes()
        let patched = try ComfyUIWorkflow.patched(nodes: nodes, engine: .pixal3d, imageName: "tob/cute_bear_3d.png", filenamePrefix: "3d/cute_bear_3d", seed: nil)
        let loadImage = try soleNode(ofClassType: "LoadImage", in: patched)
        XCTAssertEqual(loadImage.comfyString("image"), "tob/cute_bear_3d.png")
    }

    func testPatchedWorkflowSetsSeedOnEverySampler() throws {
        let nodes = try ComfyUIWorkflow.nodes()
        let patched = try ComfyUIWorkflow.patched(nodes: nodes, engine: .pixal3d, imageName: "tob/cute_bear_3d.png", filenamePrefix: "3d/cute_bear_3d", seed: 1337)
        let samplers = patched.filter { $0.value.classType == "KSampler" }.map { $0.key }
        XCTAssertEqual(samplers.count, 4)
        for id in samplers {
            XCTAssertEqual(patched[id]!.comfyInt("seed"), 1337, "KSampler \(id) must carry the seed")
        }
    }

    // MARK: - History parsing

    func testHistoryNotDoneUntilTheJobFinishes() throws {
        let history = try comfyParseHistory(data: Data("{}".utf8))
        XCTAssertTrue(history.isEmpty)
        XCTAssertEqual(comfyHistoryState(for: history["abc-123"]), .notDone)
    }

    func testHistorySuccessFindsTheSavedModel() throws {
        let json = """
            {
              "abc-123": {
                "status": { "status_str": "success", "messages": [] },
                "outputs": { "322": { "3d": [{ "filename": "flint_test_00001.glb", "subfolder": "3d", "type": "output" }] } }
              }
            }
            """
        let history = try comfyParseHistory(data: Data(json.utf8))
        let entry = try XCTUnwrap(comfyHistoryEntry(forPromptId: "abc-123", in: history))
        XCTAssertEqual(comfyHistoryState(for: entry), .success)

        let saved = try XCTUnwrap(comfySavedOutput(in: entry, saveNodeId: "322"))
        XCTAssertEqual(saved.filename, "flint_test_00001.glb")
        XCTAssertEqual(saved.subfolder, "3d")
        XCTAssertEqual(saved.type, "output")
    }

    func testHistoryFailureReportsError() throws {
        // ComfyUI's history `status.messages` is a list of `[tag, payload]` pairs; the failure is
        // the `execution_error` pair, carrying the node id / type / exception.
        let json = """
            {
              "abc-123": {
                "status": {
                  "status_str": "error",
                  "messages": [
                    [
                      "execution_error",
                      {
                        "node_id": "4",
                        "node_type": "VoxelToMesh",
                        "exception_type": "RuntimeError",
                        "exception_message": "Voxel size exceeded memory"
                      }
                    ]
                  ]
                },
                "outputs": {}
              }
            }
            """
        let history = try comfyParseHistory(data: Data(json.utf8))
        let entry = try XCTUnwrap(comfyHistoryEntry(forPromptId: "abc-123", in: history))
        XCTAssertEqual(comfyHistoryState(for: entry), .failed)
        XCTAssertEqual(
            comfyFailureReason(for: entry.status?.messages),
            "node 4 (VoxelToMesh): RuntimeError: Voxel size exceeded memory"
        )
    }

    func testExecutionErrorPairIsDecodedAndFormatted() throws {
        // ComfyUI's history `status.messages` is a list of `[tag, payload]` pairs; the failure is
        // the `execution_error` pair, carrying the node id / type / exception.
        let json = """
            {
              "abc-123": {
                "status": {
                  "status_str": "error",
                  "messages": [
                    ["execution_start", { "prompt_id": "abc-123" }],
                    [
                      "execution_error",
                      {
                        "node_id": "4",
                        "node_type": "VoxelToMesh",
                        "exception_type": "RuntimeError",
                        "exception_message": "Voxel size exceeded memory"
                      }
                    ]
                  ]
                },
                "outputs": {}
              }
            }
            """
        let history = try comfyParseHistory(data: Data(json.utf8))
        let entry = try XCTUnwrap(comfyHistoryEntry(forPromptId: "abc-123", in: history))
        XCTAssertEqual(comfyHistoryState(for: entry), .failed)
        XCTAssertEqual(
            comfyFailureReason(for: entry.status?.messages),
            "node 4 (VoxelToMesh): RuntimeError: Voxel size exceeded memory"
        )
    }

    func testRestylePromptTemplate() {
        XCTAssertEqual(
            RestylePrompt.prompt(for: "a round chubby cream-colored baby bird"),
            "A cute 3D vinyl toy figurine of a round chubby cream-colored baby bird, front view, full body, centered, smooth matte plastic, soft studio lighting, soft shadows, plain light gray background, Pixar style 3D render"
        )
    }

    func testUploadMIMETypeComesFromTheFileExtension() {
        XCTAssertEqual(comfyMIMEType(forFileName: "bird.png"), "image/png")
        XCTAssertEqual(comfyMIMEType(forFileName: "bird.JPG"), "image/jpeg")
        XCTAssertEqual(comfyMIMEType(forFileName: "bird.jpeg"), "image/jpeg")
        XCTAssertEqual(comfyMIMEType(forFileName: "bird.webp"), "image/webp")
        XCTAssertNil(comfyMIMEType(forFileName: "bird.gif"))
        XCTAssertNil(comfyMIMEType(forFileName: "bird"))
    }

    func testGLBFilenameDoesNotOverwriteAnEarlierModel() {
        XCTAssertEqual(glbFilename(forName: "bird", existingFilenames: []), "bird.glb")
        XCTAssertEqual(glbFilename(forName: "bird", existingFilenames: ["bird.glb"]), "bird-2.glb")
        XCTAssertEqual(glbFilename(forName: "bird", existingFilenames: ["bird.glb", "bird-2.glb"]), "bird-3.glb")
    }

    func testTobWorkspaceHonorsTOB_WORKSPACE() {
        let homeDirectory = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
        let workspace = homeDirectory.appendingPathComponent("Development/tob-3d-flint", isDirectory: true)
        XCTAssertEqual(
            TobKit.tobWorkspaceDirectory(in: ["TOB_WORKSPACE": workspace.path]),
            workspace
        )
        XCTAssertEqual(
            TobKit.tobWorkspaceDirectory(in: ["TOB_WORKSPACE": "~/Development/tob-3d-flint"]),
            workspace
        )
        XCTAssertEqual(
            TobKit.tobWorkspaceDirectory(in: [String: String]()).path,
            homeDirectory.appendingPathComponent("Development/_tob", isDirectory: true).path
        )
    }

    func testLocalSubprocessWatchdogKillsChildPastTimeout() async throws {
        // A child that sleeps past the timeout must be killed, not stall the drain forever.
        let start = Date()
        do {
            _ = try await runLocalSubprocess(executable: "/bin/sleep", arguments: ["30"], timeout: 1)
            XCTFail("the watchdog should kill a child that sleeps past the timeout")
        } catch {
            let elapsed = Date().timeIntervalSince(start)
            // The hard kill is timeout + 5s. SIGTERM is not always enough on
            // Linux, so the bound is that deadline plus a little slack, not 5s.
            XCTAssertLessThan(elapsed, 8, "the killed child should return by the hard-kill deadline")
        }
    }

    // MARK: - Multipart upload body

    func testMultipartBodyCarriesFileAndFields() {
        let body = comfyMultipartFormData(
            boundary: "tobBoundary",
            fileName: "cute_bear_3d.png",
            mimeType: "image/png",
            fileData: Data([0x89, 0x50, 0x4E, 0x47]),
            fields: ["type": "input", "subfolder": "tob", "overwrite": "true"]
        )
        let text = String(decoding: body, as: UTF8.self)
        XCTAssertTrue(text.hasPrefix("--tobBoundary\r\n"))
        XCTAssertTrue(text.contains("filename=\"cute_bear_3d.png\""))
        XCTAssertTrue(text.contains("Content-Type: image/png"))
        XCTAssertTrue(text.contains("name=\"type\""))
        XCTAssertTrue(text.contains("name=\"subfolder\""))
        XCTAssertTrue(text.contains("name=\"overwrite\""))
        XCTAssertTrue(text.contains("--tobBoundary--\r\n"))
    }

    // MARK: - Text-to-image workflow

    func testTextToImageWorkflowLoadsSD15WithTheCheckpoint() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cyberpunk cat", negative: "", seed: 1337, filenamePrefix: "tob/image")
        XCTAssertEqual(nodes.count, 7)
        let loader = try XCTUnwrap(nodes["1"])
        XCTAssertEqual(loader.classType, "CheckpointLoaderSimple")
        XCTAssertEqual(loader.comfyString("ckpt_name"), "v1-5-pruned-emaonly.safetensors")
        let textEncode = try XCTUnwrap(nodes["2"])
        XCTAssertEqual(textEncode.classType, "CLIPTextEncode")
        XCTAssertEqual(textEncode.comfyString("text"), "a cyberpunk cat")
        let clip = try XCTUnwrap(comfyLink(textEncode.inputs, "clip"))
        XCTAssertEqual(clip.count, 2)
        XCTAssertEqual(clip[0] as? String, "1")
        XCTAssertEqual(clip[1] as? Int, 1)
        let negativeEncode = try XCTUnwrap(nodes["7"])
        XCTAssertEqual(negativeEncode.classType, "CLIPTextEncode")
        XCTAssertEqual(negativeEncode.comfyString("text"), "")
        let negativeClip = try XCTUnwrap(comfyLink(negativeEncode.inputs, "clip"))
        XCTAssertEqual(negativeClip.count, 2)
        XCTAssertEqual(negativeClip[0] as? String, "1")
        XCTAssertEqual(negativeClip[1] as? Int, 1)
        let latent = try XCTUnwrap(nodes["3"])
        XCTAssertEqual(latent.classType, "EmptyLatentImage")
        XCTAssertEqual(latent.comfyInt("width"), 512)
        XCTAssertEqual(latent.comfyInt("height"), 512)
        XCTAssertEqual(latent.comfyInt("batch_size"), 1)
        let sampler = try XCTUnwrap(nodes["4"])
        XCTAssertEqual(sampler.classType, "KSampler")
        XCTAssertEqual(sampler.comfyInt("seed"), 1337)
        XCTAssertEqual(sampler.comfyInt("steps"), 25)
        XCTAssertEqual(sampler.comfyDouble("cfg"), 7.0)
        let positive = try XCTUnwrap(comfyLink(sampler.inputs, "positive"))
        XCTAssertEqual(positive.count, 2)
        XCTAssertEqual(positive[0] as? String, "2")
        XCTAssertEqual(positive[1] as? Int, 0)
        let negative = try XCTUnwrap(comfyLink(sampler.inputs, "negative"))
        XCTAssertEqual(negative.count, 2)
        XCTAssertEqual(negative[0] as? String, "7")
        XCTAssertEqual(negative[1] as? Int, 0)
        let vaeDecode = try XCTUnwrap(nodes["5"])
        XCTAssertEqual(vaeDecode.classType, "VAEDecode")
        let vae = try XCTUnwrap(comfyLink(vaeDecode.inputs, "vae"))
        XCTAssertEqual(vae.count, 2)
        XCTAssertEqual(vae[0] as? String, "1")
        XCTAssertEqual(vae[1] as? Int, 2)
        let save = try XCTUnwrap(nodes["6"])
        XCTAssertEqual(save.classType, "SaveImage")
        XCTAssertEqual(save.comfyString("filename_prefix"), "tob/image")
    }

    func testTextToImageWorkflowLoadsSDXLWithDiffusersLoader() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sdxl", prompt: "a cat", negative: "", seed: 42, filenamePrefix: "tob/image")
        let loader = try XCTUnwrap(nodes["1"])
        XCTAssertEqual(loader.classType, "DiffusersLoader")
        XCTAssertEqual(loader.inputs["model_path"] as? String, "sdxl-base-1.0")
        let sampler = try XCTUnwrap(nodes["4"])
        XCTAssertEqual(sampler.comfyInt("seed"), 42)
        XCTAssertEqual(sampler.comfyInt("steps"), 25)
        XCTAssertEqual(sampler.comfyDouble("cfg"), 7.0)
        let positive = try XCTUnwrap(comfyLink(sampler.inputs, "positive"))
        XCTAssertEqual(positive.count, 2)
        XCTAssertEqual(positive[0] as? String, "2")
        XCTAssertEqual(positive[1] as? Int, 0)
        let negative = try XCTUnwrap(comfyLink(sampler.inputs, "negative"))
        XCTAssertEqual(negative.count, 2)
        XCTAssertEqual(negative[0] as? String, "7")
        XCTAssertEqual(negative[1] as? Int, 0)
        let vaeDecode = try XCTUnwrap(nodes["5"])
        let vae = try XCTUnwrap(comfyLink(vaeDecode.inputs, "vae"))
        XCTAssertEqual(vae.count, 2)
        XCTAssertEqual(vae[0] as? String, "1")
        XCTAssertEqual(vae[1] as? Int, 2)
        let latent = try XCTUnwrap(nodes["3"])
        XCTAssertEqual(latent.comfyInt("width"), 1024)
        XCTAssertEqual(latent.comfyInt("height"), 1024)
    }

    func testTextToImageWorkflowLoadsSDXLTurboWithADistilledLatent() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sdxl-turbo", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        let loader = try XCTUnwrap(nodes["1"])
        XCTAssertEqual(loader.classType, "DiffusersLoader")
        XCTAssertEqual(loader.inputs["model_path"] as? String, "sdxl-turbo")
        let sampler = try XCTUnwrap(nodes["4"])
        XCTAssertEqual(sampler.comfyInt("seed"), 7)
        XCTAssertEqual(sampler.comfyInt("steps"), 4)
        XCTAssertEqual(sampler.comfyDouble("cfg"), 1.0)
        let positive = try XCTUnwrap(comfyLink(sampler.inputs, "positive"))
        XCTAssertEqual(positive.count, 2)
        XCTAssertEqual(positive[0] as? String, "2")
        XCTAssertEqual(positive[1] as? Int, 0)
        let negative = try XCTUnwrap(comfyLink(sampler.inputs, "negative"))
        XCTAssertEqual(negative.count, 2)
        XCTAssertEqual(negative[0] as? String, "7")
        XCTAssertEqual(negative[1] as? Int, 0)
        let vaeDecode = try XCTUnwrap(nodes["5"])
        let vae = try XCTUnwrap(comfyLink(vaeDecode.inputs, "vae"))
        XCTAssertEqual(vae.count, 2)
        XCTAssertEqual(vae[0] as? String, "1")
        XCTAssertEqual(vae[1] as? Int, 2)
        let latent = try XCTUnwrap(nodes["3"])
        XCTAssertEqual(latent.comfyInt("width"), 512)
        XCTAssertEqual(latent.comfyInt("height"), 512)
    }

    func testTextToImageWorkflowRejectsUnsupportedModels() {
        XCTAssertThrowsError(try ComfyUIWorkflow.textToImage(model: "flux-schnell", prompt: "a cat"))
        XCTAssertThrowsError(try ComfyUIWorkflow.textToImage(model: "qwen-image", prompt: "a cat"))
    }

    // MARK: - Graph matches the captured /object_info fixtures

    func testTextToImageGraphMatchesCapturedObjectInfoFixturesSD15() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        try assertComfyUIImageGraphMatchesCapturedObjectInfo(nodes: nodes)
    }

    func testTextToImageGraphMatchesCapturedObjectInfoFixturesSDXL() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sdxl", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        try assertComfyUIImageGraphMatchesCapturedObjectInfo(nodes: nodes)
    }

    func testTextToImageGraphMatchesCapturedObjectInfoFixturesSDXLTurbo() throws {
        let nodes = try ComfyUIWorkflow.textToImage(model: "sdxl-turbo", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        try assertComfyUIImageGraphMatchesCapturedObjectInfo(nodes: nodes)
    }

    /// One built workflow must satisfy the captured live `/object_info` of every wired node: every
    /// required input present (fixed choices valid), every link pointing at an existing typed output
    /// slot, and the exact links the backend pins.
    private func assertComfyUIImageGraphMatchesCapturedObjectInfo(nodes: [String: ComfyUIWorkflowNode]) throws {
        for id in nodes.keys.sorted() {
            let node = try XCTUnwrap(nodes[id])
            let fixture = try XCTUnwrap(ComfyUIFixtures.objectInfo(forClassType: node.classType), "no captured object_info for class \(node.classType)")
            let required = comfyRequiredInputs(forClassType: node.classType)
            for key in required.keys {
                let rawValue = required[key] ?? [:]
                XCTAssertTrue(node.inputs[key] != nil, "node \(id) (\(node.classType)) is missing the required input \(key)")
                guard let value = node.inputs[key] else { continue }
                if let link = comfyLink(node.inputs, key) {
                    let targetId = (link[0] as? String) ?? ""
                    let slot = (link[1] as? NSNumber)?.intValue ?? -1
                    let target = nodes.first { $0.key == targetId }?.value
                    XCTAssertNotNil(target, "node \(id) links \(key) at [\(targetId), \(slot)] but no such node exists")
                    if let targetNode = target {
                        let inputType = ((rawValue as? [Any])?.first as? String) ?? ""
                        let outputs = comfyOutputTypes(forClassType: targetNode.classType)
                        XCTAssertTrue(slot >= 0 && slot < outputs.count, "node \(id) links \(key) at slot \(slot) but node \(targetId) (\(targetNode.classType)) has \(outputs.count) outputs")
                        XCTAssertEqual(outputs[slot], inputType, "node \(id) links \(key) at slot \(slot) to the wrong output type")
                    }
                } else if let choices = comfyChoices(from: rawValue) {
                    let current = node.comfyString(key) ?? ""
                    XCTAssertTrue(choices.contains(current), "node \(id) (\(node.classType)) input \(key) has invalid choice \(current); expected one of \(choices)")
                }
            }
        }

        // The exact links the backend pins, per the captured object_info types.
        let sampler = try XCTUnwrap(nodes["4"])
        comfyAssertPinnedLink(sampler.inputs, "model", nodeId: "1", slot: 0)
        comfyAssertPinnedLink(sampler.inputs, "latent_image", nodeId: "3", slot: 0)
        comfyAssertPinnedLink(sampler.inputs, "positive", nodeId: "2", slot: 0)
        comfyAssertPinnedLink(sampler.inputs, "negative", nodeId: "7", slot: 0)
        let vaeDecode = try XCTUnwrap(nodes["5"])
        comfyAssertPinnedLink(vaeDecode.inputs, "samples", nodeId: "4", slot: 0)
        comfyAssertPinnedLink(vaeDecode.inputs, "vae", nodeId: "1", slot: 2)
        let save = try XCTUnwrap(nodes["6"])
        comfyAssertPinnedLink(save.inputs, "images", nodeId: "5", slot: 0)
        comfyAssertPinnedLink(try XCTUnwrap(nodes["2"]).inputs, "clip", nodeId: "1", slot: 1)
        comfyAssertPinnedLink(try XCTUnwrap(nodes["7"]).inputs, "clip", nodeId: "1", slot: 1)
    }

    // MARK: - Status report

    func testComfyUIStatusReportEncodesStableSortedCompactJSON() throws {
        let report = ComfyUIStatusReport(server: "http://127.0.0.1:8188", up: true, version: "0.46.0", device: "MPS: Apple GPU")
        let data = try ComfyUIStatusReport.encode(report)
        let printed = String(data: data, encoding: .utf8) ?? ""
        XCTAssertEqual(printed, "{\"device\":\"MPS: Apple GPU\",\"server\":\"http:\\/\\/127.0.0.1:8188\",\"up\":true,\"version\":\"0.46.0\"}")
        XCTAssertEqual(try ComfyUIStatusReport.encode(report), data)
        let decoded = try JSONDecoder().decode(ComfyUIStatusReport.self, from: data)
        XCTAssertEqual(decoded, report)
    }

    func testComfyUIStatusReportDownCarriesNulls() throws {
        let down = ComfyUIStatusReport(server: "http://127.0.0.1:8188", up: false, version: nil, device: nil)
        let data = try ComfyUIStatusReport.encode(down)
        let printed = String(data: data, encoding: .utf8) ?? ""
        XCTAssertEqual(printed, "{\"device\":null,\"server\":\"http:\\/\\/127.0.0.1:8188\",\"up\":false,\"version\":null}")
        let decoded = try JSONDecoder().decode(ComfyUIStatusReport.self, from: data)
        XCTAssertEqual(decoded.up, false)
        XCTAssertNil(decoded.version)
        XCTAssertNil(decoded.device)
    }

    // MARK: - Stubbed transport

    final class ComfyUIURLProtocol: URLProtocol {
        nonisolated(unsafe) static var handler: ((URLRequest) -> (HTTPURLResponse, Data))?
        nonisolated(unsafe) static var lastRequest: URLRequest?

        override class func canInit(with request: URLRequest) -> Bool { true }
        override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

        override func startLoading() {
            ComfyUIURLProtocol.lastRequest = request
            guard let handler = ComfyUIURLProtocol.handler else {
                client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
                return
            }
            let (response, data) = handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        }

        override func stopLoading() {}
    }

    private func makeComfyUIClient(baseURL: URL, handler: @escaping (URLRequest) -> (HTTPURLResponse, Data)) async -> ComfyUIClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [ComfyUIURLProtocol.self]
        let session = URLSession(configuration: configuration)
        ComfyUIURLProtocol.lastRequest = nil
        ComfyUIURLProtocol.handler = handler
        return ComfyUIClient(baseURL: baseURL, session: session)
    }

    // MARK: - Client over a stubbed transport

    func testSystemStatsRequestIsProbedAndDecoded() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/system_stats")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("{\"system\":{\"comfyui_version\":\"0.46.0\"},\"devices\":[{\"name\":\"mps\",\"type\":\"mps\",\"vram\":34359738368}]}".utf8)
            )
        })
        let stats = try await client.fetchSystemStats()
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.httpMethod ?? "GET", "GET")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.url?.absoluteString, "http://127.0.0.1:8188/system_stats")
        XCTAssertEqual(stats.version, "0.46.0")
        XCTAssertEqual(stats.devices?.first?.name, "mps")
        XCTAssertEqual(stats.devices?.first?.vramBytes, 34359738368)
    }

    func testComfyUISystemStatsDecodesComfyuiVersionKey() throws {
        // The captured live /system_stats reply: the version lives under `system.comfyui_version`.
        let stats = try ComfyUIFixtures.decodeSystemStats()
        XCTAssertEqual(stats.version, "0.46.0")
        XCTAssertEqual(stats.devices?.first?.name, "mps")
    }

    func testImageStatusServerUsageErrorAndProbeTimeout() async throws {
        // The /system_stats health probe carries a 5 s timeout so an unreachable host fails fast.
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/system_stats")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("{\"system\":{\"comfyui_version\":\"0.46.0\"}}".utf8)
            )
        })
        let stats = try await client.fetchSystemStats()
        XCTAssertEqual(stats.version, "0.46.0")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.timeoutInterval, 5)

        // An unparseable `--server` yields no valid URL: a usage error, never a silent fallback.
        XCTAssertNil(ComfyUIClient.baseURLOrNil(from: "not a url"))
        XCTAssertNil(ComfyUIClient.baseURLOrNil(from: ""))
        XCTAssertNil(ComfyUIClient.baseURLOrNil(from: "   "))
        XCTAssertEqual(ComfyUIClient.baseURLOrNil(from: nil)?.absoluteString, ComfyUIClient.baseURLString(base: URL(string: "http://127.0.0.1:8188")!))
    }

    func testQueuePromptDecodesNodeErrorsFromHTTP400() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            let data = Data("""
                {"node_errors": {"5": {"class_type": "SaveImage", "errors": [{"type": "MissingField", "message": "images is required"}]}}}
                """.utf8)
            return (response, data)
        })
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        let queue = try await client.queuePrompt(workflow: nodes, clientId: "tob")
        XCTAssertNil(queue.promptId)
        let error = try XCTUnwrap(queue.nodeErrors?["5"])
        XCTAssertEqual(error.classType, "SaveImage")
        XCTAssertEqual(error.errors?.first?.message, "images is required")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.httpMethod ?? "", "POST")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.url?.path, "/prompt")
    }

    func testQueuePromptReportsHTTPErrorWhenThe400BodyIsNotAQueueResult() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 400, httpVersion: nil, headerFields: nil)!
            let data = Data("<html>proxy</html>".utf8)
            return (response, data)
        })
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        do {
            _ = try await client.queuePrompt(workflow: nodes, clientId: "tob")
            XCTFail("the queue should surface the HTTP error for a non-JSON 400 body")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError else {
                return XCTFail("unexpected error \(error)")
            }
            if case .httpError(let code, let body) = clientError {
                XCTAssertEqual(code, 400)
                XCTAssertTrue(body.contains("proxy"))
            } else {
                return XCTFail("expected an httpError, got \(clientError)")
            }
        }
    }

    func testHistorySuccessFindsTheSavedImage() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            let response: HTTPURLResponse
            let data: Data
            if request.url?.path == "/history/abc-123" {
                response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                data = Data("""
                    {"abc-123": {"status": {"status_str": "success", "messages": []}, "outputs": {"6": {"0": [{"filename": "tob_image_00001.png", "subfolder": "tob/image", "type": "output"}]}}}}
                    """.utf8)
            } else {
                response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
                data = Data("""
                    {"prompt_id": "abc-123", "number": 1, "node_errors": {}}
                    """.utf8)
            }
            return (response, data)
        })
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        let queue = try await client.queuePrompt(workflow: nodes, clientId: "tob")
        XCTAssertEqual(queue.promptId, "abc-123")
        let history = try comfyParseHistory(data: Data("""
            {"abc-123": {"status": {"status_str": "success", "messages": []}, "outputs": {"6": {"0": [{"filename": "tob_image_00001.png", "subfolder": "tob/image", "type": "output"}]}}}}
            """.utf8))
        let entry = try XCTUnwrap(comfyHistoryEntry(forPromptId: "abc-123", in: history))
        XCTAssertEqual(comfyHistoryState(for: entry), .success)
        let saved = try XCTUnwrap(comfySavedImageOutput(in: entry, saveNodeId: "6"))
        XCTAssertEqual(saved.filename, "tob_image_00001.png")
        XCTAssertEqual(saved.subfolder, "tob/image")
    }

    func testHistoryExecutionErrorReportsTheFailure() throws {
        let history = try comfyParseHistory(data: Data("""
            {"abc-123": {"status": {"status_str": "error", "messages": [["execution_error", {"node_id": "6", "node_type": "SaveImage", "exception_type": "RuntimeError", "exception_message": "Out of memory"}]]}, "outputs": {}}}
            """.utf8))
        let entry = try XCTUnwrap(comfyHistoryEntry(forPromptId: "abc-123", in: history))
        XCTAssertEqual(comfyHistoryState(for: entry), .failed)
        XCTAssertEqual(
            comfyFailureReason(for: entry.status?.messages),
            "node 6 (SaveImage): RuntimeError: Out of memory"
        )
    }

    func testViewDownloadRequestsTheOutput() async throws {
        var requestedURL: URL?
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requestedURL = request.url
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data([0x89, 0x50, 0x4E, 0x47]))
        })
        let data = try await client.downloadOutput(filename: "tob_image_00001.png", subfolder: "tob/image", type: "output")
        XCTAssertEqual(data.count, 4)
        XCTAssertEqual(requestedURL?.path, "/view")
    }

    // MARK: - Unreachable server

    func testUnreachableComfyUIServerReportsTheUnavailableLine() async throws {
        let client = ComfyUIClient(baseURL: URL(string: "http://127.0.0.1:1")!)
        do {
            _ = try await client.systemStats()
            XCTFail("the health probe should fail on an unreachable port")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError else {
                return XCTFail("unexpected error \(error)")
            }
            if case .unreachable(let url) = clientError {
                // The one plain line the command prints, and the reason it exits 1 (TOB-6).
                XCTAssertEqual(url, "http://127.0.0.1:1")
            } else {
                return XCTFail("expected an unreachable error, got \(clientError)")
            }
        }
        XCTAssertEqual(
            ComfyUIClient.unavailableMessage(baseURL: URL(string: "http://127.0.0.1:1")!),
            "ComfyUI isn't running at http://127.0.0.1:1; start it in the comfyui terminal"
        )
    }

    func testComfyImageFilenameIsTimestampSlugAndComfyuiSuffix() {
        XCTAssertEqual(TobKit.comfyImageFilename(forPrompt: "a fluffy bird", date: Date(timeIntervalSince1970: 0)), "19700101-000000-a-fluffy-bird-comfyui.png")
        XCTAssertEqual(TobKit.comfyImageFilename(forPrompt: "###", date: Date(timeIntervalSince1970: 0)), "19700101-000000-image-comfyui.png")
    }

    func testWaitForPromptPollsUntilTheJobSucceeds() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/history/abc-123")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("""
                    {"abc-123": {"status": {"status_str": "success", "messages": []}, "outputs": {"6": {"0": [{"filename": "tob_image_00001.png", "subfolder": "tob/image", "type": "output"}]}}}}
                    """.utf8)
            )
        })
        let entry = try await client.waitForPrompt(promptId: "abc-123", timeoutSeconds: 30)
        XCTAssertEqual(comfyHistoryState(for: entry), .success)
        let saved = try XCTUnwrap(comfySavedImageOutput(in: entry, saveNodeId: "6"))
        XCTAssertEqual(saved.filename, "tob_image_00001.png")
    }

    func testWaitForPromptGivesUpAfterRepeatedHistoryFailures() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/history/abc-123")!, statusCode: 500, httpVersion: nil, headerFields: nil)!,
                Data("{}".utf8)
            )
        })
        do {
            _ = try await client.waitForPrompt(promptId: "abc-123", timeoutSeconds: 60)
            XCTFail("the wait should give up after repeated failed history polls")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError else {
                return XCTFail("unexpected error \(error)")
            }
            if case .httpError(let code, _) = clientError {
                XCTAssertEqual(code, 500)
            } else {
                return XCTFail("expected an httpError after repeated history failures, got \(clientError)")
            }
        }
    }

    func testWaitForPromptTimesOutWithinTheBudget() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/history/abc-123")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("{}".utf8)
            )
        })
        do {
            _ = try await client.waitForPrompt(promptId: "abc-123", timeoutSeconds: 1)
            XCTFail("the wait should time out within a one second budget")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .timedOut = clientError else {
                return XCTFail("unexpected error \(error)")
            }
        }
    }

    func testWaitForPromptDistinguishesTimeoutUnreachableAndHTTPErrors() async throws {
        // Timeout past the budget: the wait gives up and reports a timeout.
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/history/abc-123")!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("{}".utf8)
            )
        })
        do {
            _ = try await client.waitForPrompt(promptId: "abc-123", timeoutSeconds: 1)
            XCTFail("the wait should time out within a one second budget")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .timedOut = clientError else {
                return XCTFail("unexpected error \(error)")
            }
        }

        // Unreachable: the poll failure is reported as unreachable, not as a timeout.
        let downClient = ComfyUIClient(baseURL: URL(string: "http://127.0.0.1:1")!)
        do {
            _ = try await downClient.waitForPrompt(promptId: "abc-123", timeoutSeconds: 5)
            XCTFail("the wait should give up on an unreachable server")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .unreachable(let url) = clientError else {
                return XCTFail("unexpected error \(error)")
            }
            XCTAssertEqual(url, "http://127.0.0.1:1")
        }

        // HTTP error: the poll failure is reported as the HTTP error, not as a timeout.
        let httpClient = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { _ in
            (
                HTTPURLResponse(url: URL(string: "http://127.0.0.1:8188/history/abc-123")!, statusCode: 500, httpVersion: nil, headerFields: nil)!,
                Data("{}".utf8)
            )
        })
        do {
            _ = try await httpClient.waitForPrompt(promptId: "abc-123", timeoutSeconds: 60)
            XCTFail("the wait should give up after repeated history failures")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError else {
                return XCTFail("unexpected error \(error)")
            }
            if case .httpError(let code, let body) = clientError {
                XCTAssertEqual(code, 500)
            } else {
                return XCTFail("expected an httpError, got \(clientError)")
            }
        }
    }

    // MARK: - Stop path (q-3-2): the stop names only the own prompt_id

    /// The request body of one recorded request: URLSession hands the protocol a body
    /// stream even for small bodies, so read the stream when `httpBody` is nil.
    private func bodyData(_ request: URLRequest?) throws -> Data {
        guard let request else { return Data() }
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return Data() }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data
    }

    /// Decode the JSON body of one recorded request, for body assertions.
    private func bodyJSON(_ request: URLRequest?) throws -> [String: Any] {
        let body = try bodyData(request)
        guard !body.isEmpty else { return [:] }
        return try JSONSerialization.jsonObject(with: body) as? [String: Any] ?? [:]
    }

    func testQueueDecoderReadsPromptIdsOfRunningAndPendingEntries() throws {
        let queue = try JSONDecoder().decode(ComfyUIQueueInfo.self, from: Data(ComfyUIFixtures.queueWithForeignJobs.utf8))
        XCTAssertEqual(queue.queueRunning.map { $0.promptId }, ["foreign-1", "own-running"])
        XCTAssertEqual(queue.queuePending.map { $0.promptId }, ["foreign-2", "own-pending"])
    }

    func testStopPromptPrimaryPathNamesOnlyTheOwnPromptId() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            // The v0.46 jobs endpoint: the reply says whether the server cancelled the job.
            return (
                HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
                Data("{\"cancelled\": true}".utf8)
            )
        })
        let report = try await client.stopPrompt(promptId: "own-1", clientId: "tob")
        XCTAssertTrue(report.cancelled)
        XCTAssertEqual(requests.count, 1, "the primary path sends exactly one request, got: \(requests.map { $0.url?.absoluteString ?? "" })")
        XCTAssertEqual(requests[0].httpMethod, "POST")
        XCTAssertEqual(requests[0].url?.path, "/api/jobs/own-1/cancel")
        // The fixture queue holds a foreign running and pending job; neither may be named.
        for request in requests {
            let url = request.url?.absoluteString ?? ""
            XCTAssertFalse(url.contains("foreign-1"), "no request may name the foreign running job: \(url)")
            XCTAssertFalse(url.contains("foreign-2"), "no request may name the foreign pending job: \(url)")
        }
    }

    func testStopPrompt404FallbackInterruptsTheRunningOwnJob() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            switch request.url?.path {
            case "/api/jobs/own-running/cancel":
                // A server without the v0.46 jobs API.
                return (HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data("{}".utf8))
            case "/queue":
                return (response, Data(ComfyUIFixtures.queueWithForeignJobs.utf8))
            case "/interrupt":
                return (response, Data("{}".utf8))
            default:
                return (response, Data("{}".utf8))
            }
        })
        let report = try await client.stopPrompt(promptId: "own-running", clientId: "tob")
        XCTAssertTrue(report.cancelled)
        // Exactly: the cancel attempt, the queue snapshot, and the targeted interrupt.
        XCTAssertEqual(requests.map { $0.url?.path }, ["/api/jobs/own-running/cancel", "/queue", "/interrupt"])
        // The interrupt body carries the own prompt_id — the targeted form, never the global one.
        let interruptBody = try bodyJSON(requests[2])
        XCTAssertEqual(interruptBody["prompt_id"] as? String, "own-running")
        for request in requests {
            // bodyData reads the body stream too: URLSession hands small bodies over as streams.
            let haystack = (request.url?.absoluteString ?? "") + (String(data: try bodyData(request), encoding: .utf8) ?? "")
            XCTAssertFalse(haystack.contains("foreign-1"), "no request may name the foreign running job")
            XCTAssertFalse(haystack.contains("foreign-2"), "no request may name the foreign pending job")
        }
    }

    func testStopPrompt404FallbackLeavesAPendingOwnJobWithoutDeleting() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            switch request.url?.path {
            case "/api/jobs/own-pending/cancel":
                return (HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data("{}".utf8))
            default:
                return (response, Data(ComfyUIFixtures.queueWithOwnPendingOnly.utf8))
            }
        })
        let report = try await client.stopPrompt(promptId: "own-pending", clientId: "tob")
        XCTAssertFalse(report.cancelled, "a pending job is not cancelled, it is left in place")
        XCTAssertEqual(requests.map { $0.url?.path }, ["/api/jobs/own-pending/cancel", "/queue"], "no interrupt or delete may be sent for a pending job")
        let note = try XCTUnwrap(report.note)
        XCTAssertTrue(note.contains("own-pending"), "the plain notice names the pending job: \(note)")
        for request in requests {
            XCTAssertFalse((request.url?.absoluteString ?? "").contains("foreign-"), "no request may name a foreign job")
        }
    }

    func testStopPrompt404FallbackIsANoOpWhenTheJobIsGone() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            switch request.url?.path {
            case "/api/jobs/own-gone/cancel":
                return (HTTPURLResponse(url: request.url!, statusCode: 404, httpVersion: nil, headerFields: nil)!, Data("{}".utf8))
            default:
                return (response, Data(ComfyUIFixtures.queueWithOnlyForeignJobs.utf8))
            }
        })
        let report = try await client.stopPrompt(promptId: "own-gone", clientId: "tob")
        XCTAssertFalse(report.cancelled)
        XCTAssertNil(report.note)
        XCTAssertEqual(requests.map { $0.url?.path }, ["/api/jobs/own-gone/cancel", "/queue"], "a gone job sends no further request")
    }

    func testStopPromptThrowsOnATransportFailureOtherThanThe404Fallback() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            (
                HTTPURLResponse(url: request.url!, statusCode: 500, httpVersion: nil, headerFields: nil)!,
                Data("boom".utf8)
            )
        })
        do {
            _ = try await client.stopPrompt(promptId: "own-1", clientId: "tob")
            XCTFail("a non-2xx answer other than the 404 fallback trigger must throw")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError else {
                return XCTFail("unexpected error \(error)")
            }
            if case .httpError(let code, let body) = clientError {
                XCTAssertEqual(code, 500)
                XCTAssertTrue(body.contains("boom"))
            } else {
                return XCTFail("expected an httpError, got \(clientError)")
            }
        }
    }

    func testWaitForPromptStopsBeforeThrowingOnTimeout() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            switch request.url?.path {
            case "/api/jobs/own-1/cancel":
                return (response, Data("{\"cancelled\": true}".utf8))
            default:
                // The job never finishes: history stays empty.
                return (response, Data("{}".utf8))
            }
        })
        do {
            _ = try await client.waitForPrompt(promptId: "own-1", timeoutSeconds: 1, clientId: "tob")
            XCTFail("the wait should time out within a one second budget")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .timedOut(_, let note) = clientError else {
                return XCTFail("unexpected error \(error)")
            }
            XCTAssertTrue((note ?? "").contains("own-1") && (note ?? "").contains("stopped"), "the timeout note carries the stop outcome: \(note ?? "nil")")
        }
        // The stop request went out before the throw, addressed to the own job only.
        let stopPaths = requests.filter { $0.url?.path == "/api/jobs/own-1/cancel" }.map { $0.url?.absoluteString ?? "" }
        XCTAssertEqual(stopPaths.count, 1, "exactly one stop request, sent before throwing")
        for request in requests {
            XCTAssertFalse((request.url?.absoluteString ?? "").contains("foreign-"), "no request may name a foreign job")
        }
    }

    /// A mutable counter a @Sendable closure can share.
    private final class PollCounter: @unchecked Sendable {
        var polls = 0
    }

    func testWaitForPromptStopsBeforeThrowingOnShouldStop() async throws {
        var requests: [URLRequest] = []
        let counter = PollCounter()
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            switch request.url?.path {
            case "/api/jobs/own-1/cancel":
                return (response, Data("{\"cancelled\": true}".utf8))
            default:
                return (response, Data("{}".utf8))
            }
        })
        do {
            _ = try await client.waitForPrompt(
                promptId: "own-1",
                timeoutSeconds: 300,
                clientId: "tob",
                shouldStop: { () -> Bool in
                    counter.polls += 1
                    // The predicate flips after the first poll: the next iteration cancels.
                    return counter.polls >= 2
                }
            )
            XCTFail("the wait should throw the cancelled error once the stop predicate flips")
        } catch {
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .cancelled(_, let note) = clientError else {
                return XCTFail("unexpected error \(error)")
            }
            XCTAssertTrue((note ?? "").contains("own-1") && (note ?? "").contains("stopped"), "the cancelled note carries the stop outcome: \(note ?? "nil")")
        }
        XCTAssertEqual(requests.filter { $0.url?.path == "/api/jobs/own-1/cancel" }.count, 1, "the stop goes out before the throw")
    }

    func testWaitForPromptSendsNoStopWhenTheJobComposesNormally() async throws {
        var requests: [URLRequest] = []
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            requests.append(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (response, Data(
                """
                {"own-1": {"status": {"status_str": "success", "messages": []}, "outputs": {"6": {"0": [{"filename": "tob_image_00001.png", "subfolder": "tob/image", "type": "output"}]}}}}
                """.utf8)
            )
        })
        let entry = try await client.waitForPrompt(promptId: "own-1", timeoutSeconds: 30, clientId: "tob")
        XCTAssertEqual(comfyHistoryState(for: entry), .success)
        XCTAssertEqual(requests.map { $0.url?.path }, ["/history/own-1"], "a normal completion sends no stop request")
    }

    // MARK: - Helpers

    private func comfyLink(_ inputs: [String: Any], _ key: String) -> [Any]? {
        inputs[key] as? [Any]
    }

    private func comfyRequiredInputs(forClassType classType: String) -> [String: Any] {
        let fixture = ComfyUIFixtures.objectInfo(forClassType: classType) ?? [:]
        return ((fixture["input"] as? [String: Any])?["required"] as? [String: Any]) ?? [:]
    }

    private func comfyOutputTypes(forClassType classType: String) -> [String] {
        let fixture = ComfyUIFixtures.objectInfo(forClassType: classType) ?? [:]
        return (fixture["output"] as? [String]) ?? []
    }

    private func comfyChoices(from rawValue: Any) -> [String]? {
        guard let array = rawValue as? [Any] else { return nil }
        let container = (array.first as? [Any]) ?? array
        let strings = container.compactMap { $0 as? String }
        if strings.count == container.count, !strings.isEmpty { return strings }
        return nil
    }

    private func comfyAssertPinnedLink(_ inputs: [String: Any], _ key: String, nodeId: String, slot: Int) {
        guard let link = comfyLink(inputs, key) else {
            XCTFail("\(key) must be a link to node \(nodeId)")
            return
        }
        XCTAssertEqual((link[0] as? String) ?? "", nodeId, "\(key) must point at node \(nodeId)")
        XCTAssertEqual((link[1] as? NSNumber)?.intValue ?? -1, slot, "\(key) must point at slot \(slot)")
    }

    private func soleNode(ofClassType classType: String, in nodes: [String: ComfyUIWorkflowNode]) throws -> ComfyUIWorkflowNode {
        let matches = nodes.filter { $0.value.classType == classType }.map { $0.key }
        guard matches.count == 1 else { throw ComfyUIWorkflowError.missingNodeType(classType) }
        return nodes[matches[0]]!
    }

    private func comfyParseHistory(data: Data) throws -> ComfyUIHistoryResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(ComfyUIHistoryResponse.self, from: data)
    }

    // MARK: - SignalWatch (REQ-core-34)

    /// REQ-core-34: while armed, SIGTERM is recorded (first wins) and a later SIGINT does
    /// not overwrite it; disarming restores the previous disposition. Real signals to the
    /// test process; a marker handler stands in for "the previous disposition" so the restore
    /// is observable. (Lives in this file — the change's declared test path — not the q-3-1
    /// Shell test file.)
    func testSignalWatchRecordsTheFirstSignumAndRestoresDispositions() throws {
        // Save the current disposition so the test leaves the process as it found it.
        var saved = sigaction()
        sigaction(SIGTERM, nil, &saved)
        defer { sigaction(SIGTERM, &saved, nil) }
        // Install a marker handler as "the previous disposition" the watch must restore
        // (installed with signal(), the same API the production code installs with).
        signal(SIGTERM, comfyUISignalWatchMarker)
        comfyUISignalWatchMarkerRan = false

        let token = SignalWatch.arm()
        defer { token.disarm() }

        // A real SIGTERM to the test process; the armed handler records it.
        kill(getpid(), SIGTERM)
        XCTAssertEqual(token.current(), SIGTERM, "the armed watch must record the first signum")

        // A later SIGINT must not overwrite the first signum.
        kill(getpid(), SIGINT)
        XCTAssertEqual(token.current(), SIGTERM, "a later signal must not overwrite the first")

        // Disarm restores the previous disposition: the marker handler runs on the next SIGTERM,
        // and the watch no longer records it.
        token.disarm()
        comfyUISignalWatchMarkerRan = false
        kill(getpid(), SIGTERM)
        XCTAssertTrue(comfyUISignalWatchMarkerRan, "disarm must restore the previous disposition")
        XCTAssertEqual(token.current(), 0, "a disarmed watch must not record signals")
    }

    /// REQ-core-34 exit convention: a child's signal-caused exit maps to 128+signum whether the
    /// child mapped it itself (128+signum) or the signal landed in its startup window (the raw
    /// signum); unrelated statuses and an unrecorded signal keep the caller's own handling.
    func testSignalExitCodeForSignalledChild() {
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 143, signum: SIGTERM), 143)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 15, signum: SIGTERM), 143)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 130, signum: SIGINT), 130)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 2, signum: SIGINT), 130)
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 3, signum: SIGTERM), nil, "an unrelated status is not the signal's")
        XCTAssertEqual(SignalWatch.exitCodeForSignalledChild(status: 143, signum: 0), nil, "no recorded signal")
    }
}

/// File scope so it can be used as a C signal handler (no `self` capture).
private nonisolated(unsafe) var comfyUISignalWatchMarkerRan = false
private func comfyUISignalWatchMarker(_ signum: Int32) { comfyUISignalWatchMarkerRan = true }

