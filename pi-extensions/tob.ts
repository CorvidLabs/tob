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

import type { ExecOptions, ExecResult, ExtensionAPI, ExtensionCommandContext } from "@earendil-works/pi-coding-agent"
import type { AutocompleteItem } from "@earendil-works/pi-tui"
import { readdirSync, statSync } from "node:fs"
import { join } from "node:path"

const TOB = `${process.env.HOME ?? ""}/.local/bin/tob`
const HELP_TIMEOUT_MS = 30_000
const TOB_TIMEOUT_MS = 10 * 60 * 1000
const TOB_LIST_TIMEOUT_MS = 15_000
const IMAGE_TIMEOUT_MS = 20 * 60 * 1000

/**
 * Shell-exec function injected by the pi host (and faked in the extension tests).
 * Taking it as a parameter keeps the pure parsers and list listeners host-free.
 */
export type ExecFn = (command: string, args: string[], options?: ExecOptions) => Promise<ExecResult>

// ---------------------------------------------------------------------------
// Dump-help types (as printed by `tob --experimental-dump-help`) and the pure
// completion logic. Exported so pi-extensions/tob.test.ts can cover them with
// node:test against a small fixture dump, without the live binary.
// ---------------------------------------------------------------------------

export interface DumpArg {
  kind?: string
  names?: { kind: string; name: string }[]
  valueName?: string
  abstract?: string
  isOptional?: boolean
}

export interface DumpCommand {
  commandName: string
  abstract?: string
  arguments?: DumpArg[]
  subcommands?: DumpCommand[]
  defaultSubcommand?: string
  shouldDisplay?: boolean
}

export interface Dump {
  command: DumpCommand
}

export interface CompletionItem {
  value: string
  label: string
  description?: string
}

export interface ImageModel {
  name: string
  label?: string
  repo?: string
  installed?: boolean
}

/** Split a slash-command argument string into argv tokens, honoring quotes. */
export function splitArgs(s: string | undefined): string[] {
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
  // `--` marks end-of-options for forwarded subcommands; forward it through.
  return out.filter((t) => t.length > 0)
}

/** Format a token for rebuilding a completion value: quote tokens containing whitespace. */
function formatToken(t: string): string {
  if (t.length === 0) return '""'
  const trimmed = t.trim()
  const needsQuotes = trimmed.length !== t.length || t.includes(" ") || t.includes('"') || t.includes("'")
  if (!needsQuotes) return t
  return '"' + t.split('"').join('""') + '"'
}

function findOption(node: DumpCommand, token: string): DumpArg | undefined {
  const longOnly = token.startsWith("--")
  const bare = token.replace(/^--?/, "").split("=")[0] ?? ""
  const lower = bare.toLowerCase()
  const opts = (node.arguments ?? []).filter((a) => a.kind === "option" || a.kind === "flag")
  for (const a of opts) {
    for (const n of a.names ?? []) {
      const isLong = n.kind === "long"
      // `--x` matches long names only; `-x` matches short names only.
      if (isLong === longOnly && n.name.toLowerCase() === lower) {
        return a
      }
    }
  }
  return undefined
}

/** Arguments worth offering: skip the bookkeeping values (`version`, `help`). */
function meaningfulArgs(node: DumpCommand): DumpArg[] {
  const real = (node.arguments ?? []).filter((a) => a.kind === "option" || a.kind === "flag" || a.kind === "positional")
  return real.filter((a) => (a.valueName ?? "") !== "version" && (a.valueName ?? "") !== "help")
}

/** Whether a candidate at this position can be followed by more input (→ trailing space). */
function moreCanFollow(node: DumpCommand, pathLength: number): boolean {
  if (pathLength === 0) return true // top level: subcommands live here
  if (node.subcommands && node.subcommands.length > 0) return true
  return meaningfulArgs(node).length > 0
}

/** Option names starting with the typed token, for suggestion lists. `--x` matches long
 *  names only; `-x` matches short names only. An exact name completes directly via findOption. */
function suggestOptionNames(node: DumpCommand, token: string): CompletionItem[] {
  const longOnly = token === "" || token.startsWith("--")
  const prefix = token.replace(/^--?/, "").split("=")[0] ?? ""
  const opts = meaningfulArgs(node).filter((a) => a.kind === "option" || a.kind === "flag")
  const seen = new Set<string>()
  const items: CompletionItem[] = []
  for (const a of opts) {
    for (const n of a.names ?? []) {
      const full = n.kind === "short" ? `-${n.name}` : `--${n.name}`
      const isLong = n.kind === "long"
      if (isLong === longOnly && n.name.toLowerCase().startsWith(prefix.toLowerCase()) && !seen.has(full)) {
        seen.add(full)
        items.push({ value: full, label: full, description: a.abstract ?? full })
      }
    }
  }
  return items
}

