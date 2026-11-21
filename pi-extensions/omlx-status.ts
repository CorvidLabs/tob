// /omlx: a live oMLX dashboard in a Pi overlay, built from `tob omlx status --json`.
// Added by Leif's planning session (t4c), 2026-11-21.
//
//   /omlx               open the dashboard on today
//   /omlx 7d            open it on a range: today | yesterday | 7d | 30d | 90d | month
//   /omlx rainbow       open it with rainbow bars (also: level, mono)
//
// Everything is a button: click it, or move with Tab / Left / Right and press Enter.
// Scroll with the mouse wheel or Up / Down / Page keys. Esc closes. Data refreshes every 5 s.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent"
import { readFileSync } from "node:fs"

const TOB = `${process.env.HOME}/.local/bin/tob`
const PI_MODELS = `${process.env.HOME}/.pi/agent/models.json`
const RANGES: { id: string; label: string; key: string }[] = [
  { id: "today", label: "Today", key: "t" },
  { id: "yesterday", label: "Yesterday", key: "y" },
  { id: "7d", label: "7 days", key: "7" },
  { id: "30d", label: "30 days", key: "3" },
  { id: "90d", label: "90 days", key: "9" },
  { id: "month", label: "This month", key: "m" },
]
const STYLES = ["level", "rainbow", "mono"] as const
type Style = (typeof STYLES)[number]
const REFRESH_MS = 5000
const RAINBOW_FRAME_MS = 120

// Remembered for the life of the Pi process.
let barStyle: Style = "level"

type RGB = [number, number, number]
// One piece of a line. `a` makes it a clickable button with that action.
type Seg = { t: string; c?: string | RGB; bg?: RGB; b?: boolean; inv?: boolean; a?: string }
type Line = Seg[]

const TRACK: RGB = [58, 58, 70]
const BTN: RGB = [52, 52, 64]
const BTN_HOVER: RGB = [82, 82, 100]

const GiB = (bytes: number) => bytes / 2 ** 30
const fmtInt = (n: number | undefined) => (n == null ? "-" : Math.round(n).toLocaleString("en-US"))
const fmtCtx = (n: number | undefined) =>
  !n ? "-" : n >= 1_048_576 ? `${+(n / 1_048_576).toFixed(1)}M` : `${Math.round(n / 1024)}k`
const fmtTps = (n: number | undefined) => (n == null ? "-" : n >= 100 ? n.toFixed(0) : n.toFixed(1))
const fmtAgo = (epoch: number | undefined) => {
  if (!epoch) return "-"
  const s = Math.max(0, Date.now() / 1000 - epoch)
  return s < 60 ? "just now" : s < 3600 ? `${Math.floor(s / 60)} min ago` : s < 86400 ? `${Math.floor(s / 3600)} h ago` : `${Math.floor(s / 86400)} d ago`
}
const fmtUptime = (s: number) => {
  const d = Math.floor(s / 86400), h = Math.floor((s % 86400) / 3600), m = Math.floor((s % 3600) / 60)
  return d ? `${d}d ${h}h` : `${h}h ${m}m`
}
const shortId = (id: string) => (id ?? "?").replace(/-oQ\d+e(-mtp)?$/, "")
const padEnd = (s: string, n: number) => (s.length >= n ? s.slice(0, n) : s + " ".repeat(n - s.length))
const padStart = (s: string, n: number) => (s.length >= n ? s.slice(0, n) : " ".repeat(n - s.length) + s)
const level = (frac: number) => (frac >= 0.95 ? "error" : frac >= 0.85 ? "warning" : "success")
const T = (t: string, c?: string | RGB): Seg => ({ t, c })

function hsv(h: number): RGB {
  const s = 0.7, v = 1
  const i = Math.floor(h * 6), f = h * 6 - i
  const p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s)
  const [r, g, b] = [[v, t, p], [q, v, p], [p, v, t], [p, q, v], [t, p, v], [v, p, q]][((i % 6) + 6) % 6]
  return [Math.round(r * 255), Math.round(g * 255), Math.round(b * 255)]
}

