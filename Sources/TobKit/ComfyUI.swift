import ArgumentParser
import Foundation

// MARK: - ComfyUI image-to-3D

/**
 * The local ComfyUI server and its image-to-3D workflow (`tob image 3d`).
 *
 * Drives the official ComfyUI image-to-3D workflow template
 * `3d_pixal3d_trellis2_image_to_model` (ComfyUI 0.46, converted to API format;
 * 63 nodes) through the local ComfyUI HTTP API at `http://127.0.0.1:8188`.
 */
public enum ComfyUIWorkflow {

    /// Official ComfyUI 0.46 workflow template `3d_pixal3d_trellis2_image_to_model`, already
    /// converted to ComfyUI API format by the lead (63 nodes, accepted by ComfyUI).
    public static let sourceDescription = "ComfyUI 0.46 workflow template 3d_pixal3d_trellis2_image_to_model (converted to API format; 63 nodes)"

    /// The workflow, embedded as a Swift raw string (not a SwiftPM resource: the installed
    /// binary only ships the executable).
    public static let workflowJSON = #"""
{
 "91": {
  "class_type": "Trellis2ShapeStage",
  "inputs": {
   "positive": [
    "314",
    0
   ],
   "negative": [
    "315",
    0
   ],
   "voxel": [
    "119",
    0
   ]
  }
 },
 "207": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "147",
    1
   ]
  }
 },
 "208": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "147",
    2
   ]
  }
 },
 "164": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "147",
    0
   ]
  }
 },
 "118": {
  "class_type": "VAELoader",
  "inputs": {
   "vae_name": "trellis_2_texture_vae_bf16.safetensors"
  }
 },
 "93": {
  "class_type": "VaeDecodeTextureTrellis",
  "inputs": {
   "samples": [
    "12",
    0
   ],
   "vae": [
    "118",
    0
   ],
   "shape_subdivides": [
    "92",
    1
   ]
  }
 },
 "15": {
  "class_type": "CLIPVisionLoader",
  "inputs": {
   "clip_name": "dino_v3_L_naf_fp32.safetensors"
  }
 },
 "202": {
  "class_type": "GetMeshInfo",
  "inputs": {
   "mesh": [
    "92",
    0
   ]
  }
 },
 "261": {
  "class_type": "RenderUVAtlas",
  "inputs": {
   "mesh": [
    "196",
    0
   ],
   "resolution": 1024
  }
 },
 "262": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "261",
    0
   ]
  }
 },
 "12": {
  "class_type": "KSampler",
  "inputs": {
   "model": [
    "318",
    0
   ],
   "seed": 43,
   "steps": 12,
   "cfg": 1,
   "sampler_name": "euler",
   "scheduler": "normal",
   "positive": [
    "98",
    0
   ],
   "negative": [
    "98",
    1
   ],
   "latent_image": [
    "98",
    2
   ],
   "denoise": 1
  }
 },
 "210": {
  "class_type": "ApplyTextureToMesh",
  "inputs": {
   "mesh": [
    "196",
    0
   ],
   "base_color": [
    "164",
    0
   ],
   "metallic": [
    "207",
    0
   ],
   "roughness": [
    "208",
    0
   ],
   "occlusion": [
    "235",
    0
   ],
   "normal_map": [
    "226",
    0
   ]
  }
 },
 "147": {
  "class_type": "BakeTextureFromVoxel",
  "inputs": {
   "mesh": [
    "196",
    0
   ],
   "voxel_colors": [
    "93",
    0
   ],
   "texture_size": [
    "288",
    0
   ],
   "reference_mesh": [
    "92",
    0
   ]
  }
 },
 "288": {
  "class_type": "PrimitiveInt",
  "inputs": {
   "value": 4096
  }
 },
 "238": {
  "class_type": "MeshSmoothNormals",
  "inputs": {
   "mesh": [
    "186",
    0
   ],
   "crease_angle": 180
  }
 },
 "18": {
  "class_type": "KSampler",
  "inputs": {
   "model": [
    "126",
    0
   ],
   "seed": 42,
   "steps": 20,
   "cfg": 7.5,
   "sampler_name": "euler",
   "scheduler": "normal",
   "positive": [
    "91",
    0
   ],
   "negative": [
    "91",
    1
   ],
   "latent_image": [
    "91",
    2
   ],
   "denoise": 1
  }
 },
 "252": {
  "class_type": "PaintMesh",
  "inputs": {
   "mesh": [
    "238",
    0
   ],
   "voxel_colors": [
    "93",
    0
   ]
  }
 },
 "279": {
  "class_type": "CFGOverride",
  "inputs": {
   "model": [
    "318",
    0
   ],
   "cfg": 1,
   "start_percent": 0.769,
   "end_percent": 1
  }
 },
 "126": {
  "class_type": "RescaleCFG",
  "inputs": {
   "model": [
    "279",
    0
   ],
   "multiplier": 0.5
  }
 },
 "192": {
  "class_type": "RemoveBackground",
  "inputs": {
   "bg_removal_model": [
    "193",
    0
   ],
   "image": [
    "122",
    0
   ]
  }
 },
 "248": {
  "class_type": "ComfySwitchNode",
  "inputs": {
   "switch": true,
   "on_false": [
    "122",
    1
   ],
   "on_true": [
    "192",
    0
   ]
  }
 },
 "303": {
  "class_type": "MaskPreview",
  "inputs": {
   "mask": [
    "248",
    0
   ]
  }
 },
 "302": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "312",
    0
   ]
  }
 },
 "246": {
  "class_type": "Preview3DAdvanced",
  "inputs": {
   "model_3d": [
    "247",
    0
   ],
   "viewport_state": "",
   "width": 1024,
   "height": 1024
  }
 },
 "119": {
  "class_type": "VaeDecodeStructureTrellis2",
  "inputs": {
   "samples": [
    "3",
    0
   ],
   "vae": [
    "117",
    0
   ],
   "resolution": "32"
  }
 },
 "4": {
  "class_type": "VoxelToMesh",
  "inputs": {
   "voxel": [
    "119",
    0
   ],
   "algorithm": "basic",
   "threshold": 0.6
  }
 },
 "247": {
  "class_type": "MeshToFile3D",
  "inputs": {
   "mesh": [
    "4",
    0
   ]
  }
 },
 "3": {
  "class_type": "KSampler",
  "inputs": {
   "model": [
    "108",
    0
   ],
   "seed": 56,
   "steps": 12,
   "cfg": 7.5,
   "sampler_name": "euler",
   "scheduler": "normal",
   "positive": [
    "314",
    0
   ],
   "negative": [
    "315",
    0
   ],
   "latent_image": [
    "87",
    0
   ],
   "denoise": 1
  }
 },
 "125": {
  "class_type": "RescaleCFG",
  "inputs": {
   "model": [
    "199",
    0
   ],
   "multiplier": 0.7
  }
 },
 "199": {
  "class_type": "CFGOverride",
  "inputs": {
   "model": [
    "318",
    0
   ],
   "cfg": 1,
   "start_percent": 0.667,
   "end_percent": 1
  }
 },
 "108": {
  "class_type": "ModelSamplingSD3",
  "inputs": {
   "model": [
    "125",
    0
   ],
   "shift": 5
  }
 },
 "94": {
  "class_type": "Trellis2UpsampleStage",
  "inputs": {
   "positive": [
    "91",
    0
   ],
   "negative": [
    "91",
    1
   ],
   "shape_latent": [
    "18",
    0
   ],
   "vae": [
    "117",
    0
   ],
   "target_resolution": 1536
  }
 },
 "233": {
  "class_type": "BakeAmbientOcclusion",
  "inputs": {
   "low_poly": [
    "196",
    0
   ],
   "high_poly": [
    "241",
    0
   ],
   "resolution": 1024,
   "samples": 64,
   "max_distance": 0.71,
   "strength": 1,
   "bias": 0.01
  }
 },
 "224": {
  "class_type": "BakeNormalMapFromMesh",
  "inputs": {
   "low_poly": [
    "196",
    0
   ],
   "high_poly": [
    "241",
    0
   ],
   "resolution": 2048,
   "cage_distance": 0.05,
   "ignore_backfaces": true
  }
 },
 "226": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "224",
    0
   ]
  }
 },
 "235": {
  "class_type": "PreviewImage",
  "inputs": {
   "images": [
    "233",
    0
   ]
  }
 },
 "241": {
  "class_type": "RemeshMesh",
  "inputs": {
   "mesh": [
    "202",
    0
   ],
   "resolution": 768,
   "sign_mode": "solid",
   "sign_mode.fill": 20,
   "sign_mode.qef": false,
   "band": 1,
   "project_back": 0,
   "fix_poles": false,
   "smooth_iters": 20,
   "drop_small_components": 0.01,
   "precluster_max_verts": 20000000
  }
 },
 "186": {
  "class_type": "DecimateMesh",
  "inputs": {
   "mesh": [
    "241",
    0
   ],
   "target_face_count": 700000,
   "placement_mode": "midpoint"
  }
 },
 "196": {
  "class_type": "UnwrapMesh",
  "inputs": {
   "mesh": [
    "238",
    0
   ],
   "segmenter": "pec",
   "resolution": [
    "288",
    0
   ],
   "padding": 1,
   "weld_distance": 0.0002
  }
 },
 "117": {
  "class_type": "VAELoader",
  "inputs": {
   "vae_name": "trellis_2_shape_vae_bf16.safetensors"
  }
 },
 "55": {
  "class_type": "LoadMoGeModel",
  "inputs": {
   "model_name": "moge_2_vitl_normal_fp16.safetensors"
  }
 },
 "193": {
  "class_type": "LoadBackgroundRemovalModel",
  "inputs": {
   "bg_removal_name": "birefnet.safetensors"
  }
 },
 "56": {
  "class_type": "MoGeInference",
  "inputs": {
   "moge_model": [
    "55",
    0
   ],
   "image": [
    "302",
    0
   ],
   "resolution_level": 9,
   "fov_x_degrees": 0,
   "batch_size": 4,
   "force_projection": true,
   "apply_mask": true,
   "refine_steps": 3
  }
 },
 "242": {
  "class_type": "MoGeGeometryToFOV",
  "inputs": {
   "moge_geometry": [
    "56",
    0
   ],
   "axis": "horizontal",
   "unit": "degrees"
  }
 },
 "299": {
  "class_type": "Trellis2Conditioning",
  "inputs": {
   "clip_vision_model": [
    "15",
    0
   ],
   "image": [
    "302",
    0
   ]
  }
 },
 "298": {
  "class_type": "Pixal3DConditioning",
  "inputs": {
   "clip_vision_model": [
    "15",
    0
   ],
   "image": [
    "302",
    0
   ],
   "camera_angle_x": [
    "242",
    0
   ]
  }
 },
 "92": {
  "class_type": "VaeDecodeShapeTrellis",
  "inputs": {
   "samples": [
    "23",
    0
   ],
   "vae": [
    "117",
    0
   ]
  }
 },
 "40": {
  "class_type": "UNETLoader",
  "inputs": {
   "unet_name": "trellis_2_int8_convrot.safetensors",
   "weight_dtype": "default"
  }
 },
 "98": {
  "class_type": "Trellis2TextureStage",
  "inputs": {
   "positive": [
    "94",
    0
   ],
   "negative": [
    "94",
    1
   ],
   "shape_latent": [
    "23",
    0
   ]
  }
 },
 "282": {
  "class_type": "MeshToFile3D",
  "inputs": {
   "mesh": [
    "252",
    0
   ]
  }
 },
 "260": {
  "class_type": "MeshSmoothNormals",
  "inputs": {
   "mesh": [
    "210",
    0
   ],
   "crease_angle": 180
  }
 },
 "285": {
  "class_type": "MeshToFile3D",
  "inputs": {
   "mesh": [
    "260",
    0
   ]
  }
 },
 "87": {
  "class_type": "EmptyTrellis2LatentStructure",
  "inputs": {
   "batch_size": 1
  }
 },
 "23": {
  "class_type": "KSampler",
  "inputs": {
   "model": [
    "126",
    0
   ],
   "seed": 42,
   "steps": 12,
   "cfg": 7.5,
   "sampler_name": "euler",
   "scheduler": "simple",
   "positive": [
    "94",
    0
   ],
   "negative": [
    "94",
    1
   ],
   "latent_image": [
    "94",
    2
   ],
   "denoise": 1
  }
 },
 "122": {
  "class_type": "LoadImage",
  "inputs": {
   "image": "cute_bear_3d.png"
  }
 },
 "312": {
  "class_type": "ImageCropToMask",
  "inputs": {
   "images": [
    "122",
    0
   ],
   "masks": [
    "303",
    0
   ],
   "width": 1024,
   "height": 1024,
   "pad_factor": 1.1,
   "grow_mask": 0,
   "background": "#000000"
  }
 },
 "314": {
  "class_type": "ComfySwitchNode",
  "inputs": {
   "switch": [
    "316",
    0
   ],
   "on_false": [
    "298",
    0
   ],
   "on_true": [
    "299",
    0
   ]
  }
 },
 "315": {
  "class_type": "ComfySwitchNode",
  "inputs": {
   "switch": [
    "316",
    0
   ],
   "on_false": [
    "298",
    1
   ],
   "on_true": [
    "299",
    1
   ]
  }
 },
 "316": {
  "class_type": "PrimitiveBoolean",
  "inputs": {
   "value": false
  }
 },
 "318": {
  "class_type": "ComfySwitchNode",
  "inputs": {
   "switch": [
    "316",
    0
   ],
   "on_false": [
    "319",
    0
   ],
   "on_true": [
    "40",
    0
   ]
  }
 },
 "319": {
  "class_type": "UNETLoader",
  "inputs": {
   "unet_name": "pixal3d_int8_convrot.safetensors",
   "weight_dtype": "default"
  }
 },
 "322": {
  "class_type": "Save3DAdvanced",
  "inputs": {
   "model_3d": [
    "285",
    0
   ],
   "filename_prefix": "3d/ComfyUI",
   "viewport_state": "",
   "width": 1024,
   "height": 1024
  }
 },
 "323": {
  "class_type": "Preview3DAdvanced",
  "inputs": {
   "model_3d": [
    "282",
    0
   ],
   "viewport_state": "",
   "width": 1024,
   "height": 1024
  }
 }
}
"""#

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

    // Watchdog: kill the child when it runs past the timeout.
    let watchdog = Task {
        try? await Task.sleep(nanoseconds: UInt64(timeout) * 1_000_000_000)
        task.terminate()
    }

    // Drain both pipes at the same time, so a chatty child cannot fill one pipe and deadlock.
    // The blocking reads and waitUntilExit run OFF the Swift-concurrency
    // cooperative pool (a dedicated dispatch queue, the same hop the council
    // conductor uses): a blocking read parking a cooperative thread starves the
    // pool under load, and the watchdog's sleep then never runs — the drain
    // deadlocks and the whole process freezes (the CI-runner xctest hangs).
    let drainQueue = DispatchQueue(label: "tob.comfyui.subprocess-drain", qos: .userInitiated, attributes: .concurrent)
    func hop<T: Sendable>(_ operation: @escaping @Sendable () -> T) async -> T {
        await withCheckedContinuation { continuation in
            drainQueue.async { continuation.resume(returning: operation()) }
        }
    }
    async let outRead: Data = hop { outPipe.fileHandleForReading.readDataToEndOfFile() }
    async let errRead: Data = hop { errPipe.fileHandleForReading.readDataToEndOfFile() }
    let outData = await outRead
    let errData = await errRead
    _ = await hop { task.waitUntilExit() }
    watchdog.cancel()

    let output = String(decoding: outData, as: UTF8.self)
    let errorOutput = String(decoding: errData, as: UTF8.self)
    guard task.terminationStatus == 0 else {
        throw LocalSubprocessError.nonzeroExit(Int(task.terminationStatus))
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

// MARK: - Workflow nodes

/// One node of the ComfyUI workflow, as sent to `POST /prompt`.
public struct ComfyUIWorkflowNode: @unchecked Sendable {
    public let classType: String
    public var inputs: [String: Any]

    public init(classType: String, inputs: [String: Any] = [:]) {
        self.classType = classType
        self.inputs = inputs
    }

    /// Read an input value as a string, if it is one.
    public func comfyString(_ key: String) -> String? {
        inputs[key] as? String
    }

    /// Read an input value as an integer, if it is one.
    public func comfyInt(_ key: String) -> Int? {
        if let number = inputs[key] as? NSNumber {
            return number.intValue
        }
        if let value = inputs[key] as? Int {
            return value
        }
        if let double = inputs[key] as? Double {
            return Int(double.rounded(.toNearestOrAwayFromZero))
        }
        if let string = inputs[key] as? String, let int = Int(string) {
            return int
        }
        return nil
    }

    /// Read an input value as a boolean, if it is one.
    public func comfyBool(_ key: String) -> Bool? {
        if let value = inputs[key] as? Bool {
            return value
        }
        if let number = inputs[key] as? NSNumber {
            return number.boolValue
        }
        if let string = inputs[key] as? String {
            return ["true", "1"].contains(string.lowercased())
        }
        return nil
    }

    /// Read an input value as a double, if it is one.
    public func comfyDouble(_ key: String) -> Double? {
        if let number = inputs[key] as? NSNumber {
            return number.doubleValue
        }
        if let double = inputs[key] as? Double {
            return double
        }
        if let int = inputs[key] as? Int {
            return Double(int)
        }
        if let string = inputs[key] as? String, let value = Double(string) {
            return value
        }
        return nil
    }
}

// MARK: - History

/// The status a finished ComfyUI job reports.
public struct ComfyUIHistoryStatus: Decodable, @unchecked Sendable {
    public let statusStr: String?
    public let messages: [ComfyUIHistoryMessage]?

    public enum CodingKeys: String, CodingKey {
        case statusStr = "status_str"
        case messages
    }

    public init(statusStr: String? = nil, messages: [ComfyUIHistoryMessage]? = nil) {
        self.statusStr = statusStr
        self.messages = messages
    }
}

/// One message of a finished ComfyUI job: the `[tag, payload]` pair like
/// `["execution_error", { "node_id": "4", "node_type": "VoxelToMesh", "exception_type": "RuntimeError", "exception_message": "..." }]`,
/// or a bare message.
public struct ComfyUIHistoryMessage: Decodable, @unchecked Sendable {
    /// The history tag this message carries, e.g. `"execution_start"`, `"execution_error"`.
    public let tag: String?
    /// The message text, for bare-string and bare-payload messages.
    public let text: String?
    /// The error detail carried by this message, if any.
    public let message: String?
    /// The node id the error happened at, e.g. `"4"`.
    public let nodeId: String?
    /// The node type the error happened at, e.g. `"VoxelToMesh"`.
    public let nodeType: String?
    /// The node class type the error happened at, e.g. `"VoxelToMesh"` (ComfyUI's alternate key).
    public let classType: String?
    /// The exception type, e.g. `"RuntimeError"`.
    public let exceptionType: String?
    /// The exception message, e.g. `"..."`.
    public let exceptionMessage: String?

    public enum CodingKeys: String, CodingKey {
        case tag = "tag"
        case text
        case message
        case nodeId = "node_id"
        case nodeType = "node_type"
        case classType = "class_type"
        case exceptionType = "exception_type"
        case exceptionMessage = "exception_message"
    }

    public init(
        tag: String? = nil,
        text: String? = nil,
        message: String? = nil,
        nodeId: String? = nil,
        nodeType: String? = nil,
        classType: String? = nil,
        exceptionType: String? = nil,
        exceptionMessage: String? = nil
    ) {
        self.tag = tag
        self.text = text
        self.message = message
        self.nodeId = nodeId
        self.nodeType = nodeType
        self.classType = classType
        self.exceptionType = exceptionType
        self.exceptionMessage = exceptionMessage
    }

    public init(text: String? = nil, message: String? = nil) {
        self.init(
            tag: nil,
            text: text,
            message: message,
            nodeId: nil,
            nodeType: nil,
            classType: nil,
            exceptionType: nil,
            exceptionMessage: nil
        )
    }

    public init(from decoder: Decoder) throws {
        // A bare string message, e.g. `"progress"`.
        if let string = try? decoder.singleValueContainer().decode(String.self) {
            self.init(tag: string, text: string, message: string, nodeId: nil, nodeType: nil, classType: nil, exceptionType: nil, exceptionMessage: nil)
            return
        }
        // A bare error payload, e.g. `{"message": "boom"}` or `{"node_id": "4", …}`.
        if let container = try? decoder.container(keyedBy: CodingKeys.self) {
            self.init(
                tag: nil,
                text: nil,
                message: try container.decodeIfPresent(String.self, forKey: .message),
                nodeId: try container.decodeIfPresent(String.self, forKey: .nodeId),
                nodeType: (try? container.decodeIfPresent(String.self, forKey: .nodeType)) ?? (try? container.decodeIfPresent(String.self, forKey: .classType)),
                classType: try container.decodeIfPresent(String.self, forKey: .classType),
                exceptionType: try container.decodeIfPresent(String.self, forKey: .exceptionType),
                exceptionMessage: try container.decodeIfPresent(String.self, forKey: .exceptionMessage)
            )
            return
        }
        // A `[tag, payload]` pair like `["execution_error", { … }]`: the tag plus the error payload.
        var unkeyed = try decoder.unkeyedContainer()
        let tagValue = try unkeyed.decode(String.self)
        let nested = try unkeyed.nestedContainer(keyedBy: CodingKeys.self)
        self.init(
            tag: tagValue,
            text: nil,
            message: try nested.decodeIfPresent(String.self, forKey: .message),
            nodeId: try nested.decodeIfPresent(String.self, forKey: .nodeId),
            nodeType: (try? nested.decodeIfPresent(String.self, forKey: .nodeType)) ?? (try? nested.decodeIfPresent(String.self, forKey: .classType)),
            classType: try nested.decodeIfPresent(String.self, forKey: .classType),
            exceptionType: try nested.decodeIfPresent(String.self, forKey: .exceptionType),
            exceptionMessage: try nested.decodeIfPresent(String.self, forKey: .exceptionMessage)
        )
    }

    /// The one-line failure for a finished job: `node <id> (<node_type>): <exception_type>: <exception_message>`.
    public var failureDescription: String? {
        if let nodeId, let nodeType, let exceptionType, let exceptionMessage,
           !nodeId.isEmpty, !nodeType.isEmpty, !exceptionType.isEmpty, !exceptionMessage.isEmpty {
            return "node \(nodeId) (\(nodeType)): \(exceptionType): \(exceptionMessage)"
        }
        return message ?? text
    }
}


/// One saved result of a finished ComfyUI job, e.g. the `.glb` from `Save3DAdvanced`.
public struct ComfyUIHistoryOutput: Decodable, @unchecked Sendable {
    public let filename: String?
    public let subfolder: String?
    public let type: String?

    public enum CodingKeys: String, CodingKey {
        case filename
        case subfolder
        case type
    }

    public init(filename: String? = nil, subfolder: String? = nil, type: String? = nil) {
        self.filename = filename
        self.subfolder = subfolder
        self.type = type
    }
}

/// `GET /history/<prompt_id>` body: a map of prompt id to history entry, `{}` until done.
public typealias ComfyUIHistoryResponse = [String: ComfyUIHistoryEntry]

public struct ComfyUIHistoryEntry: Decodable, @unchecked Sendable {
    public let status: ComfyUIHistoryStatus?
    /// Maps the producing node id to its outputs, keyed by output name like `"3d"`.
    public let outputs: [String: [String: ComfyUIHistoryResults]]?

    public init(status: ComfyUIHistoryStatus?, outputs: [String: [String: ComfyUIHistoryResults]]? = nil) {
        self.status = status
        self.outputs = outputs
    }

    public enum CodingKeys: String, CodingKey {
        case status
        case outputs
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        status = try container.decodeIfPresent(ComfyUIHistoryStatus.self, forKey: .status)
        let decodedOutputs = try container.decodeIfPresent([String: [String: ComfyUIHistoryResults]].self, forKey: .outputs)
        outputs = decodedOutputs
    }
}

/// The saved results of one output of a history node.
public struct ComfyUIHistoryResults: Decodable, @unchecked Sendable {
    /// The saved results; empty when the value under an output name was not a result list.
    public let results: [ComfyUIHistoryOutput]

    public init(results: [ComfyUIHistoryOutput] = []) { self.results = results }

    public init(from decoder: Decoder) throws {
        let single = try decoder.singleValueContainer()
        results = (try? single.decode([ComfyUIHistoryOutput].self)) ?? []
    }
}

/// The state of a ComfyUI job, derived from its history entry.
public enum ComfyUIHistoryState: Equatable, @unchecked Sendable {
    case notDone
    case success
    case failed
}

/// Derive the job state from its history entry: not done yet, saved, or failed.
public func comfyHistoryState(for entry: ComfyUIHistoryEntry?) -> ComfyUIHistoryState {
    guard let entry, let statusStr = entry.status?.statusStr else { return .notDone }
    switch statusStr {
    case "success":
        return .success
    case "error":
        return .failed
    default:
        return .notDone
    }
}

/// The failure reason for a finished job, from its history `status.messages`: the `execution_error`
/// pair, formatted as `node <id> (<node_type>): <exception_type>: <exception_message>`.
public func comfyFailureReason(for messages: [ComfyUIHistoryMessage]?) -> String? {
    guard let messages, !messages.isEmpty else { return nil }
    let message = messages.first { $0.tag == "execution_error" }
        ?? messages.first { $0.message != nil || $0.text != nil }
        ?? messages.first
    guard let message else { return nil }
    return message.failureDescription ?? "unknown error"
}

/// Look up one prompt id in a `GET /history/<prompt_id>` response.
public func comfyHistoryEntry(forPromptId promptId: String, in history: ComfyUIHistoryResponse) -> ComfyUIHistoryEntry? {
    history[promptId]
}

/// The saved model output of a finished job — the `["3d"]` result of the saving node.
public func comfySavedOutput(in entry: ComfyUIHistoryEntry, saveNodeId: String) -> ComfyUIHistoryOutput? {
    guard let outputs = entry.outputs else { return nil }
    guard let byOutputName = outputs[saveNodeId] else { return nil }
    guard let results = byOutputName["3d"] else { return nil }
    return results.results.first
}

/// The saved image output of a finished ComfyUI text-to-image job — the first result with a
/// filename under the `SaveImage` node's outputs.
public func comfySavedImageOutput(in entry: ComfyUIHistoryEntry, saveNodeId: String) -> ComfyUIHistoryOutput? {
    guard let outputs = entry.outputs else { return nil }
    guard let byNode = outputs[saveNodeId] else { return nil }
    for (_, results) in byNode {
        for result in results.results {
            if let filename = result.filename, !filename.isEmpty {
                return result
            }
        }
    }
    return nil
}

// MARK: - Multipart upload

/// Build a single-file multipart form body (used for `POST /upload/image`).
public func comfyMultipartFormData(
    boundary: String = "tobBoundary",
    fileName: String,
    mimeType: String = "image/png",
    fileData: Data,
    fields: [String: String] = [:]
) -> Data {
    var body = Data()
    func append(_ text: String) {
        body.append(text.data(using: .utf8) ?? Data())
    }

    append("--\(boundary)\r\n")
    append("Content-Disposition: form-data; name=\"image\"; filename=\"\(fileName)\"\r\n")
    append("Content-Type: \(mimeType)\r\n")
    append("\r\n")
    body.append(fileData)
    append("\r\n")
    let sortedFields = fields.sorted { $0.key < $1.key }
    for (key, value) in sortedFields where !value.isEmpty {
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"\(key)\"\r\n")
        append("\r\n")
        append(value)
        append("\r\n")
    }
    append("--\(boundary)--\r\n")
    return body
}

// MARK: - System stats and status

/// One device of a local ComfyUI server, from `GET /system_stats`.
public struct ComfyUIDevice: Decodable, @unchecked Sendable {
    public let name: String?
    public let type: String?
    public let vramBytes: Double?

    public init(name: String? = nil, type: String? = nil, vramBytes: Double? = nil) {
        self.name = name
        self.type = type
        self.vramBytes = vramBytes
    }

    public enum CodingKeys: String, CodingKey {
        case name
        case type
        case vramBytes = "vram"
    }
}

/// The local ComfyUI server's `GET /system_stats` reply: the version and the devices.
public struct ComfyUISystemStats: Decodable, @unchecked Sendable {
    public let version: String?
    public let devices: [ComfyUIDevice]?

    public init(version: String? = nil, devices: [ComfyUIDevice]? = nil) {
        self.version = version
        self.devices = devices
    }

    public enum CodingKeys: String, CodingKey {
        case version
        case devices
        case system
    }

    public enum SystemCodingKeys: String, CodingKey {
        case version = "comfyui_version"
        case legacyVersion = "ComfyUI Version"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        // The version lives in the nested `system` object under ComfyUI's live key
        // `"comfyui_version"`; fall back to the legacy `"ComfyUI Version"` key. `devices` is
        // the list of per-device entries.
        if let systemContainer = try? container.nestedContainer(keyedBy: ComfyUISystemStats.SystemCodingKeys.self, forKey: .system) {
            version = (try? systemContainer.decodeIfPresent(String.self, forKey: .version))
                ?? (try? systemContainer.decodeIfPresent(String.self, forKey: .legacyVersion))
        } else {
            version = nil
        }
        devices = try container.decodeIfPresent([ComfyUIDevice].self, forKey: .devices) ?? []
    }
}

/// The `tob image status --json` payload for the local ComfyUI server: up or down, with the
/// version and the first device when up.
public struct ComfyUIStatusReport: Codable, Equatable, @unchecked Sendable {
    public let server: String
    public let up: Bool
    public let version: String?
    public let device: String?

    public init(server: String, up: Bool, version: String? = nil, device: String? = nil) {
        self.server = server
        self.up = up
        self.version = version
        self.device = device
    }

    public enum CodingKeys: String, CodingKey {
        case server
        case up
        case version
        case device
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        server = try container.decode(String.self, forKey: .server)
        up = try container.decode(Bool.self, forKey: .up)
        version = try container.decodeIfPresent(String.self, forKey: .version)
        device = try container.decodeIfPresent(String.self, forKey: .device)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(server, forKey: .server)
        try container.encode(up, forKey: .up)
        if let version {
            try container.encode(version, forKey: .version)
        } else {
            try container.encodeNil(forKey: .version)
        }
        if let device {
            try container.encode(device, forKey: .device)
        } else {
            try container.encodeNil(forKey: .device)
        }
    }

    /// Encode as one compact, sorted-key JSON object: stable byte-for-byte across runs.
    public static func encode(_ report: ComfyUIStatusReport) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(report)
    }

    /// The status report for one local ComfyUI server: up (with version and first device) or down.
    public static func comfyStatusReport(baseURL: URL, stats: ComfyUISystemStats?) -> ComfyUIStatusReport {
        let server = ComfyUIClient.baseURLString(base: baseURL)
        guard let stats else {
            return ComfyUIStatusReport(server: server, up: false, version: nil, device: nil)
        }
        let device = stats.devices?.first.flatMap { $0.name }
        return ComfyUIStatusReport(server: server, up: true, version: stats.version, device: device)
    }
}

// MARK: - Queue and stop

/// One entry of a `GET /queue` array (`queue_running` / `queue_pending`): an array whose second
/// element (index 1) is the prompt id. Only that field is read; the rest of the entry is
/// ignored, so a shape change elsewhere in the entry does not break the stop path.
public struct ComfyUIQueueEntry: Decodable, @unchecked Sendable {
    /// The prompt id of the queued job, or nil when the entry is not shaped as expected.
    public let promptId: String?

    public init(promptId: String? = nil) {
        self.promptId = promptId
    }

    public init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        _ = try? container.decodeIfPresent(Int.self)
        promptId = try? container.decodeIfPresent(String.self)
    }
}

/// The reply of `GET /queue`: the running and the pending entries.
public struct ComfyUIQueueInfo: Decodable, @unchecked Sendable {
    public let queueRunning: [ComfyUIQueueEntry]
    public let queuePending: [ComfyUIQueueEntry]

    public init(queueRunning: [ComfyUIQueueEntry] = [], queuePending: [ComfyUIQueueEntry] = []) {
        self.queueRunning = queueRunning
        self.queuePending = queuePending
    }

    public enum CodingKeys: String, CodingKey {
        case queueRunning = "queue_running"
        case queuePending = "queue_pending"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        queueRunning = try container.decodeIfPresent([ComfyUIQueueEntry].self, forKey: .queueRunning) ?? []
        queuePending = try container.decodeIfPresent([ComfyUIQueueEntry].self, forKey: .queuePending) ?? []
    }
}

/// The outcome of a `stopPrompt` attempt: whether the job was stopped, plus a plain note when
/// there is something worth saying (e.g. a pending job that was deliberately left queued).
public struct ComfyUIStopReport: Equatable, @unchecked Sendable {
    /// True when the server confirmed the job was interrupted or dequeued.
    public let cancelled: Bool
    /// A plain note for the caller's line, when the stop did not simply succeed (e.g. left-pending).
    public let note: String?

    public init(cancelled: Bool, note: String? = nil) {
        self.cancelled = cancelled
        self.note = note
    }
}

/// The reply of `POST /api/jobs/{prompt_id}/cancel`.
private struct ComfyUIStopReply: Decodable {
    let cancelled: Bool?
}

// MARK: - Client

/// Talks to the local ComfyUI server (`http://127.0.0.1:8188` by default).
public actor ComfyUIClient {
    public let baseURL: URL

    /// The local ComfyUI URL every command assumes when `--server` is not given.
    public static let defaultBaseURL = "http://127.0.0.1:8188"

    /// Boundary for the multipart upload body.
    public static let multipartBoundary = "tobBoundary"

    private let session: URLSession

    public init(baseURL: URL, session: URLSession = URLSession(configuration: URLSessionConfiguration.default)) {
        self.baseURL = baseURL
        self.session = session
    }

    /// The ComfyUI base URL: `http://127.0.0.1:8188` unless overridden.
    public static func baseURL(from string: String?) -> URL {
        baseURLOrNil(from: string) ?? URL(string: defaultBaseURL)!
    }

    /// The ComfyUI base URL for one `--server` input, or nil when the input yields no valid URL
    /// after the `http(s)://` prefix handling: an unparseable server is a usage error, never a
    /// silent fallback to the default base URL. An absent input resolves to the default.
    public static func baseURLOrNil(from string: String?) -> URL? {
        guard let trimmedInput = string else { return URL(string: defaultBaseURL) }
        let trimmed = trimmedInput.trimmingCharacters(in: .whitespacesAndNewlines)
        // An input that is empty after trimming yields no URL, so it is a usage error rather than a
        // silent fallback to the default.
        guard !trimmed.isEmpty else { return nil }
        var withScheme = trimmed
        let lowered = withScheme.lowercased()
        if !lowered.hasPrefix("http://") && !lowered.hasPrefix("https://") {
            withScheme = "http://" + withScheme
        }
        var urlString = withScheme
        while urlString.hasSuffix("/") { urlString.removeLast() }
        return URL(string: urlString)
    }

    /// The one-line message for a local ComfyUI server that is not running (TOB-6).
    public static func unavailableMessage(baseURL: URL) -> String {
        return "ComfyUI isn't running at \(ComfyUIClient.baseURLString(base: baseURL)); start it in the comfyui terminal"
    }

    public enum ComfyUIClientError: Error, CustomStringConvertible, @unchecked Sendable {
        /// The ComfyUI server could not be reached.
        case unreachable(String)
        /// The ComfyUI server answered with a non-2xx status code.
        case httpError(Int, String)
        /// The job did not finish within the wait budget; the stop note says what happened to
        /// the job's stop attempt (nil when no stop was attempted).
        case timedOut(String, String?)
        /// The wait ended because the caller's stop predicate flipped; the stop note says what
        /// happened to the stop attempt.
        case cancelled(String, String?)

        public var description: String {
            switch self {
            case .unreachable(let url):
                return "ComfyUI is not reachable at \(url)"
            case .httpError(let code, let body):
                return "ComfyUI returned HTTP \(code): \(body)"
            case .timedOut(let promptId, let note):
                return "ComfyUI job \(promptId) timed out" + (note.map { "; \($0)" } ?? "")
            case .cancelled(let promptId, let note):
                return "ComfyUI job \(promptId) was cancelled" + (note.map { "; \($0)" } ?? "")
            }
        }
    }

    /// The reply of `POST /upload/image`.
    public struct ComfyUIImageUpload: Decodable, @unchecked Sendable {
        public let name: String
        public let subfolder: String
        public let type: String

        public init(name: String, subfolder: String, type: String) {
            self.name = name
            self.subfolder = subfolder
            self.type = type
        }
    }

    /// The reply of `POST /prompt`.
    public struct ComfyUIImageQueueResult: Decodable, @unchecked Sendable {
        public let promptId: String?
        public let number: Int?
        public let nodeErrors: [String: ComfyUIWorkflowNodeError]?

        public enum CodingKeys: String, CodingKey {
            case promptId = "prompt_id"
            case number
            case nodeErrors = "node_errors"
        }

        public init(promptId: String?, number: Int?, nodeErrors: [String: ComfyUIWorkflowNodeError]? = nil) {
            self.promptId = promptId
            self.number = number
            self.nodeErrors = nodeErrors
        }
    }

    /// One node error reported by `POST /prompt`.
    public struct ComfyUIWorkflowNodeError: Decodable, @unchecked Sendable {
        public let classType: String?
        public let errors: [ComfyUIWorkflowNodeError.ComfyUIValidationError]?

        public struct ComfyUIValidationError: Decodable, @unchecked Sendable {
            public let type: String?
            public let message: String?
            public let details: String?

            public enum CodingKeys: String, CodingKey {
                case type
                case message
                case details
            }

            public init(type: String? = nil, message: String? = nil, details: String? = nil) {
                self.type = type
                self.message = message
                self.details = details
            }
        }

        public enum CodingKeys: String, CodingKey {
            case classType = "class_type"
            case errors
        }

        public init(classType: String? = nil, errors: [ComfyUIWorkflowNodeError.ComfyUIValidationError]? = nil) {
            self.classType = classType
            self.errors = errors
        }
    }

    /// `GET /system_stats` — health probe for the local ComfyUI server.
    public func systemStats() async throws -> Data {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/system_stats"))
        request.httpMethod = "GET"
        // Fail fast on an unreachable host instead of waiting the default timeout.
        request.timeoutInterval = 5
        let (data, response) = try await perform(path: "/system_stats", method: "GET", request: request)
        try Self.validate(response: response, data: data, base: baseURL)
        return data
    }

    /// `GET /system_stats` — health probe, decoded into the version and devices.
    public func fetchSystemStats() async throws -> ComfyUISystemStats {
        let data = try await systemStats()
        return try await Self.decode(ComfyUISystemStats.self, data: data)
    }

    /// `POST /upload/image` — upload an image into the `tob` input subfolder.
    public func uploadImage(fileData: Data, fileName: String, mimeType: String, subfolder: String) async throws -> ComfyUIImageUpload {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/upload/image"))
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(ComfyUIClient.multipartBoundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = comfyMultipartFormData(boundary: ComfyUIClient.multipartBoundary, fileName: fileName, mimeType: mimeType, fileData: fileData, fields: ["type": "input", "subfolder": subfolder, "overwrite": "true"])
        let (data, response) = try await perform(path: "/upload/image", method: "POST", request: request)
        try Self.validate(response: response, data: data, base: baseURL)
        let decoded = try Self.decode(ComfyUIImageUpload.self, data: data)
        return decoded
    }

    /// `POST /prompt` — queue the patched image-to-3D workflow.
    public func queuePrompt(workflow: [String: ComfyUIWorkflowNode], clientId: String) async throws -> ComfyUIImageQueueResult {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/prompt"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var promptNode: [String: Any] = [:]
        for (id, node) in workflow {
            var inputs: [String: Any] = [:]
            for (key, value) in node.inputs { inputs[key] = value }
            promptNode[id] = ["class_type": node.classType, "inputs": inputs]
        }
        var payload: [String: Any] = ["prompt": promptNode, "client_id": clientId]
        request.httpBody = try JSONSerialization.data(withJSONObject: payload, options: [])
        let (data, response) = try await perform(path: "/prompt", method: "POST", request: request)
        // An HTTP 400 reply carries the workflow's `node_errors`; decode them instead of failing
        // with a bare httpError before the reply body can be read. A body that is not a
        // ComfyUIImageQueueResult falls through to the normal validation, which reports the HTTP
        // error itself.
        if let http = response as? HTTPURLResponse, http.statusCode == 400 {
            if let result = try? Self.decode(ComfyUIImageQueueResult.self, data: data) {
                return result
            }
        }
        try Self.validate(response: response, data: data, base: baseURL)
        return try Self.decode(ComfyUIImageQueueResult.self, data: data)
    }

    /// `GET /history/<prompt_id>` — poll the job status.
    public func fetchHistory(promptId: String) async throws -> ComfyUIHistoryResponse {
        let (data, response) = try await perform(path: "/history/\(promptId)", method: "GET")
        try Self.validate(response: response, data: data, base: baseURL)
        return try Self.decode(ComfyUIHistoryResponse.self, data: data)
    }

    /// `POST /api/jobs/{prompt_id}/cancel` (ComfyUI v0.46+) — stop the named job and nothing
    /// else.
    ///
    /// The stop is addressed strictly to `promptId`: the server matches the job by prompt id,
    /// so no request in this path can name or remove another client's job. The endpoint is
    /// state-agnostic and idempotent: running jobs are interrupted, pending jobs dequeued, and
    /// finished or unknown ids are a no-op, replying `{"cancelled": bool}`.
    ///
    /// When the endpoint answers HTTP 404 (a server without it), the client falls back to a
    /// `GET /queue` snapshot: if the job is the running one, a targeted `POST /interrupt` whose
    /// body carries the prompt id; if it is only pending, no request is sent and the report
    /// carries a plain left-pending notice (an index delete could race the queue and hit a
    /// foreign job, so it is never used). The global interrupt form (no prompt id in the body)
    /// is never sent.
    ///
    /// Transport failures (unreachable, non-2xx other than the 404 fallback trigger) throw; the
    /// caller treats the stop as best-effort and folds the failure into its own plain line.
    public func stopPrompt(promptId: String, clientId: String) async throws -> ComfyUIStopReport {
        var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/api/jobs/\(promptId)/cancel"))
        request.httpMethod = "POST"
        let (data, response) = try await perform(path: "/api/jobs/\(promptId)/cancel", method: "POST", request: request)
        guard let http = response as? HTTPURLResponse else {
            throw ComfyUIClientError.unreachable(baseURL.absoluteString)
        }
        if http.statusCode == 404 {
            // A server without the jobs API: fall back, addressed to this prompt id only.
            return try await fallbackStop(promptId: promptId, clientId: clientId)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ComfyUIClientError.httpError(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
        let reply = try? Self.decode(ComfyUIStopReply.self, data: data)
        return ComfyUIStopReport(cancelled: reply?.cancelled ?? false)
    }

    /// The `GET /queue` fallback for servers without `/api/jobs`: a targeted interrupt for the
    /// running own job, a plain notice for a pending one, and a no-op when the job is gone.
    private func fallbackStop(promptId: String, clientId: String) async throws -> ComfyUIStopReport {
        let (data, response) = try await perform(path: "/queue", method: "GET")
        try Self.validate(response: response, data: data, base: baseURL)
        let queue = try Self.decode(ComfyUIQueueInfo.self, data: data)
        if queue.queueRunning.contains(where: { $0.promptId == promptId }) {
            // Targeted interrupt: the body carries this prompt id, so the server interrupts
            // only this job. A body without a prompt id would be a global interrupt — never sent.
            var request = URLRequest(url: ComfyUIClient.endpointURL(base: baseURL, path: "/interrupt"))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: ["prompt_id": promptId], options: [])
            let (interruptData, interruptResponse) = try await perform(path: "/interrupt", method: "POST", request: request)
            try Self.validate(response: interruptResponse, data: interruptData, base: baseURL)
            return ComfyUIStopReport(cancelled: true)
        }
        if queue.queuePending.contains(where: { $0.promptId == promptId }) {
            // Only pending: nothing is sent. Deleting by index could race the queue and remove a
            // foreign job, so the pending job is left in place with a plain notice.
            return ComfyUIStopReport(
                cancelled: false,
                note: "\(promptId) is still pending in the ComfyUI queue and was left in place; cancel it in ComfyUI if you do not want it"
            )
        }
        return ComfyUIStopReport(cancelled: false)
    }

    /// Attempt to stop the command's own job and describe the outcome in one plain phrase for
    /// the caller's line. The stop is best-effort: a failure here is folded into the phrase and
    /// must never mask the timeout or the cancellation.
    public func stopOutcomeNote(for promptId: String, clientId: String) async -> String {
        do {
            let report = try await stopPrompt(promptId: promptId, clientId: clientId)
            if report.cancelled {
                return "ComfyUI job \(promptId) stopped"
            }
            if let note = report.note {
                // The note already names the job (e.g. the left-pending notice).
                return note
            }
            return "ComfyUI job \(promptId) no longer in the queue"
        } catch {
            return "stopping ComfyUI job \(promptId) failed (\(error)) — the job may still be running; cancel it in the ComfyUI UI"
        }
    }

    /// Poll `GET /history/<promptId>` every 2 s until the job is done, bounded by `timeoutSeconds`.
    ///
    /// Returns the final history entry; throws `ComfyUIClientError.timedOut` when the budget is
    /// exhausted (after a best-effort stop of the own job) and `ComfyUIClientError.cancelled`
    /// when `shouldStop` flips (after the stop attempt), and tolerates a few consecutive
    /// unreadable polls before giving up. A job that composes normally sends no stop request.
    ///
    /// - `clientId`: used only for the stop call, so the stop keeps its prompt-scoped contract.
    /// - `shouldStop`: called once per poll iteration; when it returns true the wait stops the
    ///   own job and throws the cancelled error.
    /// - `onProgress`: called with the elapsed seconds once per progress interval (30 s) while
    ///   the job is still running, so callers can print their own progress line.
    public func waitForPrompt(
        promptId: String,
        timeoutSeconds: Int,
        onProgress: (@Sendable (Double) -> Void)? = nil,
        clientId: String = "tob",
        shouldStop: (@Sendable () -> Bool)? = nil
    ) async throws -> ComfyUIHistoryEntry {
        let deadline = Date().addingTimeInterval(TimeInterval(timeoutSeconds))
        let startedAt = Date()
        var lastProgressAt: Double = 0
        var entry: ComfyUIHistoryEntry?
        var state = ComfyUIHistoryState.notDone
        var consecutiveFailures = 0
        while state == .notDone {
            // A cancel ends the wait after stopping the command's own job.
            if let shouldStop, shouldStop() {
                let note = await stopOutcomeNote(for: promptId, clientId: clientId)
                throw ComfyUIClientError.cancelled(promptId, note)
            }
            var history: ComfyUIHistoryResponse?
            do {
                history = try await fetchHistory(promptId: promptId)
                consecutiveFailures = 0
            } catch {
                consecutiveFailures += 1
                // Re-throw the real failure so the wait can tell a timeout, an unreachable server
                // and an HTTP error apart instead of collapsing every poll failure into a timeout.
                let failure: ComfyUIClientError = (error as? ComfyUIClientError) ?? ComfyUIClientError.timedOut(promptId, nil)
                if consecutiveFailures >= 5 || Date() >= deadline {
                    throw failure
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
                    onProgress?(elapsed)
                    lastProgressAt = elapsed
                }
                if now >= deadline {
                    let note = await stopOutcomeNote(for: promptId, clientId: clientId)
                    throw ComfyUIClientError.timedOut(promptId, note)
                }
                try await Task.sleep(nanoseconds: 2_000_000_000)
            }
        }
        guard let entry else { throw ComfyUIClientError.timedOut(promptId, nil) }
        return entry
    }

    /// `GET /view?filename=…&subfolder=…&type=output` — download the saved model.
    public func downloadOutput(filename: String, subfolder: String, type: String) async throws -> Data {
        let (data, response) = try await perform(path: "/view", method: "GET", query: [
            "filename": filename,
            "subfolder": subfolder,
            "type": type,
        ])
        try Self.validate(response: response, data: data, base: baseURL)
        return data
    }

    // MARK: - Internals

    public static func baseURLString(base: URL) -> String {
        var string = base.absoluteString
        while string.hasSuffix("/") { string.removeLast() }
        return string
    }

    public static func endpointURL(base: URL, path: String, query: [String: String]? = nil) -> URL {
        var string = ComfyUIClient.baseURLString(base: base)
        string += path
        if let query, !query.isEmpty {
            var components = URLComponents(string: string)
            components?.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
            return components?.url ?? URL(string: string) ?? base
        }
        return URL(string: string) ?? base
    }

    private func perform(path: String, method: String, query: [String: String]? = nil, request: URLRequest? = nil) async throws -> (Data, URLResponse) {
        let url: URL = request?.url ?? ComfyUIClient.endpointURL(base: baseURL, path: path, query: query)
        var finalRequest: URLRequest
        if let request {
            finalRequest = request
        } else {
            finalRequest = URLRequest(url: url)
        }
        finalRequest.httpMethod = method
        let (data, response) = try await Self.dataTask(session: session, request: finalRequest, base: baseURL)
        return (data, response)
    }

    private static func dataTask(session: URLSession, request: URLRequest, base: URL) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch {
            throw ComfyUIClientError.unreachable(base.absoluteString)
        }
    }

    private static func validate(response: URLResponse, data: Data, base: URL) throws {
        guard let http = response as? HTTPURLResponse else {
            throw ComfyUIClientError.unreachable(base.absoluteString)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ComfyUIClientError.httpError(http.statusCode, String(data: data, encoding: .utf8) ?? "")
        }
    }

    private static func decode<T: Decodable>(_ type: T.Type, data: Data) throws -> T {
        let decoder = JSONDecoder()
        return try decoder.decode(T.self, from: data)
    }
}
