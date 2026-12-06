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

return function()
  local mode = modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  local clients = vim.tbl_map(function(c)
    return c.name
  end, vim.lsp.get_clients { bufnr = 0 })
  return table.concat {
    "%#", mode[2], "# ", mode[1], " %#StFile# ", vim.api.nvim_buf_get_name(0) == "" and "Untitled" or "%t", " %m%r%#StatusLine#",
    "%=", "%#StDim#", vim.ui.progress_status(), "%=",
    vim.diagnostic.status(), "  %#StDim#", table.concat(clients, " "), "  %l:%c ",
  }
end
