-- Language servers + completion.
--
-- The plugins themselves are declared in lua/plugins.lua; this file holds the
-- actual configuration so the LSP logic is easy to find and read.

-- install + manage language servers
require("mason").setup()

-- Keep rust-analyzer memory bounded on large multi-crate workspaces:
-- 1. Only check the active crate (not --workspace) and skip examples/benches/tests.
-- 2. Cap the internal Salsa LRU cache.
-- 3. If Neovim is launched inside a member crate directory (a Cargo.toml with
--    [package] and without [workspace]), pass `linkedProjects` so rust-analyzer
--    only loads that crate and its dependencies instead of the whole workspace.
local ra_settings = {
  check = {
    workspace = false,
    allTargets = false,
  },
  cargo = {
    allTargets = false,
  },
  lru = {
    capacity = 64,
  },
}

local cwd_cargo = vim.fn.getcwd() .. "/Cargo.toml"
if vim.fn.filereadable(cwd_cargo) == 1 then
  local has_package, has_workspace = false, false
  for _, line in ipairs(vim.fn.readfile(cwd_cargo)) do
    if line:match("^%s*%[package%]") then
      has_package = true
    elseif line:match("^%s*%[workspace%]") then
      has_workspace = true
    end
  end
  if has_package and not has_workspace then
    ra_settings.linkedProjects = { cwd_cargo }
  end
end

vim.lsp.config("rust_analyzer", {
  settings = {
    ["rust-analyzer"] = ra_settings,
  },
})

-- ensure the servers we want are installed, then enable them through Neovim's
-- native LSP. `automatic_enable` calls vim.lsp.enable() for installed servers,
-- so we no longer need lsp-zero.
require("mason-lspconfig").setup({
  -- rust_analyzer is crucial for this config.
  -- NOTE: mason installs the rust-analyzer binary, but it analyses against your
  -- installed Rust toolchain, so you still need rustup/cargo on the system
  -- (e.g. Arch: sudo pacman -S rustup && rustup default stable).
  ensure_installed = { "rust_analyzer", "lua_ls", "texlab" },
  automatic_enable = true,
})

-- completion engine: blink.cmp.
-- Pulls items from the LSP source (rust_analyzer + texlab) and the luasnip
-- snippets source, and applies snippet capabilities to the servers
-- automatically. luasnip is the snippet engine.
require("blink.cmp").setup({
  snippets = { preset = "luasnip" },
  sources = { default = { "lsp", "snippets", "buffer", "path" } },

  -- keymaps mirror the previous nvim-cmp bindings so existing muscle memory is
  -- preserved (these apply only inside the completion popup).
  keymap = {
    preset = "enter",                                                      -- <CR> confirms selection
    ["<C-space>"] = { "show", "show_documentation", "hide_documentation" }, -- trigger completion
    ["<C-e>"] = { "hide", "fallback" },                                    -- abort/close
    ["<C-b>"] = { "scroll_documentation_up", "fallback" },                 -- scroll docs up
    ["<C-f>"] = { "scroll_documentation_down", "fallback" },               -- scroll docs down
    -- <Tab>/<S-Tab> (from the enter preset) jump between snippet placeholders
  },
})
