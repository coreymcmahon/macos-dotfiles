-- Emmet abbreviations. nvim-lspconfig's default filetypes plus blade, so
-- `div.card>p*3` expands in templates too. (List fields replace rather than
-- merge, so the defaults have to be repeated here.)
---@type vim.lsp.Config
return {
  filetypes = {
    "astro",
    "blade",
    "css",
    "eruby",
    "html",
    "htmlangular",
    "htmldjango",
    "javascriptreact",
    "less",
    "pug",
    "sass",
    "scss",
    "svelte",
    "templ",
    "typescriptreact",
    "vue",
  },
}
