local M = {}

local function path()
  return vim.fn.stdpath "state" .. "/sessions/" .. vim.fn.getcwd():gsub("/", "%%") .. ".json"
end

local function is_file(buf)
  return vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and vim.fn.filereadable(vim.api.nvim_buf_get_name(buf)) == 1
end

function M.save()
  local files = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if is_file(buf) then
      table.insert(files, vim.api.nvim_buf_get_name(buf))
    end
  end
  local current
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if is_file(buf) then
      current = current or vim.api.nvim_buf_get_name(buf)
      if win == vim.api.nvim_get_current_win() then
        current = vim.api.nvim_buf_get_name(buf)
      end
    end
  end
  if #files == 0 then
    return vim.fn.delete(path())
  end
  vim.fn.mkdir(vim.fn.fnamemodify(path(), ":h"), "p")
  vim.fn.writefile({ vim.json.encode { files = files, current = current } }, path())
end

function M.restore()
  local ok, data = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path()), ""))
  end)
  if not ok or type(data) ~= "table" then
    return false
  end
  local files = vim.tbl_filter(function(file)
    return vim.fn.filereadable(file) == 1
  end, data.files or {})
  if #files == 0 then
    return false
  end
  local empty = vim.api.nvim_get_current_buf()
  for _, file in ipairs(files) do
    vim.cmd.badd(vim.fn.fnameescape(file))
  end
  local current = vim.fn.filereadable(data.current or "") == 1 and data.current or files[1]
  vim.cmd.edit(vim.fn.fnameescape(current))
  if vim.api.nvim_buf_get_name(empty) == "" and not vim.bo[empty].modified then
    vim.api.nvim_buf_delete(empty, { force = true })
  end
  return true
end

return M
