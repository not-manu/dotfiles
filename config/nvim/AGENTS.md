# nvim

Minimal, hacker-style Neovim 0.12 config. File icons, plain ASCII for everything else, Flexoki palette.

## File icons

Files get a nerd-font icon in their type's color; the name itself stays plain. Folders are blue, with one glyph for closed and one for open.

- `lua/ext.lua`: colors. `colors` maps color keys → hex, `by_ext` and `by_name` map extensions and exact filenames → color key. Anything unlisted is `text` gray.
- `lua/icons.lua`: glyphs, by exact name, then prefix, then extension.
- `lua/nvim-web-devicons.lua`: a local stand-in for the plugin, so nvim-tree and fff use our icons. Don't install the real one.

The same tables drive the tabline, statusline, nvim-tree, the fff picker list, and eza in the shell (`config/eza/generate.lua` writes `config/eza/theme.yml`; rerun it with `nvim -l config/eza/generate.lua` after editing). mg (`~/Documents/Projects/not-manu/mg`) keeps its own copies in `src/theme.rs` and `src/icons.rs`, so update mg alongside any change here.

### Choosing a color

1. Use the language or tool's current official brand color, looked up from the brand's own site or logo, not from memory. Examples: Rust, TypeScript blue, React cyan, Cloudflare orange for `wrangler.*` and `worker-configuration.d.ts`.
2. With no clear brand, pick from Flexoki (`colors/flexoki.lua`): data formats (`json`, `yaml`, `toml`) magenta, `sql` cyan, `md` purple, images orange, documents purple, media cyan.
3. Group by kind rather than inventing a color per extension. Plain text and dotfiles are `#878580` (Flexoki tx2), which stays readable on dark backgrounds.

### Red, yellow and green are reserved for git

nvim-tree (`highlight_git = "name"`), mini.diff signs, lazygit, and starship use red, yellow and green for git state (deleted/conflict, modified, added). An icon in one of those hues looks like it has git changes, so no file type may use them.

- Off-limits: anything that reads as red, yellow or green, including Flexoki red `#D14D41`, yellow `#D0A215`, green `#879A39` and nearby brand hues.
- In nvim-tree, git state colors the name and the icon keeps its type color. Ignored files and folders dim both.
- If a brand color is red, yellow or green, shift it to the closest allowed hue (orange, magenta, cyan, blue, purple) or fall back to Flexoki. That's why rust, html, javascript and zig use Flexoki oranges, swift, svelte and ruby magentas, and vue and bash cyans.

## Style rules

- Nerd-font glyphs only for file and folder icons and the picker prompts. Everything else is ASCII (`+ - > * ~`).
- Grays used for text must stay readable: `#878580` minimum on dark backgrounds, never `#575653` or darker for text people need to read.
- tmux, lazygit, eza and starship share this palette; keep them in sync.
