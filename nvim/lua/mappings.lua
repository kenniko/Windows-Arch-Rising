require "nvchad.mappings"

local map = vim.keymap.set
local unmap = vim.keymap.del

-- Return to Normal mode ONLY when pressing Esc
pcall(unmap, "i", "jk")

-- Save ONLY in Normal mode
map("n", "<C-s>", "<cmd>w<cr>", { desc = "Save" })

-- Actions directly in Insert / Visual mode
map("i", "<C-a>", "<Esc>gg0vG$", { desc = "Select all" })
map("v", "<BS>", '"_di', { desc = "Delete selection without overwriting register" })
map("v", "<Del>", '"_di', { desc = "Delete selection without overwriting register" })
map("v", "<C-c>", '"+yi', { desc = "Copy" })
map("v", "<C-x>", '"+di', { desc = "Cut" })
map("i", "<C-v>", "<C-r>+", { desc = "Paste" })
map("v", "<C-v>", '"+pi', { desc = "Paste over selection" })
map("i", "<C-z>", "<C-o>u", { desc = "Undo" })
map("i", "<C-y>", "<C-o><C-r>", { desc = "Redo" })