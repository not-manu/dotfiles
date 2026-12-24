local api = vim.api
local icons = require "icons"

local function listed()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].buflisted and (api.nvim_buf_get_name(buf) ~= "" or vim.bo[buf].modified)
  end, api.nvim_list_bufs())
end

local function tree_width()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.bo[api.nvim_win_get_buf(win)].filetype == "NvimTree" and api.nvim_win_get_position(win)[2] == 0 then
      return math.min(api.nvim_win_get_width(win) + 1, vim.o.columns)
    end
  end
  return 0
end

local function names(bufs)
  local out, count = {}, {}
  for _, buf in ipairs(bufs) do
    local path = api.nvim_buf_get_name(buf)
    out[buf] = path == "" and "Untitled" or vim.fs.basename(path)
    count[out[buf]] = (count[out[buf]] or 0) + 1
  end
  for _, buf in ipairs(bufs) do
    if count[out[buf]] > 1 and api.nvim_buf_get_name(buf) ~= "" then
      out[buf] = vim.fs.basename(vim.fs.dirname(api.nvim_buf_get_name(buf))) .. "/" .. out[buf]
    end
  end
  return out
end

local function item(buf, name, current)
  local group = current and "TbBufOn" or "TbBuf"
  local hl = "%#" .. group .. "#"
  local label = current and icons.statusline(name, group) or icons.get(vim.fs.basename(name)) .. " " .. name:gsub("%%", "%%%%")
  local tail = vim.bo[buf].modified and "%#TbMod#+" or " "
  local width = vim.fn.strdisplaywidth(name) + 8
  return table.concat { hl, " ", label, " ", tail, hl, "   " }, width
end

return function()
  local bufs = listed()
  local labels = names(bufs)
  local current = api.nvim_get_current_buf()
  local offset = tree_width()
  local items, widths, cur = {}, {}, 1
  for i, buf in ipairs(bufs) do
    items[i], widths[i] = item(buf, labels[buf], buf == current)
    if buf == current then
      cur = i
    end
  end
  local first, last, used = cur, math.min(cur, #items), widths[cur] or 0
  local room = vim.o.columns - offset
  while true do
    if last < #items and used + widths[last + 1] <= room then
      last = last + 1
      used = used + widths[last]
    elseif first > 1 and used + widths[first - 1] <= room then
      first = first - 1
      used = used + widths[first]
    else
      break
    end
  end
  return "%#TbOffset#" .. string.rep(" ", offset) .. table.concat(items, "", first, last) .. "%#TbFill#"
end
