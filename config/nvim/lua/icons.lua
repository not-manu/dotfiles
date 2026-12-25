local api = vim.api
local ext = require "ext"

local default = "\u{f15b}"

local names = {
  ["\u{e616}"] = { "package.json", "package-lock.json", ".npmrc", ".npmignore" },
  ["\u{e6a7}"] = { "yarn.lock" },
  ["\u{e792}"] = { "wrangler.jsonc", "wrangler.json", "wrangler.toml", "worker-configuration.d.ts" },
  ["\u{e673}"] = { "Makefile", "makefile", "GNUmakefile", "Justfile", "justfile" },
  ["\u{e794}"] = { "CMakeLists.txt" },
  ["\u{e605}"] = { "Gemfile", "Rakefile" },
  ["\u{e66e}"] = { "Jenkinsfile" },
  ["\u{e627}"] = { "go.mod", "go.sum" },
  ["\u{e623}"] = { "favicon.ico" },
  ["\u{e65d}"] = { ".gitignore", ".gitattributes", ".gitmodules", ".gitkeep", ".git-blame-ignore-revs" },
  ["\u{e65c}"] = { ".gitlab-ci.yml" },
  ["\u{f179}"] = { ".DS_Store" },
  ["\u{e652}"] = { ".editorconfig" },
  ["\u{e6b4}"] = { ".prettierrc", ".prettierignore" },
  ["\u{e655}"] = { ".eslintrc", ".eslintignore" },
  ["\u{e62b}"] = { ".vimrc" },
  ["\u{e6b9}"] = { ".zshrc", ".zshenv", ".zprofile" },
  ["\u{e691}"] = { ".bashrc", ".bash_profile", ".profile" },
  ["\u{e65b}"] = { "CODEOWNERS" },
  ["\u{e650}"] = { "Dockerfile", "docker-compose.yml", "docker-compose.yaml", ".dockerignore" },
  ["\u{e60a}"] = { "LICENSE", "LICENSE.md", "LICENSE.txt", "LICENCE", "COPYING" },
  ["\u{e69d}"] = { "tsconfig.json", "tsconfig.base.json", "tsconfig.build.json", "tsconfig.app.json", "tsconfig.node.json" },
  ["\u{e615}"] = { ".env", ".env.local", ".env.example", ".envrc" },
}

local prefixes = {
  ["\u{e650}"] = { "dockerfile", "docker-compose." },
  ["\u{e60a}"] = { "license", "licence" },
  ["\u{e69d}"] = { "tsconfig." },
  ["\u{e655}"] = { "eslint.config.", ".eslintrc." },
  ["\u{e6b4}"] = { "prettier.config.", ".prettierrc." },
  ["\u{e6a3}"] = { "webpack.config." },
  ["\u{e689}"] = { "rollup.config." },
  ["\u{e615}"] = { ".env" },
}

