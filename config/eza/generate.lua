local dir = debug.getinfo(1, "S").source:sub(2):match "(.*/)"
package.path = dir .. "../nvim/lua/?.lua;" .. package.path
local icons = require "icons"

local tx, tx2, tx3, ui2 = "#CECDC3", "#878580", "#575653", "#343331"
local blue, cyan, green, yellow, red, orange = "#4385BE", "#3AA99F", "#879A39", "#D0A215", "#D14D41", "#DA702C"

local function fg(color)
  return ("{foreground: %q, is_bold: false, is_underline: false}"):format(color)
end

local function entries(keys, prefix)
  local out = {}
  for _, key in ipairs(keys) do
    local glyph, _, color = icons.get(prefix .. key)
    out[#out + 1] = ("  %q: {icon: {glyph: %q, style: %s}}"):format(key, glyph, fg(color))
  end
  table.sort(out)
  return table.concat(out, "\n")
end

local function block(name, map)
  local out = { name .. ":" }
  local keys = vim.tbl_keys(map)
  table.sort(keys)
  for _, key in ipairs(keys) do
    out[#out + 1] = ("  %s: %s"):format(key, fg(map[key]))
  end
  return table.concat(out, "\n")
end

local theme = {
  block("filekinds", {
    normal = tx, directory = blue, symlink = cyan, pipe = tx2, block_device = tx2, char_device = tx2,
    socket = tx2, special = tx2, executable = tx, mount_point = blue,
  }),
  block("perms", {
    user_read = tx2, user_write = tx2, user_execute_file = tx2, user_execute_other = tx2,
    group_read = tx3, group_write = tx3, group_execute = tx3,
    other_read = tx3, other_write = tx3, other_execute = tx3,
    special_user_file = tx2, special_other = tx3, attribute = tx3,
  }),
  block("size", {
    major = tx2, minor = tx2, number_byte = tx2, number_kilo = tx2, number_mega = tx2, number_giga = tx,
    number_huge = tx, unit_byte = tx3, unit_kilo = tx3, unit_mega = tx3, unit_giga = tx3, unit_huge = tx3,
  }),
  block("users", {
    user_you = tx3, user_root = red, user_other = tx2, group_yours = tx3, group_other = tx2, group_root = red,
  }),
  block("links", { normal = tx3, multi_link_file = tx2 }),
  block("git", { new = green, modified = yellow, deleted = red, renamed = orange, ignored = tx3, conflicted = red }),
  block("git_repo", { branch_main = tx2, branch_other = tx2, git_clean = tx3, git_dirty = yellow }),
  block("file_type", {
    image = tx, video = tx, music = tx, crypto = tx, document = tx, compressed = tx, temp = tx3,
    compiled = tx, build = tx, source = tx,
  }),
  "punctuation: " .. fg(ui2),
  "date: " .. fg(tx3),
  "inode: " .. fg(tx3),
  "blocks: " .. fg(tx3),
  "header: " .. fg(tx3),
  "octal: " .. fg(tx3),
  "broken_symlink: " .. fg(red),
  "filenames:\n" .. entries(icons.names, ""),
  "extensions:\n" .. entries(icons.extensions, "file."),
}

local file = assert(io.open(dir .. "theme.yml", "w"))
file:write(table.concat(theme, "\n") .. "\n")
file:close()
