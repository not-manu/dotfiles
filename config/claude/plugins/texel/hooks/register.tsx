import type { EngineInterface, Register } from 'claude-code'

import { fillPlaceholders, toParts } from './flow'
import type { Fragment, Part } from './flow'
import { escapeMarkdown, scan } from './scan'
import type { Token } from './scan'

type Picture = { png: string; columns: number; rows: number }
type Inline = { picture: Picture | null; unicode: string | null }
type Style = { cell: { width: number; height: number }; color: string }
type Kind = 'display' | 'inline'
type Batch = Record<Kind, Set<string>> & { done?: Promise<void> }

const DEFAULT_CELL = { width: 16, height: 32 }
const BATCH_MS = 10
const FORMULAS_PER_RUN = 200
const MAX_RUNS = 3
const DARK_INK = '#cecdc3'
const LIGHT_INK = '#1a1a1a'
const CODE_COLOR = 'permission'
const GUTTER = 2

const MATH_SECTION = {
  id: 'texel:math',
  scope: 'session',
  text: [
    'The terminal renders LaTeX in your replies, so write math as LaTeX rather than ASCII.',
    'Put each equation on its own line as $$...$$; these are drawn as images.',
    'Use $...$ for math inside a sentence; it is drawn one text row tall, so tall math shrinks. Keep fractions, sums and integrals in $$...$$.',
    'Never wrap math in backticks or code fences: those stay as raw source.',
  ].join(' '),
} as const

const pictures = new Map<string, Picture | null>()
const inlines = new Map<string, Inline>()
const pending = new Map<string, Promise<void>>()
const waiting: (() => void)[] = []
let running = 0
let style: Style | undefined
let openBatch: Batch | undefined

async function cellSize($: EngineInterface) {
  const { exitCode, stdout } = await $.process.run([
    'tmux',
    'display-message',
    '-p',
    '#{client_cell_width} #{client_cell_height}',
  ])
  const [width, height] = stdout.trim().split(' ').map(Number)
  return exitCode === 0 && width && height ? { width, height } : DEFAULT_CELL
}

async function loadStyle($: EngineInterface) {
  if (style) return style

  const cell = await cellSize($).catch(() => DEFAULT_CELL)
  const theme = (await $.config.list()).find(row => row.key === 'theme')
  const color = String(theme?.value ?? '').includes('light')
    ? LIGHT_INK
    : DARK_INK
  style = { cell, color }

  return style
}

const missing = (tokens: Token[], kind: Kind) => {
  const seen = kind === 'display' ? pictures : inlines
  return [
    ...new Set(
      tokens.flatMap(token =>
        token.kind === kind && !seen.has(token.tex) ? [token.tex] : [],
      ),
    ),
  ]
}

const pendingKey = (kind: Kind, tex: string) => `${kind}:${tex}`

async function throttled(run: () => Promise<void>) {
  while (running >= MAX_RUNS) await new Promise<void>(resolve => waiting.push(resolve))
  running++
  try {
    await run()
  } finally {
    running--
    waiting.shift()?.()
  }
}

async function renderRun($: EngineInterface, display: string[], inline: string[]) {
  const request = { ...(await loadStyle($)), display, inline }
  const { exitCode, stdout, stderr } = await $.process.run(
    ['bun', 'scripts/render.ts', JSON.stringify(request)],
    { cwd: $.plugin.root },
  )
  if (exitCode !== 0) throw new Error(stderr)

  const rendered: { display: (Picture | null)[]; inline: Inline[] } =
    JSON.parse(stdout)
  display.forEach((tex, index) => pictures.set(tex, rendered.display[index]!))
  inline.forEach((tex, index) => inlines.set(tex, rendered.inline[index]!))
}

const slices = (texs: Set<string>) => {
  const list = [...texs]
  return Array.from({ length: Math.ceil(list.length / FORMULAS_PER_RUN) }, (_, index) =>
    list.slice(index * FORMULAS_PER_RUN, (index + 1) * FORMULAS_PER_RUN),
  )
}

async function renderBatch($: EngineInterface, batch: Batch) {
  try {
    await $.clock.sleep(BATCH_MS)
  } finally {
    if (openBatch === batch) openBatch = undefined
  }

  try {
    await Promise.all([
      ...slices(batch.display).map(display => throttled(() => renderRun($, display, []))),
      ...slices(batch.inline).map(inline => throttled(() => renderRun($, [], inline))),
    ])
  } finally {
    for (const kind of ['display', 'inline'] as const) {
      batch[kind].forEach(tex => pending.delete(pendingKey(kind, tex)))
    }
  }
}

function enqueue($: EngineInterface, kind: Kind, texs: string[]) {
  const fresh = texs.filter(tex => !pending.has(pendingKey(kind, tex)))
  if (fresh.length === 0) return

  const batch = (openBatch ??= { display: new Set(), inline: new Set() })
  const done = (batch.done ??= renderBatch($, batch))
  fresh.forEach(tex => {
    batch[kind].add(tex)
    pending.set(pendingKey(kind, tex), done)
  })
}

