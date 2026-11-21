// /tob, /image, /voice — Pi slash commands backed by the `tob` CLI.
//
//   /tob <args...>        run a tob command (env, projects, status, doctor, notes,
//                         state, log, context, guide, image, voice, hc, omlx, ...)
//   /tob                  pick a tob command with a selector
//   /image [prompt]       generate an image from a prompt (picks a local model)
//   /voice [text]         speak text (picks a voice)
//
// Completions for /tob are generated from `tob --experimental-dump-help` at load
// time, so new tob commands show up without code changes.

import type { ExtensionAPI, ExtensionCommandContext } from "@earendil-works/pi-coding-agent"
import type { AutocompleteItem } from "@earendil-works/pi-tui"
import { existsSync, readdirSync } from "node:fs"
import { join } from "node:path"

const TOB = `${process.env.HOME ?? ""}/.local/bin/tob`
const HELP_TIMEOUT_MS = 30_000
const TOB_TIMEOUT_MS = 10 * 60 * 1000
const TOB_LIST_TIMEOUT_MS = 15_000
const IMAGE_TIMEOUT_MS = 20 * 60 * 1000

interface DumpArg {
  kind?: string
  names?: { kind: string; name: string }[]
  valueName?: string
  abstract?: string
  isOptional?: boolean
}

interface DumpCommand {
  commandName: string
  abstract?: string
  arguments?: DumpArg[]
  subcommands?: DumpCommand[]
  defaultSubcommand?: string
  shouldDisplay?: boolean
}

interface Dump {
  command: DumpCommand
}

interface ImageModel {
  name: string
  repo?: string
}

