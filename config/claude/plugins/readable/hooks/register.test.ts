import type { EngineInterface, ModelCompleteResult, SessionMessage } from 'claude-code'
import { expect, test } from 'claude-code/testing'
import { clean } from './register'

const USAGE = {
  input_tokens: 1,
  output_tokens: 1,
  cache_creation_input_tokens: 0,
  cache_read_input_tokens: 0,
}

const answer = (cleaned: string): ModelCompleteResult => ({
  isAnswered: true,
  isSchemaApplied: true,
  text: JSON.stringify({ cleaned_draft: cleaned }),
  usage: USAGE,
})

const row = (role: SessionMessage['role'], text: string): SessionMessage => ({ role, text, toolUses: [] })

const engine = (drafts: string[], reply: ModelCompleteResult, rows: SessionMessage[] = []) => {
  const seen = { prompts: [] as unknown[], fills: [] as string[], toasts: [] as string[] }
  const $ = {
    prompt: {
      read: async () => {
        const text = drafts.length > 1 ? (drafts.shift() ?? '') : (drafts[0] ?? '')
        return { text, cursor: text.length }
      },
      fill: async ({ text }: { text: string }) => {
        seen.fills.push(text)
        return { isFilled: true, text, cursor: text.length }
      },
    },
    model: {
      complete: async ({ prompt }: { prompt: unknown }) => {
        seen.prompts.push(prompt)
        return reply
      },
    },
    session: { messages: async () => rows },
    ui: {
      status: async () => {},
      toast: async (text: string) => {
        seen.toasts.push(text)
      },
    },
  }
  return { $: $ as unknown as EngineInterface, seen }
}

test('the draft is replaced with the cleaned text', async () => {
  const { $, seen } = engine(['i jtyu pesoun fast'], answer('i just type fast\n'))

  await clean($)

  expect(seen.prompts).toEqual(['<draft>i jtyu pesoun fast</draft>'])
  expect(seen.fills).toEqual(['i just type fast'])
})

test('the recent messages with text go before the draft', async () => {
  const rows = [
    row('user', 'first'),
    row('assistant', 'second'),
    row('user', 'third'),
    row('assistant', ''),
    row('assistant', 'fourth'),
    row('user', ' fifth '),
  ]
  const { $, seen } = engine(['teh'], answer('the'), rows)

  await clean($)

  expect(seen.prompts).toEqual([
    '<conversation>\nassistant: second\n\nuser: third\n\nassistant: fourth\n\nuser: fifth\n</conversation>\n\n<draft>teh</draft>',
  ])
})

test('a reply that is not json is used as it is', async () => {
  const { $, seen } = engine(['teh fox'], { isAnswered: true, text: ' the fox ', usage: USAGE })

  await clean($)

  expect(seen.fills).toEqual(['the fox'])
})

test('a cleanup far longer than the draft is left out', async () => {
  const rambling = 'wait, let me reproduce this more carefully: the fox. cleaned: the fox'
  const { $, seen } = engine(['teh fox'], answer(rambling))

  await clean($)

  expect(seen.fills).toEqual([])
  expect(seen.toasts).toEqual(["The cleanup didn't look like your draft, so it was left alone"])
})

test('a lowercase draft stays lowercase, a cased one keeps its casing', async () => {
  const lower = engine(['teh fox'], answer('The fox.'))
  const cased = engine(['Teh fox'], answer('The fox.'))

  await clean(lower.$)
  await clean(cased.$)

  expect(lower.seen.fills).toEqual(['the fox.'])
  expect(cased.seen.fills).toEqual(['The fox.'])
})

test('text typed while it cleans is kept after the cleaned draft', async () => {
  const { $, seen } = engine(['teh fsat', 'teh fsat and mroe'], answer('the fast'))

  await clean($)

  expect(seen.fills).toEqual(['the fast and mroe'])
})

test('a draft edited while it cleans is left alone', async () => {
  const { $, seen } = engine(['teh fsat', 'teh'], answer('the fast'))

  await clean($)

  expect(seen.fills).toEqual([])
  expect(seen.toasts).toEqual(['The draft changed, so it was left alone'])
})

test('an empty draft calls no model', async () => {
  const { $, seen } = engine(['  '], answer('anything'))

  await clean($)

  expect(seen.prompts).toEqual([])
})

test('a failed call says why and keeps the draft', async () => {
  const { $, seen } = engine(['teh'], {
    isAnswered: false,
    reason: 'api-error',
    status: 529,
    error: 'overloaded',
    usage: USAGE,
  })

  await clean($)

  expect(seen.fills).toEqual([])
  expect(seen.toasts).toEqual(["Couldn't clean up the draft (api-error)"])
})
