import XCTest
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
            XCTAssertLessThan(elapsed, 5, "the killed child should return within a few seconds")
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
        XCTAssertEqual((loader.inputs["model_name"] as? String), "stabilityai/stable-diffusion-xl-base-1.0")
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
        XCTAssertEqual((loader.inputs["model_name"] as? String), "stabilityai/sdxl-turbo")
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

    // MARK: - Status report

    func testComfyUIStatusReportEncodesStableSortedCompactJSON() throws {
        let report = ComfyUIStatusReport(server: "http://127.0.0.1:8188", up: true, version: "0.46.0", device: "MPS: Apple M5 Ultra")
        let data = try ComfyUIStatusReport.encode(report)
        let printed = String(data: data, encoding: .utf8) ?? ""
        XCTAssertEqual(printed, "{\"device\":\"MPS: Apple M5 Ultra\",\"server\":\"http:\\/\\/127.0.0.1:8188\",\"up\":true,\"version\":\"0.46.0\"}")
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
                Data("{\"system\":{\"ComfyUI Version\":\"0.46.0\"},\"devices\":[{\"name\":\"MPS: Apple M5 Ultra\",\"type\":\"mps\",\"vram\":34359738368}]}".utf8)
            )
        })
        let stats = try await client.fetchSystemStats()
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.httpMethod ?? "GET", "GET")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.url?.absoluteString, "http://127.0.0.1:8188/system_stats")
        XCTAssertEqual(stats.version, "0.46.0")
        XCTAssertEqual(stats.devices?.first?.name, "MPS: Apple M5 Ultra")
        XCTAssertEqual(stats.devices?.first?.vramBytes, 34359738368)
    }

    func testPromptQueueSendsTobClientIdAndReportsNodeErrors() async throws {
        let client = await makeComfyUIClient(baseURL: URL(string: "http://127.0.0.1:8188")!, handler: { request in
            let response = HTTPURLResponse(url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!
            let data = Data("""
                {"prompt_id": "abc-123", "number": 1, "node_errors": {"5": {"class_type": "SaveImage", "errors": [{"type": "MissingField", "message": "images is required"}]}}}
                """.utf8)
            return (response, data)
        })
        let nodes = try ComfyUIWorkflow.textToImage(model: "sd15", prompt: "a cat", negative: "", seed: 7, filenamePrefix: "tob/image")
        let queue = try await client.queuePrompt(workflow: nodes, clientId: "tob")
        XCTAssertEqual(queue.promptId, "abc-123")
        let error = try XCTUnwrap(queue.nodeErrors?["5"])
        XCTAssertEqual(error.classType, "SaveImage")
        XCTAssertEqual(error.errors?.first?.message, "images is required")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.httpMethod ?? "", "POST")
        XCTAssertEqual(ComfyUIURLProtocol.lastRequest?.url?.path, "/prompt")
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
            guard let clientError = error as? ComfyUIClient.ComfyUIClientError, case .timedOut = clientError else {
                return XCTFail("unexpected error \(error)")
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

    // MARK: - Helpers

    private func comfyLink(_ inputs: [String: Any], _ key: String) -> [Any]? {
        inputs[key] as? [Any]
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
}
