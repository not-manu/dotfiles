local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("lean", {})

local function single_editor(tab)
  local api = vim.api
  if not api.nvim_tabpage_is_valid(tab) then
    return
  end
  local editors = vim.tbl_filter(function(win)
    local buf = vim.bo[api.nvim_win_get_buf(win)]
    return vim.fn.win_gettype(win) == "" and not vim.wo[win].diff
      and buf.buftype == "" and buf.buflisted and (buf.bufhidden == "" or buf.bufhidden == "hide")
  end, api.nvim_tabpage_list_wins(tab))
  local current = api.nvim_tabpage_get_win(tab)
  local keep = vim.list_contains(editors, current) and current or editors[1]
  for _, win in ipairs(editors) do
    if win ~= keep then
      api.nvim_win_hide(win)
    end
  end
end

au("WinNew", {
  group = group,
  callback = function()
    if vim.v.vim_did_enter == 1 and vim.fn.win_gettype() == "" then
      local tab = vim.api.nvim_get_current_tabpage()
      vim.schedule(function() single_editor(tab) end)
    end
  end,
})

au("VimEnter", {
  group = group,
  nested = true,
  callback = function()
    local ft = vim.bo.filetype
    if vim.o.diff or ft == "gitcommit" or ft == "gitrebase" or vim.g.read_stdin then
      return
    end
    local resumed = vim.v.this_session ~= ""
    local dir = vim.fn.argc() == 1 and vim.fn.isdirectory(vim.fn.argv(0)) == 1
    vim.g.session = dir or vim.fn.argc() == 0
    if dir then
      local buf = vim.fn.bufnr(vim.fn.argv(0))
      if not resumed then
        vim.cmd.cd(vim.fn.argv(0))
        vim.cmd.enew()
      end
      vim.cmd "%argdelete"
      vim.api.nvim_buf_delete(buf, {})
    end
    if resumed then
      require("tree").restore()
    else
      local restored = vim.g.session and require("session").restore()
      require("tree").start(vim.g.session and not restored)
    end
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
      single_editor(tab)
    end
  end,
})

au("VimLeavePre", {
  group = group,
  callback = function()
    if vim.g.session then
      require("session").save()
    end
  end,
})

au("StdinReadPre", {
  group = group,
  callback = function()
    vim.g.read_stdin = true
  end,
})

au("QuitPre", {
  group = group,
  callback = function()
    if vim.fn.win_gettype() == "popup" then
      return
    end
    local wins = vim.tbl_filter(function(win)
      return vim.api.nvim_win_get_config(win).relative == ""
    end, vim.api.nvim_tabpage_list_wins(0))
    local tree = vim.tbl_filter(function(win)
      return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree"
    end, wins)
    if #wins ~= 2 or #tree ~= 1 then
      return
    end
    for _, win in ipairs(wins) do
      if win ~= vim.api.nvim_get_current_win() then
        vim.api.nvim_win_close(win, true)
      end
    end
  end,
})

au("CmdlineChanged", {
  group = group,
  pattern = ":",
  callback = function()
    vim.fn.wildtrigger()
  end,
})

au({ "FocusGained", "BufEnter", "TermLeave" }, {
  group = group,
  callback = function()
    if vim.fn.getcmdwintype() == "" then
      vim.cmd "silent! checktime"
    end
  end,
})

au("InsertEnter", {
  group = group,
  callback = function(ev)
    vim.bo[ev.buf].autocomplete = vim.bo[ev.buf].buftype == ""
  end,
})

local function is_blank(buf)
  local api = vim.api
  return api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted and vim.bo[buf].buftype == ""
    and api.nvim_buf_get_name(buf) == "" and not vim.bo[buf].modified
    and api.nvim_buf_line_count(buf) == 1 and api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
end

au("BufHidden", {
  group = group,
  callback = function(ev)
    vim.schedule(function()
      if is_blank(ev.buf) and #vim.fn.win_findbuf(ev.buf) == 0 then
        vim.api.nvim_buf_delete(ev.buf, {})
      end
    end)
  end,
})

au({ "BufAdd", "BufDelete", "BufWipeout" }, {
  group = group,
  callback = function()
    vim.schedule(vim.cmd.redrawtabline)
  end,
})

au("BufWritePre", {
  group = group,
  callback = function(ev)
    require("format").format { bufnr = ev.buf }
  end,
})

au("TextYankPost", {
  group = group,
  callback = function()
    require "yank"()
  end,
})

au({ "ModeChanged", "LspAttach", "LspDetach", "LspProgress" }, {
  group = group,
  callback = function()
    vim.cmd.redrawstatus()
  end,
})
