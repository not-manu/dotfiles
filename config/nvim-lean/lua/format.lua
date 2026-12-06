local biome_fts = { "css", "graphql", "javascript", "javascriptreact", "json", "jsonc", "typescript", "typescriptreact" }
local prettier_fts = { "html", "less", "mdx", "scss", "yaml" }
local fallback_biome = vim.fn.expand "~/Documents/Projects/not-manu/vactu/biome.json"
local astro_plugin = vim.fn.expand "~/.bun/install/global/node_modules/prettier-plugin-astro/dist/index.js"

local function web(bufnr)
  if vim.fs.root(bufnr, { "biome.json", "biome.jsonc" }) then
    return { "biome" }
  end
  if vim.fn.executable "biome" == 1 and vim.uv.fs_stat(fallback_biome) then
    return { "biome_fallback" }
  end
  return { "prettier" }
end

local by_ft = {
  astro = { "prettier_astro" },
  go = { "gofumpt" },
  lua = { "stylua" },
  python = { "ruff_format" },
  rust = { "rustfmt" },
  toml = { "taplo" },
}
for _, ft in ipairs(biome_fts) do
  by_ft[ft] = web
end
for _, ft in ipairs(prettier_fts) do
  by_ft[ft] = { "prettier" }
end

require("conform").setup {
  formatters_by_ft = by_ft,
  default_format_opts = { lsp_format = "fallback", timeout_ms = 500 },
  formatters = {
    prettier_astro = { inherit = "prettier", append_args = { "--plugin", astro_plugin } },
    biome_fallback = { inherit = "biome", append_args = { "--config-path", fallback_biome } },
  },
}

return require "conform"
