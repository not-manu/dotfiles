local api = vim.api
local ns = api.nvim_create_namespace "popup"

local function open(prompt, lines, done)
  local title = prompt:gsub("[:%s]+$", "")
  local width = math.max(60, vim.fn.strdisplaywidth(title) + 8)
  for _, line in ipairs(lines) do
    width = math.max(width, vim.fn.strdisplaywidth(line) + 4)
  end
  width = math.min(width, vim.o.columns - 6)
  local height = math.min(#lines, vim.o.lines - 8) + 1

  local buf = api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].undolevels = -1
  api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].undolevels = vim.go.undolevels

  local win = api.nvim_open_win(buf, true, {
    relative = "editor",
    row = math.floor((vim.o.lines - height - 2) / 3),
    col = math.floor((vim.o.columns - width - 2) / 2),
    width = width,
    height = height,
    style = "minimal",
    border = "solid",
  })
  local wo = vim.wo[win]
  wo.foldcolumn = "1"
  wo.wrap = false
  wo.winfixbuf = true
  wo.winbar = "%#PopupTitle# %<" .. title:gsub("%%", "%%%%") .. "%=%#PopupHint#esc "
  wo.winhighlight = "Normal:FffPrompt,FloatBorder:FffPrompt,FoldColumn:FffPrompt,WinBar:FffPrompt,WinBarNC:FffPrompt,CursorLine:FffCursor,CursorLineFold:FffCursor"

  local pending = true
  local function close(result)
    if not pending then
      return
    end
    pending = false
    vim.cmd.stopinsert()
    if api.nvim_win_is_valid(win) then
      api.nvim_win_close(win, true)
    end
    done(result)
  end

  local function map(mode, lhs, rhs, opts)
    vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { buffer = buf, nowait = true }, opts or {}))
  end
  for _, key in ipairs { "<Esc>", "<C-c>", "q" } do
    map("n", key, function() close() end)
  end
  for _, key in ipairs { "o", "O", "<Tab>", "<S-Tab>" } do
    map("n", key, "<Nop>")
  end
  api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    callback = function()
      vim.schedule(close)
    end,
  })
  return buf, close, map
end

local function complete(win, kind)
  if vim.fn.pumvisible() == 1 then
    return api.nvim_feedkeys(vim.keycode "<C-n>", "n", false)
  end
  local col = api.nvim_win_get_cursor(0)[2]
  local line = api.nvim_get_current_line()
  local matches = api.nvim_win_call(win, function()
    return vim.fn.getcompletion(line:sub(1, col), kind)
  end)
  if #matches == 1 then
    api.nvim_set_current_line(matches[1] .. line:sub(col + 1))
    api.nvim_win_set_cursor(0, { 1, #matches[1] })
  else
    vim.fn.complete(1, matches)
  end
end

function vim.ui.input(opts, on_confirm)
  opts = opts or {}
  local origin = api.nvim_get_current_win()
  local buf, close, map = open(opts.prompt or "Input", { opts.default or "" }, on_confirm)
  map("n", "<CR>", function() close(api.nvim_get_current_line()) end)
  map("i", "<CR>", "<Esc><CR>", { remap = true })
  map("i", "<C-c>", "<Esc><C-c>", { remap = true })
  map("i", "<Tab>", function()
    if opts.completion then
      complete(origin, opts.completion)
    end
  end)
  api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    buffer = buf,
    callback = function()
      if api.nvim_buf_line_count(buf) > 1 then
        local line = table.concat(api.nvim_buf_get_lines(buf, 0, -1, false))
        api.nvim_buf_set_lines(buf, 0, -1, false, { line })
        api.nvim_win_set_cursor(0, { 1, #line })
      end
    end,
  })
  vim.cmd "startinsert!"
end

function vim.ui.select(items, opts, on_choice)
  if #items == 0 then
    return on_choice()
  end
  opts = opts or {}
  local format = opts.format_item or tostring
  local letters = vim.startswith(opts.kind or "", "nvimtree")
  local keys, lines = {}, {}
  for i, item in ipairs(items) do
    local label = format(item):gsub("\n", " ")
    keys[i] = letters and label:sub(1, 1):lower() or i < 10 and tostring(i) or " "
    lines[i] = keys[i] .. "  " .. label
  end
  local buf, close, map = open(opts.prompt or "Select one of", lines, function(i)
    on_choice(items[i], i)
  end)
  vim.bo[buf].modifiable = false
  vim.wo.cursorline = true
  vim.wo.cursorlineopt = "both"
  for i, key in ipairs(keys) do
    if key ~= " " then
      api.nvim_buf_set_extmark(buf, ns, i - 1, 0, { end_col = 1, hl_group = "PopupKey" })
      map("n", key, function() close(i) end)
    end
  end
  map("n", "<CR>", function() close(api.nvim_win_get_cursor(0)[1]) end)
end
