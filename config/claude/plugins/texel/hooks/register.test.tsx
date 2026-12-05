import { expect, mock, test } from 'claude-code/testing'
import type { TestBody } from 'claude-code/testing'

import { placeholder, toBlocks, toFlow } from './flow'
import { escapeMarkdown, scan } from './scan'

const PNG =
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII='
const DONE = { exitCode: 0, stderr: '', isStdoutTruncated: false, isStderrTruncated: false }
const WORD = (text: string, style = {}) => ({
  kind: 'text',
  text,
  bold: false,
  italic: false,
  code: false,
  ...style,
})

const MESSAGE = (text: string) =>
  ({
    plugin: 'texel',
    component: 'AssistantMessage',
    requestId: 'message',
    props: { text, isFirstOfReply: true },
  }) as const

const serve = (on: Parameters<TestBody>[1], runs: string[][] = []) => {
  on('config.list', () => ({ value: [] }))
  on('process.run', (_, e) => {
    if (e.argv[0] === 'tmux') {
      return { value: { ...DONE, stdout: '16 32\n' } }
    }
    runs.push([...e.argv])
    const request = JSON.parse(e.argv[2]!)
    return {
      value: {
        ...DONE,
        stdout: JSON.stringify({
          display: request.display.map((tex: string) =>
            tex.includes('bad') ? null : { png: PNG, columns: 20, rows: 3 },
          ),
          inline: request.inline.map((tex: string) => ({
            picture:
              tex.includes('tall') || tex.includes('frac')
                ? null
                : { png: PNG, columns: tex.includes('wide') ? 500 : 4, rows: 1 },
            unicode: tex.includes('frac') ? null : `<${tex}>`,
          })),
        }),
      },
    }
  })
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)
    return <Text>{`engine: ${(e.props as { text: string }).text}`}</Text>
  })
}

test('scan finds math and leaves code and prices alone', () => {
  expect(scan('$$x^2$$')).toEqual([{ kind: 'display', tex: 'x^2' }])
  expect(scan('\\[y\\] and \\(z\\)')).toEqual([
    { kind: 'display', tex: 'y' },
    { kind: 'text', value: ' and ' },
    { kind: 'inline', tex: 'z' },
  ])
  expect(scan('so $x \\in R$.')).toEqual([
    { kind: 'text', value: 'so ' },
    { kind: 'inline', tex: 'x \\in R' },
    { kind: 'text', value: '.' },
  ])

  for (const plain of [
    'costs $5 and $10',
    'from $5-$10',
    'run `echo $HOME $PATH` now',
    '```sh\necho $$x$$\n```',
    'see $HOME/$USER today',
    'escaped \\$x\\$ here',
    'not closed $$x + 1',
  ]) {
    expect(scan(plain)).toEqual([{ kind: 'text', value: plain }])
  }
})

test('escapeMarkdown keeps math characters literal', () => {
  expect(escapeMarkdown('a*b_c|d')).toBe('a\\*b\\_c\\|d')
})

test('toBlocks splits a paragraph of math into groups of words', () => {
  expect(toBlocks(`so ${placeholder(0)}, then **bold word** and \`a b\`.`)).toEqual([
    {
      kind: 'flow',
      marker: '',
      indent: 0,
      gap: false,
      groups: [
        [WORD('so')],
        [{ kind: 'math', index: 0 }, WORD(',')],
        [WORD('then')],
        [WORD('bold', { bold: true })],
        [WORD('word', { bold: true })],
        [WORD('and')],
        [WORD('a', { code: true })],
        [WORD('b', { code: true }), WORD('.')],
      ],
    },
  ])
})

test('toBlocks leaves lone emphasis marks and escapes as literal text', () => {
  const words = (text: string) =>
    toFlow([text], false).groups.map(group =>
      group.map(fragment => (fragment.kind === 'text' ? fragment.text : '')).join(''),
    )

  expect(words('5*3 and x_y_z and a * b')).toEqual(['5*3', 'and', 'x_y_z', 'and', 'a', '*', 'b'])
  expect(words('costs \\$5 in \\{a\\}')).toEqual(['costs', '$5', 'in', '{a}'])
  expect(toFlow(['*a* __b__'], false).groups).toEqual([
    [WORD('a', { italic: true })],
    [WORD('b', { bold: true })],
  ])
})

test('toBlocks keeps plain lines whole and lists item by item', () => {
  const blocks = toBlocks(
    `intro line\n\n- plain item\n- has ${placeholder(0)}\n  more\n\n1. num ${placeholder(1)}\n\nsnake_case and 2 * 3`,
  )

  expect(blocks.map(block => [block.kind, block.gap])).toEqual([
    ['markdown', false],
    ['flow', false],
    ['flow', true],
    ['markdown', true],
  ])
  expect(blocks[0]).toMatchObject({ text: 'intro line\n\n- plain item' })
  expect(blocks[1]).toMatchObject({
    marker: '-',
    groups: [[WORD('has')], [{ kind: 'math', index: 0 }], [WORD('more')]],
  })
  expect(blocks[2]).toMatchObject({ marker: '1.' })
  expect(blocks[3]).toMatchObject({ text: 'snake_case and 2 * 3' })
})

