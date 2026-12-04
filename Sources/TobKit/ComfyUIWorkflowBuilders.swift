import ArgumentParser
import Foundation

extension ComfyUIWorkflow {

    /// The workflow nodes, keyed by ComfyUI node id (as a string).
    public static func nodes() throws -> [String: ComfyUIWorkflowNode] {
        let data = Data(workflowJSON.utf8)
        let object = try JSONSerialization.jsonObject(with: data, options: []) as? [String: [String: Any]]
        guard let object else {
            throw ComfyUIWorkflowError.missingNodeType("workflow")
        }
        var nodes: [String: ComfyUIWorkflowNode] = [:]
        for (id, node) in object.sorted(by: { $0.key < $1.key }) {
            guard let classType = node["class_type"] as? String else { continue }
            let inputs = (node["inputs"] as? [String: Any]) ?? [:]
            nodes[id] = ComfyUIWorkflowNode(classType: classType, inputs: inputs)
        }
        return nodes
    }

    /// Patch the template for one image-to-3D run, finding nodes by class type.
    ///
    /// - `imageName`: the uploaded image name as the workflow expects it
    ///   (`"<subfolder>/<name>"`, e.g. `"tob/cute_bear_3d.png"`).
    /// - `filenamePrefix`: the `Save3DAdvanced` prefix, e.g. `"3d/flint_test"`.
    /// - `seed`: when set, replaces `inputs.seed` on every `KSampler`.
    public static func patched(
        nodes: [String: ComfyUIWorkflowNode],
        engine: ComfyUIEngine,
        imageName: String,
        filenamePrefix: String,
        seed: Int?
    ) throws -> [String: ComfyUIWorkflowNode] {
        var patched = nodes
        let loadImageId = try uniqueNodeId(ofClassType: "LoadImage", in: patched)
        patched[loadImageId]!.inputs["image"] = imageName
        let booleanId = try uniqueNodeId(ofClassType: "PrimitiveBoolean", in: patched)
        patched[booleanId]!.inputs["value"] = engine.selectsTrellis2
        let save3dId = try uniqueNodeId(ofClassType: "Save3DAdvanced", in: patched)
        patched[save3dId]!.inputs["filename_prefix"] = filenamePrefix
        let samplerIds = patched.filter { $0.value.classType == "KSampler" }.map { $0.key }
        for id in samplerIds where seed != nil {
            patched[id]!.inputs["seed"] = seed
        }
        return patched
    }

    /// The node id of the single `Save3DAdvanced` node that writes the model.
    public static func saveNodeId(in nodes: [String: ComfyUIWorkflowNode]) throws -> String {
        return try uniqueNodeId(ofClassType: "Save3DAdvanced", in: nodes)
    }

    /// The node id of the single node of one class type that writes the output, e.g. the
    /// `SaveImage` node of a text-to-image workflow.
    public static func saveNodeId(ofClassType classType: String, in nodes: [String: ComfyUIWorkflowNode]) throws -> String {
        return try uniqueNodeId(ofClassType: classType, in: nodes)
    }

    /// The `--model` tokens the ComfyUI text-to-image backend drives (`--backend comfyui`).
    public static func supportedTextToImageModels() -> [String] {
        return ["sd15", "sdxl", "sdxl-turbo"]
    }

    /// The settings of one model wired into the ComfyUI text-to-image backend.
    public static func textToImageModel(for model: String) throws -> ComfyUITextToImageModel {
        switch model {
        case "sd15":
            // SD 1.5: a single checkpoint, whose VAE and CLIP ship inside it.
            return ComfyUITextToImageModel(model: "sd15", loaderClassType: "CheckpointLoaderSimple", modelName: "v1-5-pruned-emaonly.safetensors", latentWidth: 512, latentHeight: 512, steps: 25, cfg: 7.0)
        case "sdxl":
            // SDXL: the diffusers folders already symlinked into ~/ComfyUI/models/diffusers/.
            return ComfyUITextToImageModel(model: "sdxl", loaderClassType: "DiffusersLoader", modelName: "sdxl-base-1.0", latentWidth: 1024, latentHeight: 1024, steps: 25, cfg: 7.0)
        case "sdxl-turbo":
            // SDXL Turbo: distilled; a 512x512 latent and a few steps.
            return ComfyUITextToImageModel(model: "sdxl-turbo", loaderClassType: "DiffusersLoader", modelName: "sdxl-turbo", latentWidth: 512, latentHeight: 512, steps: 4, cfg: 1.0)
        default:
            throw ComfyUIWorkflowError.unsupportedModel(model)
        }
    }

