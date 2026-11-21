#!/usr/bin/env python3
"""
Local image generation backend for TOB.

Usage:
    python3 tools/image-gen.py "a cyberpunk cat" --model sdxl --out ~/Pictures/TOB/image

Requires (install in a venv):
    pip install diffusers transformers accelerate Pillow safetensors torch

Models (auto-downloaded from Hugging Face on first run):
    sd15          runwayml/stable-diffusion-v1-5        ~2 GB   fast baseline
    sdxl          stabilityai/stable-diffusion-xl-base-1.0  ~7 GB   quality default
    sdxl-turbo    stabilityai/sdxl-turbo                ~7 GB   ultra-fast (1-4 steps)
    flux-schnell  black-forest-labs/FLUX.1-schnell      ~12 GB  4-step, fast+good
    flux-dev      black-forest-labs/FLUX.1-dev          ~24 GB  top quality (HF token)
    qwen-image    Qwen/Qwen-Image                       ~20 GB  Qwen image gen (HF token)
    qwen-image-2.1  Qwen/Qwen-Image-2.1                ~31 GB  Qwen 7B t2i+edit, RGBA (HF token)

Notes:
- FLUX.1-dev is gated on Hugging Face; you need `huggingface-cli login` and accepted terms.
- FLUX.1-schnell is open (Apache-2.0) but large.
- First run downloads the model (several GB). Subsequent runs are fast.
"""

import argparse
import os
import sys
from datetime import datetime
from pathlib import Path

import torch
from diffusers import (
    StableDiffusionPipeline,
    StableDiffusionXLPipeline,
    AutoPipelineForText2Image,
)
from diffusers.utils import load_image

MODEL_MAP = {
    "sd15": "runwayml/stable-diffusion-v1-5",
    "sdxl": "stabilityai/stable-diffusion-xl-base-1.0",
    "sdxl-turbo": "stabilityai/sdxl-turbo",
    "flux-schnell": "black-forest-labs/FLUX.1-schnell",
    "flux-dev": "black-forest-labs/FLUX.1-dev",
    "qwen-image": "Qwen/Qwen-Image",
    "qwen-image-2.1": "Qwen/Qwen-Image-2.1",
}


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description="TOB local image generation (diffusers).")
    p.add_argument("prompt", help="Image prompt text.")
    p.add_argument(
        "--model",
        default="sdxl",
        choices=list(MODEL_MAP.keys()),
        help="Model name (default: sdxl).",
    )
    p.add_argument(
        "--out",
        default=None,
        help="Output directory (default: ~/Pictures/TOB/image).",
    )
    p.add_argument(
        "--steps",
        type=int,
        default=None,
        help="Inference steps (model-dependent default if omitted).",
    )
    p.add_argument(
        "--width",
        type=int,
        default=None,
        help="Image width (pixels).",
    )
    p.add_argument(
        "--height",
        type=int,
        default=None,
        help="Image height (pixels).",
    )
    p.add_argument(
        "--seed",
        type=int,
        default=None,
        help="Random seed for reproducibility.",
    )
    return p.parse_args()


def default_out_dir() -> Path:
    home = Path.home()
    return home / "Pictures" / "TOB" / "image"


