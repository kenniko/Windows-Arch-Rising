return {
  {
    "vyfor/cord.nvim",
    build = ":Cord update",
    event = "VeryLazy",
    opts = {
      editor = {
        client = "nvchad",
        tooltip = "NvChad",
      },
      display = {
        theme = "default",
        flavor = "dark",
      },
    },
  },
}