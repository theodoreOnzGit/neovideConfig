-- Language servers + completion.
--
-- The plugins themselves are declared in lua/plugins.lua; this file holds the
-- actual configuration so the LSP logic is easy to find and read.
--
-- 2027 change: rust-analyzer has been removed. Rust is served by Rust Glancer
-- (`rust-glancer lsp`), a lower-memory LSP. See README.md for why.

-- install + manage language servers
require("mason").setup()

-- Rust Glancer.
-- The server definition (cmd, filetypes, root_dir) comes from nvim-lspconfig's
-- `lsp/rust_glancer.lua`, which is a dependency of mason-lspconfig (plugins.lua).
-- It is enabled only when the binary is on PATH, so a machine without it still
-- starts Neovim cleanly.
--
-- Rust Glancer reads its settings only from `init_options` (not `settings`),
-- and only at startup: after changing them, run :LspRestart.
-- Diagnostics (cargo check) are off upstream by default. Turned on here for
-- save. Keys checked against upstream v0.5.3 (crates/lsp/proto/src/config).
if vim.fn.executable("rust-glancer") == 1 then
  vim.lsp.config("rust_glancer", {
    init_options = {
      diagnostics = { onSave = true },
    },
  })
  vim.lsp.enable("rust_glancer")
else
  vim.notify(
    "rust-glancer not found on PATH: Rust LSP disabled. See README.md, 'Rust Glancer'.",
    vim.log.levels.WARN
  )
end

-- Lua and LaTeX servers, installed by mason and enabled through native LSP.
-- `automatic_enable` calls vim.lsp.enable() for installed servers.
--
-- rust_analyzer is deliberately absent: it is never installed, enabled or
-- attached in this edition.
require("mason-lspconfig").setup({
  ensure_installed = { "lua_ls", "texlab" },
  automatic_enable = true,
})

-- completion engine: blink.cmp.
-- Pulls items from the LSP source and the luasnip snippets source, and applies
-- snippet capabilities to the servers automatically. Unchanged from 2026.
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
