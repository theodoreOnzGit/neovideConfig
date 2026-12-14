-- Headless smoke test for the installed 2027 config.
--
-- Run after the config is installed and plugins are synced:
--   nvim --headless "+Lazy! sync" +qa
--   nvim --headless -c "luafile tests/check.lua" -c "qa!"
--
-- Exits with status 1 if any check fails. Uses only APIs available in Neovim
-- 0.11+, and runs the same on Windows, macOS and Linux.

local failures = {}

local function check(name, ok, detail)
  if ok then
    print("PASS  " .. name)
  else
    local msg = "FAIL  " .. name
    if detail then msg = msg .. ": " .. tostring(detail) end
    print(msg)
    table.insert(failures, name)
  end
end

-- Options --------------------------------------------------------------------

check("leader is Space", vim.g.mapleader == " ", vim.g.mapleader)
check("termguicolors on", vim.opt.termguicolors:get() == true)
check("spelllang is en_gb", vim.opt.spelllang:get()[1] == "en_gb", vim.inspect(vim.opt.spelllang:get()))
check("netrw disabled", vim.g.loaded_netrwPlugin == 1)

-- Plugins load ---------------------------------------------------------------

local modules = {
  "lazy",
  "neo-tree",
  "telescope",
  "harpoon.mark",
  "aerial",
  "hop",
  "blink.cmp",
  "luasnip",
  "mason",
  "mason-lspconfig",
}
for _, mod in ipairs(modules) do
  local ok, err = pcall(require, mod)
  check("require " .. mod, ok, not ok and err or nil)
end

-- Keybindings ----------------------------------------------------------------

-- Keys are written as the README shows them. <leader> is expanded here so
-- maparg gets the real key sequence.
local function has_mapping(mode, lhs)
  local expanded = lhs:gsub("<leader>", vim.g.mapleader or "\\")
  local keys = vim.api.nvim_replace_termcodes(expanded, true, true, true)
  return vim.fn.maparg(keys, mode) ~= ""
end

local mappings = {
  "<leader>gd",
  "<leader>gr",
  "<leader>rn",
  "<leader>ca",
  "<leader>e",
  "<leader>ff",
  "<leader>fb",
  "<leader>fh",
  "<leader>b",
  "<leader><Esc>",
  "<leader>q",
  "f",
}
for _, lhs in ipairs(mappings) do
  check("keymap " .. lhs, has_mapping("n", lhs))
end

-- Language servers -----------------------------------------------------------

-- rust-analyzer must not be configured anywhere in lsp.lua. The check looks for
-- the quoted server name, so comments that mention it do not trip it.
local lsp_path = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "lsp.lua")
local lsp_src = table.concat(vim.fn.readfile(lsp_path), "\n")
check("rust_analyzer not configured", not lsp_src:find('"rust_analyzer"', 1, true))
check("rust_glancer referenced", lsp_src:find('"rust_glancer"', 1, true) ~= nil)

-- rust-glancer is optional. Its absence must not be an error. Report it.
if vim.fn.executable("rust-glancer") == 1 then
  print("INFO  rust-glancer found on PATH")
else
  print("INFO  rust-glancer not on PATH (expected on CI; Rust LSP stays off)")
end

-- Startup messages ----------------------------------------------------------

-- Errors during init.lua or plugin setup are printed, not raised, so pcall
-- checks cannot see them. Read the message history instead.
local messages = vim.fn.execute("messages")
check("no startup errors in :messages", not messages:find("Error detected while processing", 1, true)
  and not messages:find("E%d+:"), messages:match("[^\n]*Error[^\n]*") or messages:match("E%d+:[^\n]*"))

-- Result ---------------------------------------------------------------------

if #failures > 0 then
  print(string.format("%d check(s) failed", #failures))
  vim.cmd("cquit 1")
else
  print("all checks passed")
end
