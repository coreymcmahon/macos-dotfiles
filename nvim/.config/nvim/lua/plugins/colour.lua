return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "mocha", -- matches ghostty/.config/ghostty/config
      })
      vim.cmd.colorscheme("catppuccin")
    end,
  },
}
