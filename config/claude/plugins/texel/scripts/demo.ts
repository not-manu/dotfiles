import { Resvg } from '@resvg/resvg-js'
import { existsSync } from 'node:fs'
import { homedir } from 'node:os'

import { toFlow, toParts } from '../hooks/flow'
import type { Fragment } from '../hooks/flow'
import { scan } from '../hooks/scan'

type Picture = { png: string; columns: number; rows: number }
type Inline = { picture: Picture | null; unicode: string | null }

const ROOT = new URL('..', import.meta.url).pathname
const CELL = { width: 16, height: 31 }
const COLUMNS = 54
const GUTTER = 2
const INK = '#cecdc3'
const MUTED = '#878580'
const CODE = '#8b7ec8'
const PANEL = '#100f0f'
const PAGE = '#282726'
const PADDING = 32
const TITLE_ROWS = 2
const PANEL_GAP = 32
const BASELINE = CELL.height * 0.76
const FONT_SIZE = 26.6
const FONT_FAMILY = 'Berkeley Mono, JetBrains Mono, Menlo, monospace'
const FONT_FILES = ['Regular', 'Bold']
  .map(weight => `${homedir()}/Library/Fonts/BerkeleyMono-${weight}.otf`)
  .filter(existsSync)
const OG_WIDTH = 1280
const OG_HEIGHT = 640
const OG_MARGIN = 48
const OG_HEADER = 216
const OG_CELL = { width: 16, height: 48 }
const OG_TEX = [
  String.raw`\int_{-\infty}^{\infty}`,
  String.raw`e^{-x^2}\,dx = \sqrt{\pi}`,
]

const MESSAGE =String.raw`**The open ball** around $P$ is every point within $\varepsilon$:

$$B_\varepsilon(P) = \{x \in \mathbb{R}^n : \|x - P\| < \varepsilon\}$$

Distance comes from the norm, so for $x, P \in \mathbb{R}^n$:

$$\|x - P\| = \sqrt{\sum_{i=1}^n (x_i - p_i)^2}$$

- In $\mathbb{R}^2$ it's a disc of radius $\varepsilon$.
- The strict ${'`'}<${'`'} leaves the boundary out.`

const escapeXml = (text: string) =>
  text.replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('>', '&gt;')

const render = (display: string[], inline: string[], cell = CELL) => {
  const run = Bun.spawnSync(
    [
      'bun',
      'scripts/render.ts',
      JSON.stringify({ cell, color: INK, display, inline }),
    ],
    { cwd: ROOT, stdin: 'ignore' },
  )
  if (run.exitCode !== 0) throw new Error(run.stderr.toString())

  return JSON.parse(run.stdout.toString()) as {
    display: (Picture | null)[]
    inline: Inline[]
  }
}

const textAt = (
  column: number,
  row: number,
  text: string,
  { bold = false, italic = false, color = INK } = {},
) =>
  `<text x="${column * CELL.width}" y="${row * CELL.height + BASELINE}" fill="${color}" font-weight="${bold ? 700 : 400}" font-style="${italic ? 'oblique' : 'normal'}">${escapeXml(text)}</text>`

const imageAt = (
  column: number,
  row: number,
  { png, columns, rows }: Picture,
  cell = CELL,
) =>
  `<image x="${column * cell.width}" y="${row * cell.height}" width="${columns * cell.width}" height="${rows * cell.height}" href="data:image/png;base64,${png}"/>`

const BULLET = `<circle cx="${CELL.width / 2}" cy="${CELL.height / 2}" r="7" fill="${INK}"/>`

class Canvas {
  layers: string[] = []
  row = 0

  drawFlow(
    { marker, indent, groups, gap }: ReturnType<typeof toFlow>,
    inlineOf: (index: number) => Inline | undefined,
    left: number,
  ) {
    if (gap) this.row += 1

    const start = left + indent + (marker ? marker.length + 1 : 0)
    const width = (fragment: Fragment) => {
      if (fragment.kind === 'text') return fragment.text.length

      const inline = inlineOf(fragment.index)
      return inline?.picture?.columns ?? inline?.unicode?.length ?? 0
    }

    if (marker) this.layers.push(textAt(left + indent, this.row, marker))

    let column = start
    for (const group of groups) {
      const size = group.reduce((total, fragment) => total + width(fragment), 0)
      if (column > start && column + size > COLUMNS) {
        column = start
        this.row += 1
      }

      for (const fragment of group) {
        if (fragment.kind === 'text') {
          this.layers.push(
            textAt(column, this.row, fragment.text, {
              bold: fragment.bold,
              italic: fragment.italic,
              color: fragment.code ? CODE : INK,
            }),
          )
        } else {
          const inline = inlineOf(fragment.index)
          this.layers.push(
            inline?.picture
              ? imageAt(column, this.row, inline.picture)
              : textAt(column, this.row, inline?.unicode ?? ''),
          )
        }
        column += width(fragment)
      }
      column += 1
    }
    this.row += 1
  }