export default function (pi: ExtensionAPI) {
  let helpPromise: Promise<Dump | null> | undefined

  async function dumpHelp(): Promise<Dump | null> {
    helpPromise ??= (async () => {
      try {
        const r = await pi.exec(TOB, ["--experimental-dump-help"], { timeout: HELP_TIMEOUT_MS })
        if (r.code !== 0) return null
        return JSON.parse(r.stdout) as Dump
      } catch {
        return null
      }
    })()
    return helpPromise
  }

  /** Split a slash-command argument string into argv tokens, honoring quotes. */
  function splitArgs(s: string | undefined): string[] {
    const src = (s ?? "").trim()
    const out: string[] = []
    let cur = ""
    let quote: string | null = null
    for (const ch of src) {
      if (quote) {
        if (ch === quote) quote = null
        else cur += ch
      } else if (ch === '"' || ch === "'") {
        quote = ch
      } else if (ch === " " || ch === "\t") {
        if (cur) {
          out.push(cur)
          cur = ""
        }
      } else {
        cur += ch
      }
    }
    if (cur) out.push(cur)
    // `--` marks end-of-options for forwarded subcommands; drop it.
    return out.filter((t) => t.length > 0 && t !== "--")
  }

  async function subCompletions(node: DumpCommand, prefix: string): Promise<AutocompleteItem[] | null> {
    const subs = node.subcommands ?? []
    const q = (prefix ?? "").trim().toLowerCase()
    const matches = subs.filter((s) => s.commandName.toLowerCase().startsWith(q))
    if (matches.length === 0) return null
    const items: AutocompleteItem[] = []
    for (const s of matches) {
      items.push({ value: s.commandName, label: s.commandName, description: s.abstract ?? s.commandName })
    }
    return items
  }

  async function optionValues(pathKey: string, opt: DumpArg): Promise<string[]> {
    const key = opt.valueName ?? ""
    if (pathKey === "image.generate" && key === "model") {
      const models = await imageModels()
      return models.map((m) => m.name)
    }
    if (pathKey === "omlx.status" && key === "range") {
      return ["today", "yesterday", "7d", "30d", "90d", "month"]
    }
    if (pathKey === "voice.speak" && key === "voice") {
      return await voiceNames()
    }
    if (key === "domain" && pathKey.startsWith("context.")) {
      const domains: string[] = []
      const r = await pi.exec(TOB, ["context", "list-domains"], { timeout: TOB_LIST_TIMEOUT_MS })
      if (r.code === 0) {
        for (const line of (r.stdout ?? "").split("\n")) {
          for (const m of line.matchAll(/•\s*([A-Za-z0-9_.\-]+)/g)) {
            const d = m[1]
            if (!domains.includes(d)) domains.push(d)
          }
        }
      }
      return domains
    }
    return []
  }

  async function optionCompletions(
    node: DumpCommand,
    pathKey: string,
    token: string,
    valuePrefix: string,
  ): Promise<AutocompleteItem[] | null> {
    const want = token.replace(/^--/, "")
    const opts = (node.arguments ?? []).filter((a) => a.kind === "option" || a.kind === "flag")
    const opt = opts.find((a) => (a.names ?? []).some((n) => n.name === want))
    const q = want.toLowerCase()
    if (!opt) {
      const names = new Set<string>()
      for (const a of opts) {
        for (const n of a.names ?? []) {
          if (n.name.toLowerCase().startsWith(q)) names.add(n.name)
        }
      }
      const items: AutocompleteItem[] = []
      for (const n of [...names].sort()) {
        const a = opts.find((x) => (x.names ?? []).some((m) => m.name === n))
        items.push({ value: n, label: n, description: a?.abstract ?? n })
      }
      return items.length > 0 ? items : null
    }
    if (opt.kind === "flag") {
      const names = new Set<string>()
      for (const a of opts) {
        if (a.kind !== "flag") continue
        for (const n of a.names ?? []) {
          if (n.name.toLowerCase().startsWith(q)) names.add(n.name)
        }
      }
      const items: AutocompleteItem[] = []
      for (const n of [...names].sort()) items.push({ value: n, label: n, description: opt.abstract ?? n })
      return items.length > 0 ? items : null
    }
    const values = await optionValues(pathKey, opt)
    const qv = (valuePrefix ?? "").toLowerCase()
    const items: AutocompleteItem[] = []
    for (const v of values) {
      if (v.toLowerCase().startsWith(qv)) items.push({ value: v, label: v, description: opt.abstract ?? v })
    }
    return items
  }

  async function optionNames(node: DumpCommand, token: string): Promise<AutocompleteItem[] | null> {
    const want = token.replace(/^--/, "")
    const q = want.toLowerCase()
    const opts = (node.arguments ?? []).filter((a) => a.kind === "option" || a.kind === "flag")
    const items: AutocompleteItem[] = []
    const seen = new Set<string>()
    const descFor = (n: string): string | undefined => {
      const a = opts.find((x) => (x.names ?? []).some((m) => m.name === n))
      return a?.abstract
    }
    for (const a of opts) {
      for (const n of a.names ?? []) {
        if (n.name.toLowerCase().startsWith(q) && !seen.has(n.name)) {
          seen.add(n.name)
          items.push({ value: n.name, label: n.name, description: descFor(n.name) })
        }
      }
    }
    return items.length > 0 ? items : null
  }

  async function complete(prefix: string): Promise<AutocompleteItem[] | null> {
    const tree = await dumpHelp()
    if (!tree) return null
    const tokens = splitArgs(prefix)
    let node: DumpCommand = tree.command
    const path: string[] = []
    let i = 0
    while (i < tokens.length) {
      const tok = tokens[i]
      if (tok.startsWith("-")) {
        const valuePrefix = tokens[i + 1] ?? ""
        const items = await optionCompletions(node, path.join("."), tok, valuePrefix)
        return items
      }
      const subs = node.subcommands ?? []
      const q = tok.toLowerCase()
      const matches = subs.filter((s) => s.commandName.toLowerCase().startsWith(q))
      if (matches.length === 0) return null
      if (matches.length === 1 && matches[0].commandName.toLowerCase() === q) {
        node = matches[0]
        path.push(matches[0].commandName)
        i += 1
        continue
      }
      const items: AutocompleteItem[] = []
      for (const m of matches) {
        items.push({ value: m.commandName, label: m.commandName, description: m.abstract ?? m.commandName })
      }
      return items
    }
    let cur: DumpCommand = tree.command
    for (const seg of path) {
      const next = (cur.subcommands ?? []).find((s) => s.commandName === seg)
      if (!next) return null
      cur = next
    }
    const subs = cur.subcommands ?? []
    if (subs.length > 0) {
      const items: AutocompleteItem[] = []
      for (const s of subs) {
        items.push({ value: s.commandName, label: s.commandName, description: s.abstract ?? s.commandName })
      }
      return items
    }
    const items = await optionNames(cur, "")
    return items ?? null
  }

  async function imageModels(): Promise<ImageModel[]> {
    const models: ImageModel[] = []
    const r = await pi.exec(TOB, ["image", "list-models"], { timeout: TOB_LIST_TIMEOUT_MS })
    if (r.code === 0) {
      for (const line of (r.stdout ?? "").split("\n")) {
        const m = line.match(/^ {2}([a-z0-9][A-Za-z0-9_.\-]+)(?:[ \t]+(.*))?$/)
        if (m) {
          const name = m[1]
          const desc = m[2] ?? ""
          const repo = desc.includes("/") ? desc : undefined
          if (!models.some((x) => x.name === name)) models.push({ name, repo })
        }
      }
    }
    return models
  }

  async function voiceNames(): Promise<string[]> {
    const names: string[] = []
    const r = await pi.exec(TOB, ["voice", "list-voices"], { timeout: TOB_LIST_TIMEOUT_MS })
    if (r.code === 0) {
      for (const line of (r.stdout ?? "").split("\n")) {
        const t = line.trim()
        if (!t) continue
        const m = t.match(/^(.+?)\s(\w{2}_\w{2})\s+#/)
        const name = (m ? m[1] : t.split(/\s{2,}/)[0] ?? "").trim()
        if (name && !names.includes(name)) names.push(name)
      }
    }
    return names
  }

  async function isInstalled(repo: string | undefined): Promise<boolean> {
    if (!repo) return false
    const dir = join(process.env.HOME ?? "", ".cache", "huggingface", "hub", `models--${repo.replace(/\//g, "--")}`, "snapshots")
    if (!existsSync(dir)) return false
    try {
      const revs = readdirSync(dir)
      for (const rev of revs) {
        const files = readdirSync(join(dir, rev))
        if (files.some((f) => f.endsWith(".safetensors"))) return true
      }
    } catch {
      // ignore unreadable cache dirs
    }
    return false
  }

  function latestImage(dir: string): string | undefined {
    try {
      const entries = readdirSync(dir, { withFileTypes: true }).filter((e) => e.isFile())
      let best: string | undefined
      let bestTime = -1
      for (const e of entries) {
        const p = join(dir, e.name)
        const t = new Date(e.stat?.mtime ?? 0).getTime()
        if (t > bestTime) {
          bestTime = t
          best = p
        }
      }
      return best
    } catch {
      return undefined
    }
  }

  pi.registerCommand("tob", {
    description: "Run a TOB command (env, projects, status, doctor, notes, state, log, context, guide, image, voice, hc, omlx)",
    getArgumentCompletions: async (prefix: string): Promise<AutocompleteItem[] | null> => complete(prefix ?? ""),
    handler: async (args: string, ctx: ExtensionCommandContext) => {
      const argv = splitArgs(args)
      const run = async (a: string[]) => {
        ctx.ui.setWorkingIndicator({ frames: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"], intervalMs: 120 })
        try {
          const r = await pi.exec(TOB, a, { timeout: TOB_TIMEOUT_MS })
          const text = (r.stdout ?? "").trim()
          if (r.code === 0) ctx.ui.notify(text.length > 0 ? text : "(no output)", "info")
          else ctx.ui.notify(`${(r.stderr ?? r.stdout ?? "").trim() || "(no output)"}\n[exit ${r.code}]`, "error")
        } finally {
          ctx.ui.setWorkingIndicator()
        }
      }
      if (argv.length === 0) {
        const tree = await dumpHelp()
        const items: string[] = []
        for (const s of tree?.command.subcommands ?? []) {
          if (s.shouldDisplay) items.push(`${s.commandName} — ${s.abstract ?? s.commandName}`)
        }
        const choice = await ctx.ui.select("TOB commands", items)
        if (choice) {
          const name = choice.split(" — ")[0].trim()
          if (name) await run([name])
        }
        return
      }
      await run(argv)
    },
  })

  pi.registerCommand("image", {
    description: "Generate an image from a prompt with a local model",
    handler: async (args: string, ctx: ExtensionCommandContext) => {
      const tokens = splitArgs(args)
      const positionals = tokens.filter((t) => !t.startsWith("-"))
      let prompt = positionals.length > 0 ? positionals.join(" ") : undefined
      let model: string | undefined
      for (let i = 0; i < tokens.length; i++) {
        const t = tokens[i]
        if (t === "--model" || t === "-m") {
          model = tokens[i + 1]
          break
        }
        if (t.startsWith("--model=")) {
          model = t.slice("--model=".length)
          break
        }
      }
      if (!prompt) {
        const p = await ctx.ui.input("Image prompt", "Describe the image to generate, e.g. a cyberpunk cat")
        if (!p) {
          ctx.ui.notify("Usage: /image <prompt> [--model <model>]", "info")
          return
        }
        prompt = p
      }
      let chosen = model
      if (!chosen) {
        const models = await imageModels()
        const labels: string[] = []
        for (const m of models) {
          labels.push(`${m.name} — ${m.repo ?? m.name}${(await isInstalled(m.repo)) ? " (installed)" : ""}`)
        }
        const choice = await ctx.ui.select("Image model", labels)
        if (!choice) {
          ctx.ui.notify("Image cancelled", "info")
          return
        }
        chosen = choice.split(" — ")[0].trim()
      }
      ctx.ui.setWorkingIndicator({ frames: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"], intervalMs: 120 })
      try {
        const r = await pi.exec(TOB, ["image", "generate", "--model", chosen, prompt], { timeout: IMAGE_TIMEOUT_MS })
        const text = (r.stdout ?? "").trim()
        ctx.ui.notify(r.code === 0 ? text : `${(r.stderr ?? r.stdout ?? "").trim() || "(no output)"}\n[exit ${r.code}]`, r.code === 0 ? "info" : "error")
      } finally {
        ctx.ui.setWorkingIndicator()
      }
      const outDir = join(process.env.HOME ?? "", "Pictures", "TOB", "image")
      const saved = latestImage(outDir)
      if (saved) {
        ctx.ui.notify(`Saved image: ${saved}`, "info")
        const o = await pi.exec("open", [saved], { timeout: 30_000 })
        ctx.ui.notify(o.code === 0 ? `Opened ${saved}` : `open failed (exit ${o.code})`, o.code === 0 ? "info" : "error")
      }
    },
  })

  pi.registerCommand("voice", {
    description: "Speak text aloud with a local voice",
    handler: async (args: string, ctx: ExtensionCommandContext) => {
      const tokens = splitArgs(args)
      let text = tokens.join(" ")
      if (!text) {
        const t = await ctx.ui.input("Text to speak", "Text for the voice to say")
        if (!t) {
          ctx.ui.notify("Usage: /voice <text>", "info")
          return
        }
        text = t
      }
      const voices = await voiceNames()
      if (voices.length === 0) {
        ctx.ui.notify("No voices found", "error")
        return
      }
      const choice = await ctx.ui.select("Voice", voices)
      if (!choice) {
        ctx.ui.notify("Cancelled", "info")
        return
      }
      ctx.ui.setWorkingIndicator({ frames: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"], intervalMs: 120 })
      try {
        const r = await pi.exec(TOB, ["voice", "speak", "--voice", choice, text], { timeout: TOB_TIMEOUT_MS })
        const out = (r.stdout ?? "").trim()
        ctx.ui.notify(r.code === 0 ? out : `${out || "(no output)"}\n[exit ${r.code}]`, r.code === 0 ? "info" : "error")
      } finally {
        ctx.ui.setWorkingIndicator()
      }
    },
  })
}
