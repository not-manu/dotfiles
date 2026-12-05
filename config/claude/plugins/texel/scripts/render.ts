import { Resvg } from '@resvg/resvg-js'
import { liteAdaptor } from 'mathjax-full/js/adaptors/liteAdaptor.js'
import { RegisterHTMLHandler } from 'mathjax-full/js/handlers/html.js'
import 'mathjax-full/js/input/tex/ams/AmsConfiguration.js'
import 'mathjax-full/js/input/tex/base/BaseConfiguration.js'
import 'mathjax-full/js/input/tex/boldsymbol/BoldsymbolConfiguration.js'
import 'mathjax-full/js/input/tex/braket/BraketConfiguration.js'
import 'mathjax-full/js/input/tex/cancel/CancelConfiguration.js'
import 'mathjax-full/js/input/tex/cases/CasesConfiguration.js'
import 'mathjax-full/js/input/tex/mathtools/MathtoolsConfiguration.js'
import 'mathjax-full/js/input/tex/newcommand/NewcommandConfiguration.js'
import { TeX } from 'mathjax-full/js/input/tex.js'
import { mathjax } from 'mathjax-full/js/mathjax.js'
import { SVG } from 'mathjax-full/js/output/svg.js'
import { crc32, deflateSync } from 'node:zlib'
import { replace } from 'unicodeit'

type Request = {
  cell: { width: number; height: number }
  color: string
  display: string[]
  inline: string[]
}

type Placement = {
  left: number
  top: number
  width: number
  height: number
  columns: number
  rows: number
}

const EM_PER_ROW = 1.25
const PADDING_PER_ROW = 0.2
const STROKE_WEIGHT = 18
const INLINE_EM_PER_ROW = 0.95
const MIN_INLINE_EM_PER_ROW = 0.72
const LAST_RESORT_EM_PER_ROW = 0.5
const BASELINE_PER_ROW = 0.76
const TOP_GAP_PER_ROW = 0.08
const TALLER_THAN_PARENS = 800
const MAX_STRETCH = 0.08
const MAX_SQUEEZE = 0.15
const PACKAGES = [
  'base',
  'ams',
  'boldsymbol',
  'braket',
  'cancel',
  'cases',
  'mathtools',
  'newcommand',
]

const adaptor = liteAdaptor()
RegisterHTMLHandler(adaptor)

const document = mathjax.document('', {
  InputJax: new TeX({
    packages: PACKAGES,
    formatError: (_: unknown, error: Error) => {
      throw error
    },
  }),
  OutputJax: new SVG({ fontCache: 'none' }),
})

const toSvg = (tex: string, display: boolean) => {
  const svg = adaptor.innerHTML(document.convert(tex, { display }))
  const viewBox = svg.match(/viewBox="([-\d.]+) ([-\d.]+) ([-\d.]+) ([-\d.]+)"/)
  if (!viewBox) throw new Error('no viewBox')

  const [, , minY, width, height] = viewBox.map(Number) as [
    number,
    number,
    number,
    number,
    number,
  ]

  return { svg, width, height, above: -minY, below: height + minY }
}

const PNG_SIGNATURE = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a])

const pngChunk = (type: string, data: Uint8Array) => {
  const body = Buffer.concat([Buffer.from(type, 'latin1'), data])
  const chunk = Buffer.alloc(body.length + 8)
  chunk.writeUInt32BE(data.length, 0)
  chunk.set(body, 4)
  chunk.writeUInt32BE(crc32(body), body.length + 4)
  return chunk
}

const toInkPng = (
  pixels: Uint8Array,
  width: number,
  height: number,
  color: string,
) => {
  const isUsed = new Uint8Array(256)
  for (let i = 3; i < pixels.length; i += 4) isUsed[pixels[i]!] = 1
  const alphas = [...isUsed.keys()].filter(alpha => isUsed[alpha])
  const indexOf = new Uint8Array(256)
  alphas.forEach((alpha, index) => (indexOf[alpha] = index))

  const scanlines = Buffer.alloc((width + 1) * height)
  for (let y = 0; y < height; y++) {
    for (let x = 0; x < width; x++) {
      scanlines[y * (width + 1) + 1 + x] = indexOf[pixels[(y * width + x) * 4 + 3]!]!
    }
  }

  const header = Buffer.alloc(13)
  header.writeUInt32BE(width, 0)
  header.writeUInt32BE(height, 4)
  header[8] = 8
  header[9] = 3
  const ink = Buffer.from(color.slice(1), 'hex')

  return Buffer.concat([
    PNG_SIGNATURE,
    pngChunk('IHDR', header),
    pngChunk('PLTE', Buffer.concat(alphas.map(() => ink))),
    pngChunk('tRNS', Buffer.from(alphas)),
    pngChunk('IDAT', deflateSync(scanlines)),
    pngChunk('IEND', new Uint8Array()),
  ])
}

