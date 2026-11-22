// /context and /usage: how much of the active model's context window this session uses.
// Added by Leif's planning session (t4c), 2026-11-21. Token totals for the whole session
// stay in Pi's built-in /session.
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent"

function size(n: number): string {
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(2)}M`
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}k`
  return String(n)
}

export default function (pi: ExtensionAPI) {
  const show = async (_args: string, ctx: any) => {
    const model = ctx.model
    const name = model ? `${model.provider}/${model.id}` : "no model selected"
    const usage = ctx.getContextUsage()
    if (!usage) {
      ctx.ui.notify(`${name}: context usage is not known yet`, "info")
      return
    }
    const window = usage.contextWindow
    if (usage.tokens == null) {
      ctx.ui.notify(`${name}: window ${size(window)}; usage shows after the next reply (for example right after /compact)`, "info")
      return
    }
    const percent = usage.percent ?? (usage.tokens / window) * 100
    const width = 24
    const filled = Math.max(0, Math.min(width, Math.round((percent / 100) * width)))
    const bar = "█".repeat(filled) + "░".repeat(width - filled)
    const left = Math.max(0, window - usage.tokens)
    ctx.ui.notify(
      `${name}\n${bar} ${percent.toFixed(1)}%\n${size(usage.tokens)} of ${size(window)} used, ${size(left)} left`,
      percent >= 85 ? "warning" : "info",
    )
  }

  pi.registerCommand("context", {
    description: "Show how much of the model's context window this session uses",
    handler: show,
  })
  pi.registerCommand("usage", {
    description: "Context window use for this session (/session has the token totals)",
    handler: show,
  })
}
