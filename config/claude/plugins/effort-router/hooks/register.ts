import type { EngineInterface, Register } from 'claude-code'

type Level = 'low' | 'medium' | 'high' | 'xhigh'

const criteria: Record<Level, string> = {
  low: 'trivial: lookups, renames, one-liners, quick factual questions',
  medium: 'routine single-file edits, small features, explanations',
  high: 'multi-step changes across files, debugging, research',
  xhigh: 'hard architecture or design, subtle bugs, large refactors',
}

const pending = new Map<string, Promise<Level | undefined>>()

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
  on('turn.start', ($, e, next) => {
    const text = e.text.trim()
    if (!e.agentId && text && !text.startsWith('/')) {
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
