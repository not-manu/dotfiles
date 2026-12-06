local api = vim.api
local thumb_ns = api.nvim_create_namespace "fff_thumb"

local function always_show_scrollbar()
  local scrollbar = require "fff.scrollbar"
  if scrollbar.always then
    return
  end
  scrollbar.always = true
  local render = scrollbar.render
  for i = 1, debug.getinfo(render, "u").nups do
    local name, state = debug.getupvalue(render, i)
    if name == "scrollbar_state" then
      scrollbar.render = function(...)
        state.ever_shown = true
        render(...)
        local buf = state.buf
        if not (buf and api.nvim_buf_is_valid(buf)) then
          return
        end
        vim.wo[state.win].winhighlight = "Normal:FffScrollTrack"
        vim.bo[buf].modifiable = true
        for row, line in ipairs(api.nvim_buf_get_lines(buf, 0, -1, false)) do
          if line == "▊" then
            api.nvim_buf_set_text(buf, row - 1, 0, row - 1, #line, { "┃" })
            api.nvim_buf_set_extmark(buf, thumb_ns, row - 1, 0, { end_col = #"┃", hl_group = "FffScrollThumb" })
          end
        end
        vim.bo[buf].modifiable = false
      end
    end
  end
end

local function wheel(scroll, move)
  return function()
    local preview = require("fff.picker_ui.picker_ui_state").state.preview_win
    local win = vim.fn.getmousepos().winid
    if win == preview and api.nvim_win_is_valid(win) then
      api.nvim_win_call(win, function()
        vim.cmd("normal! 3" .. scroll)
      end)
    else
      move()
    end
  end
end

local function map_mouse(buf)
  local ui = require "fff.picker_ui.picker_ui"
  local opts = { buffer = buf, nowait = true }
  for _, mode in ipairs { "i", "n" } do
    vim.keymap.set(mode, "<ScrollWheelDown>", wheel("\5", ui.move_down), opts)
    vim.keymap.set(mode, "<ScrollWheelUp>", wheel("\25", ui.move_up), opts)
    vim.keymap.set(mode, "<ScrollWheelLeft>", "<Nop>", { buffer = buf })
    vim.keymap.set(mode, "<ScrollWheelRight>", "<Nop>", { buffer = buf })
  end
end

local function half_page(move)
  return function()
    local win = require("fff.picker_ui.picker_ui_state").state.list_win
    for _ = 1, math.max(1, math.floor(api.nvim_win_get_height(win) / 2)) do
      move()
    end
  end
end

local function map_scroll(s)
  local ui = require "fff.picker_ui.picker_ui"
  local down, up = half_page(ui.move_down), half_page(ui.move_up)
  vim.keymap.set("i", "<C-d>", down, { buffer = s.input_buf })
  vim.keymap.set("i", "<C-u>", up, { buffer = s.input_buf })
  vim.keymap.set("n", "<C-d>", ui.scroll_preview_down, { buffer = s.input_buf })
  vim.keymap.set("n", "<C-u>", ui.scroll_preview_up, { buffer = s.input_buf })
  vim.keymap.set("n", "<C-d>", down, { buffer = s.list_buf })
  vim.keymap.set("n", "<C-u>", up, { buffer = s.list_buf })
end

local warm
warm = vim.on_key(function(key)
  if key == " " and api.nvim_get_mode().mode == "n" then
    vim.on_key(nil, warm)
    vim.schedule(function()
      require("fff.core").ensure_initialized()
    end)
  end
end)

api.nvim_create_autocmd("User", {
  pattern = "FFFOpen",
  callback = function()
    always_show_scrollbar()
    local s = require("fff.picker_ui.picker_ui_state").state
    if s.preview_win and api.nvim_win_is_valid(s.preview_win) then
      vim.wo[s.preview_win].number = false
      vim.wo[s.preview_win].foldcolumn = "2"
      map_mouse(s.preview_buf)
    end
    vim.fn.matchadd("FffPromptIcon", "\\%1l[\u{f002}\u{f0451}]", 10, -1, { window = s.input_win })
    vim.wo[s.list_win].foldcolumn = "1"
    map_scroll(s)
    map_mouse(s.input_buf)
    map_mouse(s.list_buf)
  end,
})