test('toBlocks leaves tables, headings and quotes as markdown', () => {
  for (const text of [
    `# about ${placeholder(0)}`,
    `> about ${placeholder(0)}`,
    `| a | ${placeholder(0)} |\n|---|---|`,
  ]) {
    expect(toBlocks(text).map(block => block.kind)).toEqual(['markdown'])
  }
})

test('a message with no math goes to the engine untouched', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('plain **words**'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine: plain **words**')
  await ui.unmount()
})

test('inline math draws a picture among the words', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('so $x$ holds'), surface: 'terminal' })

  expect((await ui.find({ type: 'Image' }))?.props).toMatchObject({
    source: { png: PNG },
    columns: 4,
    rows: 1,
    alt: '<x>',
  })
  expect((await ui.find({ type: 'Text', text: /holds/ }))?.text).toBe('holds')
  await ui.unmount()
})

test('inline math too tall or wide falls back to unicode', async ($, on) => {
  serve(on)
  for (const tex of ['tall', 'wide']) {
    const ui = await $.ui.mount({ ...MESSAGE(`so $${tex}$`), surface: 'terminal' })

    expect((await ui.find({ type: 'Text', text: /</ }))?.text).toBe(`<${tex}>`)
    expect(await ui.find({ type: 'Image' })).toBeUndefined()
    await ui.unmount()
  }
})

test('inline math with no picture or unicode stays as source', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('so $\\frac{a}{b}$'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text', text: /frac/ }))?.text).toBe('\\frac{a}{b}')
  await ui.unmount()
})

test('a heading keeps its math as unicode in the engine row', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('# about $x$'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine: # about \\<x\\>')
  await ui.unmount()
})

test('display math draws a picture between the text', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({
    ...MESSAGE('before\n\n$$x^2$$\n\nafter'),
    surface: 'terminal',
  })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine: before')
  expect((await ui.find({ type: 'Image' }))?.props).toMatchObject({
    source: { png: PNG },
    columns: 20,
    rows: 3,
    alt: 'x^2',
  })
  expect((await ui.find({ type: 'Markdown' }))?.props).toMatchObject({ text: 'after' })
  await ui.unmount()
})

test('a reply opening with math draws its own bullet', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('$x$ holds'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('●')
  expect(await ui.find({ type: 'Image' })).toBeDefined()
  await ui.unmount()
})

test('display math that will not compile falls back to its source', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('$$bad$$'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text' }))?.text).toContain('```latex\nbad\n```')
  expect(await ui.find({ type: 'Image' })).toBeUndefined()
  await ui.unmount()
})

test('messages drawn together share one renderer run', async ($, on) => {
  const runs: string[][] = []
  serve(on, runs)
  const clock = mock.clock(on)
  const mounting = Promise.all(
    ['p', 'q', 'r'].map(tex =>
      $.ui.mount({ ...MESSAGE(`so $${tex}$`), requestId: tex, surface: 'terminal' }),
    ),
  )
  await clock.settle()
  await clock.advance(10)
  const uis = await mounting

  expect(runs.map(argv => JSON.parse(argv[2]!).inline)).toEqual([['p', 'q', 'r']])
  for (const ui of uis) {
    expect(await ui.find({ type: 'Image' })).toBeDefined()
    await ui.unmount()
  }
})

test('an aborted render leaves the message to the engine', async ($, on) => {
  on('config.list', () => ({ value: [] }))
  on('process.run', (_, e) => {
    if (e.argv[0] === 'tmux') {
      return { value: { ...DONE, stdout: '16 32\n' } }
    }
    throw new Error('$.process.run(bun) aborted')
  })
  on('ui.render', ($, e) => {
    const { Text } = $.ui.resolve(e)
    return <Text>{`engine: ${(e.props as { text: string }).text}`}</Text>
  })

  const ui = await $.ui.mount({ ...MESSAGE('so $y$ holds'), surface: 'terminal' })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine: so $y$ holds')
  expect(await ui.find({ type: 'Image' })).toBeUndefined()
  await ui.unmount()
})

test('other surfaces are left to the engine', async ($, on) => {
  serve(on)
  const ui = await $.ui.mount({ ...MESSAGE('$$x^2$$'), surface: 'desktop' })

  expect((await ui.find({ type: 'Text' }))?.text).toBe('engine: $$x^2$$')
  await ui.unmount()
})