async function renderMissing($: EngineInterface, tokens: Token[], signal: AbortSignal) {
  const display = missing(tokens, 'display')
  const inline = missing(tokens, 'inline')
  if (display.length === 0 && inline.length === 0) return

  enqueue($, 'display', display)
  enqueue($, 'inline', inline)

  try {
    await Promise.all([
      ...display.map(tex => pending.get(pendingKey('display', tex))),
      ...inline.map(tex => pending.get(pendingKey('inline', tex))),
    ])
  } catch (error) {
    if (signal.aborted) throw error
    const display = missing(tokens, 'display')
    const inline = missing(tokens, 'inline')
    if (display.length > 0 || inline.length > 0) await renderRun($, display, inline)
  }
}

const inlineFallback = (tex: string) => {
  const unicode = inlines.get(tex)?.unicode
  return unicode ? escapeMarkdown(unicode) : `\`${tex}\``
}

export const register: Register = on => {
  on('prompt.compose', async ($, e, next) => {
    const { sections } = await next(e)

    return e.surfaces.includes('terminal')
      ? { sections: [...sections, MATH_SECTION] }
      : { sections }
  })

  on('ui.render', { component: 'AssistantMessage' }, async ($, e, next) => {
    if (e.surface !== 'terminal' || e.props.isSummary) return next(e)

    const tokens = scan(e.props.text)
    if (tokens.every(token => token.kind === 'text')) return next(e)

    try {
      await renderMissing($, tokens, next.signal)
    } catch (error) {
      if (next.signal.aborted || String(error).includes('aborted')) return next(e)
      throw error
    }

    const { parts, inlineTex } = toParts(tokens, tex => pictures.get(tex))
    const fill = (text: string) =>
      fillPlaceholders(text, index => inlineFallback(inlineTex[index]!))
    const withText = (text: string) =>
      next({ ...e, props: { ...e.props, text: fill(text) } })

    const [head, ...tail] = parts
    if (!head) return next(e)
    if (head.kind === 'markdown' && tail.length === 0) {
      return withText(head.text)
    }

    const { Box, Image, Link, Markdown, Text } = $.ui.resolve(e)
    const room = (e.viewport?.columns ?? 80) - GUTTER

    const drawText = (fragment: Fragment & { kind: 'text' }) => {
      const text = (
        <Text
          bold={fragment.bold}
          italic={fragment.italic}
          {...(fragment.code ? { color: CODE_COLOR } : {})}
        >
          {fragment.text}
        </Text>
      )
      return fragment.href ? <Link href={fragment.href}>{text}</Link> : text
    }

    const drawFragment = (fragment: Fragment, width: number) => {
      if (fragment.kind === 'text') return drawText(fragment)

      const tex = inlineTex[fragment.index]!
      const inline = inlines.get(tex)
      const picture = inline?.picture

      if (picture && picture.columns <= width) {
        return (
          <Image
            source={{ png: picture.png }}
            columns={picture.columns}
            rows={1}
            alt={inline?.unicode ?? tex}
          />
        )
      }

      return inline?.unicode ? (
        <Text>{inline.unicode}</Text>
      ) : (
        <Text color={CODE_COLOR}>{tex}</Text>
      )
    }

    const drawPart = (part: Part<Picture>, index: number) => {
      if (part.kind === 'picture') {
        const scale = Math.min(1, room / part.columns)

        return (
          <Image
            key={`picture-${index}`}
            source={{ png: part.png }}
            columns={Math.max(1, Math.floor(part.columns * scale))}
            rows={Math.max(1, Math.ceil(part.rows * scale))}
            alt={part.tex.replaceAll(/\s+/g, ' ')}
          />
        )
      }

      const marginTop = part.gap ? 1 : 0

      if (part.kind === 'markdown') {
        return (
          <Box key={`text-${index}`} marginTop={marginTop}>
            <Markdown text={fill(part.text)} />
          </Box>
        )
      }

      const markerWidth = part.marker ? part.marker.length + 1 : 0
      const width = room - part.indent - markerWidth

      return (
        <Box
          key={`flow-${index}`}
          flexDirection="row"
          marginTop={marginTop}
          marginLeft={part.indent}
        >
          {part.marker ? (
            <Box width={markerWidth} flexShrink={0}>
              <Text>{part.marker}</Text>
            </Box>
          ) : null}
          <Box flexDirection="row" flexWrap="wrap" columnGap={1} width={width}>
            {part.groups.map((group, groupIndex) => (
              <Box key={`group-${groupIndex}`} flexDirection="row" flexShrink={0}>
                {group.map(fragment => drawFragment(fragment, width))}
              </Box>
            ))}
          </Box>
        </Box>
      )
    }

    if (head.kind === 'markdown') {
      return (
        <Box flexDirection="column">
          {await withText(head.text)}
          <Box flexDirection="column" marginLeft={GUTTER}>
            {tail.map(drawPart)}
          </Box>
        </Box>
      )
    }

    return (
      <Box flexDirection="row" marginTop={1}>
        <Box width={GUTTER} flexShrink={0}>
          <Text>{e.props.isFirstOfReply ? '●' : ' '}</Text>
        </Box>
        <Box flexDirection="column">{parts.map(drawPart)}</Box>
      </Box>
    )
  })
}
