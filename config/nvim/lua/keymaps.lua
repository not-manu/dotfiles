local api = vim.api
local map = vim.keymap.set
local lsp = vim.lsp.buf

for _, lhs in ipairs { "grn", "gra", "grr", "gri", "grt", "grx" } do
  for _, mode in ipairs { "n", "x" } do
    pcall(vim.keymap.del, mode, lhs)
  end
end

for _, lhs in ipairs { "q:", "q/", "q?" } do
  map("n", lhs, "<Nop>")
end
for _, key in ipairs { "s", "S", "v", "n", "<C-s>", "<C-v>", "<C-n>" } do
  map("n", "<C-w>" .. key, "<Nop>")
end
vim.o.cedit = ""

local function fff(fn, arg)
  return function()
    require("fff")[fn](type(arg) == "function" and arg() or arg)
  end
end

local function listed_except(buf)
  return vim.tbl_filter(function(b)
    return b ~= buf and vim.bo[b].buflisted
  end, api.nvim_list_bufs())
end

local function close(buf)
  buf = buf or api.nvim_get_current_buf()
  if vim.bo[buf].modified then
    local name = vim.fs.basename(api.nvim_buf_get_name(buf))
    local choice = vim.fn.confirm(("Save %s?"):format(name ~= "" and name or "Untitled"), "&Yes\n&No\n&Cancel", 3)
    if choice == 1 then
      local ok, err = pcall(api.nvim_buf_call, buf, vim.cmd.write)
      if not ok then
        return vim.notify(err, vim.log.levels.ERROR)
      end
    elseif choice ~= 2 then
      return
    end
  end
  local fallback = #listed_except(buf) > 0 and "bprevious" or "enew"
  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    api.nvim_win_call(win, function()
      vim.cmd(fallback)
    end)
  end
  if api.nvim_buf_is_valid(buf) then
    api.nvim_buf_delete(buf, { force = true })
  end
end

local function pum(visible, hidden)
  return function()
    return vim.fn.pumvisible() == 1 and visible or hidden()
  end
end

map("n", ";", ":")
map("i", "jk", "<Esc>")
map("", "<C-z>", "<Nop>")
map({ "n", "i", "x" }, "<C-s>", "<Cmd>write<CR>")
map("n", "<Esc>", "<Cmd>nohlsearch<CR>")
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true })
map({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true })

map("n", "<Tab>", "<Cmd>bnext<CR>")
map("n", "<S-Tab>", "<Cmd>bprevious<CR>")
map("n", "<leader>x", function() close() end, { desc = "close buffer" })
map("n", "<leader>X", function()
  for _, buf in ipairs(listed_except(api.nvim_get_current_buf())) do
    close(buf)
  end
end, { desc = "close other buffers" })

map("n", "<C-n>", function() require("tree").toggle() end, { desc = "toggle tree" })
map("n", "<leader>e", function() require("tree").focus() end, { desc = "focus tree" })

map("n", "<leader>f", fff "find_files", { desc = "files" })
map("n", "<leader>F", fff("find_files_in_dir", function() return vim.fn.expand "%:p:h" end), { desc = "files in buffer dir" })
map("n", "<leader>g", fff("find_files", { query = "!git:clean " }), { desc = "changed files" })
local grep = { title = "", prompt = "  \u{f0451}  " }
map("n", "<leader>/", fff("live_grep", grep), { desc = "grep" })
map({ "n", "x" }, "<leader>*", fff("live_grep_under_cursor", grep), { desc = "grep word/selection" })
map("n", "<leader>'", fff "resume", { desc = "resume picker" })
map("n", "<leader>b", ":b ", { desc = "buffers" })

map("n", "gd", lsp.definition)
map("n", "gD", lsp.declaration)
map("n", "gr", lsp.references)
map("n", "gi", lsp.implementation)
map("n", "gy", lsp.type_definition)
map("n", "<leader>k", lsp.hover, { desc = "hover" })
map("n", "<leader>r", lsp.rename, { desc = "rename" })
map({ "n", "x" }, "<leader>a", lsp.code_action, { desc = "code action" })
map("n", "<leader>s", lsp.document_symbol, { desc = "symbols" })
map("n", "<leader>S", lsp.workspace_symbol, { desc = "workspace symbols" })
map("n", "<leader>d", function() vim.diagnostic.setloclist() end, { desc = "diagnostics" })
map("n", "<leader>D", function() vim.diagnostic.setqflist() end, { desc = "workspace diagnostics" })
map("n", "<leader>c", "gcc", { remap = true, desc = "comment" })
map("x", "<leader>c", "gc", { remap = true, desc = "comment" })
map("n", "<leader>w", "<C-w>", { remap = true, desc = "window" })

map({ "i", "s" }, "<Tab>", pum("<C-n>", function()
  return vim.snippet.active { direction = 1 } and "<Cmd>lua vim.snippet.jump(1)<CR>" or "<Tab>"
end), { expr = true })
map({ "i", "s" }, "<S-Tab>", pum("<C-p>", function()
  return vim.snippet.active { direction = -1 } and "<Cmd>lua vim.snippet.jump(-1)<CR>" or "<S-Tab>"
end), { expr = true })
map("i", "<CR>", function()
  return vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1 and "<C-y>" or "<CR>"
end, { expr = true })