// A solid bar: full blocks for the filled part on a dark track.
function bar(frac: number, width: number, style: Style, phase: number, fill?: string): Seg[] {
  const f = Math.max(0, Math.min(1, frac || 0))
  const n = Math.round(f * width)
  const out: Seg[] = []
  if (style === "rainbow") {
    for (let i = 0; i < n; i++) out.push(T("█", hsv((i / Math.max(1, width) + phase) % 1)))
  } else if (n) {
    out.push(T("█".repeat(n), style === "mono" ? undefined : fill ?? level(f)))
  }
  if (width - n) out.push(T("█".repeat(width - n), TRACK))
  return out
}

function piContextWindows(): Record<string, number> {
  try {
    const d = JSON.parse(readFileSync(PI_MODELS, "utf8"))
    const out: Record<string, number> = {}
    for (const m of d?.providers?.omlx?.models ?? []) out[m.id] = m.contextWindow
    return out
  } catch {
    return {}
  }
}

// The scrolling body of the dashboard.
export function buildBody(data: any, range: string, piCtx: Record<string, number>, width: number, style: Style, phase: number, error?: string): Line[] {
  const L: Line[] = []
  const blank = () => L.push([])
  const head = (t: string) => {
    if (L.length) blank()
    L.push([T(t.toUpperCase(), "accent")])
  }
  const barW = Math.max(16, Math.min(44, width - 34))
  const s = data?.server ?? {}
  if (error) L.push([T(error, "error")])

  // Memory
  const used = s.model_memory_used ?? data?.models?.current_model_memory ?? 0
  const max = s.model_memory_max ?? data?.models?.final_ceiling ?? 0
  head("Memory")
  if (max) {
    L.push([...bar(used / max, barW, style, phase), T(`  ${GiB(used).toFixed(1)} of ${GiB(max).toFixed(1)} GiB  `), T(`${((used / max) * 100).toFixed(0)}%`, level(used / max))])
    L.push([T(`${GiB(Math.max(0, max - used)).toFixed(1)} GiB free for context and new loads`, "muted")])
  }

  // Models
  head("Models")
  L.push([T("  " + padEnd("model", 20) + padStart("memory", 11) + padStart("native", 9) + padStart("in Pi", 8) + padStart("last used", 14), "muted")])
  const models = [...(data?.models?.models ?? [])].sort((a: any, b: any) => (b.actual_size ?? 0) - (a.actual_size ?? 0))
  for (const m of models) {
    L.push([
      T(m.loaded ? "● " : "○ ", m.is_loading ? "warning" : m.loaded ? "success" : "dim"),
      T(padEnd(shortId(m.id), 20)),
      T(padStart(`${GiB(m.actual_size ?? m.estimated_size ?? 0).toFixed(1)} GiB`, 11)),
      T(padStart(fmtCtx(m.model_context_length ?? m.max_context_window), 9), "muted"),
      T(padStart(fmtCtx(piCtx[m.id]), 8), "accent"),
      T(padStart(fmtAgo(m.last_access), 14), "muted"),
    ])
  }

  // Usage
  const u = data?.usage ?? {}
  const t = u.totals ?? {}
  head(`Usage · ${RANGES.find((r) => r.id === range)?.label ?? range}`)
  if (u.available === false || u.enabled === false) {
    L.push([T("Usage stats are off on the server.", "warning")])
  } else {
    const pair = (k1: string, v1: string, k2: string, v2: string, c1?: string, c2?: string) =>
      L.push([T(padEnd(k1, 16), "muted"), T(padStart(v1, 13), c1), T("      "), T(padEnd(k2, 16), "muted"), T(padStart(v2, 13), c2)])
    pair("requests", fmtInt(t.requests), "total tokens", fmtInt(t.total_tokens), undefined, "accent")
    pair("prompt", fmtInt(t.prompt_tokens), "completion", fmtInt(t.completion_tokens))
    pair("from cache", fmtInt(t.cached_tokens), "cache hits", t.cache_efficiency == null ? "-" : `${(t.cache_efficiency * 100).toFixed(1)}%`, "muted", "success")
    pair("read tok/s", fmtTps(t.prefill_tps), "write tok/s", fmtTps(t.generation_tps))
    pair("avg request", t.average_request_seconds == null ? "-" : `${t.average_request_seconds.toFixed(1)} s`, "", "")
    const per = [...(u.models ?? [])].sort((a: any, b: any) => (b.total_tokens ?? 0) - (a.total_tokens ?? 0))
    if (per.length) {
      blank()
      const shareW = Math.max(10, Math.min(24, width - 62))
      L.push([T("  " + padEnd("by model", 18) + padStart("requests", 9) + padStart("tokens", 13) + "   " + padEnd("share", shareW + 6) + padStart("write/s", 9), "muted")])
      const total = per.reduce((a: number, m: any) => a + (m.total_tokens ?? 0), 0) || 1
      for (const m of per) {
        const share = (m.total_tokens ?? 0) / total
        L.push([
          T("  " + padEnd(shortId(m.model_id), 18)),
          T(padStart(fmtInt(m.requests), 9)),
          T(padStart(fmtInt(m.total_tokens), 13)),
          T("   "),
          ...bar(share, shareW, style, phase, "accent"),
          T(padStart(`${(share * 100).toFixed(0)}%`, 6), "muted"),
          T(padStart(fmtTps(m.generation_tps), 9)),
        ])
      }
    }
  }

  // Live
  const active = s.active_requests ?? 0, waiting = s.waiting_requests ?? 0
  head("Right now")
  L.push([T(`${active} running`, active ? "accent" : undefined), T("   ·   ", "dim"), T(`${waiting} waiting`, waiting ? "warning" : undefined)])

  // SSD cache
  const c = data?.cache ?? {}
  head("SSD cache")
  if (c.max_bytes) {
    const frac = (c.used_bytes ?? 0) / c.max_bytes
    L.push([...bar(frac, barW, style, phase), T(`  ${GiB(c.used_bytes ?? 0).toFixed(1)} of ${GiB(c.max_bytes).toFixed(0)} GiB  `), T(`${(frac * 100).toFixed(0)}%`, level(frac))])
    if (frac > 1) L.push([T(`Over its cap by ${GiB(c.used_bytes - c.max_bytes).toFixed(1)} GiB. The cap is not being enforced.`, "error")])
  }
  return L
}

