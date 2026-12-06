import {
  existsSync,
  mkdirSync,
  readdirSync,
  readFileSync,
  renameSync,
  rmSync,
  writeFileSync,
} from 'node:fs'
import { homedir } from 'node:os'

import type { Request } from './draw'

const SOURCES = ['draw.ts', 'render.ts', '../bun.lock']
const ROOT = `${process.env.XDG_CACHE_HOME || `${homedir()}/.cache`}/texel`
const VERSION = Bun.hash(
  SOURCES.map(path => readFileSync(`${import.meta.dir}/${path}`, 'utf8')).join('\0'),
).toString(36)
const DIR = `${ROOT}/${VERSION}`

const request: Request = JSON.parse(process.argv[2] ?? '{}')

const fileOf = (kind: string, tex: string) =>
  `${DIR}/${Bun.hash(JSON.stringify([kind, tex, request.cell, request.color])).toString(36)}.json`

const read = (file: string): unknown =>
  existsSync(file) ? JSON.parse(readFileSync(file, 'utf8')) : undefined

const write = (file: string, value: unknown) => {
  const partial = `${file}.${process.pid}`
  writeFileSync(partial, JSON.stringify(value))
  renameSync(partial, file)
}

const prepare = () => {
  if (existsSync(DIR)) return
  mkdirSync(ROOT, { recursive: true })
  readdirSync(ROOT)
    .filter(name => name !== VERSION)
    .forEach(name => rmSync(`${ROOT}/${name}`, { recursive: true, force: true }))
  mkdirSync(DIR, { recursive: true })
}

const lookup = (kind: string, texs: string[]) =>
  texs.map(tex => {
    const file = fileOf(kind, tex)
    try {
      return { tex, file, value: read(file) }
    } catch {
      return { tex, file, value: undefined }
    }
  })

const display = lookup('display', request.display)
const inline = lookup('inline', request.inline)
if ([...display, ...inline].some(entry => entry.value === undefined)) {
  const { drawDisplay, drawInline } = await import('./draw')
  try {
    prepare()
  } catch {}

  const fill = (
    entries: typeof display,
    draw: (tex: string, request: Request) => unknown,
  ) =>
    entries
      .filter(entry => entry.value === undefined)
      .forEach(entry => {
        entry.value = draw(entry.tex, request)
        try {
          write(entry.file, entry.value)
        } catch {}
      })

  fill(display, drawDisplay)
  fill(inline, drawInline)
}

console.log(
  JSON.stringify({
    display: display.map(entry => entry.value),
    inline: inline.map(entry => entry.value),
  }),
)
