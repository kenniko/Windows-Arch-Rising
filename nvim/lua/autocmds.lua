require "nvchad.autocmds"

local function set_transparent()
  local groups = {
    "Normal", "NormalNC", "NormalFloat", "FloatBorder",
    "SignColumn", "EndOfBuffer", "MsgArea", "WinSeparator",
    "NvimTreeNormal", "NvimTreeNormalNC", "NvimTreeEndOfBuffer",
    "TelescopeNormal", "TelescopeBorder", "TabLineFill"
  }
  for _, name in ipairs(groups) do
    vim.api.nvim_set_hl(0, name, { bg = "NONE", ctermbg = "NONE" })
  end
  vim.api.nvim_set_hl(0, "FloatBorder", { fg = "#e63946", bg = "NONE" })
  vim.api.nvim_set_hl(0, "WinSeparator", { fg = "#4a1920", bg = "NONE" })
end

set_transparent()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_transparent })
