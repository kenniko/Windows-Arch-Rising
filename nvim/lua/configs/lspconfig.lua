require("nvchad.configs.lspconfig").defaults()

-- Path of an executable installed by Mason (works before Mason has added its bin folder to PATH).
local function mason_bin(name)
  local bin = vim.fn.stdpath "data" .. "/mason/bin/" .. name
  for _, candidate in ipairs { bin, bin .. ".cmd" } do
    if vim.uv.fs_stat(candidate) then
      return candidate
    end
  end
end

-- jdtls (Java): use a manual install in ~/jdtls if present, otherwise the Mason package.
-- If neither exists the server is simply not enabled, so Neovim starts without errors.
local function jdtls_cmd()
  local home = vim.fn.expand "~" .. "/jdtls"
  local workspace = vim.fn.stdpath "cache" .. "/jdtls-workspace"

  local launchers = vim.fn.glob(home .. "/plugins/org.eclipse.equinox.launcher_*.jar", false, true)
  if #launchers > 0 then
    table.sort(launchers)
    return {
      "java",
      "-Declipse.application=org.eclipse.jdt.ls.core.id1",
      "-Dosgi.bundles.defaultStartLevel=4",
      "-Declipse.product=org.eclipse.jdt.ls.core.product",
      "-Xmx1g",
      "--add-modules=ALL-SYSTEM",
      "--add-opens", "java.base/java.util=ALL-UNNAMED",
      "--add-opens", "java.base/java.lang=ALL-UNNAMED",
      "-jar", launchers[#launchers],
      "-configuration", home .. "/config_win",
      "-data", workspace,
    }
  end

  local mason = mason_bin "jdtls"
  if mason then
    return { mason, "-data", workspace }
  end
end

local servers = { "html", "cssls", "rust_analyzer" }

local java_cmd = jdtls_cmd()
if java_cmd then
  vim.lsp.config("jdtls", { cmd = java_cmd })
  table.insert(servers, "jdtls")
end

vim.lsp.config("rust_analyzer", {
  cmd = { mason_bin "rust-analyzer" or "rust-analyzer" },
  filetypes = { "rust" },
  root_markers = { "Cargo.toml", "rust-project.json", ".git" },
})

for _, server in ipairs(servers) do
  vim.lsp.enable(server)
end
