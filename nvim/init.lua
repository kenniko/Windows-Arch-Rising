vim.g.base46_cache = vim.fn.stdpath "data" .. "/base46/"
vim.g.mapleader = " "

-- bootstrap lazy and all plugins
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"

if not vim.uv.fs_stat(lazypath) then
  local repo = "https://github.com/folke/lazy.nvim.git"
  vim.fn.system { "git", "clone", "--filter=blob:none", repo, "--branch=stable", lazypath }
end

vim.opt.rtp:prepend(lazypath)

local lazy_config = require "configs.lazy"

-- load plugins
require("lazy").setup({
  {
    "NvChad/NvChad",
    lazy = false,
    branch = "v2.5",
    import = "nvchad.plugins",
  },

  { import = "plugins" },
}, lazy_config)

-- load theme
dofile(vim.g.base46_cache .. "defaults")
dofile(vim.g.base46_cache .. "statusline")

require "options"
require "autocmds"

vim.schedule(function()
  require "mappings"
end)

-- BEGIN MATUGEN PURPLE OVERRIDE
local function apply_purple_ui()
  local hl = vim.api.nvim_set_hl

  -- NvimTree folder names, icons & separator
  hl(0, "Directory", { fg = "#c8c8c8" })
  hl(0, "NvimTreeFolderIcon", { fg = "#c8c8c8" })
  hl(0, "NvimTreeFolderName", { fg = "#c8c8c8" })
  hl(0, "NvimTreeOpenedFolderName", { fg = "#dfdfdf", bold = true })
  hl(0, "NvimTreeEmptyFolderName", { fg = "#a3a3a3" })
  hl(0, "NvimTreeSymlinkFolderName", { fg = "#dfdfdf" })
  hl(0, "NvimTreeRootFolder", { fg = "#c8c8c8", bold = true })
  hl(0, "NvimTreeIndentMarker", { fg = "#3c3c3c" })
  hl(0, "NvimTreeFolderArrowClosed", { fg = "#707070" })
  hl(0, "NvimTreeFolderArrowOpen", { fg = "#c8c8c8" })
  hl(0, "NvimTreeWinSeparator", { fg = "#3c3c3c" })
  hl(0, "WinSeparator", { fg = "#3c3c3c" })
end

vim.api.nvim_create_autocmd({ "VimEnter", "ColorScheme", "BufEnter", "FileType" }, {
  callback = function()
    vim.schedule(apply_purple_ui)
  end,
})
-- END MATUGEN PURPLE OVERRIDE
