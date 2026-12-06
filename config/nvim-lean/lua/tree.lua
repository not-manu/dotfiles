local M = {}
local ready = false

local function on_attach(bufnr)
  local api = require "nvim-tree.api"
  api.config.mappings.default_on_attach(bufnr)
  for _, key in ipairs { "f", "<C-e>" } do
    vim.keymap.del("n", key, { buffer = bufnr })
  end
end

function M.api()
  if not ready then
    ready = true
    require("nvim-tree").setup {
      on_attach = on_attach,
      hijack_cursor = true,
      sync_root_with_cwd = true,
      update_focused_file = { enable = true },
      view = { adaptive_size = true, preserve_window_proportions = true },
      filesystem_watchers = { enable = true, debounce_delay = 50 },
      renderer = {
        root_folder_label = false,
        highlight_git = "name",
        indent_markers = { enable = true },
        icons = {
          glyphs = {
            default = "󰈚",
            folder = {
              default = "\u{e5ff}",
              open = "\u{e5fe}",
              empty = "\u{f114}",
              empty_open = "\u{f115}",
              symlink = "\u{f482}",
            },
            git = { unmerged = "\u{e727}" },
          },
        },
      },
    }
  end
  return require "nvim-tree.api"
end

function M.toggle()
  M.api().tree.toggle()
end

function M.focus()
  M.api().tree.focus()
end

return M