export default function (pi: ExtensionAPI) {
  pi.registerCommand("omlx", {
    description: "Live oMLX dashboard: memory, models, usage, cache",
    getArgumentCompletions: (prefix: string) =>
      [...RANGES.map((r) => r.id), ...STYLES].filter((r) => r.startsWith((prefix ?? "").trim())).map((r) => ({ value: r, label: r })),
    handler: async (args: string, ctx: any) => {
      let range = "today"
      for (const word of (args ?? "").trim().split(/\s+/).filter(Boolean)) {
        if (RANGES.some((r) => r.id === word)) range = word
        else if ((STYLES as readonly string[]).includes(word)) barStyle = word as Style
        else {
          ctx.ui.notify(`Unknown option "${word}". Ranges: ${RANGES.map((r) => r.id).join(", ")}. Bars: ${STYLES.join(", ")}.`, "warning")
          return
        }
      }
      if (ctx.mode && ctx.mode !== "tui") {
        const r = await pi.exec(TOB, ["omlx", "status", "--range", range], { timeout: 30_000 })
        ctx.ui.notify(r.code === 0 ? r.stdout : `tob omlx status failed: ${r.stderr}`, r.code === 0 ? "info" : "error")
        return
      }

      await ctx.ui.custom<void>(
        (tui: any, theme: any, keybindings: any, done: (r: void) => void) => {
          let data: any = null
          let error: string | undefined
          let offset = 0
          let fetching = false
          let lastFetch = ""
          let closed = false
          let phase = 0
          let focus = -1 // index into the current buttons, for keyboard use
          let hover: string | undefined
          let regions: { row: number; x0: number; x1: number; a: string }[] = []
          let buttons: string[] = []
          const piCtx = piContextWindows()

          const fetchNow = async () => {
            if (fetching || closed) return
            fetching = true
            try {
              const r = await pi.exec(TOB, ["omlx", "status", "--json", "--range", range], { timeout: 30_000 })
              if (r.code === 0) {
                data = JSON.parse(r.stdout)
                error = undefined
              } else {
                error = `tob omlx status failed (exit ${r.code}): ${(r.stderr || r.stdout).trim().slice(0, 200)}`
              }
            } catch (e: any) {
              error = `Could not read tob's output: ${e?.message ?? e}`
            }
            lastFetch = new Date().toLocaleTimeString("en-US", { hour12: false })
            fetching = false
            if (!closed) tui.requestRender()
          }
          const dataTimer = setInterval(fetchNow, REFRESH_MS)
          let frameTimer: ReturnType<typeof setInterval> | undefined
          const syncAnimation = () => {
            if (barStyle === "rainbow" && !frameTimer) {
              frameTimer = setInterval(() => { phase = (phase + 0.02) % 1; if (!closed) tui.requestRender() }, RAINBOW_FRAME_MS)
            } else if (barStyle !== "rainbow" && frameTimer) {
              clearInterval(frameTimer)
              frameTimer = undefined
            }
          }
          syncAnimation()
          fetchNow()

          const stop = () => {
            closed = true
            clearInterval(dataTimer)
            if (frameTimer) clearInterval(frameTimer)
          }
          const act = (a: string) => {
            if (a === "close") { stop(); done(); return }
            if (a === "refresh") { fetchNow(); return }
            if (a === "colors") { barStyle = STYLES[(STYLES.indexOf(barStyle) + 1) % STYLES.length]; syncAnimation(); return }
            if (a.startsWith("range:")) { range = a.slice(6); offset = 0; data = null; fetchNow() }
          }

          // ANSI painting. Plain text widths are tracked separately, so every glyph used is one column.
          const fgCode = (c: RGB) => `\x1b[38;2;${c[0]};${c[1]};${c[2]}m`
          const paint = (s: Seg, text: string) => {
            let out = text
            if (s.c) out = Array.isArray(s.c) ? `${fgCode(s.c)}${out}\x1b[39m` : theme.fg(s.c, out)
            if (s.b) out = `\x1b[1m${out}\x1b[22m`
            if (s.bg) out = `\x1b[48;2;${s.bg[0]};${s.bg[1]};${s.bg[2]}m${out}\x1b[49m`
            if (s.inv) out = `\x1b[7m${out}\x1b[27m`
            return out
          }
          // Lay a line out at `x0` on output row `row`, recording button regions; pads to `width`.
          const lay = (segs: Line, width: number, row: number, x0: number): string => {
            let col = 0
            const out: string[] = []
            for (const s of segs) {
              if (col >= width) break
              const text = s.t.length > width - col ? s.t.slice(0, Math.max(0, width - col - 1)) + "…" : s.t
              if (s.a) regions.push({ row, x0: x0 + col, x1: x0 + col + text.length, a: s.a })
              out.push(paint(s, text))
              col += text.length
            }
            return out.join("") + " ".repeat(Math.max(0, width - col))
          }
          const button = (label: string, a: string, selected = false): Seg => {
            const i = buttons.length
            buttons.push(a)
            const focused = focus === i
            const hot = focused || hover === a
            return selected
              ? { t: ` ${label} `, c: "accent", inv: true, b: true, a }
              : { t: ` ${label} `, bg: hot ? BTN_HOVER : BTN, b: hot, a }
          }
          const viewRows = () => Math.max(6, Math.floor((tui?.terminal?.rows ?? 40) * 0.92) - 9)

          return {
            render(width: number): string[] {
              regions = []
              buttons = []
              const inner = Math.max(30, width - 4)
              const rows: string[] = []
              const dim = (s: string) => theme.fg("dim", s)
              const edge = (l: string, r: string) => dim(l + "─".repeat(Math.max(0, width - 2)) + r)
              const sep = () => dim("├" + "─".repeat(Math.max(0, width - 2)) + "┤")
              const side = (segs: Line) => {
                const row = rows.length
                rows.push(dim("│ ") + lay(segs, inner, row, 2) + dim(" │"))
              }

              // Header: title and the range tabs.
              const s = data?.server ?? {}
              const status = s.status ?? (error ? "error" : "…")
              const right = fetching ? "updating…" : lastFetch ? `updated ${lastFetch}` : ""
              const title: Line = [
                T("oMLX", "accent"), T(`  ${s.version ?? ""}   `, "muted"),
                T("● ", status === "ok" ? "success" : "error"), T(status), T(`   up ${s.uptime_seconds ? fmtUptime(s.uptime_seconds) : "…"}`, "muted"),
              ]
              const titleLen = title.reduce((a, x) => a + x.t.length, 0)
              title.push(T(" ".repeat(Math.max(1, inner - titleLen - right.length)) + right, "dim"))
              rows.push(edge("╭", "╮"))
              side(title)
              side([])
              const tabs: Line = []
              for (const r of RANGES) {
                tabs.push(button(r.label, `range:${r.id}`, r.id === range))
                tabs.push(T(" "))
              }
              side(tabs)
              rows.push(sep())

              // Body, scrolled.
              const body = data || error ? buildBody(data, range, piCtx, inner, barStyle, phase, error) : [[T("Loading…", "muted")]]
              const view = viewRows()
              offset = Math.max(0, Math.min(offset, Math.max(0, body.length - view)))
              for (const line of body.slice(offset, offset + view)) side(line)

              // Footer: action buttons and how to use them.
              rows.push(sep())
              const more = body.length > view ? `   lines ${offset + 1}–${Math.min(body.length, offset + view)} of ${body.length}, scroll for more` : ""
              const actions: Line = [
                button("Refresh", "refresh"), T("  "),
                button(`Bars: ${barStyle[0].toUpperCase()}${barStyle.slice(1)}`, "colors"), T("  "),
                button("Close", "close"),
              ]
              const help = `   click a button, or Tab and Enter${more}`
              side([...actions, T(help, "dim")])
              rows.push(edge("╰", "╯"))
              if (focus >= buttons.length) focus = buttons.length - 1
              return rows
            },
            handleInput(key: string): void {
              const view = viewRows()
              const n = buttons.length || 1
              if (keybindings.matches(key, "tui.select.cancel") || key === "q") return act("close")
              if (key === "\t" || key === "\x1b[C") focus = (focus + 1 + n) % n
              else if (key === "\x1b[Z" || key === "\x1b[D") focus = (focus - 1 + n) % n
              else if ((keybindings.matches(key, "tui.select.confirm") || key === " ") && focus >= 0) act(buttons[focus])
              else if (keybindings.matches(key, "tui.select.up") || key === "k") offset = Math.max(0, offset - 1)
              else if (keybindings.matches(key, "tui.select.down") || key === "j") offset += 1
              else if (keybindings.matches(key, "tui.select.pageUp")) offset = Math.max(0, offset - view)
              else if (keybindings.matches(key, "tui.select.pageDown")) offset += view
              else if (key === "r") act("refresh")
              else if (key === "c") act("colors")
              else {
                const r = RANGES.find((x) => x.key === key)
                if (!r) return
                act(`range:${r.id}`)
              }
              tui.requestRender()
            },
            handleMouse(ev: any) {
              if (ev.type === "wheel") {
                offset = Math.max(0, offset + (ev.wheelDelta ?? 0))
                return { handled: true, render: true }
              }
              const hit = regions.find((r) => r.row === ev.y && ev.x >= r.x0 && ev.x < r.x1)
              if (ev.type === "move") {
                const next = hit?.a
                if (next === hover) return { handled: true, render: false }
                hover = next
                return { handled: true, render: true }
              }
              if (ev.type === "click" && ev.button === "left" && hit) {
                act(hit.a)
                return { handled: true, render: true }
              }
              return { handled: true }
            },
            invalidate() {},
            dispose() { stop() },
          }
        },
        { overlay: true, overlayOptions: { width: "90%", minWidth: 76, maxHeight: "94%", anchor: "center" } },
      )
    },
  })
}
