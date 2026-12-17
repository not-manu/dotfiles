local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("lean", {})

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
      return require("tree").restore()
    end
    local restored = vim.g.session and require("session").restore()
    require("tree").start(vim.g.session and not restored)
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
    vim.hl.on_yank { timeout = 150 }
  end,
})

au({ "ModeChanged", "LspAttach", "LspDetach", "LspProgress" }, {
  group = group,
  callback = function()
    vim.cmd.redrawstatus()
  end,
})
