---@type ChadrcConfig
local M = {}

M.base46 = {
  theme = "everblush",
  transparency = true,

  -- Only the UI is made gray. Syntax colors (keyword, string, function, etc.)
  -- are intentionally not overridden, so they follow everblush.
  hl_override = {
    FloatBorder = { fg = "#c6c6c6" },
    WinSeparator = { fg = "#353535" },
    LineNr = { fg = "#5a5a5a" },
    CursorLine = { bg = "#1f1f1f" },
    CursorLineNr = { fg = "#e2e2e2", bold = true },
    Visual = { bg = "#2a2a2a" },
    TelescopeBorder = { fg = "#c6c6c6" },
    TelescopePromptBorder = { fg = "#c6c6c6" },
    TelescopeResultsBorder = { fg = "#353535" },
    TelescopePreviewBorder = { fg = "#353535" },
    PmenuSel = { bg = "#2a2a2a", fg = "#ffffff", bold = true },
    MatchParen = { fg = "#ffffff", bg = "#474747", bold = true },

    Directory = { fg = "#c6c6c6" },
    NvimTreeFolderIcon = { fg = "#c6c6c6" },
    NvimTreeFolderName = { fg = "#c6c6c6" },
    NvimTreeOpenedFolderName = { fg = "#e2e2e2", bold = true },
    NvimTreeEmptyFolderName = { fg = "#919191" },
    NvimTreeSymlinkFolderName = { fg = "#e2e2e2" },
    NvimTreeIndentMarker = { fg = "#353535" },
    NvimTreeFolderArrowClosed = { fg = "#5a5a5a" },
    NvimTreeFolderArrowOpen = { fg = "#c6c6c6" },
    NvimTreeCursorLine = { bg = "#1f1f1f" },
    NvimTreeWinSeparator = { fg = "#353535" },
  },
}

-- Language servers installed by `:MasonInstallAll`
M.mason = {
  pkgs = { "html-lsp", "css-lsp", "rust-analyzer", "jdtls" },
}

return M
