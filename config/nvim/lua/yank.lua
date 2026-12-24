local api = vim.api
local steps, interval = 18, 16
local current = 0

local function blend(from, to, amount)
  local color = 0
  for shift = 0, 16, 8 do
    local a = bit.band(bit.rshift(from, shift), 0xFF)
    local b = bit.band(bit.rshift(to, shift), 0xFF)
    color = color + bit.lshift(math.floor(a + (b - a) * amount + 0.5), shift)
  end
  return color
end

local function fade(id, from, to, step)
  if id ~= current or step > steps then
    return
  end
  api.nvim_set_hl(0, "YankFade", { bg = blend(from, to, step / steps) })
  vim.defer_fn(function() fade(id, from, to, step + 1) end, interval)
end

return function()
  if vim.v.event.operator ~= "y" then
    return
  end
  current = current + 1
  local from = api.nvim_get_hl(0, { name = "Yank" }).bg
  local to = api.nvim_get_hl(0, { name = "Normal" }).bg
  fade(current, from, to, 0)
  vim.hl.on_yank { higroup = "YankFade", timeout = steps * interval }
end
