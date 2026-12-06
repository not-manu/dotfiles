import type { EngineInterface, Register } from 'claude-code'

type Level = 'low' | 'medium' | 'high' | 'xhigh' | 'max'

const criteria: Partial<Record<Level, string>> = {
  low: 'trivial: lookups, renames, one-liners, quick factual questions',
  medium: 'routine single-file edits, small features, explanations',
  high: 'multi-step changes across files, debugging, research',
  xhigh: 'hard architecture or design, subtle bugs, large refactors',
}

const flags: Record<string, Level | null> = {
  '~': null,
  l: 'low',
  m: 'medium',
  h: 'high',
  xh: 'xhigh',
  max: 'max',
}

const pending = new Map<string, Promise<Level | undefined>>()
let override: Level | null | undefined

async function apiKey($: EngineInterface) {
  const env = await $.fs.read(`${$.plugin.root}/.env`)
  return env.match(/^OPENROUTER_API_KEY=["']?([^"'\s]+)/m)?.[1]
}

async function classify($: EngineInterface, text: string): Promise<Level | undefined> {
  const key = await apiKey($)
  if (!key) return
  const res = await $.http.fetch('https://openrouter.ai/api/alpha/decisions', {
    method: 'POST',
    headers: { 'content-type': 'application/json', authorization: `Bearer ${key}` },
    timeoutMs: 5000,
    body: JSON.stringify({
      model: '~typesafe/jev-latest',
      state: text,
      questions: {
        effort: {
          type: 'choice',
          instructions: 'How much reasoning effort does a coding assistant need for this request?',
          criteria,
        },
      },
    }),
  })
  if (!res.ok) return
  const answer = JSON.parse(res.text).answers?.effort
  return answer?.confidence >= 0.6 && answer.choice in criteria ? answer.choice : undefined
}

export const register: Register = on => {
  on('prompt.submit', ($, e, next) => {
    const match = e.command || e.isMeta ? null : e.text.match(/^~(~|l|m|h|xh|max)(?:\s+|$)/)
    const flag = match?.[1]
    if (!match || !flag) return next(e)
    override = flags[flag]
    return next({ ...e, text: e.text.slice(match[0].length) })
  }).catch(($, e, next) => (next.called ? undefined : next(e)))

  on('turn.start', ($, e, next) => {
    if (e.agentId) return next(e)
    const text = e.text.trim()
    $.ui.status(undefined)
    if (override !== undefined) {
      pending.set(e.turnId, Promise.resolve(override ?? undefined))
      override = undefined
    } else if (text && !text.startsWith('/')) {
      pending.set(e.turnId, classify($, text).catch(() => undefined))
    }
    return next(e)
  })

  on('turn.step', async function* ($, e, next) {
    const level = e.agentId || e.effort === undefined ? undefined : await pending.get(e.turnId)
    if (!level) return yield* next(e)
    if (e.index === 0) $.ui.status(`effort: ${level}`)
    return yield* next({ ...e, effort: level })
  })

  on('turn.complete', ($, e, next) => {
    pending.delete(e.turnId)
    return next(e)
  })
}
