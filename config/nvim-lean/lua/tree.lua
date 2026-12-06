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
        add_trailing = true,
        special_files = {},
        highlight_git = "name",
        indent_width = 2,
        indent_markers = { enable = true, icons = { corner = "│", edge = "│", item = "│", bottom = " ", none = " " } },
        icons = {
          git_placement = "after",
          padding = " ",
          show = { file = false, folder = false, folder_arrow = true, git = true },
          glyphs = {
            folder = { arrow_closed = "+", arrow_open = "-" },
            git = {
              unstaged = "M",
              staged = "S",
              unmerged = "U",
              renamed = "R",
              untracked = "?",
              deleted = "D",
              ignored = "!",
            },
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