function suggestFlagNames(node: DumpCommand, token: string): CompletionItem[] {
  const longOnly = token === "" || token.startsWith("--")
  const prefix = token.replace(/^--?/, "").split("=")[0] ?? ""
  const opts = meaningfulArgs(node).filter((a) => a.kind === "flag")
  const seen = new Set<string>()
  const items: CompletionItem[] = []
  for (const a of opts) {
    for (const n of a.names ?? []) {
      const full = n.kind === "short" ? `-${n.name}` : `--${n.name}`
      const isLong = n.kind === "long"
      if (isLong === longOnly && n.name.toLowerCase().startsWith(prefix.toLowerCase()) && !seen.has(full)) {
        seen.add(full)
        items.push({ value: full, label: full, description: a.abstract ?? full })
      }
    }
  }
  return items
}

/**
 * Completion over a given `--experimental-dump-help` tree.
 *
 * `prefix` is the argument text typed after the slash command (for example
 * `"omlx status --range 7d --j"`). `optionValues` resolves the candidate values
 * for options that take a value (model names, usage ranges, voices, domains).
 *
 * Every returned item's `value` is the full argument text that the completion
 * should produce — finished tokens joined by single spaces, then the chosen
 * token — with a trailing space when more can follow. Pi's `applyCompletion`
 * replaces everything after the slash command with `item.value`, so the value
 * must carry the whole command line, not just the last token.
 */
