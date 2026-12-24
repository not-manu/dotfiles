vim.loader.enable()

for _, provider in ipairs { "python3", "ruby", "perl", "node" } do
  vim.g["loaded_" .. provider .. "_provider"] = 0
end

for _, plugin in ipairs { "netrw", "netrwPlugin", "gzip", "tarPlugin", "zipPlugin", "tutor_mode_plugin", "2html_plugin", "spellfile_plugin" } do
  vim.g["loaded_" .. plugin] = 1
end

vim.g.mapleader = " "
vim.g.maplocalleader = " "

require "options"
vim.cmd.colorscheme "flexoki"
require "plugins"
require "popup"
require "keymaps"
require "lsp"
require "autocmds"
