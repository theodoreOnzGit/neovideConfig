-- Headless check that Rust Glancer attaches to a Rust file, that rust-analyzer
-- does not, and that diagnostics appear after a save.
--
-- Needs the rust-glancer binary on PATH and a demo crate at $ATTACH_PROJECT
-- that contains a type error in src/main.rs.
--   ATTACH_PROJECT=/path/to/demo nvim --headless -c "luafile tests/attach-rust.lua" -c "qa!"

local project = vim.env.ATTACH_PROJECT
if not project or project == "" then
  print("FAIL  ATTACH_PROJECT is not set")
  vim.cmd("cquit 1")
  return
end

local failures = {}
local function check(name, ok, detail)
  print((ok and "PASS  " or "FAIL  ") .. name .. (detail and (": " .. detail) or ""))
  if not ok then table.insert(failures, name) end
end

vim.cmd("edit " .. vim.fn.fnameescape(project .. "/src/main.rs"))

local attached = vim.wait(180000, function()
  return #vim.lsp.get_clients({ bufnr = 0, name = "rust_glancer" }) > 0
end, 500)
check("rust_glancer attaches", attached)
check("rust_analyzer not running", #vim.lsp.get_clients({ name = "rust_analyzer" }) == 0)

vim.cmd("write")
local got = vim.wait(240000, function()
  return #vim.diagnostic.get(0) > 0
end, 1000)
check("diagnostics appear after save", got, got and vim.diagnostic.get(0)[1].message or nil)

if #failures > 0 then
  print(string.format("%d attach check(s) failed", #failures))
  vim.cmd("cquit 1")
else
  print("attach checks passed")
end
