export type Token =
  | { kind: 'text'; value: string }
  | { kind: 'display'; tex: string }
  | { kind: 'inline'; tex: string }

const TOKEN = new RegExp(
  [
    '^ {0,3}(`{3,}|~{3,})[^\\n]*\\n[\\s\\S]*?(?:^ {0,3}\\1[`~]*[ \\t]*$|(?![\\s\\S]))',
    '(`+)[\\s\\S]*?\\2',
    '\\$\\$([\\s\\S]+?)\\$\\$',
    '\\\\\\[([\\s\\S]+?)\\\\\\]',
    '\\\\\\(([\\s\\S]+?)\\\\\\)',
    '(?<![\\\\$\\w])\\$(?![\\s$])((?:[^$\\n\\\\]|\\\\.)+?)(?<!\\s)\\$(?![\\w$])',
  ].join('|'),
  'gm',
)

export const scan = (markdown: string): Token[] => {
  const tokens: Token[] = []
  let cursor = 0

  for (const match of markdown.matchAll(TOKEN)) {
    const display = match[3] ?? match[4]
    const inline = match[5] ?? match[6]
    if (display === undefined && inline === undefined) continue

    if (match.index > cursor) {
      tokens.push({ kind: 'text', value: markdown.slice(cursor, match.index) })
    }
    tokens.push(
      display !== undefined
        ? { kind: 'display', tex: display.trim() }
        : { kind: 'inline', tex: inline!.trim() },
    )
    cursor = match.index + match[0].length
  }

  if (cursor < markdown.length) {
    tokens.push({ kind: 'text', value: markdown.slice(cursor) })
  }

  return tokens
}

const MARKDOWN_SPECIAL = /[\\`*_~|<>[\]]/g

export const escapeMarkdown = (text: string) =>
  text.replace(MARKDOWN_SPECIAL, '\\$&')
