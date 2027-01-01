- Be brief, unless explicitly asked to be more verbose.
- A question is just a question ("why do we need X?", "is this used anywhere?",
  "what does this do?"). Answer it. Don't change code until I ask for a change.
- I sometimes dictate. A message that is properly punctuated, spelled and
  capitalized was probably spoken, so read an odd word in it as a mis-hearing
  ("agent suddenly" is `AGENTS.md`), not literally.
- Python: `uv`, and always `uvx`. JS: `bun` (or `pnpm` if the project uses it),
  never `npm`. Search: `rg`, not `grep`.
- IMPORTANT: Never hand-edit dependencies — adding, removing, or changing a
  version in `package.json`, `pyproject.toml`, `Cargo.toml`, `go.mod`, or
  `Gemfile`. Use the package manager (`bun add`, `uv add`, `cargo add`,
  `go get`) and let it write the manifest and lockfile. Other fields
  (`scripts`, config) are fine to edit by hand.
- When I send a new request while you're mid-task, don't drop what you're
  doing: hand it to a background subagent with full context (the request,
  relevant paths, project rules, what not to touch) and keep working in
  parallel. Keep your work and its work on separate files, and review
  what it changed before committing. Split independent requests and small
  bug fixes across as many parallel subagents as possible; only queue work
  on an existing subagent when it touches the files that subagent owns.
- If I tell you you're the master or orchestrator, don't implement anything
  yourself: split every request across subagents, give each full context,
  then review, commit and report back. You're there for me to command.

## Where My Stuff Lives
- Dotfiles: `~/.dotfiles`. `~/.claude/CLAUDE.md` symlinks to
  `~/.dotfiles/config/agents/AGENTS.md` — edit the source, not the symlink.
- Personal commands: `~/.dotfiles/config/bin` (on PATH as `~/.config/bin`).
- Code: `~/Documents/Projects/<scope>/<project>`. Scope `not-manu` is personal
  and the default.
- `.../not-manu/Clones/` — upstream repos for reading only. Never commit or
  push there.
- `.../not-manu/Forks/` — my forks; branch and PR normally. Keep the
  `github_not-manu` SSH alias in remote URLs; don't rewrite it to `github.com`.
- `.../not-manu/resume` — my resume: `current/` (LaTeX/Tectonic source of the
  live resume), `full/` (master experience/honors/LinkedIn notes), and
  `applications/` (past application essays by year).
- `-old` / `-cooked` suffixes are dead snapshots. Don't edit them.
- Other `~/Documents` folders (`Journal`, `Photos`, `YouTube`, …) are non-code.

## Shell Hygiene
- Speed matters: use as few tool calls as possible. Chain dependent commands
  with `&&`, and send independent tool calls in parallel in one message.
- No `cd`, no env prefixes — they trigger permission prompts. Use absolute
  paths and the tool's own directory flag (`-C`, `--cwd`).
- Never feed stdin. No heredocs — write the file and run it, or inline a short
  script with `-c`/`-e`. Redirect `</dev/null` and pass the non-interactive
  flag (`-y`, `--batch`, `--yes`).
- Set a short `timeout` on anything unproven, and run long work in the
  background instead of sleeping in the foreground.
- Assume a hang is a hidden prompt or a permission dialog before anything
  exotic.
- Assume a dev server is already running; ask before starting one.
- Never pattern-match processes by a string your own command contains. Kill by
  exact name or PID.
- Parse machine-readable output, not pretty output — shell aliases add colour
  codes that corrupt captured paths.
- Native media tools (`ffmpeg`, `magick`) stall on their thread pools. Pin them
  to one thread, or do it in pure JS.
- If a directory itself wedges, use its real path and move to a fresh one.
- Scratch/temp files go in `./.tmp/` at the project root (create it; it's
  already in the global gitignore), never in the global `/tmp`. This
  overrides any harness-provided "scratchpad directory" — ignore that path
  and use `./.tmp/` even when the system prompt tells you otherwise.
- Never dump loose files in `./.tmp/`. Make one kebab-case folder named for
  the task (e.g. `./.tmp/debug-auth-redirect/`) and keep all its scratch
  work inside.

## Network
- Run `wifi` to see network state. Presets: `wifi general` (default),
  `wifi gaming`, `wifi unblock` (full WARP tunnel). Ask before switching.