const toPicture = (
  svg: string,
  { left, top, width, height, columns, rows }: Placement,
  { cell, color }: Request,
) => {
  const inner = svg
    .replace(/<svg /, `<svg x="${left}" y="${top}" preserveAspectRatio="none" `)
    .replace(/ width="[^"]*"/, ` width="${width}"`)
    .replace(/ height="[^"]*"/, ` height="${height}"`)
    .replaceAll('currentColor', color)
    .replaceAll('stroke-width="0"', `stroke-width="${STROKE_WEIGHT}"`)

  const image = new Resvg(
    `<svg xmlns="http://www.w3.org/2000/svg" width="${columns * cell.width}" height="${rows * cell.height}">${inner}</svg>`,
    { font: { loadSystemFonts: false } },
  ).render()
  const png = toInkPng(image.pixels, image.width, image.height, color)

  return { png: png.toString('base64'), columns, rows }
}

const toDisplayPicture = (tex: string, request: Request) => {
  const { cell } = request
  const { svg, width: units, height: heightUnits } = toSvg(tex, true)
  const em = cell.height * EM_PER_ROW
  const width = (units * em) / 1000
  const height = (heightUnits * em) / 1000
  const padding = cell.height * PADDING_PER_ROW
  const columns = Math.max(1, Math.ceil(width / cell.width))
  const rows = Math.ceil((height + 2 * padding) / cell.height)
  const top = (rows * cell.height - height) / 2

  return toPicture(svg, { left: 0, top, width, height, columns, rows }, request)
}

const snapToCells = (width: number, cellWidth: number) => {
  const cells = width / cellWidth
  const up = Math.ceil(cells)
  const down = Math.floor(cells)

  if (up / cells - 1 <= MAX_STRETCH) {
    return { columns: up, width: up * cellWidth }
  }
  if (down >= 1 && 1 - down / cells <= MAX_SQUEEZE) {
    return { columns: down, width: down * cellWidth }
  }

  return { columns: up, width }
}

const toInlinePicture = (
  tex: string,
  request: Request,
  minEmPerRow: number,
) => {
  const { cell } = request
  const { svg, width: units, height: heightUnits, above, below } = toSvg(tex, false)
  const baseline = cell.height * BASELINE_PER_ROW
  const gap = above > TALLER_THAN_PARENS ? cell.height * TOP_GAP_PER_ROW : 0
  const em = Math.min(
    cell.height * INLINE_EM_PER_ROW,
    ((baseline - gap) * 1000) / Math.max(above, 1),
    ((cell.height - baseline) * 1000) / Math.max(below, 1),
  )
  if (em < cell.height * minEmPerRow) return null

  const { columns, width } = snapToCells((units * em) / 1000, cell.width)
  const left = (columns * cell.width - width) / 2
  const top = baseline - (above * em) / 1000
  const height = (heightUnits * em) / 1000

  return toPicture(svg, { left, top, width, height, columns, rows: 1 }, request)
}

const group = (text: string) =>
  text.length === 1 ? text : `(${text})`

const REWRITES: [RegExp, string | ((...parts: string[]) => string)][] = [
  [/\\(?:left|right|[bB]igg?|displaystyle|textstyle)(?![a-zA-Z])/g, ''],
  [/\\(?:ldots|dots|dotsc)(?![a-zA-Z])/g, '…'],
  [/\\(?:cdots|dotsb|dotsm)(?![a-zA-Z])/g, '⋯'],
  [/\\!/g, ''],
  [/\\(?:[,:;]|quad|qquad)(?![a-zA-Z])/g, ' '],
  [/\\(?:text|mathrm|operatorname)\{([^{}]*)\}/g, '$1'],
  [/\\[dt]?frac\{([^{}]*)\}\{([^{}]*)\}/g, (_, a, b) => `${group(a!)}/${group(b!)}`],
  [/\\sqrt\{([^{}]*)\}/g, (_, a) => `√${group(a!)}`],
]

const toUnicode = (tex: string) => {
  const rewritten = REWRITES.reduce(
    (text, [pattern, value]) => text.replace(pattern, value as string),
    tex,
  )
  const unicode = replace(rewritten)
  return unicode.includes('\\') ? null : unicode
}

const attempt = <T>(run: () => T): T | null => {
  try {
    return run()
  } catch {
    return null
  }
}

const request: Request = JSON.parse(process.argv[2] ?? '{}')

console.log(
  JSON.stringify({
    display: request.display.map(tex =>
      attempt(() => toDisplayPicture(tex, request)),
    ),
    inline: request.inline.map(tex => {
      const unicode = attempt(() => toUnicode(tex))
      const minEmPerRow =
        unicode === null ? LAST_RESORT_EM_PER_ROW : MIN_INLINE_EM_PER_ROW

      return {
        picture: attempt(() => toInlinePicture(tex, request, minEmPerRow)),
        unicode,
      }
    }),
  }),
)