export async function completeFromDump(
  tree: Dump,
  prefix: string,
  optionValues: (pathKey: string, opt: DumpArg) => Promise<string[]> = async () => [],
): Promise<CompletionItem[] | null> {
  const tokens = splitArgs(prefix)
  const lastIdx = tokens.length > 0 ? tokens.length - 1 : -1
  const before: string[] = lastIdx < 0 ? [] : tokens.slice(0, lastIdx)
  const tok = lastIdx < 0 ? "" : tokens[lastIdx]

  let node: DumpCommand = tree.command
  const path: string[] = []
  let consumed: string[] = []
  let pendingValue: DumpArg | null = null
  let sawEndOfOptions = false

  let i = 0
  while (i < before.length) {
    const t = before[i]
    if (t === "--") {
      // After `--` later tokens are positional: stop option handling here.
      sawEndOfOptions = true
      i += 1
      continue
    }
    if (sawEndOfOptions) {
      // Positional context: skip option and subcommand walking.
      i += 1
      continue
    }
    if (t.startsWith("-")) {
      const opt = findOption(node, t)
      consumed.push(t)
      i += 1
      if (opt?.kind === "option") {
        pendingValue = opt
        const nextTok = before[i]
        if (nextTok && !nextTok.startsWith("-")) {
          consumed.push(nextTok)
          i += 1
          pendingValue = null
        }
      }
      continue
    }
    const subs = node.subcommands ?? []
    const q = t.toLowerCase()
    const matches = subs.filter((s) => s.commandName.toLowerCase().startsWith(q))
    if (subs.length === 0) {
      // Leaf command: a bare token here is a positional argument (e.g. an image prompt).
      i += 1
      continue
    }
    if (matches.length === 0) return null
    if (matches.length === 1) {
      // A partial subcommand that uniquely matches is that subcommand: keep walking.
      node = matches[0]
      path.push(matches[0].commandName)
      consumed.push(matches[0].commandName)
      i += 1
      continue
    }
    // Ambiguous partial subcommand: no single completion to offer.
    return null
  }

  let effectiveTok = tok
  if (effectiveTok !== "" && !effectiveTok.startsWith("-") && !sawEndOfOptions) {
    const subs = node.subcommands ?? []
    const q = effectiveTok.toLowerCase()
    const matches = subs.filter((s) => s.commandName.toLowerCase().startsWith(q))
    if (matches.length === 1 && matches[0].commandName.toLowerCase() === q) {
      node = matches[0]
      path.push(matches[0].commandName)
      consumed.push(matches[0].commandName)
      effectiveTok = ""
    }
  }

  if (sawEndOfOptions || effectiveTok === "--") {
    // After `--`, later tokens are positional: never suggest or complete options.
    return null
  }

  if (effectiveTok.startsWith("-")) {
    const bare = effectiveTok.replace(/^--?/, "")
    const eqParts = effectiveTok.split("=")
    const opt = findOption(node, effectiveTok)
    if (opt && eqParts.length > 1) {
      // `--opt=value`: complete the value part.
      const values = await optionValues(path.join("."), opt)
      const qv = (eqParts[1] ?? "").toLowerCase()
      const items: CompletionItem[] = []
      for (const v of values) {
        if (v.toLowerCase().startsWith(qv)) items.push({ value: v, label: v, description: opt.abstract ?? v })
      }
      if (items.length === 0) return null
      return items.map((it) => ({ ...it, value: [...tokens.slice(0, lastIdx), `${effectiveTok.split("=")[0]}=${it.value}`].map(formatToken).join(" ") + " " }))
    }
    if (!opt) {
      const items = suggestOptionNames(node, effectiveTok)
      if (items.length === 0) return null
      return items.map((it) => ({ ...it, value: [...tokens.slice(0, lastIdx), it.value].map(formatToken).join(" ") + " " }))
    }
    if (opt.kind === "flag") {
      const items = suggestFlagNames(node, effectiveTok)
      if (items.length === 0) return null
      return items.map((it) => ({ ...it, value: [...tokens.slice(0, lastIdx), it.value].map(formatToken).join(" ") + " " }))
    }
    // The option takes a value: complete it.
    const values = await optionValues(path.join("."), opt)
    const qv = effectiveTok.includes("=") ? (effectiveTok.split("=")[1] ?? "") : ""
    const items: CompletionItem[] = []
    for (const v of values) {
      const valuePrefix = qv
      if (v.toLowerCase().startsWith(valuePrefix.toLowerCase())) items.push({ value: v, label: v, description: opt.abstract ?? v })
    }
    if (items.length === 0) return null
    return items.map((it) => ({ ...it, value: [...tokens.slice(0, lastIdx + 1), it.value].map(formatToken).join(" ") + " " }))
  }

  if (pendingValue && lastIdx >= 0) {
    // `tok` is the value of a pending option: complete it.
    const values = await optionValues(path.join("."), pendingValue)
    const qv = (tok ?? "").toLowerCase()
    const items: CompletionItem[] = []
    for (const v of values) {
      if (v.toLowerCase().startsWith(qv)) items.push({ value: v, label: v, description: pendingValue.abstract ?? v })
    }
    if (items.length === 0) return null
    return items.map((it) => ({ ...it, value: [...tokens.slice(0, lastIdx), it.value].map(formatToken).join(" ") + " " }))
  }

  const subs = node.subcommands ?? []
  if (subs.length > 0) {
    const matches = subs.filter((s) => s.commandName.toLowerCase().startsWith(effectiveTok.toLowerCase()))
    if (matches.length === 0) return null
    const items: CompletionItem[] = []
    for (const s of matches) {
      items.push({
        value: [...consumed.map(formatToken), s.commandName].join(" ") + (moreCanFollow(s, path.length) ? " " : ""),
        label: s.commandName,
        description: s.abstract ?? s.commandName,
      })
    }
    return items
  }

  // No subcommands here: a fresh position (or an option position) offers options.
  if (effectiveTok === "") {
    const items = suggestOptionNames(node, "")
    if (items.length === 0) return null
    return items.map((it) => ({ ...it, value: [...consumed.map(formatToken), it.value].join(" ") + " " }))
  }
  return null
}

// ---------------------------------------------------------------------------
// Image model list parsing / lookup
// ---------------------------------------------------------------------------

/** Parse `tob image list-models --json` stdout into the image model list. */
export function parseImageModels(stdout: string): ImageModel[] {
  const trimmed = (stdout ?? "").trim()
  if (!trimmed) return []
  let json: any
  try {
    json = JSON.parse(trimmed)
  } catch {
    return []
  }
  const raw = Array.isArray(json) ? json : json?.models ?? json?.data ?? []
  const out: ImageModel[] = []
  for (const m of raw ?? []) {
    const name = m?.name
    if (!name) continue
    if (!out.some((x) => x.name === name)) {
      out.push({ name, label: m.label, repo: m.repo, installed: m.installed === true })
    }
  }
  return out
}