local extensions = {
  ["\u{e68b}"] = { "rs" },
  ["\u{e628}"] = { "ts", "mts", "cts" },
  ["\u{e625}"] = { "tsx", "jsx" },
  ["\u{e60c}"] = { "js", "mjs", "cjs" },
  ["\u{e606}"] = { "py", "pyi" },
  ["\u{e678}"] = { "ipynb" },
  ["\u{e627}"] = { "go" },
  ["\u{e620}"] = { "lua" },
  ["\u{e614}"] = { "css" },
  ["\u{e603}"] = { "scss", "sass" },
  ["\u{e60b}"] = { "less", "json", "jsonc", "json5" },
  ["\u{e600}"] = { "styl" },
  ["\u{e60e}"] = { "html", "htm" },
  ["\u{e6b3}"] = { "astro" },
  ["\u{e697}"] = { "svelte" },
  ["\u{e6a0}"] = { "vue" },
  ["\u{e691}"] = { "sh", "bash", "fish", "ksh" },
  ["\u{e6b9}"] = { "zsh" },
  ["\u{e683}"] = { "ps1", "psm1" },
  ["\u{e629}"] = { "bat", "cmd" },
  ["\u{e6a9}"] = { "zig", "zon" },
  ["\u{e699}"] = { "swift" },
  ["\u{e634}"] = { "kt", "kts" },
  ["\u{e605}"] = { "rb", "gemspec", "rake" },
  ["\u{e604}"] = { "erb" },
  ["\u{f313}"] = { "nix" },
  ["\u{e649}"] = { "c", "h", "m" },
  ["\u{e646}"] = { "cpp", "cc", "cxx", "hpp", "hh", "mm" },
  ["\u{e648}"] = { "cs" },
  ["\u{e65a}"] = { "fs", "fsx" },
  ["\u{e66d}"] = { "java", "jar" },
  ["\u{e660}"] = { "gradle" },
  ["\u{e68e}"] = { "scala", "sc" },
  ["\u{e68d}"] = { "sbt" },
  ["\u{e775}"] = { "groovy" },
  ["\u{e642}"] = { "clj", "cljs", "cljc", "edn" },
  ["\u{e62d}"] = { "ex" },
  ["\u{e653}"] = { "exs", "heex" },
  ["\u{e7b1}"] = { "erl", "hrl" },
  ["\u{e62c}"] = { "elm" },
  ["\u{e61f}"] = { "hs" },
  ["\u{e67a}"] = { "ml", "mli" },
  ["\u{e677}"] = { "nim" },
  ["\u{e62f}"] = { "cr" },
  ["\u{e651}"] = { "d" },
  ["\u{e6ac}"] = { "v" },
  ["\u{e64c}"] = { "dart" },
  ["\u{e624}"] = { "jl" },
  ["\u{e68a}"] = { "r", "rmd" },
  ["\u{e67e}"] = { "pl", "pm" },
  ["\u{e608}"] = { "php" },
  ["\u{e632}"] = { "el" },
  ["\u{e6b0}"] = { "lisp" },
  ["\u{e6b1}"] = { "scm", "rkt" },
  ["\u{e62b}"] = { "vim" },
  ["\u{e637}"] = { "asm", "s" },
  ["\u{e6a1}"] = { "wasm" },
  ["\u{e6a2}"] = { "wat" },
  ["\u{e69a}"] = { "tf", "tfvars", "hcl" },
  ["\u{e662}"] = { "graphql", "gql" },
  ["\u{e684}"] = { "prisma" },
  ["\u{e69b}"] = { "tex", "sty", "cls", "bib" },
  ["\u{f1b2}"] = { "glsl", "vert", "frag", "wgsl", "hlsl", "metal" },
  ["\u{e6b2}"] = { "toml" },
  ["\u{e619}"] = { "xml", "plist", "xsd" },
  ["\u{e615}"] = { "yaml", "yml", "ini", "conf", "cfg", "properties", "env" },
  ["\u{e609}"] = { "md", "mdx", "mdenc", "markdown" },
  ["\u{e633}"] = { "org" },
  ["\u{f15c}"] = { "txt", "text", "rst", "log" },
  ["\u{e672}"] = { "lock" },
  ["\u{f084}"] = { "pem", "crt", "cer", "key", "pub" },
  ["\u{e64d}"] = { "sql", "db", "sqlite", "sqlite3" },
  ["\u{e64a}"] = { "csv", "tsv" },
  ["\u{e698}"] = { "svg" },
  ["\u{e67f}"] = { "psd" },
  ["\u{e669}"] = { "ai" },
  ["\u{e7da}"] = { "fig" },
  ["\u{e766}"] = { "blend" },
  ["\u{e60d}"] = { "png", "jpg", "jpeg", "gif", "webp", "avif", "ico", "bmp", "tiff", "heic", "aseprite", "ase" },
  ["\u{e67d}"] = { "pdf" },
  ["\u{e6a5}"] = { "docx", "doc" },
  ["\u{e6a6}"] = { "xlsx", "xls" },
  ["\u{f1c4}"] = { "pptx", "ppt" },
  ["\u{f02d}"] = { "epub" },
  ["\u{e69f}"] = { "mp4", "mov", "mkv", "webm", "avi" },
  ["\u{e638}"] = { "mp3", "wav", "flac", "ogg", "m4a", "aac" },
  ["\u{e6aa}"] = { "zip", "tar", "gz", "tgz", "xz", "bz2", "zst", "7z", "rar", "dmg" },
  ["\u{e659}"] = { "ttf", "otf", "woff", "woff2" },
  ["\u{f440}"] = { "patch", "diff" },
}

local function invert(groups)
  local out = {}
  for glyph, keys in pairs(groups) do
    for _, key in ipairs(keys) do
      out[key:lower()] = glyph
    end
  end
  return out
end

local by_name, by_prefix, by_ext = invert(names), invert(prefixes), invert(extensions)

local M = {
  names = vim.iter(vim.tbl_values(names)):flatten():totable(),
  extensions = vim.tbl_keys(by_ext),
  folder = "\u{e5ff}",
  folder_open = "\u{e5fe}",
}

local function prefixed(map, name)
  for prefix, value in pairs(map) do
    if vim.startswith(name, prefix) then
      return value
    end
  end
end

function M.get(name)
  local lower = name:lower()
  local suffix = lower:match "%.([^.]+)$" or ""
  local key = ext.by_name[name] or prefixed(ext.by_prefix, lower) or ext.by_ext[suffix]
  key = ext.colors[key] and key or "text"
  return by_name[lower] or prefixed(by_prefix, lower) or by_ext[suffix] or default, "FileIcon_" .. key, ext.colors[key]
end

function M.statusline(path, hl)
  local glyph, icon_hl = M.get(vim.fs.basename(path))
  return ("%%#%s#%s %%#%s#%s"):format(icon_hl, glyph, hl, (path:gsub("%%", "%%%%")))
end

local function define()
  for key, fg in pairs(ext.colors) do
    api.nvim_set_hl(0, "FileIcon_" .. key, { fg = fg })
  end
end

define()
api.nvim_create_autocmd("ColorScheme", { callback = define })

return M
