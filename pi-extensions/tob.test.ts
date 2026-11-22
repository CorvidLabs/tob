import { test } from "node:test"
import assert from "node:assert/strict"
import tob, {
  completeFromDump,
  parseImageArgs,
  parseImageModels,
  parseVoiceArgs,
  parseVoiceNames,
  splitArgs,
  type CompletionItem,
  type Dump,
  type DumpArg,
  type DumpCommand,
} from "./tob.ts"
import type { ExtensionAPI, ExtensionCommandContext } from "@earendil-works/pi-coding-agent"

// A small fixture dump-help tree — not the live binary.
function flagArg(valueName: string, abstract: string, shortName?: string): DumpArg {
  return {
    kind: "flag",
    names: shortName ? [{ kind: "short", name: shortName }, { kind: "long", name: valueName }] : [{ kind: "long", name: valueName }],
    valueName,
    abstract,
  }
}

function optionArg(valueName: string, names: { kind: string; name: string }[], abstract: string): DumpArg {
  return { kind: "option", names, valueName, abstract }
}

function imageGenerate(): DumpCommand {
  return {
    commandName: "generate",
    abstract: "Generate an image from a prompt (Python/diffusers shell-out).",
    arguments: [
      { kind: "positional", valueName: "prompt" },
      optionArg("model", [{ kind: "long", name: "model" }, { kind: "short", name: "m" }], "Model name (sd15, sdxl, ...)."),
      optionArg("out", [{ kind: "long", name: "out" }, { kind: "short", name: "o" }], "Output directory."),
      flagArg("json", "Print JSON."),
    ],
    subcommands: [],
  }
}

function imageListModels(): DumpCommand {
  return {
    commandName: "list-models",
    abstract: "List recommended local image models.",
    arguments: [flagArg("json", "Print one JSON object instead of the text table.", "j")],
    subcommands: [],
  }
}

function imageCmd(): DumpCommand {
  return { commandName: "image", abstract: "Local image generation on this Mac.", subcommands: [imageGenerate(), imageListModels()] }
}

function statusCmd(): DumpCommand {
  return {
    commandName: "status",
    abstract: "Show oMLX server status.",
    arguments: [
      optionArg("url", [{ kind: "long", name: "url" }, { kind: "short", name: "u" }], "Base URL."),
      optionArg("range", [{ kind: "long", name: "range" }, { kind: "short", name: "r" }], "Usage range."),
      flagArg("json", "Print JSON."),
    ],
    subcommands: [],
  }
}

function omlxCmd(): DumpCommand {
  return { commandName: "omlx", abstract: "Local oMLX model server status.", subcommands: [statusCmd()] }
}

function voiceSpeak(): DumpCommand {
  return {
    commandName: "speak",
    abstract: "Speak text aloud using the macOS built-in voice.",
    arguments: [
      { kind: "positional", valueName: "text" },
      optionArg("voice", [{ kind: "long", name: "voice" }, { kind: "short", name: "v" }], "Voice name (e.g. Samantha, Daniel, Alex)."),
    ],
    subcommands: [],
  }
}

function voiceCmd(): DumpCommand {
  return { commandName: "voice", abstract: "Local text-to-speech on this Mac.", subcommands: [voiceSpeak()] }
}

const tree: Dump = { command: { commandName: "tob", subcommands: [imageCmd(), omlxCmd(), voiceCmd()] } }

// --- splitArgs -------------------------------------------------------------

test("splitArgs turns an argument string into argv tokens", () => {
  assert.deepEqual(splitArgs(""), [])
  assert.deepEqual(splitArgs("   "), [])
  assert.deepEqual(splitArgs("env"), ["env"])
  assert.deepEqual(splitArgs("notes list"), ["notes", "list"])
  assert.deepEqual(splitArgs("context remember"), ["context", "remember"])
})

test("splitArgs honors double and single quotes", () => {
  assert.deepEqual(splitArgs('say "hello world"'), ["say", "hello world"])
  assert.deepEqual(splitArgs("say 'hello world'"), ["say", "hello world"])
  assert.deepEqual(splitArgs('a "b c" d'), ["a", "b c", "d"])
})