/** Parse `tob voice list-voices` stdout into the voice name list (pure). */
export function parseVoiceNames(stdout: string): string[] {
  const names: string[] = []
  for (const line of (stdout ?? "").split("\n")) {
    const t = line.trim()
    if (!t) continue
    const m = t.match(/^(.+?)\s(\w{2}_\w{2})\s+#/)
    const name = (m ? m[1] : t.split(/\s{2,}/)[0] ?? "").trim()
    if (name && !names.includes(name)) names.push(name)
  }
  return names
}

export async function imageModels(exec: ExecFn): Promise<ImageModel[]> {
  const r = await exec(TOB, ["image", "list-models", "--json"], { timeout: TOB_LIST_TIMEOUT_MS })
  if (r.code !== 0) return []
  try {
    return parseImageModels(r.stdout ?? "")
  } catch {
    return []
  }
}

export async function voiceNames(exec: ExecFn): Promise<string[]> {
  const names: string[] = []
  const r = await exec(TOB, ["voice", "list-voices"], { timeout: TOB_LIST_TIMEOUT_MS })
  if (r.code === 0) {
    names.push(...parseVoiceNames(r.stdout ?? ""))
  }
  return names
}

function latestImage(dir: string): string | undefined {
  try {
    const entries = readdirSync(dir, { withFileTypes: true }).filter((e) => e.isFile())
    let best: string | undefined
    let bestTime = -1
    for (const e of entries) {
      const p = join(dir, e.name)
      const t = statSync(p).mtimeMs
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

// ---------------------------------------------------------------------------
// /image and /voice argument parsing (pure, so the node tests can cover them)
// ---------------------------------------------------------------------------

export interface ParsedImageArgs {
  prompt?: string
  model?: string
  out?: string
  error?: string
}

/**
 * Parse `/image` tokens into `{ prompt, model, out, error }`.
 *
 * `--model`/`-m`/`--model=` set the model, `--out`/`-o`/`--out=` set the output
 * directory, any other `-…` token is an error, and `--` ends option parsing.
 */
export function parseImageArgs(tokens: string[]): ParsedImageArgs {
  let prompt: string | undefined
  let model: string | undefined
  let out: string | undefined
  const promptParts: string[] = []
  let sawEndOfOptions = false
  for (let i = 0; i < tokens.length; i++) {
    const t = tokens[i]
    if (!sawEndOfOptions && t === "--") {
      sawEndOfOptions = true
      continue
    }
    if (!sawEndOfOptions && t.startsWith("-")) {
      if (t === "--model" || t === "-m") {
        const value = tokens[i + 1]
        if (value === undefined || value.startsWith("-")) return { prompt, model, out, error: `${t} needs a value` }
        model = value
        i += 1
        continue
      }
      if (t === "--out" || t === "-o") {
        const value = tokens[i + 1]
        if (value === undefined || value.startsWith("-")) return { prompt, model, out, error: `${t} needs a value` }
        out = value
        i += 1
        continue
      }
      if (t.startsWith("--model=")) {
        model = t.slice("--model=".length)
        continue
      }
      if (t.startsWith("--out=")) {
        out = t.slice("--out=".length)
        continue
      }
      return { prompt, model, out, error: `unknown option ${t}; /image takes --model and --out` }
    }
    promptParts.push(t)
  }
  if (promptParts.length > 0) prompt = promptParts.join(" ")
  return { prompt, model, out, error: undefined }
}

export interface ParsedVoiceArgs {
  text?: string
  voice?: string
  error?: string
}

/**
 * Parse `/voice` tokens into `{ text, voice, error }`.
 *
 * `--voice`/`-v`/`--voice=` set the voice; any other `-…` token is an error;
 * `--` ends option parsing. Positional tokens become the text to speak.
 */
export function parseVoiceArgs(tokens: string[]): ParsedVoiceArgs {
  let text: string | undefined
  let voice: string | undefined
  const textParts: string[] = []
  let sawEndOfOptions = false
  for (let i = 0; i < tokens.length; i++) {
    const t = tokens[i]
    if (!sawEndOfOptions && t === "--") {
      sawEndOfOptions = true
      continue
    }
    if (!sawEndOfOptions && t.startsWith("-")) {
      if (t === "--voice" || t === "-v") {
        const value = tokens[i + 1]
        if (value === undefined || value.startsWith("-")) return { text, voice, error: `${t} needs a value` }
        voice = value
        i += 1
        continue
      }
      if (t.startsWith("--voice=")) {
        voice = t.slice("--voice=".length)
        continue
      }
      return { text, voice, error: `unknown option ${t}; /voice takes --voice` }
    }
    textParts.push(t)
  }
  if (textParts.length > 0) text = textParts.join(" ")
  return { text, voice, error: undefined }
}

// ---------------------------------------------------------------------------
// Extension
// ---------------------------------------------------------------------------

export default function (pi: ExtensionAPI) {
  let helpPromise: Promise<Dump | null> | undefined

  async function dumpHelp(): Promise<Dump | null> {
    if (!helpPromise) {
      helpPromise = (async () => {
        try {
          const r = await pi.exec(TOB, ["--experimental-dump-help"], { timeout: HELP_TIMEOUT_MS })
          if (r.code !== 0) return null
          return JSON.parse(r.stdout) as Dump
        } catch {
          return null
        }
      })()
    }
    try {
      const result = await helpPromise
      // Only cache a successful parse; a failed or null dump is retried next time.
      if (result === null) helpPromise = undefined
      return result
    } catch {
      helpPromise = undefined
      return null
    }
  }

  async function complete(prefix: string): Promise<AutocompleteItem[] | null> {
    const tree = await dumpHelp()
    if (!tree) return null
    const items = await completeFromDump(tree, prefix, async (pathKey, opt) => {
      const key = opt.valueName ?? ""
      if (pathKey === "image.generate" && key === "model") {
        const models = await imageModels(pi.exec)
        return models.map((m) => m.name)
      }
      if (pathKey === "omlx.status" && key === "range") {
        return ["today", "yesterday", "7d", "30d", "90d", "month"]
      }
      if (pathKey === "voice.speak" && key === "voice") {
        return await voiceNames(pi.exec)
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
    })
    if (!items) return null
    return items.map((it) => ({ value: it.value, label: it.label, description: it.description }))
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
      const parsed = parseImageArgs(tokens)
      if (parsed.error) {
        ctx.ui.notify(parsed.error, "error")
        return
      }
      let prompt = parsed.prompt
      if (!prompt) {
        const p = await ctx.ui.input("Image prompt", "Describe the image to generate, e.g. a cyberpunk cat")
        if (!p) {
          ctx.ui.notify("Usage: /image <prompt> [--model <model>]", "info")
          return
        }
        prompt = p
      }
      let chosen = parsed.model
      if (!chosen) {
        const models = await imageModels(pi.exec)
        const labels: string[] = []
        for (const m of models) {
          labels.push(`${m.name} — ${m.label ?? m.repo ?? m.name}${m.installed ? " (installed)" : ""}`)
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
        const execArgs: string[] = ["image", "generate", "--model", chosen]
        if (parsed.out) execArgs.push("--out", parsed.out)
        execArgs.push("--", prompt)
        const r = await pi.exec(TOB, execArgs, { timeout: IMAGE_TIMEOUT_MS })
        const text = (r.stdout ?? "").trim()
        if (r.code === 0) {
          ctx.ui.notify(text.length > 0 ? text : "(no output)", "info")
          const saved = text.match(/\[tob image\] saved: (.+)/)
          if (saved) {
            const savedPath = saved[1].trim()
            const o = await pi.exec("open", [savedPath], { timeout: 30_000 })
            ctx.ui.notify(o.code === 0 ? `Opened ${savedPath}` : `open failed (exit ${o.code})`, o.code === 0 ? "info" : "error")
          }
        } else {
          ctx.ui.notify(`${(r.stderr ?? r.stdout ?? "").trim() || "(no output)"}\n[exit ${r.code}]`, "error")
        }
      } finally {
        ctx.ui.setWorkingIndicator()
      }
    },
  })

  pi.registerCommand("voice", {
    description: "Speak text aloud with a local voice",
    handler: async (args: string, ctx: ExtensionCommandContext) => {
      const tokens = splitArgs(args)
      const parsed = parseVoiceArgs(tokens)
      if (parsed.error) {
        ctx.ui.notify(parsed.error, "error")
        return
      }
      let text = parsed.text
      if (!text) {
        const t = await ctx.ui.input("Text to speak", "Text for the voice to say")
        if (!t) {
          ctx.ui.notify("Usage: /voice <text>", "info")
          return
        }
        text = t
      }
      let voices: string[] = []
      if (!parsed.voice) {
        voices = await voiceNames(pi.exec)
        if (voices.length === 0) {
          ctx.ui.notify("No voices found", "error")
          return
        }
      }
      const choice = parsed.voice ?? (await ctx.ui.select("Voice", voices))
      if (!choice) {
        ctx.ui.notify("Cancelled", "info")
        return
      }
      ctx.ui.setWorkingIndicator({ frames: ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"], intervalMs: 120 })
      try {
        const r = await pi.exec(TOB, ["voice", "speak", "--voice", choice, "--", text], { timeout: TOB_TIMEOUT_MS })
        const out = (r.stdout ?? "").trim()
        ctx.ui.notify(r.code === 0 ? out : `${out || "(no output)"}\n[exit ${r.code}]`, r.code === 0 ? "info" : "error")
      } finally {
        ctx.ui.setWorkingIndicator()
      }
    },
  })
}
