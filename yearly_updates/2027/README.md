# 2027 Neovim config

The 2027 edition of this Neovim config. It works the same on **macOS, Windows and Linux**, using one Lua config.

It is based on the [2026 edition](../2026/), which stays unchanged and is still the reference.

Tracking issue: https://github.com/theodoreOnzGit/neovideConfig/issues/9

---

## Why the shift

The 2026 config used **rust-analyzer** for Rust. On large Cargo workspaces, rust-analyzer used a lot of memory. To keep it usable, the 2026 config accumulated workarounds:

- Checking only the active crate, and skipping examples, benches and tests
- A capped Salsa cache (`lru.capacity = 64`)
- Cache priming turned off
- A custom step that found a scoped `rust-project.json` for each crate

Those workarounds added complexity, and they were written for one project's layout.

**2027 replaces rust-analyzer with [Rust Glancer](https://github.com/rust-glancer/rust-glancer)**, an LSP built around low memory use and fast restarts. The aim is to remove the workarounds, not to port them. Whether it really uses less memory is still open: see the measurement work in [issue #4](https://github.com/theodoreOnzGit/neovideConfig/issues/4). No memory claims are made here until that is measured.

What does **not** change: the plugin stack, the keybindings, and the workflow.

### What Rust Glancer is (and is not)

- **Experimental.** Upstream describes it as "incomplete-by-design" and about 90% complete. Expect gaps.
- **VS Code first.** Neovim has no official client. Neovim support comes from the nvim-lspconfig entry, and that entry is community-maintained.
- **Diagnostics are off by default.** `cargo check` errors will not show unless you turn diagnostics on.
- **It does not run build scripts.** It reads existing `target/` artifacts. Run `cargo check` or `cargo build` yourself when generated code matters.
- **`rust-src` is required.** Install it with `rustup component add rust-src`.

---

## Requirements

| Tool | Why | Required? |
|---|---|---|
| Neovim **0.11+** | Native `vim.lsp.enable` | Yes |
| git | lazy.nvim bootstraps itself by cloning | Yes |
| A Nerd Font in your terminal | File and symbol icons | Recommended |
| rustup, with `rust-src` | Rust toolchain for Rust Glancer | For Rust only |
| `rust-glancer` binary on PATH | Rust LSP | For Rust only |
| `make` | Builds luasnip's `jsregexp` for snippet transforms | Optional (Linux and macOS only) |
| `claude` CLI | Enables claudecode.nvim | Optional |

The config starts without the Rust tools. It shows a warning instead of failing.

---

## Installation

### 1. Install Neovim 0.11 or newer

**macOS** (Homebrew):

```bash
brew install neovim
```

**Windows** (winget):

```powershell
winget install Neovim.Neovim
```

**Arch Linux:**

```bash
sudo pacman -S neovim
```

**Other Linux:** install a release of Neovim 0.11+ from the [Neovim releases page](https://github.com/neovim/neovim/releases). Some distro packages are older than 0.11. Check with `nvim --version`.

### 2. Install git, a Nerd Font, and the Rust toolchain

**macOS:**

```bash
brew install git
brew install --cask font-jetbrains-mono-nerd-font   # or any Nerd Font
brew install rustup && rustup-init                  # then open a new shell
rustup component add rust-src
```

**Windows:**

```powershell
winget install -e --id Git.Git
winget install -e --id Rustlang.Rustup
rustup component add rust-src
```

Install a Nerd Font from [nerdfonts.com](https://www.nerdfonts.com/font-downloads) and select it in your terminal.

**Arch Linux:**

```bash
sudo pacman -S git rustup make
rustup default stable
rustup component add rust-src
```

### 3. Install Rust Glancer

Pick one option.

**Prebuilt binary:** download the build for your platform from the [releases page](https://github.com/rust-glancer/rust-glancer/releases). Put `rust-glancer` on your PATH.

**Windows (Scoop):** Rust Glancer has Scoop support. See the [install docs](https://rust-glancer.github.io/docs/usage/INSTALL.html) for the current bucket and command.

**Build from source** (any platform, needs cargo):

```bash
git clone https://github.com/rust-glancer/rust-glancer
cd rust-glancer
cargo build --release -p rust-glancer
```

Then add `target/release/` to your PATH, or point the config at the built binary.

Check it is found:

```bash
rust-glancer --help
```

**Mason:** Rust Glancer is also in the Mason registry, but this config does not rely on Mason for it.

### 4. Install this config

The 2027 edition is installed by copying `yearly_updates/2027/` to Neovim's config directory. The installers for each platform (`install.sh` and `install.ps1`) are still in progress ([#5](https://github.com/theodoreOnzGit/neovideConfig/issues/5), [#6](https://github.com/theodoreOnzGit/neovideConfig/issues/6)). Until they exist, copy by hand.

Check the config directory first. Neovim reports it:

```bash
nvim --headless -c 'lua print(vim.fn.stdpath("config"))' -c 'qa'
```

**macOS and Linux:**

```bash
git clone https://github.com/theodoreOnzGit/neovideConfig.git
mkdir -p ~/.config/nvim
cp -a neovideConfig/yearly_updates/2027/. ~/.config/nvim/
```

Back up an existing `~/.config/nvim` first if you have one.

**Windows (PowerShell):**

```powershell
git clone https://github.com/theodoreOnzGit/neovideConfig.git
New-Item -ItemType Directory -Force "$env:LOCALAPPDATA\nvim" | Out-Null
Copy-Item -Recurse -Force "neovideConfig\yearly_updates\2027\*" "$env:LOCALAPPDATA\nvim\"
```

Back up an existing `%LOCALAPPDATA%\nvim` first if you have one.

### 5. First launch

Start `nvim`. lazy.nvim installs the plugins on first launch. Then run:

```vim
:checkhealth
:Lazy
:Mason
```

---

## Keybindings

Leader is **Space**. The keys below are the ones this config binds, and they match `lua/keymaps.lua` and `lua/telescope_harpoon.lua`.

### Language server

| Key | Action |
|---|---|
| `<leader>gd` | Go to definition |
| `<leader>gr` | Go to references |
| `<leader>rn` | Rename symbol |
| `<leader>ca` | Code actions |

Neovim's native LSP defaults also apply once a server is attached: `K` hover, `grr` references, `gri` implementation, `grt` type definition, `grn` rename, `gra` code action, `gO` document symbols, `[d` / `]d` diagnostics.

### Files and navigation

| Key | Action |
|---|---|
| `<leader>e` | Toggle neo-tree file explorer |
| `f` | Hop to any word on screen |
| `\ff` | Telescope: find files |
| `\fb` | Telescope: buffers |
| `\fh` | Telescope: help tags |

Note the `\ff`, `\fb` and `\fh` bindings: these are a literal backslash followed by the letters, not `<leader>`. The 2026 README documented them as `<leader>ff` etc.; that is a documentation error, tracked in [#7](https://github.com/theodoreOnzGit/neovideConfig/issues/7).

### Harpoon (file marks)

| Key | Action |
|---|---|
| `<leader>b` | Mark current file |
| `<leader><Esc>` | Quick menu |
| `<leader>q` | Telescope picker for marks |

### Completion (blink.cmp, inside the popup)

| Key | Action |
|---|---|
| `<CR>` | Confirm selection |
| `<C-space>` | Trigger completion / toggle docs |
| `<C-e>` | Dismiss the menu |
| `<C-b>` / `<C-f>` | Scroll docs up / down |
| `<Tab>` / `<S-Tab>` | Next / previous snippet placeholder |

---

## Plugins

| Function | Plugin |
|---|---|
| Plugin manager | lazy.nvim |
| File explorer | neo-tree.nvim (v3.x) |
| Colourscheme | gruvbox |
| Statusline | vim-airline |
| Symbol outline | aerial.nvim |
| Jumps | hop.nvim |
| Git | vim-fugitive |
| Alignment | vim-easy-align |
| Fuzzy finder | telescope.nvim (0.1.x) |
| File marks | harpoon (v1 API) |
| Snippets | LuaSnip |
| LSP installer | mason.nvim, mason-lspconfig.nvim |
| LSP defaults | nvim-lspconfig |
| Completion | blink.cmp |
| AI (optional) | claudecode.nvim, only when `claude` is on PATH |

Treesitter is intentionally absent. See the 2026 `CLAUDE.md` for why.

---

## Language servers

| Language | Server | How it is set up |
|---|---|---|
| Rust | **rust-glancer** | Native LSP, enabled only if `rust-glancer` is on PATH |
| Lua | lua_ls | Installed by Mason, enabled automatically |
| LaTeX | texlab | Installed by Mason, enabled automatically |

rust-analyzer is **not** installed, enabled or attached in this edition.

Rust Glancer reads its settings only from `init_options`. None are set in this config. Upstream defaults apply.

---

## Memory-conscious design

- No rust-analyzer. The Kovan scoping, cache caps and cache-priming workarounds are removed.
- Rust Glancer offloads indexed packages to disk by default. Only the workspace's bodies are indexed; dependencies get semantic analysis only.
- Diagnostics are off, so `cargo check` does not run on every save.
- Only one Rust server runs.

**Not yet measured.** Memory and startup numbers will be published only when measured ([#4](https://github.com/theodoreOnzGit/neovideConfig/issues/4)).

---

## Known limitations

- Rust Glancer is experimental, and some LSP features may be missing or partial. Each feature is being checked against the server ([#2](https://github.com/theodoreOnzGit/neovideConfig/issues/2)).
- Diagnostics are off by default.
- Build scripts are not executed. Generated code appears only after you build the project.
- Some changes take effect only after you save: new `impl` blocks and new imports. Same as upstream's documented behaviour.
- The LuaSnip build step runs `make install_jsregexp`. Without `make` (typical on Windows), that build fails and snippet transforms are unavailable. Neovim still starts. Fixing this is part of [#5](https://github.com/theodoreOnzGit/neovideConfig/issues/5).

---

## Differences from the 2026 edition

| Area | 2026 | 2027 |
|---|---|---|
| Rust server | rust-analyzer, with custom memory settings | Rust Glancer, default settings |
| Rust project scoping | Kovan `rust-project.json` discovery | Removed |
| Missing Rust tooling | rust-analyzer installed by Mason | Warning, config still starts |
| Platforms | Written for Arch and Windows | macOS, Windows and Linux, one config |
| Install | `install.sh` (Arch) | Manual copy for now; `install.sh` and `install.ps1` in progress |
| Keybindings, plugins | — | Unchanged |

---

## Validation status

Checked so far:

- Lua files were copied from 2026 and changed only where noted.
- No `rust_analyzer` references remain in the 2027 directory.

Not yet verified: Neovim 0.11+ startup, plugin loading, LSP attachment, Rust Glancer capabilities, and any Windows or macOS install. See `CLAUDE.md` once it is written.
