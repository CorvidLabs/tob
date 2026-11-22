# Changelog — fix q1: the comfyui text-to-image graph matches the live server

- **Fixed**: `tob image generate --backend comfyui` now builds a graph the live server
  accepts: `DiffusersLoader` sends `model_path` (was the non-existent `model_name`) and
  `EmptyLatentImage` always carries `batch_size: 1`. The graph is tested against
  `/object_info` fixtures captured from the live server — every required input present
  and every link pinned to a real output slot (`KSampler.model`, `latent_image`,
  `VAEDecode.samples`, `SaveImage.images`), so a mis-wired link fails the tests.
- **Fixed**: an HTTP 400 from `POST /prompt` is decoded as `node_errors` and printed one
  line per node (`[tob image] ComfyUI rejected the workflow: node <id> (<class>) —
  <message>`) instead of the bare `Error: ComfyUI returned HTTP 400: {…}`; the history
  wait reports timeout, unreachable server and HTTP errors as different messages.
- **Fixed**: `tob image status` reads the version from `system.comfyui_version` (a live
  0.46.0 server printed `version: null`), probes with a 5 s request timeout, and an
  unparseable `--server` is a usage error instead of a silent fallback to 8188.