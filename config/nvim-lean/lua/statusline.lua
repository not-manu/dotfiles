local api = vim.api

local modes = {
  n = { "NORMAL", "StMode" },
  i = { "INSERT", "StModeInsert" },
  v = { "VISUAL", "StModeVisual" },
  V = { "V-LINE", "StModeVisual" },
  ["\22"] = { "V-BLOCK", "StModeVisual" },
  s = { "SELECT", "StModeVisual" },
  S = { "S-LINE", "StModeVisual" },
  R = { "REPLACE", "StModeReplace" },
  c = { "COMMAND", "StModeCommand" },
  t = { "TERMINAL", "StModeInsert" },
}

local slash = "\u{e0bc}"

api.nvim_create_autocmd({ "FocusGained", "DirChanged" }, {
  callback = function()
    for _, buf in ipairs(api.nvim_list_bufs()) do
      vim.b[buf].branch = nil
    end
  end,
})

local function branch(buf)
  if vim.b[buf].branch ~= nil then
    return vim.b[buf].branch
  end
  vim.b[buf].branch = ""
  local path = api.nvim_buf_get_name(buf)
  local dir = vim.bo[buf].buftype == "" and path ~= "" and vim.fs.dirname(path) or vim.fn.getcwd()
  if vim.fn.isdirectory(dir) == 0 then
    return ""
  end
  vim.system({ "git", "-C", dir, "branch", "--show-current" }, { text = true }, function(out)
    vim.schedule(function()
      if api.nvim_buf_is_valid(buf) then
        vim.b[buf].branch = vim.trim(out.stdout or "")
        vim.cmd.redrawstatus()
      end
    end)
  end)
  return ""
end

return function()
  local buf = api.nvim_get_current_buf()
  local mode = modes[api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  local name = api.nvim_buf_get_name(buf) == "" and "Untitled" or vim.fs.basename(api.nvim_buf_get_name(buf))
  local git = branch(buf)
  local clients = vim.tbl_map(function(c)
    return c.name
  end, vim.lsp.get_clients { bufnr = buf })
  return table.concat {
    "%#", mode[2], "# \u{e7c5} ", mode[1], " %#", mode[2], "Sep#", slash,
    "%#StFile# ", MiniIcons.get("file", name), " ", name:gsub("%%", "%%%%"), " %m%r%#StFileSep#", slash,
    git ~= "" and ("%#StGit#  \u{e725} " .. git) or "",
    "%#StatusLine#%=%#StDim#", vim.ui.progress_status(), "%=",
    vim.diagnostic.status(), "  %#StDim#", table.concat(clients, " "), "  %l:%c ",
  }
end
