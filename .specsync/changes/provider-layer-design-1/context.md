# Context

The provider layer gives tob any-AI support: model providers as base_url + key-ref
profiles (oMLX, Ollama, llama.cpp, cloud) with per-model context windows and
feature detection, local-rich features feature-detected (TOB-4: refs, never key
literals). Three committed design revisions exist in this checkout (23757ed →
a76418c → e4f1968, GLM second-family round-2 findings applied). Fable r7 reviewed
the design: shape is right; one blocker (generic probe must be the OpenAI
`GET <base>/models`, not oMLX-specific endpoints) and one security must (the
default `omlx-agents` key ref may apply only to omlx profiles) are folded in this
change. This change is DESIGN ONLY; the implementation is its own change.
