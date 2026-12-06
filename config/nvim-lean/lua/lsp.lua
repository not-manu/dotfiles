local mason = vim.fn.expand "~/.local/share/nvim/mason/bin"
if vim.uv.fs_stat(mason) then
  vim.env.PATH = vim.env.PATH .. ":" .. mason
end

vim.lsp.config("tailwindcss", {
  settings = {
    tailwindCSS = {
      experimental = {
        classRegex = {
          { "cva\\(([^)]*)\\)", "[\"'`]([^\"'`]*).*?[\"'`]" },
          { "cx\\(([^)]*)\\)", "(?:'|\"|`)([^']*)(?:'|\"|`)" },
        },
      },
    },
  },
})

vim.lsp.config("astro", {
  before_init = function(_, config)
    local tsdk = require("lspconfig.util").get_typescript_server_path(config.root_dir)
    config.init_options.typescript.tsdk = tsdk ~= "" and tsdk
      or vim.fn.expand "~/.bun/install/global/node_modules/typescript/lib"
  end,
})

vim.lsp.config("basedpyright", {
  settings = { basedpyright = { analysis = { typeCheckingMode = "standard" } } },
})

vim.lsp.config("rust_analyzer", {
  settings = {
    ["rust-analyzer"] = {
      cargo = { allFeatures = true },
      check = { command = "clippy" },
    },
  },
})

vim.lsp.config("texlab", {
  settings = {
    texlab = {
      build = { executable = "tectonic", args = { "-X", "compile", "%f", "--synctex", "--keep-logs" } },
      chktex = { onOpenAndSave = true },
      forwardSearch = {
        executable = "/Applications/Skim.app/Contents/SharedSupport/displayline",
        args = { "-r", "%l", "%p", "%f" },
      },
    },
  },
})

vim.lsp.enable {
  "astro", "basedpyright", "clangd", "cssls", "gopls", "html", "jsonls", "lua_ls",
  "ruff", "rust_analyzer", "tailwindcss", "texlab", "tsc",
}

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    if not client:supports_method "textDocument/completion" then
      return
    end
    if not vim.bo[ev.buf].complete:find "^o," then
      vim.bo[ev.buf].complete = "o," .. vim.go.complete
    end
    vim.lsp.completion.enable(true, client.id, ev.buf)
  end,
})
