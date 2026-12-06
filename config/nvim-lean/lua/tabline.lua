local api = vim.api

local function listed()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].buflisted
  end, api.nvim_list_bufs())
end

local function tree_width()
  for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
    if vim.bo[api.nvim_win_get_buf(win)].filetype == "NvimTree" and api.nvim_win_get_position(win)[2] == 0 then
      return api.nvim_win_get_width(win) + 1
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
  local icon, icon_hl = MiniIcons.get("file", name)
  local hl = current and "%#TbBufOn#" or "%#TbBuf#"
  local tail = vim.bo[buf].modified and "%#TbMod#●" or (current and "%#TbClose#󰅖" or "󰅖")
  local width = vim.fn.strdisplaywidth(icon .. name) + 7
  return table.concat { hl, "  %#", icon_hl, "#", icon, hl, " ", name:gsub("%%", "%%%%"), "  ", tail, hl, "  " }, width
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
  local first, last, used = cur, cur, widths[cur] or 0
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
  return "%#TbOffset#" .. string.rep(" ", offset) .. table.concat(items, "", first, math.max(first, last)) .. "%#TbFill#"
end
