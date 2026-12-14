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
sudo pacman -S git rustup
rustup default stable
rustup component add rust-src
```

### 3. Install Rust Glancer

Rust Glancer is the only Rust language server in this config. The `rust-glancer` binary must be on your PATH, or Rust LSP stays off. Neovim still starts.

Install it with cargo, from a checkout of a release tag. Run cargo from inside the checkout, so rustup uses the repo's pinned toolchain. Installing with `cargo install --git` from outside the checkout uses your default toolchain and fails on this release.

```bash
git clone --depth 1 --branch v0.5.3 https://github.com/rust-glancer/rust-glancer
cd rust-glancer
cargo install --locked --path crates/rust-glancer
```

On Windows (PowerShell):

```powershell
git clone --depth 1 --branch v0.5.3 https://github.com/rust-glancer/rust-glancer
cd rust-glancer
cargo install --locked --path crates\rust-glancer\
```

The binary goes to `~/.cargo/bin` (Windows: `%USERPROFILE%\.cargo\bin`), which rustup puts on your PATH. Check it:

```bash
rust-glancer --help
```

Or let the installer do it: `./install.sh --with-rust-glancer` (macOS, Linux) or `.\install.ps1 -WithRustGlancer` (Windows). It runs the same steps and installs `rust-src`.

Rust Glancer needs `rust-src` (step 2). Start Neovim, open a `.rs` file, and run `:LspInfo`. `rust_glancer` should be attached, and `rust_analyzer` should not.

**Notes:**
- The first build takes a few minutes.
- Do not run `cargo install --path .` at the repo root on `v0.5.3`. The root is a virtual workspace, so it fails. Use the `crates/rust-glancer` path.
- Diagnostics (`cargo check` errors) run on save. This config sets `diagnostics.onSave` in `lua/lsp.lua`. Upstream's default is off.
- Rust Glancer reads its settings from `init_options`, not `settings`. This config sets none, so upstream defaults apply.
- Rust Glancer is not installed through Mason. This config does not depend on Mason for it.
- The first start is slow. Rust Glancer indexes the workspace when it starts, so `:LspInfo` can show it attached while results are still loading. On a large workspace, give it a few minutes.
- Windows Defender may quarantine `rust-glancer.exe`. Exclude `%USERPROFILE%\.cargo\bin` (and `%LOCALAPPDATA%\rust-glancer-src`) from real-time scanning.
- **If you used the 2026 config, uninstall rust-analyzer from Mason first.** Run `:Mason`, select rust-analyzer and press `X`, or run `:MasonUninstall rust-analyzer`. `mason-lspconfig` enables every server Mason has installed, so a leftover rust-analyzer would start alongside Rust Glancer, and two Rust servers on one large project makes it slow and noisy.

### 4. Install this config

The installers copy `yearly_updates/2027/` into Neovim's config folder. Both use `stdpath("config")` from Neovim itself, back up the existing config first, and keep files they did not install (such as `lazy-lock.json`).

Until this edition is merged to `main`, pass the `develop` branch.

**macOS and Arch Linux (and other Unix-like systems):**

```bash
git clone --branch develop https://github.com/theodoreOnzGit/neovideConfig.git
cd neovideConfig/yearly_updates/2027
./install.sh
```

Options:

| Flag | Effect |
|---|---|
| `--clean` | Replace the whole config folder. Asks for confirmation (`--yes` skips it). |
| `--no-pull` | Do not update the repo first. |
| `--branch NAME` | Branch to clone when no checkout exists (default `main`). |

**Windows (PowerShell, no WSL):**

```powershell
git clone --branch develop https://github.com/theodoreOnzGit/neovideConfig.git
cd neovideConfig\yearly_updates\2027
.\install.ps1
```

Options: `-Clean`, `-NoPull`, `-Yes`, `-Branch NAME`, with the same meanings.

If PowerShell refuses to run the script, allow local scripts for your user once:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

**Install by hand** (if you prefer not to run a script): copy `init.lua`, `lua/` and `spell/` from `yearly_updates/2027/` into the folder that `nvim --headless -c 'lua print(vim.fn.stdpath("config"))' -c 'qa'` prints.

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

Neovim's native LSP defaults also apply once a server is attached: `K` hover, `grr` references, `gri` implementation, `grn` rename, `gra` code action, `gO` document symbols, `[d` / `]d` diagnostics.

### Files and navigation

| Key | Action |
|---|---|
| `<leader>e` | Toggle neo-tree file explorer |
| `f` | Hop to any word on screen |
| `<leader>ff` | Telescope: find files |
| `<leader>fb` | Telescope: buffers |
| `<leader>fh` | Telescope: help tags |

Telescope uses the leader prefix in 2027. The 2026 config bound these to a literal `\ff` / `\fb` / `\fh`, while its README said `<leader>`; the 2027 config follows the README. See [#7](https://github.com/theodoreOnzGit/neovideConfig/issues/7).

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
- Diagnostics run on save, so `cargo check` runs on each save. Turn this off in `lua/lsp.lua` if it is too slow.
- Only one Rust server runs.

**Not yet measured.** Memory and startup numbers will be published only when measured ([#4](https://github.com/theodoreOnzGit/neovideConfig/issues/4)).

---

## Known limitations

- Rust Glancer is experimental, and some LSP features may be missing or partial. Each feature is being checked against the server ([#2](https://github.com/theodoreOnzGit/neovideConfig/issues/2)).
- Diagnostics run on save here. `cargo check` runs on each save, which costs time on large workspaces.
- Build scripts are not executed. Generated code appears only after you build the project.
- Some changes take effect only after you save: new `impl` blocks and new imports. Same as upstream's documented behaviour.
- LuaSnip's optional `jsregexp` library (snippet transforms) is not built. It is turned off on every platform, so `make` is not needed.

---

## Differences from the 2026 edition

| Area | 2026 | 2027 |
|---|---|---|
| Rust server | rust-analyzer, with custom memory settings | Rust Glancer, default settings |
| Rust project scoping | Kovan `rust-project.json` discovery | Removed |
| Missing Rust tooling | rust-analyzer installed by Mason | Warning, config still starts |
| Platforms | Written for Arch and Windows | macOS, Windows and Linux, one config |
| Install | `install.sh` (Arch) | `install.sh` (Unix, macOS) and `install.ps1` (Windows) |
| Telescope keys | `\ff`, `\fb`, `\fh` (literal backslash) | `<leader>ff`, `<leader>fb`, `<leader>fh` |
| Keybindings, plugins | — | Otherwise unchanged |

---

## Validation status

Full log: [AGENTS.md](AGENTS.md), "Validation status".

Verified:

- All Lua files pass a syntax check.
- `install.sh`: fresh install, backup of an existing config, `--clean` refused without confirmation, and `--clean --yes`. Tested with a version stub, since the container's Neovim is 0.9.5.
- `install.ps1` parses under PowerShell 7.4.6.

Not verified: Neovim 0.11+ startup, plugin installation, LSP attachment (Lua, LaTeX, Rust Glancer), `install.ps1` at runtime on Windows, any install on macOS, and memory or startup measurements.
