return {

  -- Markdown-preview
  {
    "iamcco/markdown-preview.nvim",
    config = function()
      vim.fn["mkdp#util#install"]()
    end,
    ft = "markdown",
    keys = {
      { "<C-p>", "<CMD>MarkdownPreviewToggle<CR>", desc = "Toggle Markdown Preview" },
    },
  },

  -- Render-markdown
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = "markdown",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-tree/nvim-web-devicons",
    },
    config = function()
      require("render-markdown").setup({
        max_file_size = 25.0,
        -- Keep decorations visible on the cursor line instead of flashing raw markup.
        anti_conceal = { enabled = false },
        -- Icons already render inline (code.language_icon); don't repeat them in the sign column.
        sign = { enabled = false },
        heading = {
          enabled = true,
          atx = true,
          setext = true,
          sign = false,
          icons = { "# ", "# ", "# ", "# ", "# ", "# " },
          position = "overlay",
          width = "full",
          left_margin = 0,
          left_pad = 0,
          right_pad = 0,
          min_width = 0,
          border = false,
          backgrounds = {
            "RenderMarkdownH1Bg",
            "RenderMarkdownH2Bg",
            "RenderMarkdownH3Bg",
            "RenderMarkdownH4Bg",
            "RenderMarkdownH5Bg",
            "RenderMarkdownH6Bg",
          },
        },
      })
    end,
    keys = {
      { "<leader>mt", "<cmd>RenderMarkdown toggle<CR>", desc = "Toggle Markdown Render" },
    },
  },
}
