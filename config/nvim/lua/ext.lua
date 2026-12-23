local api = vim.api

local colors = {
  rust = "#BC5215",
  cloudflare = "#FF5F08",
  react = "#58C4DC",
  typescript = "#3178C6",
  javascript = "#EC8B49",
  python = "#5A9FD4",
  go = "#00ACD7",
  lua = "#6F6FE0",
  css = "#9966CC",
  html = "#CB6120",
  astro = "#F041FF",
  svelte = "#B74583",
  vue = "#24837B",
  bash = "#2F968D",
  zig = "#F9AE77",
  swift = "#E47DA8",
  kotlin = "#7F52FF",
  ruby = "#A02F6F",
  nix = "#7EBAE4",
  cpp = "#659AD2",
  latex = "#008080",
  glsl = "#5586A4",
  docker = "#6172FF",
  data = "#CE5D97",
  sql = "#3AA99F",
  text = "#878580",
  markdown = "#A699D0",
  dim = "#575653",
  image = "#DA702C",
  document = "#8B7EC8",
  media = "#5ABDAC",
}

local by_ext = {
  rs = "rust",
  ts = "typescript", mts = "typescript", cts = "typescript",
  tsx = "react", jsx = "react",
  js = "javascript", mjs = "javascript", cjs = "javascript",
  py = "python", pyi = "python",
  go = "go",
  lua = "lua",
  css = "css", scss = "css",
  html = "html",
  astro = "astro",
  svelte = "svelte",
  vue = "vue",
  sh = "bash", bash = "bash", zsh = "bash",
  zig = "zig",
  swift = "swift",
  kt = "kotlin", kts = "kotlin",
  rb = "ruby",
  nix = "nix",
  c = "c", h = "c",
  cpp = "cpp", cc = "cpp", hpp = "cpp",
  java = "java",
  tex = "latex", sty = "latex", cls = "latex",
  glsl = "glsl", vert = "glsl", frag = "glsl",
  json = "data", jsonc = "data", toml = "data", yaml = "data", yml = "data",
  md = "markdown", mdx = "markdown", mdenc = "markdown", txt = "text",
  lock = "dim",
  sql = "sql",
  png = "image", jpg = "image", jpeg = "image", gif = "image", webp = "image", avif = "image",
  ico = "image", bmp = "image", tiff = "image", heic = "image", svg = "image",
  aseprite = "image", ase = "image", psd = "image", fig = "image", blend = "image",
  pdf = "document", docx = "document", pptx = "document", xlsx = "document", epub = "document",
  csv = "data", tsv = "data",
  mp4 = "media", mov = "media", mkv = "media", webm = "media",
  mp3 = "media", wav = "media", flac = "media", ogg = "media", m4a = "media",
  zip = "dim", tar = "dim", gz = "dim", tgz = "dim", xz = "dim", ["7z"] = "dim", dmg = "dim",
  ttf = "text", otf = "text", woff = "text", woff2 = "text",
}

local by_name = {
  ["wrangler.jsonc"] = "cloudflare",
  ["wrangler.json"] = "cloudflare",
  ["wrangler.toml"] = "cloudflare",
  ["worker-configuration.d.ts"] = "cloudflare",
  ["Dockerfile"] = "docker",
}

local M = { colors = colors, by_ext = by_ext, by_name = by_name }

function M.span(name)
  local key = by_name[name]
  local ext = name:match "%.d%.ts$" or name:match "^.+(%.[^.]+)$"
  key = key or (ext and by_ext[ext:match "[^.]+$"]) or (name:sub(1, 1) == "." and "text")
  if not key or not colors[key] then
    return
  end
  local start = ext and #name - #ext or 0
  return start, "FileExt_" .. key
end

function M.statusline(name, hl)
  local base = name:match "[^/]+$" or name
  local start, ext_hl = M.span(base)
  local escaped = function(s)
    return (s:gsub("%%", "%%%%"))
  end
  if not start then
    return escaped(name)
  end
  start = start + #name - #base
  return escaped(name:sub(1, start)) .. "%#" .. ext_hl .. "#" .. escaped(name:sub(start + 1)) .. "%#" .. hl .. "#"
end

local function dim(hex)
  local bg = { 0x10, 0x0F, 0x0F }
  local out = "#"
  for i = 1, 3 do
    local c = tonumber(hex:sub(i * 2, i * 2 + 1), 16)
    out = out .. ("%02X"):format(math.floor(c * 0.6 + bg[i] * 0.4))
  end
  return out
end

local function define()
  for key, fg in pairs(colors) do
    api.nvim_set_hl(0, "FileExt_" .. key, { fg = fg })
    api.nvim_set_hl(0, "FileExtDim_" .. key, { fg = dim(fg) })
  end
end

define()
api.nvim_create_autocmd("ColorScheme", { callback = define })

local function tree_name(line, node)
  if not node or node.nodes then
    return
  end
  local s = line:find(node.name, 1, true)
  return s and s - 1, node.name
end

local function list_name(line)
  if line:find "^%s" then
    return
  end
  local s, name = line:gsub("%s+$", ""):match "()([^/]+)$"
  return s and s - 1, name
end

local ns = api.nvim_create_namespace "file_ext"
local tree_nodes

api.nvim_set_decoration_provider(ns, {
  on_win = function(_, _, buf)
    local ft = vim.bo[buf].filetype
    tree_nodes = nil
    if ft == "NvimTree" then
      local core = require "nvim-tree.core"
      local explorer = core.get_explorer()
      tree_nodes = explorer and explorer:get_nodes_by_line(core.get_nodes_starting_line())
    end
    return ft == "NvimTree" or ft == "fff_list"
  end,
  on_line = function(_, _, buf, row)
    local node = tree_nodes and tree_nodes[row + 1]
    local ignored = node and node:is_git_ignored()
    if node and node.git_status and node.git_status.file and not ignored then
      return
    end
    local line = api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
    local col, name
    if tree_nodes then
      col, name = tree_name(line, node)
    else
      col, name = list_name(line)
    end
    if not col then
      return
    end
    local start, hl = M.span(name)
    if start then
      api.nvim_buf_set_extmark(buf, ns, row, col + start, {
        end_col = col + #name,
        hl_group = ignored and hl:gsub("^FileExt_", "FileExtDim_") or hl,
        priority = 300,
        ephemeral = true,
      })
    end
  end,
})

return M
