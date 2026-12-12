import type { On } from 'claude-code'
import { expect, test } from 'claude-code/testing'

const typed = (args: string) => ({
  command: 'split',
  args,
  origin: { kind: 'composer' } as const,
  presentation: { isFullscreen: false, columns: 120 },
})

const run = (stdout: string, exitCode = 0) => ({
  value: { exitCode, stdout, stderr: '', isStdoutTruncated: false, isStderrTruncated: false },
})

const host = (on: On, env: Record<string, string>) => {
  const runs: (readonly string[])[] = []
  on('session.id', () => ({ value: 'session-1' }))
  on('session.cwd', () => ({ value: '/repo' }))
  on('process.run', (_, e) => {
    runs.push(e.argv)
    const [program, name = ''] = e.argv
    if (program === 'printenv') return run(env[name] ?? '', name in env ? 0 : 1)
    return run(name === 'split-window' ? '%2\n' : '')
  })
  return runs
}

test('/split forks the session into a new pane and evens the layout', async ($, on) => {
  const runs = host(on, { TMUX_PANE: '%1', CLAUDE_LAUNCHER: 'ccd' })

  const result = await $.command.run(typed(" add the user's avatar "))

  expect(result.text).toBe('Forked into %2')
  expect(runs.slice(2)).toEqual([
    [
      'tmux',
      'split-window',
      '-h',
      '-t',
      '%1',
      '-c',
      '/repo',
      '-P',
      '-F',
      '#{pane_id}',
      'zsh',
      '-ic',
      `ccd --resume session-1 --fork-session --name add-the-users-avatar 'add the user'\\''s avatar'; exec zsh`,
    ],
    ['tmux', 'select-layout', '-t', '%2', '-E'],
  ])
})

test('/split with no prompt opens the fork idle, named after its pane', async ($, on) => {
  const runs = host(on, { TMUX_PANE: '%1' })

  await $.command.run(typed(''))

  expect(runs[2]?.at(-1)).toBe(
    'claude --resume session-1 --fork-session --name "fork-${TMUX_PANE#%}"; exec zsh',
  )
})

test('/split names the fork after the first words of a long prompt', async ($, on) => {
  const runs = host(on, { TMUX_PANE: '%1' })

  await $.command.run(typed('Fix the login page’s captcha on Android!'))

  expect(runs[2]?.at(-1)).toContain('--name fix-the-login-pages ')
})

test('/split outside tmux says so', async ($, on) => {
  const runs = host(on, {})

  const result = await $.command.run(typed('anything'))

  expect(result.text).toBe('Not inside tmux.')
  expect(runs).toEqual([['printenv', 'TMUX_PANE']])
})