  drawMarkdown(text: string, left: number) {
    let gap = false
    for (const line of text.split('\n')) {
      if (line.trim() === '') {
        gap = true
        continue
      }
      this.drawFlow(toFlow([line], gap), () => undefined, left)
      gap = false
    }
  }
}

const drawWithout = () => {
  const canvas = new Canvas()
  canvas.layers.push(BULLET)
  canvas.drawMarkdown(MESSAGE, GUTTER)

  return canvas
}

const drawWith = () => {
  const tokens = scan(MESSAGE)
  const texes = (kind: 'display' | 'inline') =>
    tokens.flatMap(token => (token.kind === kind ? [token.tex] : []))
  const display = texes('display')
  const inline = texes('inline')
  const rendered = render(display, inline)
  const { parts, inlineTex } = toParts(
    tokens,
    tex => rendered.display[display.indexOf(tex)],
  )
  const inlineOf = (index: number) =>
    rendered.inline[inline.indexOf(inlineTex[index]!)]

  const canvas = new Canvas()
  canvas.layers.push(BULLET)

  for (const part of parts) {
    if (part.kind === 'picture') {
      canvas.layers.push(imageAt(GUTTER, canvas.row, part))
      canvas.row += part.rows
    } else if (part.kind === 'flow') {
      canvas.drawFlow(part, inlineOf, GUTTER)
    } else {
      canvas.drawMarkdown(part.text, GUTTER)
    }
  }

  return canvas
}

const panelSvg = (
  title: string,
  body: string,
  { x, y, width, height }: { x: number; y: number; width: number; height: number },
) => {
  const titleRow = textAt(0, 0, title, { bold: true, color: MUTED })

  return `<g transform="translate(${x} ${y})">
    <rect width="${width}" height="${height}" rx="14" fill="${PANEL}"/>
    <g transform="translate(${PADDING} ${PADDING})">${titleRow}
      <g transform="translate(0 ${TITLE_ROWS * CELL.height})">${body}</g>
    </g>
  </g>`
}

const pageSvg = (width: number, height: number, body: string) =>
  `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}" font-family="${FONT_FAMILY}" font-size="${FONT_SIZE}">
  <rect width="${width}" height="${height}" fill="${PAGE}"/>
  ${body}
</svg>`

const writePng = (name: string, svg: string) =>
  Bun.write(
    `${ROOT}assets/${name}`,
    new Resvg(svg, {
      font: {
        fontFiles: FONT_FILES,
        loadSystemFonts: FONT_FILES.length === 0,
        defaultFontFamily: 'Berkeley Mono',
      },
    })
      .render()
      .asPng(),
  )

const drawDemo = () => {
  const without = drawWithout()
  const withTexel = drawWith()
  const width = COLUMNS * CELL.width + 2 * PADDING
  const height =
    (Math.max(without.row, withTexel.row) + TITLE_ROWS) * CELL.height + 2 * PADDING
  const panel = { y: PANEL_GAP, width, height }

  return pageSvg(
    2 * width + 3 * PANEL_GAP,
    height + 2 * PANEL_GAP,
    `${panelSvg('Without texel', without.layers.join(''), { ...panel, x: PANEL_GAP })}
    ${panelSvg('With texel', withTexel.layers.join(''), { ...panel, x: 2 * PANEL_GAP + width })}`,
  )
}

const drawOg = () => {
  const panel = {
    y: OG_HEADER,
    width: (OG_WIDTH - 2 * OG_MARGIN - PANEL_GAP) / 2,
    height: OG_HEIGHT - OG_HEADER - OG_MARGIN,
  }
  const content = panel.height - 2 * PADDING - TITLE_ROWS * CELL.height
  const picture = render([OG_TEX.join(' ')], [], OG_CELL).display[0]!
  const source = [`$$${OG_TEX[0]}`, `${OG_TEX[1]}$$`]
    .map((line, row) => textAt(0, content / (2 * CELL.height) - 1 + row, line))
    .join('')
  const typeset = imageAt(
    0,
    (content / OG_CELL.height - picture.rows) / 2,
    picture,
    OG_CELL,
  )

  return pageSvg(
    OG_WIDTH,
    OG_HEIGHT,
    `<text x="${OG_MARGIN}" y="128" fill="${INK}" font-size="88" font-weight="700">texel</text>
    <text x="${OG_MARGIN}" y="180" fill="${MUTED}" font-size="34">Real LaTeX in Claude Code's replies</text>
    ${panelSvg('Without texel', source, { ...panel, x: OG_MARGIN })}
    ${panelSvg('With texel', typeset, { ...panel, x: OG_MARGIN + panel.width + PANEL_GAP })}`,
  )
}

await writePng('demo.png', drawDemo())
await writePng('og.png', drawOg())
