import type { Token } from './scan'

export type Fragment =
  | {
      kind: 'text'
      text: string
      bold: boolean
      italic: boolean
      code: boolean
      href?: string
    }
  | { kind: 'math'; index: number }

export type Block =
  | { kind: 'markdown'; text: string; gap: boolean }
  | {
      kind: 'flow'
      marker: string
      indent: number
      groups: Fragment[][]
      gap: boolean
    }

export type Part<Picture> = Block | ({ kind: 'picture'; tex: string } & Picture)

type Style = { bold: boolean; italic: boolean; code: boolean; href?: string }

const OPEN = String.fromCodePoint(0xe000)
const CLOSE = String.fromCodePoint(0xe001)

const LIST_ITEM = /^( *)([-*+]|\d+[.)]) +/
const NOT_FLOWABLE = /^ {0,3}(#{1,6} |>|\|)|^ *[-=:|]{3,}[-=:| ]*$/
const PLACEHOLDER = new RegExp(`${OPEN}(\\d+)${CLOSE}`, 'g')
const INLINE = new RegExp(
  [
    '(`+)([\\s\\S]*?)\\1',
    '\\[([^\\]]*)\\]\\(([^)\\s]+)\\)',
    `${OPEN}(\\d+)${CLOSE}`,
    '\\*\\*(?=\\S)(.+?)(?<=\\S)\\*\\*',
    '(?<!\\w)__(?=\\S)(.+?)(?<=\\S)__(?!\\w)',
    '(?<![\\w*])\\*(?=[^\\s*])(.+?)(?<=[^\\s*])\\*(?![\\w*])',
    '(?<!\\w)_(?=\\S)(.+?)(?<=\\S)_(?!\\w)',
    '\\\\([\\\\`*_~|<>\\[\\](){}$#+.!-])',
    '(\\s+)',
    `([^\\s\`*_\\[\\\\${OPEN}]+|.)`,
  ].join('|'),
  'g',
)

export const placeholder = (index: number) => `${OPEN}${index}${CLOSE}`

export const fillPlaceholders = (
  text: string,
  fill: (index: number) => string,
) => text.replace(PLACEHOLDER, (_, index) => fill(Number(index)))

const parseInline = (text: string) => {
  const groups: Fragment[][] = []
  let group: Fragment[] = []

  const endGroup = () => {
    if (group.length > 0) groups.push(group)
    group = []
  }
  const pushWords = (words: string, style: Style) => {
    words
      .split(/\s+/)
      .filter(Boolean)
      .forEach((word, index) => {
        if (index > 0) endGroup()
        group.push({ kind: 'text', text: word, ...style })
      })
  }
  const walk = (source: string, style: Style) => {
    for (const match of source.matchAll(INLINE)) {
      const [
        ,
        ,
        code,
        label,
        href,
        math,
        strong,
        strongAlt,
        emphasis,
        emphasisAlt,
        escaped,
        space,
        literal,
      ] = match
      const bold = strong ?? strongAlt
      const italic = emphasis ?? emphasisAlt

      if (code !== undefined) pushWords(code, { ...style, code: true })
      else if (label !== undefined) pushWords(label, { ...style, href: href! })
      else if (math !== undefined) group.push({ kind: 'math', index: Number(math) })
      else if (bold !== undefined) walk(bold, { ...style, bold: true })
      else if (italic !== undefined) walk(italic, { ...style, italic: true })
      else if (escaped !== undefined) pushWords(escaped, style)
      else if (space !== undefined) endGroup()
      else if (literal !== undefined) pushWords(literal, style)
    }
  }

  walk(text, { bold: false, italic: false, code: false })
  endGroup()

  return groups
}

type Chunk = { start: number; end: number; gap: boolean }

const toChunks = (lines: string[]) => {
  const chunks: Chunk[] = []
  let start = -1

  const close = (end: number) => {
    if (start < 0) return
    chunks.push({ start, end, gap: start > 0 && lines[start - 1]!.trim() === '' })
    start = -1
  }

  lines.forEach((line, index) => {
    if (line.trim() === '') return close(index)
    if (LIST_ITEM.test(line)) close(index)
    if (start < 0) start = index
  })
  close(lines.length)

  return chunks
}

export const toFlow = (lines: string[], gap: boolean): Block & { kind: 'flow' } => {
  const item = lines[0]!.match(LIST_ITEM)
  const body = lines
    .map((line, index) => (index === 0 && item ? line.slice(item[0].length) : line))
    .map(line => line.trim())
    .join(' ')

  return {
    kind: 'flow',
    marker: item ? (/\d/.test(item[2]!) ? item[2]! : '-') : '',
    indent: item ? item[1]!.length : 0,
    groups: parseInline(body),
    gap,
  }
}

export const toBlocks = (source: string): Block[] => {
  const lines = source.replace(/^(?:[ \t]*\n)+/, '').trimEnd().split('\n')
  const blocks: Block[] = []
  let plainStart = -1
  let plainGap = false

  const closePlain = (end: number) => {
    if (plainStart < 0) return
    blocks.push({
      kind: 'markdown',
      text: lines.slice(plainStart, end).join('\n').trimEnd(),
      gap: plainGap,
    })
    plainStart = -1
  }

  for (const chunk of toChunks(lines)) {
    const chunkLines = lines.slice(chunk.start, chunk.end)
    const isFlow =
      chunkLines.some(line => line.includes(OPEN)) &&
      !chunkLines.some(line => NOT_FLOWABLE.test(line))

    if (isFlow) {
      closePlain(chunk.start)
      blocks.push(toFlow(chunkLines, chunk.gap))
    } else if (plainStart < 0) {
      plainStart = chunk.start
      plainGap = chunk.gap
    }
  }
  closePlain(lines.length)

  return blocks
}

export const toParts = <Picture extends object>(
  tokens: Token[],
  pictureOf: (tex: string) => Picture | null | undefined,
) => {
  const parts: Part<Picture>[] = []
  const inlineTex: string[] = []
  let run = ''

  const flush = () => {
    if (run.trim() !== '') parts.push(...toBlocks(run))
    run = ''
  }

  for (const token of tokens) {
    if (token.kind === 'text') {
      run += token.value
    } else if (token.kind === 'inline') {
      run += placeholder(inlineTex.push(token.tex) - 1)
    } else {
      const picture = pictureOf(token.tex)
      if (picture) {
        flush()
        parts.push({ kind: 'picture', tex: token.tex, ...picture })
      } else {
        run += `\n\`\`\`latex\n${token.tex}\n\`\`\`\n`
      }
    }
  }
  flush()

  return { parts, inlineTex }
}
