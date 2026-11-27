import { test } from "node:test"
import assert from "node:assert/strict"
import { mkdtempSync, readFileSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import tob, {
  colorImageCard,
  completeFromDump,
  imageCaption,
  imageCardLines,
  imageStatusLine,
  parseImageArgs,
  parseImageModels,
  parseVoiceArgs,
  parseVoiceNames,
  splitArgs,
  streamCommand,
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

const tree: Dump = {
  command: {
    commandName: "tob",
    subcommands: [imageCmd(), omlxCmd(), voiceCmd()],
    arguments: [
      flagArg("version", "Print the tob version.", "V"),
      flagArg("help", "Print help.", "h"),
    ],
  },
}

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
  assert.equal(items[0].value, 'image generate "a cat" --out ')
})

test("completing `image generate --m` suggests the long option, not the short value", async () => {
  const items = await completeFromDump(tree, "image generate --m")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "image generate --model ")
  assert.equal(items[0].label, "--model")
})

test("completing after `--` suggests no options or values", async () => {
  const items = await completeFromDump(tree, "image generate -- --")
  assert.equal(items, null)
})

test("completing after `--` does not complete option values", async () => {
  const items = await completeFromDump(tree, "image generate -- --model")
  assert.equal(items, null)
})

test("completing never suggests `--version` or `--help`", async () => {
  const items = await completeFromDump(tree, "")
  assert.ok(items)
  const values = items.map((it) => it.value)
  for (const v of values) {
    assert.ok(!v.startsWith("--version"))
    assert.ok(!v.startsWith("--help"))
  }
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
  assert.equal(parseImageArgs(["hello", "--model", "-m"]).error, "--model needs a value")
  assert.equal(parseImageArgs(["hello", "--out", "-o"]).error, "--out needs a value")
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
  assert.equal(parseVoiceArgs(["hi", "--voice", "-v"]).error, "--voice needs a value")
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

// --- /image and /voice handlers wired through a fake pi ---------------------------

interface FakeExecResult {
  code: number
  stdout: string
  stderr?: string
}

interface ExecCall {
  command: string
  args: string[]
}

function makeFakePi(respond: (command: string, args: string[]) => FakeExecResult) {
  const commands = new Map<string, any>()
  const execCalls: ExecCall[] = []
  const entries: { customType: string; data: unknown }[] = []
  const userMessages: unknown[] = []
  const pi = {
    registerCommand: (name: string, options: any) => {
      commands.set(name, options)
    },
    registerEntryRenderer: () => {},
    appendEntry: (customType: string, data?: unknown) => {
      entries.push({ customType, data })
    },
    sendUserMessage: (content: unknown) => {
      userMessages.push(content)
    },
    exec: async (command: string, args: string[], options?: any) => {
      execCalls.push({ command, args })
      const r = respond(command, args)
      return { code: r.code, stdout: r.stdout ?? "", stderr: r.stderr ?? "", killed: false, truncated: false }
    },
    imageRun: async (command: string, args: string[], hooks?: { onLine?: (line: string) => void }) => {
      execCalls.push({ command, args })
      const r = respond(command, args)
      for (const line of (r.stdout ?? "").split("\n")) {
        if (line.trim()) hooks?.onLine?.(line.trim())
      }
      return { code: r.code, stdout: r.stdout ?? "", stderr: r.stderr ?? "", killed: false, truncated: false }
    },
  }
  tob(pi as unknown as ExtensionAPI)
  return { pi, commands, execCalls, entries, userMessages }
}

function makeFakeCtx(opts: { select?: string; input?: string }) {
  const notifications: { message: string; type?: string }[] = []
  const selects: { title: string; options: string[] }[] = []
  const inputs: { title: string; placeholder?: string }[] = []
  const ctx = {
    ui: {
      select: async (title: string, options: string[]) => {
        selects.push({ title, options })
        return opts.select
      },
      input: async (title: string, placeholder?: string) => {
        inputs.push({ title, placeholder })
        return opts.input
      },
      notify: (message: string, type?: string) => {
        notifications.push({ message, type })
      },
      setWorkingIndicator: () => {},
      setWidget: () => {},
      setStatus: () => {},
      setWorkingMessage: () => {},
      onTerminalInput: () => () => {},
    },
    notifications,
    selects,
    inputs,
  }
  return ctx
}

function imageModelsJson(names: string[]) {
  const models = names.map((name, i) => ({ name, label: `${name} label`, repo: `repo-${i}`, installed: i === 0 }))
  return JSON.stringify(models)
}

test("imageCardLines draws one box with the model, the quoted prompt, and a bar", () => {
  const lines = imageCardLines({
    model: "qwen-image-2.1",
    prompt: "a bear",
    phase: "loading components 5/5",
    elapsed: "12s",
    width: 48,
  })
  assert.equal(lines[0].startsWith("┌"), true)
  assert.equal(lines.at(-1)?.startsWith("└"), true)
  assert.match(lines[1], /Image\s+qwen-image-2.1/)
  assert.match(lines[1], /Esc cancels │$/)
  assert.match(lines[2], /Prompt\s+"a bear"/)
  assert.equal(lines[3].startsWith("├"), true)
  assert.match(lines[4], /Status\s+loading components 5\/5 · 12s/)
  assert.match(lines[4], /20% │$/)
  assert.equal(lines[5].includes("█"), true)
  assert.equal(lines[5].includes("░"), true)
  assert.equal(lines[5].includes("██████████"), false)
  for (const line of lines) assert.equal([...line].length, 48)
})

test("imageCardLines keeps Esc and the closing quote when the row is narrow", () => {
  const lines = imageCardLines({
    model: "qwen-image-2.1-extra-long-name",
    prompt: "a bear standing in a very long meadow with mountains",
    phase: "drawing step 4/40",
    elapsed: "1m 2s",
    width: 40,
  })
  assert.match(lines[1], /Esc cancels │$/)
  assert.match(lines[2], /Prompt\s+".*"/)
  assert.match(lines[4], /28% │$/)
  for (const line of lines) assert.equal([...line].length, 40)
})

test("colorImageCard paints the border, the labels, and the bar", () => {
  const lines = imageCardLines({
    model: "sd15",
    prompt: "a cat",
    phase: "starting",
    elapsed: "1s",
    width: 36,
  })
  const painted = colorImageCard(lines, {
    fg: (color, text) => `<${color}>${text}</${color}>`,
  })
  assert.equal(painted[0].startsWith("<dim>┌"), true)
  assert.match(painted[1], /<accent> Image +<\/accent>/)
  assert.match(painted[1], /<warning>Esc cancels<\/warning> <dim>│<\/dim>$/)
  assert.match(painted[5], /<accent>█+<\/accent>/)
  assert.match(painted[5], /<dim>░+<\/dim>/)
})

test("imageCaption names the prompt", () => {
  assert.equal(imageCaption("a bear"), "Here is your image of a bear.")
  assert.equal(imageCaption("  a   bear. "), "Here is your image of a bear.")
  assert.equal(imageCaption(""), "Here is your image.")
})

test("a finished image is shown as a caption and does not ask the model to reply", async () => {
  const { commands, execCalls, entries, userMessages } = makeFakePi((command, args) => {
    if (args[0] === "image" && args[1] === "generate") {
      return { code: 0, stdout: "[tob image] saved: /tmp/bear.png\n" }
    }
    if (command === "open") return { code: 0, stdout: "" }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const image = commands.get("image")!
  const ctx = makeFakeCtx({})
  await image.handler("a bear --model qwen-image-2.1", ctx as unknown as ExtensionCommandContext)
  assert.equal(userMessages.length, 0)
  assert.equal(entries.length, 1)
  assert.equal(entries[0].customType, "tob-image-result")
  assert.deepEqual(entries[0].data, { path: "/tmp/bear.png", prompt: "a bear" })
  assert.equal(ctx.notifications.length, 0)
  assert.equal(execCalls.some((call) => call.command === "open" && call.args[0] === "/tmp/bear.png"), true)
})

test("imageStatusLine keeps one short phase and drops the tqdm bar", () => {
  assert.equal(imageStatusLine("Loading pipeline components...: 100%|██████████| 5/5 [00:00<00:00,  8.76it/s]"), "loading components 5/5")
  assert.equal(imageStatusLine("[tob image] step 3/40"), "drawing step 3/40")
  assert.equal(imageStatusLine("NOTE: Redirects are currently not supported in MacOs."), undefined)
})

test("`/image a cat` picks a model from the canned list and execs generate with `--` before the prompt", async () => {
  const { commands, execCalls } = makeFakePi((command, args) => {
    if (args[0] === "image" && args[1] === "list-models") {
      return { code: 0, stdout: imageModelsJson(["sd15", "sdxl"]) }
    }
    if (args[0] === "image" && args[1] === "generate") return { code: 0, stdout: "" }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const image = commands.get("image")!
  const ctx = makeFakeCtx({ select: "sd15 — Stable Diffusion 1.5 (installed)" })
  await image.handler("a cat", ctx as unknown as ExtensionCommandContext)
  assert.equal(execCalls.length, 2)
  assert.deepEqual(execCalls[0].args, ["image", "list-models", "--json"])
  assert.deepEqual(execCalls[1].args, ["image", "generate", "--model", "sd15", "--", "a cat"])
  assert.equal(ctx.selects.length, 1)
  assert.equal(ctx.selects[0].title, "Image model")
})

test("`/image a cat --out /tmp/x --model sdxl` carries `--out` into the generate argv", async () => {
  const { commands, execCalls } = makeFakePi(() => ({ code: 0, stdout: "" }))
  const image = commands.get("image")!
  const ctx = makeFakeCtx({})
  await image.handler("a cat --out /tmp/x --model sdxl", ctx as unknown as ExtensionCommandContext)
  assert.equal(execCalls.length, 1)
  assert.deepEqual(execCalls[0].args, ["image", "generate", "--model", "sdxl", "--out", "/tmp/x", "--", "a cat"])
})

test("`/voice hello --voice Daniel` skips list-voices and execs speak", async () => {
  const { commands, execCalls } = makeFakePi((command, args) => {
    if (args[0] === "voice" && args[1] === "list-voices") {
      return { code: 0, stdout: "Daniel en_US # voice\nSamantha en_US # voice\n" }
    }
    if (args[0] === "voice" && args[1] === "speak") return { code: 0, stdout: "" }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const voice = commands.get("voice")!
  const ctx = makeFakeCtx({})
  await voice.handler("hello --voice Daniel", ctx as unknown as ExtensionCommandContext)
  assert.equal(execCalls.length, 1)
  assert.deepEqual(execCalls[0].args, ["voice", "speak", "--voice", "Daniel", "--", "hello"])
})

test("`/voice hello` uses the voice picker", async () => {
  const { commands, execCalls } = makeFakePi((command, args) => {
    if (args[0] === "voice" && args[1] === "list-voices") {
      return { code: 0, stdout: "Daniel en_US # voice\nSamantha en_US # voice\n" }
    }
    if (args[0] === "voice" && args[1] === "speak") return { code: 0, stdout: "" }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const voice = commands.get("voice")!
  const ctx = makeFakeCtx({ select: "Daniel" })
  await voice.handler("hello", ctx as unknown as ExtensionCommandContext)
  assert.equal(execCalls.length, 2)
  assert.deepEqual(execCalls[0].args, ["voice", "list-voices"])
  assert.deepEqual(execCalls[1].args, ["voice", "speak", "--voice", "Daniel", "--", "hello"])
})

test("`/image -- -40 degree sunset` forwards `--` before the prompt", async () => {
  const { commands, execCalls } = makeFakePi((command, args) => {
    if (args[0] === "image" && args[1] === "list-models") {
      return { code: 0, stdout: imageModelsJson(["sd15", "sdxl"]) }
    }
    if (args[0] === "image" && args[1] === "generate") return { code: 0, stdout: "" }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const image = commands.get("image")!
  const ctx = makeFakeCtx({ select: "sd15 — Stable Diffusion 1.5 (installed)" })
  await image.handler("-- -40 degree sunset", ctx as unknown as ExtensionCommandContext)
  assert.deepEqual(execCalls[1].args, ["image", "generate", "--model", "sd15", "--", "-40 degree sunset"])
})

test("`/tob` retries the help dump when the first dump fails", async () => {
  let dumpCalls = 0
  const { commands } = makeFakePi((command, args) => {
    if (args[0] === "--experimental-dump-help") {
      dumpCalls += 1
      return dumpCalls === 1 ? { code: 1, stdout: "", stderr: "boom" } : { code: 0, stdout: JSON.stringify(tree) }
    }
    return { code: 1, stdout: "", stderr: "unexpected exec" }
  })
  const tobCmd = commands.get("tob")!
  const first = await tobCmd.getArgumentCompletions("im")
  assert.equal(first, null)
  const items = await tobCmd.getArgumentCompletions("im")
  assert.ok(items)
  assert.equal(items.length, 1)
  assert.equal(items[0].value, "image ")
})
// --- streamCommand: cancel kills the whole spawned process group (REQ-pi-8) ---
//
// The real streamCommand (the function the /image handler calls) is driven with
// a fake command script — the fake object in the test, no harness — that spawns
// a grandchild which idles forever and reports both pids to a file. `node --test`
// runs on this Mac (POSIX), so group signalling is the path under test.

/** The fake command: spawn an idling grandchild, report both pids, idle. */
function writeGroupFakeScript(dir: string, name: string): string {
  const script = join(dir, name)
  writeFileSync(
    script,
    [
      "#!/bin/sh",
      "# $1 = pid file; write the child and grandchild pids, then idle.",
      "sh -c \'trap \"exit 0\" TERM; while :; do sleep 60 & wait; done\' &",
      "echo \"$$ $!\" > \"$1\"",
      "trap \"exit 0\" TERM",
      "while :; do sleep 60 & wait; done",
      "",
    ].join("\n"),
    { mode: 0o755 },
  )
  return script
}

function pidAlive(pid: number): boolean {
  try {
    process.kill(pid, 0)
    return true
  } catch {
    return false
  }
}

async function waitForPids(path: string): Promise<[number, number]> {
  const deadline = Date.now() + 5000
  for (;;) {
    try {
      const parts = readFileSync(path, "utf8").trim().split(/\s+/).map(Number)
      if (parts.length === 2 && parts.every((n) => Number.isInteger(n) && n > 0)) return [parts[0], parts[1]]
    } catch {
      /* not written yet */
    }
    if (Date.now() > deadline) throw new Error("the pid file never appeared")
    await new Promise((r) => setTimeout(r, 50))
  }
}

async function waitForDeath(pid: number, timeoutMs = 5000): Promise<boolean> {
  const deadline = Date.now() + timeoutMs
  for (;;) {
    if (!pidAlive(pid)) return true
    if (Date.now() > deadline) return false
    await new Promise((r) => setTimeout(r, 50))
  }
}

/** Safety net: if a test fails mid-flight, kill the whole group so nothing idles on. */
function killGroupQuietly(childPid: number | undefined): void {
  if (childPid == null) return
  try {
    process.kill(-childPid, "SIGKILL")
  } catch {
    /* group already gone */
  }
}

test("streamCommand abort kills the whole process group, not just the direct child", async () => {
  const dir = mkdtempSync(join(tmpdir(), "tob-stream-abort-"))
  const pidFile = join(dir, "pids")
  const script = writeGroupFakeScript(dir, "fake.sh")
  const controller = new AbortController()
  let childPid: number | undefined
  const resultP = streamCommand(script, [pidFile], { onLine: () => {}, signal: controller.signal, timeout: 60_000 })
  try {
    const [child, grandchild] = await waitForPids(pidFile)
    childPid = child
    assert.ok(pidAlive(child), "the direct child must be alive before the abort")
    assert.ok(pidAlive(grandchild), "the grandchild must be alive before the abort")
    controller.abort()
    const result = await resultP
    assert.equal(result.killed, true)
    assert.ok(await waitForDeath(child), "the direct child must be dead after the abort")
    assert.ok(await waitForDeath(grandchild), "the grandchild (not the direct child) must be dead too")
  } finally {
    killGroupQuietly(childPid)
  }
})

test("streamCommand timeout kills the whole process group and resolves with code 124", async () => {
  const dir = mkdtempSync(join(tmpdir(), "tob-stream-timeout-"))
  const pidFile = join(dir, "pids")
  const script = writeGroupFakeScript(dir, "fake.sh")
  let childPid: number | undefined
  const resultP = streamCommand(script, [pidFile], { onLine: () => {}, signal: new AbortController().signal, timeout: 1500 })
  try {
    const [child, grandchild] = await waitForPids(pidFile)
    childPid = child
    const result = await resultP
    assert.equal(result.code, 124)
    assert.equal(result.killed, true)
    assert.ok(await waitForDeath(child), "the direct child must be dead after the timeout")
    assert.ok(await waitForDeath(grandchild), "the grandchild must be dead too")
  } finally {
    killGroupQuietly(childPid)
  }
})

test("streamCommand lets a child that exits 0 on its own finish unchanged (no signal)", async () => {
  const dir = mkdtempSync(join(tmpdir(), "tob-stream-normal-"))
  const script = join(dir, "quick.sh")
  writeFileSync(script, ["#!/bin/sh", 'echo "one line"', "exit 0", ""].join("\n"), { mode: 0o755 })
  const result = await streamCommand(script, [], { onLine: () => {}, signal: new AbortController().signal, timeout: 30_000 })
  assert.equal(result.code, 0)
  assert.equal(result.killed, false)
  assert.match(result.stdout, /one line/)
})

test("streamCommand abort after the child already exited does not throw (ESRCH fallback)", async () => {
  const dir = mkdtempSync(join(tmpdir(), "tob-stream-late-abort-"))
  const script = join(dir, "quick.sh")
  writeFileSync(script, ["#!/bin/sh", "exit 0", ""].join("\n"), { mode: 0o755 })
  const controller = new AbortController()
  const result = await streamCommand(script, [], { onLine: () => {}, signal: controller.signal, timeout: 30_000 })
  controller.abort() // the group is already gone: the kill path must swallow it
  assert.equal(result.code, 0)
  assert.equal(result.killed, false)
})
