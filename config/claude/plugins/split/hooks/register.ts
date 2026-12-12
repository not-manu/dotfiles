import type { EngineInterface, Register } from 'claude-code'

const quote = (text: string) => `'${text.replaceAll("'", `'\\''`)}'`

const slug = (text: string) =>
  text
    .toLowerCase()
    .replace(/['’]/g, '')
    .split(/[^a-z0-9]+/)
    .filter(Boolean)
    .slice(0, 4)
    .join('-')

const env = async ($: EngineInterface, name: string) =>
  (await $.process.run(['printenv', name])).stdout.trim()

export const register: Register = (on) => {
  on('session.start', async ($, e, next) => {
    const started = await next(e)
    await $.command.register({
      name: 'split',
      description: 'Fork this session into a new tmux pane',
      argumentHint: '[prompt]',
      immediate: true,
      isTerminalOnly: true,
    })
    return started
  })

  on('command.run', { command: 'split' }, async ($, e) => {
    const pane = await env($, 'TMUX_PANE')
    if (!pane) return { text: 'Not inside tmux.', isTextDisplayOnly: true }

    const launcher = (await env($, 'CLAUDE_LAUNCHER')) || 'claude'
    const prompt = e.args.trim()
    const name = slug(prompt) || '"fork-${TMUX_PANE#%}"'
    const claude = [
      launcher,
      '--resume',
      await $.session.id(),
      '--fork-session',
      '--name',
      name,
      ...(prompt ? [quote(prompt)] : []),
    ]
    const split = await $.process.run([
      'tmux',
      'split-window',
      '-h',
      '-t',
      pane,
      '-c',
      await $.session.cwd(),
      '-P',
      '-F',
      '#{pane_id}',
      'zsh',
      '-ic',
      `${claude.join(' ')}; exec zsh`,
    ])
    if (split.exitCode !== 0) return { text: split.stderr.trim(), isTextDisplayOnly: true }

    const fork = split.stdout.trim()
    await $.process.run(['tmux', 'select-layout', '-t', fork, '-E'])
    return { text: `Forked into ${fork}`, isTextDisplayOnly: true }
  })
}
