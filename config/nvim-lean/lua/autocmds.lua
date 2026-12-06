local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("lean", {})

au("CmdlineChanged", {
  group = group,
  pattern = ":",
  callback = function()
    vim.fn.wildtrigger()
  end,
})

au("CmdlineLeave", {
  group = group,
  pattern = ":",
  callback = function()
    if vim.v.event.abort or vim.fn.getcmdline() ~= "" then
      return
    end
    local deadline = vim.uv.now() + 500
    local ns
    ns = vim.on_key(function(_, typed)
      if typed == "" then
        return
      end
      vim.on_key(nil, ns)
      if typed == "q" and vim.uv.now() < deadline and vim.api.nvim_get_mode().mode == "n" then
        vim.schedule(function()
          vim.cmd "confirm quit"
        end)
        return ""
      end
    end)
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