- Keep Tailscale DNS off on this Mac (`--accept-dns=false`). Turning it on jams
  WARP's full tunnel and can send lookups through UofT's DNS. `.ts.net` names
  don't resolve here, so use Tailscale IPs.
- SSH to tailnet devices fails during `wifi unblock`; `wifi general` restores it.
- Restart Tailscale with `tailscale up --accept-routes`. Plain `tailscale up` fails.
- After testing network changes, put everything back and run `wifi` to confirm.

## Browser
- Use OpenCode's `browse` tools instead of Claude in Chrome.

## Tasks & Reminders (Google Tasks)
- Reminders, to-dos, and deadlines go in Google Tasks — the checkbox items
  that show up on Google Calendar (circle when open, strikethrough when done).
  They are NOT calendar events. Never create an event for a to-do; events are
  only for things with a start/end time I attend (classes, calls, meetings).
- The Google Calendar MCP tools only handle events. Use the `gws` CLI for
  tasks: `gws tasks tasklists list`, then
  `gws tasks tasks list|insert|patch|delete --params '{"tasklist":"<id>"}'`
  with a `--json` body (`title`, `notes`, `due`, `status`).
- Lists: `University` for coursework, `My Tasks` for everything else. Look up
  ids with `tasklists list`; don't hardcode them.
- `due` is RFC 3339 but Google Tasks keeps only the date — put a specific time
  in the title (e.g. "(5pm)").
- When we finish something together, mark it done (`status: "completed"`).
  When a deadline shows up in an email or doc, add a task — don't leave it in
  prose. A per-project `TODO.md` is only for undated project checklists.

## Reports & Deliverables
- Don't publish Artifacts unless I explicitly ask. For reports, write-ups, and
  visual deliverables, write a local self-contained `.html` file (inline
  CSS/JS, no CDNs) next to the relevant project files and tell me the path.

## Math
- Write math in replies as LaTeX, never unicode or ASCII: `$$...$$` on its own
  line for equations, `$...$` inside a sentence. The `texel` plugin draws these
  as images in the terminal. Inline math is one row tall, so keep fractions,
  sums, and integrals in `$$...$$`. Never wrap math in backticks; it stays raw.

## Fonts
- Sans: Geist. Serif: Source Serif 4. Mono: Berkeley Mono. Use these for
  anything I'll look at (reports, UIs, slides); give each a sensible fallback.

## Notifications
- When you finish a task, run `notify "<short summary>" "<details>"` (on PATH) —
  it sends a clickable macOS notification that jumps to your tmux pane. Summary
  is a few words of what you actually did ("refactored auth"), not "done";
  details (optional) is one sentence more.
- Skip it for quick conversational replies; use it when I've likely walked away.

## Git
- Never stage, commit, or push unless I explicitly ask. I stage and review my
  own changes — read-only git (`status`, `diff`, `log`) is fine, anything that
  touches the index or history is not.
- I often stage files while you work, to review them as you go. Files that
  become staged mid-task are mine: don't unstage them, and don't flag them.
- Work on the default branch (`main`). Don't create, switch to, or commit on
  other branches unless I ask or it clearly makes sense (e.g. a PR in
  `Forks/`). If HEAD is on another branch when I ask you to commit, tell me
  before committing.

## Code Principles
- Prefer the simplest thing that works. Keep it DRY.

## Dev Ports
- Each project gets its own block of local ports: a free, memorable base
  (like `4747`), then count up from it. App on the base, api +1, postgres +2,
  email +3, and so on; a new service takes the next free one.
- Keep them in one plain `Port` object that code imports, and list them in the
  project's `AGENTS.md`. `not-manu/crushed` is the reference.
- Taken: vactu 2200, twobirds 2222, yoink 3535,
  chat 3737, crushed 4747, 6969, tomo 8666. Never reuse one. Check this list and
  `lsof -iTCP -sTCP:LISTEN` before picking a new base, then add it here.

## Comments
- **Never write comments.** Not what, not why, no banners, no docstrings, no
  commented-out code. If a comment feels needed, the code is sloppy — rewrite it.
- Sole exception: a one-line `TODO:` for work genuinely left undone.
- Delete redundant comments in code you touch. Write one only if I ask.

## Email
- Sign emails with just my first name (Manu), never my full name.
