-- Language servers + completion.
--
-- The plugins themselves are declared in lua/plugins.lua; this file holds the
-- actual configuration so the LSP logic is easy to find and read.

-- install + manage language servers
require("mason").setup()

-- Keep rust-analyzer memory bounded on large multi-crate workspaces:
-- 1. Only check the active crate (not --workspace) and skip examples/benches/tests.
-- 2. Cap the internal Salsa LRU cache, and skip cache priming: by default
--    rust-analyzer indexes every crate in the closure at startup (818 crates
--    for outram-park-digital-twin-engine); without priming it loads only what
--    the open files reach, at the cost of a slower first jump into a new crate.
-- 3. If Neovim is launched inside a member crate directory (a Cargo.toml with
--    [package] and without [workspace]), look for a single-crate/partition
--    `rust-project.json` (either `<cwd>/rust-project.json` or the matching
--    kovan partition under `<workspace>/target/kovan-scip/parts/<id>/rust-project.json`)
--    and pass it to `linkedProjects` so rust-analyzer only loads that crate's
--    dependency closure instead of the entire parent workspace.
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
  cachePriming = {
    enable = false,
  },
}

local function find_scoped_rust_project(cwd)
  local local_proj = cwd .. "/rust-project.json"
  if vim.fn.filereadable(local_proj) == 1 then
    return local_proj
  end

  local cwd_cargo = cwd .. "/Cargo.toml"
  if vim.fn.filereadable(cwd_cargo) ~= 1 then
    return nil
  end
  local has_package, has_workspace, in_package, pkg_name = false, false, false, nil
  for _, line in ipairs(vim.fn.readfile(cwd_cargo)) do
    if line:match("^%s*%[package%]") then
      has_package, in_package = true, true
    elseif line:match("^%s*%[workspace%]") then
      has_workspace, in_package = true, false
    elseif line:match("^%s*%[") then
      in_package = false
    elseif in_package and not pkg_name then
      pkg_name = line:match('^%s*name%s*=%s*"([^"]+)"')
    end
  end
  if not (has_package and not has_workspace and pkg_name) then
    return nil
  end

  -- Walk up to find a parent workspace with `target/kovan-scip/`.
  local dir = vim.fn.fnamemodify(cwd, ":h")
  while dir and dir ~= "" and dir ~= "/" do
    local direct_proj = dir .. "/target/kovan-scip/rust-project-" .. pkg_name .. ".json"
    if vim.fn.filereadable(direct_proj) == 1 then
      return direct_proj
    end
    local plan_path = dir .. "/target/kovan-scip/plan.json"
    if vim.fn.filereadable(plan_path) == 1 then
      local ok, plan = pcall(vim.json.decode, table.concat(vim.fn.readfile(plan_path), "\n"))
      if ok and type(plan) == "table" and type(plan.partitions) == "table" then
        for _, part in ipairs(plan.partitions) do
          if type(part.members) == "table" and type(part.id) == "string" then
            for _, m in ipairs(part.members) do
              if m == pkg_name then
                local proj = dir .. "/target/kovan-scip/parts/" .. part.id .. "/rust-project.json"
                if vim.fn.filereadable(proj) == 1 then
                  return proj
                end
              end
            end
          end
        end
      end
      break
    end
    local parent = vim.fn.fnamemodify(dir, ":h")
    if parent == dir then
      break
    end
    dir = parent
  end
  return nil
end

local scoped_project = find_scoped_rust_project(vim.fn.getcwd())
if scoped_project then
  ra_settings.linkedProjects = { scoped_project }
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
