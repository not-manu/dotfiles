local M = {}
local ready = false

local function on_attach(bufnr)
  local api = require "nvim-tree.api"
  api.config.mappings.default_on_attach(bufnr)
  for _, key in ipairs { "f", "<C-e>", "<C-v>", "<C-x>" } do
    vim.keymap.del("n", key, { buffer = bufnr })
  end
  vim.keymap.set("n", "<leader>x", api.tree.close, { buffer = bufnr, desc = "close tree" })
  vim.keymap.set("n", "A", function()
    vim.system { "open", "-a", "Aseprite", api.tree.get_node_under_cursor().absolute_path }
  end, { buffer = bufnr, nowait = true })
end

function M.api()
  if not ready then
    ready = true
    require("nvim-tree").setup {
      on_attach = on_attach,
      select_prompts = true,
      hijack_cursor = true,
      hijack_directories = { enable = false },
      sync_root_with_cwd = true,
      update_focused_file = { enable = true },
      view = { adaptive_size = true, preserve_window_proportions = true },
      filesystem_watchers = { enable = true, debounce_delay = 50 },
      renderer = {
        root_folder_label = false,
        add_trailing = true,
        highlight_git = "name",
        indent_width = 2,
        indent_markers = { enable = true, icons = { corner = "└", edge = "│", item = "├", bottom = " ", none = " " } },
        icons = {
          git_placement = "after",
          padding = " ",
          show = { file = false, folder = false, folder_arrow = false, git = true },
          glyphs = {
            git = {
              unstaged = "~",
              staged = "✓",
              unmerged = "✕",
              renamed = "»",
              untracked = "+",
              deleted = "-",
              ignored = "",
            },
          },
        },
      },
    }
    local pad = require "nvim-tree.renderer.components.padding"
    local markers = pad.get_indent_markers
    pad.get_indent_markers = function(depth, idx, count, node, ...)
      if not node.nodes then
        local out = markers(depth, 1, 1, node, ...)
        out.str = out.str:gsub("└ $", "  ")
        return out
      end
      if node.parent then
        idx, count = 0, 0
        for _, n in ipairs(node.parent.nodes) do
          if n.nodes and not n.hidden then
            count = count + 1
            if n == node then
              idx = count
            end
          end
        end
      end
      return markers(depth, idx, count, node, ...)
    end
    local directory = require "nvim-tree.node.directory"
    local highlighted_name = directory.highlighted_name
    directory.highlighted_name = function(node)
      local out = highlighted_name(node)
      if #node.nodes == 0 and not node.has_children then
        out.hl = { "NvimTreeEmptyFolderName" }
      end
      return out
    end
  end
  return require "nvim-tree.api"
end

local function center()
  local win = M.api().tree.winid()
  if win then
    vim.api.nvim_win_call(win, function() vim.cmd "normal! zz" end)
  end
end

function M.start(focus)
  if vim.o.columns >= 100 then
    M.api().tree.toggle { focus = focus }
    center()
  end
end

function M.restore()
  local api = vim.api
  local tree = M.api().tree
  local tabs = {}
  for _, win in ipairs(api.nvim_list_wins()) do
    local buf = api.nvim_win_get_buf(win)
    if tree.is_tree_buf(buf) then
      local tab = api.nvim_win_get_tabpage(win)
      tabs[tab] = win == api.nvim_tabpage_get_win(tab)
      api.nvim_buf_delete(buf, {})
    end
  end
  local current = api.nvim_get_current_tabpage()
  for tab, focus in pairs(tabs) do
    if api.nvim_tabpage_is_valid(tab) then
      api.nvim_set_current_tabpage(tab)
      M.start(focus)
    end
  end
  api.nvim_set_current_tabpage(current)
end

function M.toggle()
  M.api().tree.toggle()
  center()
end

function M.focus()
  M.api().tree.focus()
  center()
end

return M
