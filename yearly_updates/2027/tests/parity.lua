-- Parity check (issue #7): the keybindings from the 2026 edition work headless.
--
-- Run after tests/attach-rust.lua, with the same demo crate:
--   ATTACH_PROJECT=/path/to/demo nvim --headless -c "luafile tests/parity.lua" -c "qa!"
-- Keys are fed as real input, so the mappings and the plugins behind them are exercised.

local project = vim.env.ATTACH_PROJECT
if not project or project == "" then
  print("FAIL  ATTACH_PROJECT is not set")
  vim.cmd("cquit 1")
  return
end

local failures = {}
local function check(name, ok, detail)
  print((ok and "PASS  " or "FAIL  ") .. name .. (detail and (": " .. tostring(detail)) or ""))
  if not ok then table.insert(failures, name) end
end

local function feed(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "x", false)
end

local function wait_for(ms, fn)
  return vim.wait(ms, fn, 50)
end

local function has_filetype(ft)
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == ft then return true end
  end
  return false
end

-- Open the demo file and wait for rust_glancer, so LSP maps exist.
vim.cmd("edit " .. vim.fn.fnameescape(project .. "/src/main.rs"))
local attached = wait_for(180000, function()
  return #vim.lsp.get_clients({ bufnr = 0, name = "rust_glancer" }) > 0
end)
check("rust_glancer attached (precondition)", attached)

-- Native LSP defaults (Neovim 0.11+), set when a server attaches.
-- grt is not a default in Neovim 0.11, so it is left out.
for _, lhs in ipairs({ "K", "grr", "gri", "grn", "gra", "gO" }) do
  check("LSP default " .. lhs, vim.fn.maparg(lhs, "n") ~= "")
end

-- Config keymaps from keymaps.lua: they exist and are bound to a function.
for _, lhs in ipairs({ "<leader>gd", "<leader>gr", "<leader>rn", "<leader>ca" }) do
  local keys = vim.api.nvim_replace_termcodes(lhs:gsub("<leader>", " "), true, true, true)
  check("config keymap " .. lhs, vim.fn.maparg(keys, "n") ~= "")
end

-- neo-tree: <leader>e toggles the explorer.
feed("<leader>e")
check("<leader>e opens neo-tree", wait_for(5000, function() return has_filetype("neo-tree") end))
feed("<leader>e")
check("<leader>e closes neo-tree", wait_for(5000, function() return not has_filetype("neo-tree") end))

-- telescope: each finder opens a prompt, and <Esc> closes it.
for _, key in ipairs({ "<leader>ff", "<leader>fb", "<leader>fh" }) do
  feed(key)
  check(key .. " opens telescope", wait_for(5000, function() return vim.bo.filetype == "TelescopePrompt" end))
  feed("<Esc>")
  wait_for(3000, function() return vim.bo.filetype ~= "TelescopePrompt" end)
end

-- harpoon v1: <leader>b marks the file, <leader><Esc> opens the quick menu.
feed("<leader>b")
local harpoon_ok, mark = pcall(require, "harpoon.mark")
check("<leader>b marks the file (harpoon)", harpoon_ok and mark.get_length() > 0,
  harpoon_ok and nil or mark)
feed("<leader><Esc>")
check("<leader><Esc> opens harpoon menu", wait_for(5000, function() return vim.bo.filetype == "harpoon" end))
feed("q")
wait_for(3000, function() return vim.bo.filetype ~= "harpoon" end)

-- blink.cmp completion is not covered here: it needs a real UI to show its menu.

if #failures > 0 then
  print(string.format("%d parity check(s) failed: %s", #failures, table.concat(failures, ", ")))
  vim.cmd("cquit 1")
else
  print("parity checks passed")
end