    /// Build a ComfyUI text-to-image workflow in API format for one supported model, ready for
    /// `POST /prompt` with `client_id "tob"`.
    ///
    /// - `model`: one of the supported tokens (`sd15`, `sdxl`, `sdxl-turbo`).
    /// - `prompt`: the positive prompt; `negative` is the optional negative prompt (empty by default).
    /// - `seed`: the sampler seed; `nil` means a random one.
    /// - `filenamePrefix`: the `SaveImage` filename prefix, e.g. `"tob/image"`.
    public static func textToImage(model: String, prompt: String, negative: String = "", seed: Int? = nil, filenamePrefix: String = "tob/image") throws -> [String: ComfyUIWorkflowNode] {
        let config = try textToImageModel(for: model)
        let seedValue = seed ?? Int.random(in: 0..<1_000_000_000)
        let loaderClassType = config.loaderClassType
        let loaderInputs: [String: Any]
        if loaderClassType == "CheckpointLoaderSimple" {
            // SD 1.5: the checkpoint carries the VAE and the CLIP together.
            loaderInputs = ["ckpt_name": "v1-5-pruned-emaonly.safetensors"]
        } else {
            // DiffusersLoader takes the model folder as `model_path`; the diffusers repo folder
            // under `~/ComfyUI/models/diffusers/` is what it expects.
            loaderInputs = ["model_path": config.modelName]
        }
        let nodes: [String: ComfyUIWorkflowNode] = [
            "1": ComfyUIWorkflowNode(classType: loaderClassType, inputs: loaderInputs),
            // The loader returns (MODEL, CLIP, VAE): the CLIP is output slot 1, the VAE slot 2.
            "2": ComfyUIWorkflowNode(classType: "CLIPTextEncode", inputs: [
                "text": prompt,
                "clip": ["1", 1],
            ]),
            "3": ComfyUIWorkflowNode(classType: "EmptyLatentImage", inputs: ["width": config.latentWidth, "height": config.latentHeight, "batch_size": 1]),
            "4": ComfyUIWorkflowNode(classType: "KSampler", inputs: [
                "model": ["1", 0],
                "seed": seedValue,
                "steps": config.steps,
                "cfg": config.cfg,
                "sampler_name": "euler",
                "scheduler": "normal",
                "positive": ["2", 0],
                "negative": ["7", 0],
                "latent_image": ["3", 0],
                "denoise": 1.0,
            ]),
            "5": ComfyUIWorkflowNode(classType: "VAEDecode", inputs: ["samples": ["4", 0], "vae": ["1", 2]]),
            "6": ComfyUIWorkflowNode(classType: "SaveImage", inputs: ["images": ["5", 0], "filename_prefix": filenamePrefix]),
            // The negative conditioning comes from its own CLIPTextEncode node; the sampler takes both.
            "7": ComfyUIWorkflowNode(classType: "CLIPTextEncode", inputs: [
                "text": negative,
                "clip": ["1", 1],
            ]),
        ]
        return nodes
    }

    private static func uniqueNodeId(ofClassType classType: String, in nodes: [String: ComfyUIWorkflowNode]) throws -> String {
        let matches = nodes.filter { $0.value.classType == classType }.map { $0.key }
        if matches.isEmpty {
            throw ComfyUIWorkflowError.missingNodeType(classType)
        }
        if matches.count > 1 {
            throw ComfyUIWorkflowError.ambiguousNodeType(classType)
        }
        return matches[0]
    }
}


// MARK: - Errors

/// Errors thrown while driving the local ComfyUI image-to-3D workflow.
public enum ComfyUIWorkflowError: Error, CustomStringConvertible, @unchecked Sendable {
    /// The workflow has no node of the requested class type.
    case missingNodeType(String)
    /// The workflow has more than one node of the requested class type.
    case ambiguousNodeType(String)
    /// The requested model is not wired into the ComfyUI text-to-image backend.
    case unsupportedModel(String)

    public var description: String {
        switch self {
        case .missingNodeType(let classType):
            return "ComfyUI workflow has no node of class type \(classType)."
        case .ambiguousNodeType(let classType):
            return "ComfyUI workflow has more than one node of class type \(classType)."
        case .unsupportedModel(let model):
            return "the ComfyUI backend supports only sd15, sdxl and sdxl-turbo; model \(model) is not wired."
        }
    }
}

// MARK: - Backend choice

/// The image-generation backend: the Python/diffusers shell-out or the local ComfyUI server.
///
/// `--backend` takes this enum, so `--help` lists the values and rejects anything else.
public enum ComfyUIBackend: String, CaseIterable, ExpressibleByArgument, @unchecked Sendable {
    /// Python/diffusers shell-out to the local `tools/image-gen.py` (the default backend).
    case diffusers = "diffusers"
    /// The local ComfyUI HTTP API.
    case comfyui = "comfyui"
}

// MARK: - Engines

/// The local ComfyUI image-to-3D engines.
///
/// `--engine` takes this enum, so `--help` lists the values and rejects anything else.
public enum ComfyUIEngine: String, CaseIterable, ExpressibleByArgument, @unchecked Sendable {
    /// Pixal3D follows the picture closely; best after a `--restyle`.
    case pixal3d = "pixal3d"
    /// TRELLIS 2 invents a full 3D shape; an option to try (on flat art it came out flatter than pixal3d).
    case trellis2 = "trellis2"

    /// The `PrimitiveBoolean` switch value that selects this engine.
    /// Pixal3D follows the picture closely (false); TRELLIS 2 invents a shape (true).
    public var selectsTrellis2: Bool { self == .trellis2 }
}

// MARK: - Restyle

/// The prompt template behind `tob image 3d --restyle`: turn a flat-art description into a shaded
/// 3D-toy render. The input picture itself is not used; the render is made from the description.
public enum RestylePrompt {
    public static func prompt(for description: String) -> String {
        "A cute 3D vinyl toy figurine of \(description), front view, full body, centered, smooth matte plastic, soft studio lighting, soft shadows, plain light gray background, Pixar style 3D render"
    }
}
