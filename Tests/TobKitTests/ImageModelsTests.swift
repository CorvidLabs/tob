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
        XCTAssertEqual(TobKit.ImageBackend.resolvePython(exists: { $0 == "/Users/tob/venvs/image/bin/python" }), "/Users/tob/venvs/image/bin/python")
        XCTAssertEqual(TobKit.ImageBackend.resolvePython(exists: { $0 == "/nowhere/python3" }), "/usr/bin/python3")
    }
}