def load_pipeline(model_name: str, device: str, dtype: torch.dtype):
    repo_id = MODEL_MAP[model_name]

    if model_name in ("sd15", "sdxl-turbo"):
        # SD1.5 / SDXL-Turbo use the standard text2image pipeline.
        if model_name == "sdxl-turbo":
            pipe = AutoPipelineForText2Image.from_pretrained(
                repo_id,
                torch_dtype=dtype,
                variant="fp16" if dtype == torch.float16 else None,
                use_safetensors=True,
            )
        else:
            pipe = StableDiffusionPipeline.from_pretrained(
                repo_id,
                torch_dtype=dtype,
                use_safetensors=True,
            )
    elif model_name == "sdxl":
        pipe = StableDiffusionXLPipeline.from_pretrained(
            repo_id,
            torch_dtype=dtype,
            variant="fp16" if dtype == torch.float16 else None,
            use_safetensors=True,
        )
    elif model_name == "qwen-image":
        from diffusers import QwenImagePipeline
        # Qwen-Image needs float32 on MPS (float16 produces NaN/corrupt output).
        qwen_dtype = torch.float32 if device == "mps" else dtype
        pipe = QwenImagePipeline.from_pretrained(
            repo_id,
            torch_dtype=qwen_dtype,
            use_safetensors=True,
        )
        pipe.to(device)
        try:
            pipe.enable_attention_slicing()
        except Exception:
            pass
        return pipe
    elif model_name == "qwen-image-2.1":
        from diffusers import QwenImage21Pipeline
        # 7B visual DiT + Qwen3VL text encoder (~31 GB total). The model card
        # recommends bfloat16; on MPS float16 corrupts like the 1.0 model, so
        # pin bf16 here. Fall back to CPU offload if a full MPS load fails.
        qwen21_dtype = torch.bfloat16 if device == "mps" else dtype
        pipe = QwenImage21Pipeline.from_pretrained(
            repo_id,
            torch_dtype=qwen21_dtype,
            use_safetensors=True,
        )
        try:
            pipe.enable_model_cpu_offload()
        except Exception:
            pipe.to(device)
        return pipe
    else:
        # FLUX family — use AutoPipelineForText2Image which handles FLUX.
        pipe = AutoPipelineForText2Image.from_pretrained(
            repo_id,
            torch_dtype=dtype,
            use_safetensors=True,
        )

    pipe.to(device)
    # Enable memory-efficient attention if available (helps on large models).
    try:
        pipe.enable_attention_slicing()
    except Exception:
        pass
    return pipe


def main() -> int:
    args = parse_args()

    out_dir = Path(args.out).expanduser() if args.out else default_out_dir()
    out_dir.mkdir(parents=True, exist_ok=True)

    device = "mps" if torch.backends.mps.is_available() else "cpu"
    dtype = torch.float16 if device == "mps" else torch.float32

    print(f"[tob image] device={device} dtype={dtype} model={args.model}")
    print(f"[tob image] prompt: {args.prompt}")
    print(f"[tob image] out dir: {out_dir}")

    pipe = load_pipeline(args.model, device, dtype)

    generator = None
    if args.seed is not None:
        generator = torch.Generator(device=device).manual_seed(args.seed)

    # Default steps per model if not specified.
    steps = args.steps
    if steps is None:
        if args.model == "sdxl-turbo":
            steps = 4
        elif args.model == "flux-schnell":
            steps = 4
        elif args.model == "sd15":
            steps = 25
        elif args.model == "sdxl":
            steps = 30
        elif args.model == "qwen-image":
            steps = 30
        elif args.model == "qwen-image-2.1":
            steps = 40
        else:  # flux-dev
            steps = 30

    width = args.width
    height = args.height
    if width is None and height is None:
        if args.model in ("sdxl", "qwen-image", "qwen-image-2.1") or args.model.startswith("flux"):
            width, height = 1024, 1024
        else:
            width, height = 512, 512
    elif width is None:
        width = height
    elif height is None:
        height = width

    kwargs = dict(
        prompt=args.prompt,
        num_inference_steps=steps,
        width=width,
        height=height,
    )
    if generator is not None:
        kwargs["generator"] = generator

    # FLUX and Qwen-Image-2.1 are flow-matching models that don't take a
    # classic guidance_scale; only pass it for the older architectures.
    if not args.model.startswith("flux") and args.model != "qwen-image-2.1":
        if args.model == "qwen-image":
            kwargs["guidance_scale"] = 4.0
        else:
            kwargs["guidance_scale"] = 7.5 if args.model != "sdxl-turbo" else 0.0

    image = pipe(**kwargs).images[0]

    ts = datetime.now().strftime("%Y%m%d-%H%M%S")
    slug = "".join(c if c.isalnum() else "-" for c in args.prompt)[:40].strip("-")
    out_path = out_dir / f"{ts}-{slug}-{args.model}.png"
    image.save(out_path)
    print(f"[tob image] saved: {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
