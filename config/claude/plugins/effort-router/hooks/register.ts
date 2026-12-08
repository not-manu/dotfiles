import type { EngineInterface, Register } from 'claude-code'

type Level = 'low' | 'xhigh'

const criteria: Record<Level, string> = {
  low: 'really simple only: a quick factual question, a lookup, a one-line edit, a rename',
  xhigh: 'everything else',
}

const flags: Record<string, Level> = { l: 'low', xh: 'xhigh' }

const pending = new Map<string, Promise<Level>>()
let override: Level | undefined

async function apiKey($: EngineInterface) {
  const env = await $.fs.read(`${$.plugin.root}/.env`)
  return env.match(/^OPENROUTER_API_KEY=["']?([^"'\s]+)/m)?.[1]
}

async function state($: EngineInterface, prompt: string) {
  const last = (await $.session.messages()).findLast(m => m.role === 'assistant' && m.text)
  return last ? `Assistant's last message:\n${last.text.slice(-2000)}\n\nUser's prompt:\n${prompt}` : prompt
}

async function classify($: EngineInterface, prompt: string): Promise<Level> {
  const key = await apiKey($)
  if (!key) return 'xhigh'
  const text = await state($, prompt)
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
          instructions: "Given the assistant's last message for context, is the user's new prompt to a coding assistant really simple? Pick low only if it clearly is.",
          criteria,
        },
      },
    }),
  })
  if (!res.ok) return 'xhigh'
  const answer = JSON.parse(res.text).answers?.effort
  return answer?.choice === 'low' && answer.confidence >= 0.8 ? 'low' : 'xhigh'
}

export const register: Register = on => {
  on('prompt.submit', ($, e, next) => {
    const match = e.command || e.isMeta ? null : e.text.match(/^~(l|xh)(?:\s+|$)/)
    const flag = match?.[1]
    if (!match || !flag) return next(e)
    override = flags[flag]
    return next({ ...e, text: e.text.slice(match[0].length) })
  }).catch(($, e, next) => (next.called ? undefined : next(e)))

  on('turn.start', ($, e, next) => {
    if (e.agentId) return next(e)
    const text = e.text.trim()
    $.ui.status(undefined)
    if (override) {
      pending.set(e.turnId, Promise.resolve(override))
      override = undefined
    } else if (text && !text.startsWith('/')) {
      pending.set(e.turnId, classify($, text).catch(() => 'xhigh' as const))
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
