local o = vim.o

o.number = true
o.cursorline = true
o.cursorlineopt = "number"
o.signcolumn = "yes"
o.mouse = "a"
o.clipboard = "unnamedplus"
o.ignorecase = true
o.smartcase = true
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true
o.wrap = true
o.linebreak = true
o.breakindent = true
o.splitright = true
o.splitbelow = true
o.undofile = true
o.swapfile = false
o.backupcopy = "yes"
o.autoread = true
o.updatetime = 250
o.timeoutlen = 400
o.laststatus = 3
o.showmode = false
o.showtabline = 2
o.ruler = false
o.winborder = "single"
o.pumheight = 12
o.fillchars = "eob: "
o.shortmess = o.shortmess .. "IcC"
o.shada = "!,'100,<50,s10,h"

o.autocomplete = true
o.complete = ".^8,w^5,b^5"
o.completeopt = "menuone,noselect,popup,fuzzy"
o.wildmode = "noselect:lastused,full"
o.wildoptions = "pum,fuzzy"

o.tabline = "%!v:lua.require'tabline'()"
o.statusline = "%!v:lua.require'statusline'()"

vim.filetype.add { extension = { mdx = "mdx" } }

vim.diagnostic.config {
  severity_sort = true,
  virtual_text = { spacing = 4, prefix = "" },
  float = { source = "if_many" },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "󰅙",
      [vim.diagnostic.severity.WARN] = "",
      [vim.diagnostic.severity.INFO] = "󰋼",
      [vim.diagnostic.severity.HINT] = "󰌵",
    },
  },
}
