# Agent guidance: 2027 Neovim config

This file is the single source of agent guidance for this edition. `CLAUDE.md`
points here. Read this before changing anything in this folder.

## Hard rules

- **Response format:** answer in one short paragraph, then at most 3–4 summary bullet points. Shorter is better. Expand only if the user asks.

## Scope

- Work only in `yearly_updates/2027/`, unless the user explicitly says otherwise.
- Do not modify `yearly_updates/2026/`. It is the behavioural baseline and stays as it is.
- Do not deploy this config over an active Neovim install. Deployment is the user's step.
- Tracking issue: https://github.com/theodoreOnzGit/neovideConfig/issues/9

## Why 2027 exists

The 2026 config ran rust-analyzer. On large Cargo workspaces it used too much
memory, and 2026 carried workarounds for that: capped Salsa cache, cache priming
off, checking limited to the active crate, and Kovan-generated `rust-project.json`
scoping. 2027 replaces rust-analyzer with Rust Glancer and removes those
workarounds rather than porting them. See `README.md`, "Why the shift".

## Decisions

1. **Rust: Rust Glancer only.** `rust-glancer lsp` is enabled through native LSP
   in `lua/lsp.lua`, only when the binary is on PATH. rust-analyzer is not installed,
   enabled or attached. Do not reintroduce it.
2. **No rust-analyzer settings are ported.** Kovan scoping, `lru`, `cachePriming`
   and the check/cargo flags are all removed (#3).
3. **Rust Glancer settings go through `init_options` only.** The server ignores
   `settings` and `workspace/configuration`. No `init_options` are set yet, because
   the upstream key names have not been confirmed against its config schema.
4. **Diagnostics on save.** `init_options.diagnostics.onSave = true` in `lua/lsp.lua`.
   Upstream default is off. Verified: a type error appears on save. `onStartup` is off.
5. **Keybindings: Telescope uses the leader prefix.** `<leader>ff`, `<leader>fb`,
   `<leader>fh`. This replaces the 2026 literal `\ff` / `\fb` / `\fh`, which the
   2026 README documented incorrectly as `<leader>` bindings. Harpoon keys are unchanged.
6. **Plugin stack unchanged from 2026.** Do not replace established plugins without
   a specific compatibility problem:
   - lazy.nvim, neo-tree (v3.x), gruvbox, vim-airline, aerial, hop, vim-fugitive,
     vim-easy-align, telescope (0.1.x), harpoon **v1 API**, LuaSnip (v2), mason,
     nvim-lspconfig, blink.cmp, claudecode.nvim (optional).
   - **Do not** add nvim-treesitter. It was removed in 2026 after compatibility
     failures with Neovim 0.12 and telescope 0.1.x.
   - **Do not** move harpoon to v2 without rewriting the imported keymaps.
   - **Do not** reintroduce lsp-zero.
7. **Claude Code integration stays optional.** claudecode.nvim is gated on
   `vim.fn.executable("claude")`, so Neovim starts without the CLI.
8. **LaTeX compilation stays external** (latexmk in a tmux pane). No vimtex.
9. **Installers.** `install.sh` for Arch/macOS/Linux and `install.ps1` for Windows.
   Both use Neovim's own `stdpath("config")`, back up before touching anything, keep
   unrelated files by default, and require confirmation (or `--yes` / `-Yes`) for
   `--clean`. They never delete a symlink or junction, and refuse to clean a folder
   that contains the repo.
10. **Paths.** Use `vim.fn.stdpath(...)` in Lua. Do not hardcode `~/.config` or
    `%LOCALAPPDATA%` in the config itself.
12. **No LuaSnip `jsregexp` build.** Snippet transforms are not used, so the build
    step is removed on all platforms. `make` is not needed.
11. **aerial.nvim is pinned to `nvim-0.11` on Neovim 0.11.** Its default branch
    needs 0.12 and prints an error at startup on 0.11. The pin is conditional on
    `vim.fn.has("nvim-0.12")`, so 0.12+ uses the default branch.

## Conventions (carried from 2026)

- `init.lua` is a thin entry point that requires the modules under `lua/`.
- `lua/plugins.lua` only declares plugins and sets `<leader>`. Substantial logic lives
  in its own module (`lsp.lua`, `keymaps.lua`, `telescope_harpoon.lua`).
- Indentation: 4 spaces. Spelling: `en_gb`, with a custom dictionary in `spell/`.
- Keep comments short, and explain *why* a setting exists, not what it does.

## Open issues

- #2 Rust Glancer feature verification (definition, references, rename, completion,
  hover, code actions, document symbols, diagnostics). Unsupported features are
  documented, not assumed.
- #3 Confirm Rust Glancer `init_options` key names; retire the 2026 workarounds.
- #4 Memory and startup benchmark. No memory claims without a measurement log.
- #5 Windows support. LuaSnip's `jsregexp` build is removed on every platform (decision 12).
  Still open: Rust Glancer on Windows.
- #6 Arch/macOS installer behaviour; the 2026 `install.sh` pull fails on a submodule's
  detached HEAD. Fixed in 2027 by skipping the pull there.
- #7 Parity audit. The `\ff` documentation mismatch is decided (see decision 5);
  the parity checklist is still open.
- #8 README, this file, and the validation log.
- #10 CI: installer and headless smoke test on Windows, macOS, Ubuntu and Arch.
  Workflow `.github/workflows/install-2027.yml`, test `tests/check.lua`.

## Validation status

Verified:

- All Lua files pass a syntax check (`loadfile`, nvim 0.9.5).
- `install.sh` runs correctly for: fresh install, existing-config backup, `--clean`
  refused without confirmation, and `--clean --yes`. Tested with a version stub
  for `nvim --version` (the container's Neovim is 0.9.5).
- `install.ps1` parses under PowerShell 7.4.6.
- No `rust_analyzer` references remain in this folder.
- Ubuntu job steps, run locally with Neovim 0.11.0 (official binary, Linux x86_64):
  `install.sh --no-pull` (fresh install and backup), `Lazy! sync`, and
  `tests/check.lua`, which passed all checks. Negative test: an injected startup
  error makes the check fail.
- This run found a real problem: aerial's default branch errors on 0.11. Fixed (decision 11).

Not verified:

- The Windows, macOS and Arch jobs of CI (#10) have not run yet. Their first run is the test.
- `:checkhealth` output.
- LSP attachment for Lua, LaTeX, and Rust Glancer. Rust Glancer capabilities.
- `install.ps1` at runtime on Windows.
- Any installer run on macOS.
- Memory and startup measurements.

When a check is run, record it here with the platform and the command used. Do not
mark something verified on the strength of a parse check alone.