test("splitArgs forwards the end-of-options marker", () => {
  assert.deepEqual(splitArgs("--"), ["--"])
})

// --- completion ------------------------------------------------------------

test("completing `im` replaces the whole argument text with `image `", async () => {
  const items = await completeFromDump(tree, "im")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "image ")
  assert.equal(items[0].label, "image")
})

test("completing `omlx st` replaces the whole argument text with `omlx status `", async () => {
  const items = await completeFromDump(tree, "omlx st")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "omlx status ")
  assert.equal(items[0].label, "status")
})

test("completing a model option value keeps the option and command in the value", async () => {
  const items = await completeFromDump(tree, "image generate --model ", async (pathKey: string, opt: DumpArg) => {
    if (pathKey === "image.generate" && opt.valueName === "model") {
      return ["sd15", "sdxl", "qwen-image"]
    }
    return []
  })
  assert.ok(items)
  assert.equal(items.length, 3)
  assert.equal(items[0].value, "image generate --model sd15 ")
  assert.equal(items[1].value, "image generate --model sdxl ")
  assert.equal(items[2].value, "image generate --model qwen-image ")
})

test("completing `im generate` keeps walking into the subcommand", async () => {
  const items = await completeFromDump(tree, "im generate")
  assert.ok(items)
  assert.ok(items.length > 0)
  for (const it of items) {
    assert.ok(it.value.startsWith("image generate "))
  }
  assert.equal(items[0].value, "image generate --model ")
})

test("completing `image ` offers subcommands with a trailing space", async () => {
  const items = await completeFromDump(tree, "image ")
  assert.ok(items)
  assert.equal(items.length, 2)
  assert.equal(items[0].value, "image generate ")
  assert.equal(items[1].value, "image list-models ")
})

test("completing `omlx status --range 7d --j` completes the flag", async () => {
  const items = await completeFromDump(tree, "omlx status --range 7d --j")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "omlx status --range 7d --json ")
  assert.equal(items[0].label, "--json")
})

test("completing `image generate --model sd` completes through optionValues", async () => {
  const items = await completeFromDump(tree, "image generate --model sd", async (pathKey: string, opt: DumpArg) => {
    if (pathKey === "image.generate" && opt.valueName === "model") {
      return ["sd15", "sdxl", "qwen-image"]
    }
    return []
  })
  assert.ok(items)
  assert.equal(items.length, 2)
  assert.equal(items[0].value, "image generate --model sd15 ")
  assert.equal(items[1].value, "image generate --model sdxl ")
})

test("completing `image generate --model=sd` completes the value part", async () => {
  const items = await completeFromDump(tree, "image generate --model=sd", async (pathKey: string, opt: DumpArg) => {
    if (pathKey === "image.generate" && opt.valueName === "model") {
      return ["sd15", "sdxl"]
    }
    return []
  })
  assert.ok(items)
  assert.equal(items.length, 2)
  assert.equal(items[0].value, "image generate --model=sd15 ")
})

test("completing `image generate a cat --model sd` completes the model value after positionals", async () => {
  const items = await completeFromDump(tree, "image generate a cat --model sd", async (pathKey: string, opt: DumpArg) => {
    if (pathKey === "image.generate" && opt.valueName === "model") {
      return ["sd15", "sdxl"]
    }
    return []
  })
  assert.ok(items)
  assert.equal(items.length, 2)
  assert.equal(items[0].value, "image generate a cat --model sd15 ")
  assert.equal(items[1].value, "image generate a cat --model sdxl ")
})

test("completing `image generate \"a cat\" --o` completes the out value after a positional", async () => {
  const items = await completeFromDump(tree, 'image generate "a cat" --o', async (pathKey: string, opt: DumpArg) => {
    if (pathKey === "image.generate" && opt.valueName === "out") {
      return ["/tmp/out1"]
    }
    return []
  })
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "image generate a cat --out ")
})

