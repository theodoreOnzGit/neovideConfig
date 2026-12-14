#!/usr/bin/env bash
# Install the 2027 Neovim config on Arch Linux, macOS, or another Unix-like system.
#
#   1. Update the repo (fast-forward only), or clone it if this script is not
#      inside a checkout. Skipped when the checkout is on a detached HEAD
#      (for example, a git submodule).
#   2. Check prerequisites and report anything missing.
#   3. Back up the current config folder to <folder>.bak-<timestamp>.
#   4. Copy init.lua, lua/ and spell/ from yearly_updates/2027 into the config folder.
#
# Files in the config folder that this repo does not carry (lazy-lock.json, for
# example) are kept. --clean replaces the whole folder instead, after a confirmation.
#
# Usage: ./install.sh [--clean] [--no-pull] [--yes] [--branch NAME]
#   --clean      remove the config folder first (asks first unless --yes)
#   --no-pull    do not update the repo; use the checkout as it is
#   --yes        skip the confirmation prompt for --clean
#   --branch     branch to clone when no checkout exists (default: main)
set -euo pipefail

REPO_URL="https://github.com/theodoreOnzGit/neovideConfig.git"
CLEAN=0
NO_PULL=0
ASSUME_YES=0
BRANCH="main"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clean)    CLEAN=1 ;;
        --no-pull)  NO_PULL=1 ;;
        --yes)      ASSUME_YES=1 ;;
        --branch)   shift; BRANCH="${1:?--branch needs a name}" ;;
        -h|--help)  sed -n '2,21p' "$0"; exit 0 ;;
        *)          echo "unknown option: $1" >&2; exit 2 ;;
    esac
    shift
done

warn() { echo "warning: $*" >&2; }
die()  { echo "error: $*" >&2; exit 1; }

# --- 1. Prerequisites -------------------------------------------------------

if ! command -v nvim >/dev/null 2>&1; then
    die "nvim not found. Install Neovim 0.11 or newer first (see README.md, 'Install Neovim')."
fi

nvim_ver="$(nvim --version 2>/dev/null | head -1 | sed -E 's/^NVIM v//')"
IFS=. read -r nv_major nv_minor _ <<< "$nvim_ver"
nv_minor="${nv_minor%%[!0-9]*}"
if [[ ! "$nv_major" =~ ^[0-9]+$ || ! "$nv_minor" =~ ^[0-9]+$ ]]; then
    warn "could not read the Neovim version (got '$nvim_ver')"
elif (( nv_major == 0 && nv_minor < 11 )); then
    die "Neovim $nvim_ver is too old. This config needs 0.11 or newer."
fi

if ! command -v git >/dev/null 2>&1; then
    die "git not found. Install git first (it is needed to clone and update the repo)."
fi

# Config folder, as Neovim itself reports it. This honours XDG_CONFIG_HOME.
CONFIG_DIR="$(nvim --headless -u NONE -c 'lua io.write(vim.fn.stdpath("config"))' -c 'qa' 2>/dev/null || true)"
if [[ -z "$CONFIG_DIR" ]]; then
    CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
fi

# Optional tools: report only, never fail.
command -v rust-glancer >/dev/null 2>&1 \
    || warn "rust-glancer not found on PATH. Rust LSP will stay off (see README.md, 'Install Rust Glancer')."
if command -v rustup >/dev/null 2>&1; then
    rustup component list --installed 2>/dev/null | grep -q '^rust-src' \
        || warn "rust-src is not installed. Run: rustup component add rust-src"
else
    warn "rustup not found. Rust tooling needs rustup (see README.md)."
fi
command -v make >/dev/null 2>&1 \
    || warn "make not found. LuaSnip's optional jsregexp build will be skipped."

# --- 2. Find or fetch the repo ----------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)"; then
    if (( NO_PULL )); then
        echo "Using checkout as it is: $REPO_ROOT"
    elif git -C "$REPO_ROOT" symbolic-ref -q HEAD >/dev/null; then
        echo "Pulling $REPO_ROOT ..."
        git -C "$REPO_ROOT" pull --ff-only
    else
        warn "$REPO_ROOT is on a detached HEAD (a submodule, perhaps). Skipping pull."
    fi
else
    REPO_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/neovideConfig"
    if (( NO_PULL )) && [[ -d "$REPO_ROOT/.git" ]]; then
        echo "Using existing clone: $REPO_ROOT"
    elif [[ -d "$REPO_ROOT/.git" ]]; then
        echo "Pulling $REPO_ROOT ..."
        git -C "$REPO_ROOT" pull --ff-only
    else
        echo "Cloning $REPO_URL ($BRANCH) into $REPO_ROOT ..."
        git clone --branch "$BRANCH" "$REPO_URL" "$REPO_ROOT"
    fi
fi

SRC="$REPO_ROOT/yearly_updates/2027"
for item in init.lua lua spell; do
    [[ -e "$SRC/$item" ]] || die "$SRC/$item is missing. Is the branch right? Try --branch develop."
done

# --- 3. Back up and install -------------------------------------------------

echo "Config folder: $CONFIG_DIR"

if (( CLEAN )); then
    if [[ -L "$CONFIG_DIR" ]]; then
        die "$CONFIG_DIR is a symlink. Remove it yourself if you want a clean install."
    fi
    case "$REPO_ROOT/" in
        "$CONFIG_DIR/"*) die "refusing --clean: the repo lives inside the config folder." ;;
    esac
    if [[ -e "$CONFIG_DIR" ]] && (( ! ASSUME_YES )); then
        if [[ ! -t 0 ]]; then
            die "--clean needs confirmation. Re-run in a terminal, or pass --yes."
        fi
        read -r -p "Delete $CONFIG_DIR and everything in it? Type 'yes' to continue: " answer
        [[ "$answer" == "yes" ]] || { echo "Aborted; nothing changed."; exit 1; }
    fi
fi

if [[ -e "$CONFIG_DIR" ]]; then
    BACKUP="$CONFIG_DIR.bak-$(date +%Y%m%d-%H%M%S)"
    cp -a "$CONFIG_DIR" "$BACKUP"
    echo "Backed up $CONFIG_DIR to $BACKUP"
fi

if (( CLEAN )); then
    rm -rf -- "$CONFIG_DIR"
fi

mkdir -p "$CONFIG_DIR/lua" "$CONFIG_DIR/spell"
cp -a "$SRC/init.lua" "$CONFIG_DIR/"
cp -a "$SRC/lua/." "$CONFIG_DIR/lua/"
cp -a "$SRC/spell/." "$CONFIG_DIR/spell/"
echo "Installed 2027 config into $CONFIG_DIR"

echo "Next: start nvim. lazy.nvim installs the plugins on first launch."
echo "Then run :checkhealth and :Lazy."
