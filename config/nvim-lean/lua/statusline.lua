local api = vim.api

local modes = {
  n = { "nor", "StMode" },
  i = { "ins", "StModeInsert" },
  v = { "vis", "StModeVisual" },
  V = { "vln", "StModeVisual" },
  ["\22"] = { "vbl", "StModeVisual" },
  s = { "sel", "StModeVisual" },
  S = { "sln", "StModeVisual" },
  R = { "rep", "StModeReplace" },
  c = { "cmd", "StModeCommand" },
  t = { "ter", "StModeInsert" },
}

api.nvim_create_autocmd({ "FocusGained", "DirChanged" }, {
  callback = function()
    for _, buf in ipairs(api.nvim_list_bufs()) do
      vim.b[buf].git = nil
    end
  end,
})

local function git(buf)
  if vim.b[buf].git ~= nil then
    return vim.b[buf].git
  end
  vim.b[buf].git = false
  local path = api.nvim_buf_get_name(buf)
  local dir = vim.bo[buf].buftype == "" and path ~= "" and vim.fs.dirname(path) or vim.fn.getcwd()
  if vim.fn.isdirectory(dir) == 0 then
    return false
  end
  vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel", "--abbrev-ref", "HEAD" }, { text = true }, function(out)
    local lines = vim.split(vim.trim(out.stdout or ""), "\n")
    vim.schedule(function()
      if out.code == 0 and #lines == 2 and api.nvim_buf_is_valid(buf) then
        vim.b[buf].git = { repo = vim.fs.basename(lines[1]), branch = lines[2] }
        vim.cmd.redrawstatus()
      end
    end)
  end)
  return false
end

return function()
  local buf = api.nvim_get_current_buf()
  local mode = modes[api.nvim_get_mode().mode:sub(1, 1)] or modes.n
  local path = api.nvim_buf_get_name(buf)
  local name = path == "" and "untitled" or vim.fn.fnamemodify(path, ":~:.")
  local repo = git(buf)
  local clients = vim.tbl_map(function(c)
    return c.name
  end, vim.lsp.get_clients { bufnr = buf })
  return table.concat {
    "%#", mode[2], "# ", mode[1], " %#StFile# ", require("ext").statusline(name, "StFile", true),
    vim.bo[buf].modified and "%#StMod# +" or "", vim.bo[buf].readonly and "%#StDim# ro" or "",
    "%#StDim#%=", vim.ui.progress_status(), "%=",
    vim.diagnostic.status(), "  %#StDim#", table.concat(clients, " "),
    repo and ("  " .. repo.repo .. "@" .. repo.branch) or "", " ",
  }
end