test("completing `image generate --m` suggests the long option, not the short value", async () => {
  const items = await completeFromDump(tree, "image generate --m")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "image generate --model ")
  assert.equal(items[0].label, "--model")
})

// --- image model list parsing ----------------------------------------------
test("parseImageModels reads the list-models JSON", () => {
  const models = parseImageModels(
    JSON.stringify({
      models: [
        { name: "sd15", label: "Stable Diffusion 1.5", repo: "runwayml/stable-diffusion-v1-5", gated: false, installed: true },
        { name: "sdxl", label: "SDXL", repo: "stabilityai/stable-diffusion-xl-base-1.0", gated: false, installed: false },
      ],
    }),
  )
  assert.equal(models.length, 2)
  assert.equal(models[0].name, "sd15")
  assert.equal(models[0].installed, true)
  assert.equal(models[1].name, "sdxl")
  assert.equal(models[1].installed, false)
  assert.deepEqual(parseImageModels(""), [])
  assert.deepEqual(parseImageModels("not json"), [])
})

test("parseImageArgs handles --model, --out, --, and unknown options", () => {
  const ok = parseImageArgs(["hello", "--model", "sd15"])
  assert.equal(ok.error, undefined)
  assert.equal(ok.model, "sd15")
  assert.equal(ok.prompt, "hello")

  const withOut = parseImageArgs(["hello", "--out", "/tmp/x"])
  assert.equal(withOut.error, undefined)
  assert.equal(withOut.out, "/tmp/x")
  assert.equal(withOut.prompt, "hello")

  const eqForms = parseImageArgs(["hello", "--model=sdxl", "--out=/tmp/y"])
  assert.equal(eqForms.error, undefined)
  assert.equal(eqForms.model, "sdxl")
  assert.equal(eqForms.out, "/tmp/y")

  const dashDash = parseImageArgs(["--", "hello"])
  assert.equal(dashDash.error, undefined)
  assert.equal(dashDash.prompt, "hello")

  const unknown = parseImageArgs(["hello", "--steps", "3"])
  assert.equal(unknown.error, "unknown option --steps; /image takes --model and --out")
})

test("parseImageArgs errors when an option has no value", () => {
  assert.equal(parseImageArgs(["-m"]).error, "-m needs a value")
  assert.equal(parseImageArgs(["a", "--out"]).error, "--out needs a value")
  assert.equal(parseImageArgs(["hello", "--model"]).error, "--model needs a value")
})

test("parseVoiceArgs handles --voice, --, and unknown options", () => {
  const ok = parseVoiceArgs(["hi", "--voice", "Amelia"])
  assert.equal(ok.error, undefined)
  assert.equal(ok.text, "hi")
  assert.equal(ok.voice, "Amelia")

  const eqForm = parseVoiceArgs(["hi", "--voice=Daniel"])
  assert.equal(eqForm.error, undefined)
  assert.equal(eqForm.voice, "Daniel")
  assert.equal(eqForm.text, "hi")

  const dashDash = parseVoiceArgs(["--", "hi"])
  assert.equal(dashDash.error, undefined)
  assert.equal(dashDash.text, "hi")

  const unknown = parseVoiceArgs(["hi", "--rate", "1"])
  assert.equal(unknown.error, "unknown option --rate; /voice takes --voice")
})

test("parseVoiceArgs errors when an option has no value", () => {
  assert.equal(parseVoiceArgs(["--voice"]).error, "--voice needs a value")
})

test("parseVoiceNames reads the voice list from list-voices output", () => {
  assert.deepEqual(parseVoiceNames("Daniel en_US # voice\nSamantha en_US # voice\n"), ["Daniel", "Samantha"])
  assert.deepEqual(parseVoiceNames(""), [])
})

test("CompletionItem carries the full replacement value", () => {
  const item: CompletionItem = { value: "image ", label: "image" }
  assert.equal(item.value, "image ")
  assert.equal(item.label, "image")
});
