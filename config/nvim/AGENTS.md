# nvim

Minimal, hacker-style Neovim 0.12 config. No icons, plain ASCII glyphs, Flexoki palette.

## File colors instead of icons

Files are identified by color, not icons. `lua/ext.lua` is the single source of truth:

- `colors`: named color keys → hex
- `by_ext`: extension → color key
- `by_name`: exact filename → color key (beats `by_ext`)

Only the extension part of a name is colored (`main.`**`rs`**), so the name itself stays readable. Dotfiles (`.gitignore`, `.env`) are plain `text` gray. Nothing is highlighted just for being special (no README/package.json emphasis): `json` is `json` everywhere.

The same table colors the tabline, statusline, nvim-tree, the fff picker list, and eza in the shell (`config/eza/generate.lua` reads `ext.lua` and writes `config/eza/theme.yml` — rerun it with `nvim -l config/eza/generate.lua` after editing). mg (`~/Documents/Projects/not-manu/mg`) keeps its own copy, and its `theme::tests::matches_dotfiles_ext_lua` test fails when the two drift, so update mg alongside any change here.

### Choosing a color

1. Use the language or tool's current official brand color, looked up from the brand's own site or logo, not from memory. Examples: Rust, TypeScript blue, React cyan, Cloudflare orange for `wrangler.*` and `worker-configuration.d.ts`.
2. With no clear brand, pick from Flexoki (`colors/flexoki.lua`): data formats (`json`, `yaml`, `toml`) magenta, `sql` cyan, `md` purple, images orange, documents purple, media cyan.
3. Group by kind rather than inventing a color per extension. Plain text and dotfiles are `#878580` (Flexoki tx2), which stays readable on dark backgrounds.

### Red, yellow and green are reserved for git

nvim-tree (`highlight_git = "name"`), mini.diff signs, lazygit, and starship use red, yellow and green for git state (deleted/conflict, modified, added). A file colored in one of those hues looks like it has git changes, so no extension may use them.

- Off-limits: anything that reads as red, yellow or green, including Flexoki red `#D14D41`, yellow `#D0A215`, green `#879A39` and nearby brand hues.
- In nvim-tree, a file with a git status shows its whole name in the git color, with no extension color. `ext.lua` skips any tree line whose nvim-tree node has a git status. Ignored files are the exception: they keep their extension color, blended 40% toward the background (`FileExtDim_*`), and ignored folders use the same blend of blue.
- If a brand color is red, yellow or green, shift it to the closest allowed hue (orange, magenta, cyan, blue, purple) or fall back to Flexoki. That's why rust, html, javascript and zig use Flexoki oranges, swift, svelte and ruby magentas, and vue and bash cyans.

## Style rules

- No icons or nerd-font glyphs anywhere: use ASCII (`+ - > * ~`).
- Grays used for text must stay readable: `#878580` minimum on dark backgrounds, never `#575653` or darker for text people need to read.
- tmux, lazygit, eza and starship share this palette; keep them in sync.
