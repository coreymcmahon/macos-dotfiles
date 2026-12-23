-- Tailwind. nvim-lspconfig's default filetypes already include blade, but its
-- includeLanguages doesn't map it, so class completion in Laravel templates
-- needs this. Settings are deep-merged, so the other defaults stay.
---@type vim.lsp.Config
return {
  settings = {
    tailwindCSS = {
      includeLanguages = {
        blade = "html",
      },
    },
  },
}
