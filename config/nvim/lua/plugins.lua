local parsers = {
  "astro", "bash", "c", "comment", "css", "diff", "gitcommit", "gitignore", "glsl", "go", "gomod", "gosum",
  "html", "javascript", "json", "latex", "lua", "markdown", "markdown_inline", "python", "regex", "rust",
  "scss", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
}

vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if kind ~= "install" and kind ~= "update" then
      return
    end
    if not ev.data.active then
      vim.cmd.packadd(name)
    end
    if name == "fff" then
      require("fff.download").build_binary(function(ok, err)
        vim.schedule(function() vim.notify(ok and "fff: built" or err, ok and vim.log.levels.INFO or vim.log.levels.ERROR) end)
      end)
    elseif name == "nvim-treesitter" then
      require("nvim-treesitter").install(parsers)
      if kind == "update" then
        require("nvim-treesitter").update()
      end
    end
  end,
})

vim.g.fff = {
  lazy_sync = true,
  prompt_vim_mode = true,
  keymaps = {
    cycle_grep_modes = "<Tab>",
    toggle_ignored = "<S-Tab>",
    toggle_select = {},
    select_split = {},
    select_vsplit = {},
    preview_scroll_up = {},
    preview_scroll_down = {},
  },
  prompt = "  \u{f002}  ",
  title = "",
  layout = {
    width = 0.87,
    height = 0.8,
    prompt_position = "top",
    preview_size = 0.55,
    flex = { size = 130, wrap = "bottom" },
    min_list_height = 6,
    border = { { " ", " ", " ", " ", " ", " ", " ", " " }, { " ", " ", " ", " ", " " } },
    show_path_first = true,
  },
  hl = {
    cursor = "FffCursor",
    matched = "FffMatch",
    grep_match = "FffMatch",
    git_sign_staged = "FffHidden",
    git_sign_modified = "FffHidden",
    git_sign_deleted = "FffHidden",
    git_sign_renamed = "FffHidden",
    git_sign_untracked = "FffHidden",
    git_sign_ignored = "FffHidden",
    git_sign_staged_selected = "FffHiddenSel",
    git_sign_modified_selected = "FffHiddenSel",
    git_sign_deleted_selected = "FffHiddenSel",
    git_sign_renamed_selected = "FffHiddenSel",
    git_sign_untracked_selected = "FffHiddenSel",
    git_sign_ignored_selected = "FffHiddenSel",
    winhl = {
      prompt = "Normal:FffPrompt,FloatBorder:FffPrompt,FloatTitle:FffPrompt",
      list = "Normal:FffResults,FloatBorder:FffResults,FloatTitle:FffResults,CursorLine:FffCursor,FoldColumn:FffResults,CursorLineFold:FffCursor",
      preview = "Normal:FffPreview,FloatBorder:FffPreview,FloatTitle:FffPreviewHidden,FoldColumn:FffPreview,CursorLine:FffCursor",
      file_info = "Normal:FffPreview,FloatBorder:FffPreview,FloatTitle:FffPreviewHidden",
    },
  },
}

require "picker"

vim.pack.add({
  "https://github.com/nvim-mini/mini.clue",
  "https://github.com/nvim-mini/mini.diff",
  "https://github.com/nvim-tree/nvim-tree.lua",
  { src = "https://github.com/not-manu/fff", version = "manu" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/neovim/nvim-lspconfig",
  "https://github.com/stevearc/conform.nvim",
}, { confirm = false })

require("mini.diff").setup {
  view = { style = "sign", signs = { add = "▎", change = "▎", delete = "▁" } },
}

local clue = require "mini.clue"
clue.setup {
  triggers = {
    { mode = "n", keys = "<Leader>" },
    { mode = "x", keys = "<Leader>" },
    { mode = "n", keys = "g" },
    { mode = "x", keys = "g" },
    { mode = "n", keys = "z" },
    { mode = "n", keys = "[" },
    { mode = "n", keys = "]" },
  },
  clues = {
    clue.gen_clues.g(),
    clue.gen_clues.z(),
    clue.gen_clues.square_brackets(),
  },
  window = {
    delay = 300,
    config = { width = "auto", border = "solid" },
  },
}

vim.treesitter.language.register("markdown", "mdx")

local tried = {}
local mid_line_keys = { ":", "<:>", "0#", "/", "<>>", "<<>", "{", "}", ";", ")" }
local keep_keys = { python = "<:>", c = "0#" }

local function highlight(buf, lang)
  vim.treesitter.start(buf, lang)
  if vim.treesitter.query.get(lang, "indents") then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    local drop = vim.tbl_filter(function(k) return k ~= keep_keys[lang] end, mid_line_keys)
    vim.api.nvim_buf_call(buf, function() vim.opt_local.indentkeys:remove(drop) end)
  end
end

vim.api.nvim_create_autocmd("FileType", {
  callback = function(ev)
    local bt = vim.bo[ev.buf].buftype
    if (bt ~= "" and bt ~= "nofile") or vim.fn.getfsize(ev.file) > 1024 * 1024 then
      return
    end
    local lang = vim.treesitter.language.get_lang(ev.match) or ev.match
    if vim.treesitter.language.add(lang) then
      return highlight(ev.buf, lang)
    end
    if tried[lang] then
      return
    end
    tried[lang] = true
    local ts = require "nvim-treesitter"
    if vim.list_contains(ts.get_available(), lang) then
      ts.install(lang):await(vim.schedule_wrap(function()
        if vim.api.nvim_buf_is_valid(ev.buf) and vim.treesitter.language.add(lang) then
          highlight(ev.buf, lang)
        end
      end))
    end
  end,
})
