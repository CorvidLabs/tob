import XCTest
@testable import TobKit

final class ImageModelsTests: XCTestCase {
    func testImageModelTableCoversTheBackendRepos() {
        let names = TobKit.imageModels.map(\.name)
        XCTAssertEqual(
            names,
            ["sd15", "sdxl", "sdxl-turbo", "flux-schnell", "flux-dev", "qwen-image", "qwen-image-2.1"]
        )
        XCTAssertEqual(
            TobKit.imageModels.map(\.repo),
            [
                "runwayml/stable-diffusion-v1-5",
                "stabilityai/stable-diffusion-xl-base-1.0",
                "stabilityai/sdxl-turbo",
                "black-forest-labs/FLUX.1-schnell",
                "black-forest-labs/FLUX.1-dev",
                "Qwen/Qwen-Image",
                "Qwen/Qwen-Image-2.1",
            ]
        )
    }

    func testImageModelInstalledReadsTheHuggingFaceCache() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-image-models-\(UUID().uuidString)", isDirectory: true)
        let snapshots = tmp
            .appendingPathComponent("models--black-forest-labs--FLUX.1-schnell", isDirectory: true)
            .appendingPathComponent("snapshots", isDirectory: true)
            .appendingPathComponent("abcdef123456", isDirectory: true)
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: snapshots.appendingPathComponent("model_index.json"))

        let model = TobKit.ImageModel(
            name: "flux-schnell",
            label: "FLUX.1 [schnell]",
            size: "~10-12 GB",
            notes: "4-step, fast+good",
            repo: "black-forest-labs/FLUX.1-schnell"
        )
        XCTAssertTrue(TobKit.imageModelInstalled(model, cacheRoot: tmp))

        let empty = FileManager.default.temporaryDirectory
            .appendingPathComponent("tob-image-models-empty-\(UUID().uuidString)", isDirectory: true)
        XCTAssertFalse(TobKit.imageModelInstalled(model, cacheRoot: empty))
    }
}

final class ImageBackendTests: XCTestCase {
    func testResolvePythonPrefersTheImageVenv() {
        XCTAssertEqual(TobKit.ImageBackend.resolvePython(exists: { $0 == "/Users/tester/venvs/image/bin/python" }, homeDirectory: "/Users/tester"), "/Users/tester/venvs/image/bin/python")
        XCTAssertEqual(TobKit.ImageBackend.resolvePython(exists: { $0 == "/nowhere/python3" }, homeDirectory: "/Users/tester"), "/usr/bin/python3")
    }
}

final class ImageModelsJSONTests: XCTestCase {
    func testImageModelsJSONEncodesASortedModelsEnvelope() throws {
        let data = try TobKit.imageModelsJSON()
        let printed = String(data: data, encoding: .utf8) ?? ""
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let models = json?["models"] as? [[String: Any]]
        XCTAssertEqual(models?.count, TobKit.imageModels.count)
        XCTAssertEqual(models?.first?["name"] as? String, "sd15")
        XCTAssertEqual(models?.first?["repo"] as? String, "runwayml/stable-diffusion-v1-5")
        XCTAssertEqual(models?.first?["gated"] as? Bool, TobKit.imageModels[0].gated)
        XCTAssertEqual(models?.first?["installed"] as? Bool, TobKit.imageModelInstalled(TobKit.imageModels[0]))

        // Stable encoding: sorted keys, compact `{"models":[...]}` envelope.
        let again = try TobKit.imageModelsJSON()
        XCTAssertEqual(again, data)

        // A model without a repo encodes `repo` as null.
        let report = TobKit.ImageModelsReport(models: [TobKit.ImageModelReport(name: "sd15", label: "Stable Diffusion 1.5", size: "~2 GB", notes: "fast baseline", repo: nil, gated: false, installed: true)])
        let noRepoData = try TobKit.encodeImageModelsReport(report)
        let noRepoJson = try JSONSerialization.jsonObject(with: noRepoData) as? [String: Any]
        let noRepoModels = noRepoJson?["models"] as? [[String: Any]]
        XCTAssertNil(noRepoModels?.first?["repo"])
        XCTAssertTrue(printed.hasSuffix("}"))
    }
}
