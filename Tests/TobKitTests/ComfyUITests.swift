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
        XCTAssertEqual(
            TobKit.tobWorkspaceDirectory(in: ["TOB_WORKSPACE": "/Users/tob/Development/tob-3d-flint"]),
            URL(fileURLWithPath: "/Users/tob/Development/tob-3d-flint", isDirectory: true)
        )
        XCTAssertEqual(
            TobKit.tobWorkspaceDirectory(in: ["TOB_WORKSPACE": "~/Development/tob-3d-flint"]),
            URL(fileURLWithPath: "/Users/tob/Development/tob-3d-flint", isDirectory: true)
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

    // MARK: - Helpers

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
