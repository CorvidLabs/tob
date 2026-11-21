import { test } from "node:test"
import assert from "node:assert/strict"
import {
  completeFromDump,
  parseImageModels,
  splitArgs,
  type CompletionItem,
  type Dump,
  type DumpArg,
  type DumpCommand,
} from "./tob.ts"

// A small fixture dump-help tree — not the live binary.
function flagArg(valueName: string, abstract: string): DumpArg {
  return { kind: "flag", names: [{ kind: "long", name: valueName }], valueName, abstract }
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

function imageCmd(): DumpCommand {
  return { commandName: "image", abstract: "Local image generation on this Mac.", subcommands: [imageGenerate()] }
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

const tree: Dump = { command: { commandName: "tob", subcommands: [imageCmd(), omlxCmd()] } }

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

test("splitArgs drops the end-of-options marker", () => {
  assert.deepEqual(splitArgs("--"), [])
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

test("completing a flag after a value keeps the whole argument text", async () => {
  const items = await completeFromDump(tree, "omlx status --range 7d --j")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "omlx status --range 7d --json ")
  assert.equal(items[0].label, "--json")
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

test("CompletionItem carries the full replacement value", () => {
  const item: CompletionItem = { value: "image ", label: "image" }
  assert.equal(item.value, "image ")
  assert.equal(item.label, "image")
});