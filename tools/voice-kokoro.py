#!/usr/bin/env python3
"""Kokoro TTS helper invoked by `tob voice generate --engine kokoro`.

Usage:
    voice-kokoro.py <text> <model_path> <voice_path> <out_path> [speed]

Loads the Kokoro-82M checkpoint + a voice tensor, synthesizes `text` to a
24 kHz mono WAV at `out_path`, and prints a one-line summary to stdout.
"""
import sys
import torch
import soundfile as sf
from kokoro import KModel, KPipeline

if __name__ == "__main__":
    if len(sys.argv) < 5:
        print("usage: voice-kokoro.py <text> <model_path> <voice_path> <out_path> [speed]", file=sys.stderr)
        sys.exit(2)

    text = sys.argv[1]
    model_path = sys.argv[2]
    voice_path = sys.argv[3]
    out_path = sys.argv[4]
    speed = float(sys.argv[5]) if len(sys.argv) > 5 else 1.0

    model = KModel(model=model_path)
    model.eval()
    pipeline = KPipeline(lang_code="a", model=model)
    voice = torch.load(voice_path, map_location="cpu")

    audio = None
    for _, _, a in pipeline(text, voice=voice, speed=speed):
        sf.write(out_path, a, 24000)
        audio = a
        break

    if audio is None:
        print("kokoro: no audio produced", file=sys.stderr)
        sys.exit(1)

    print(f"kokoro synthesized: {out_path}  ({audio.shape[0]} samples @ 24 kHz)")
