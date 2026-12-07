#!/usr/bin/env bash
# Install the 2026 Neovim config into the default Neovim config folder.
#
#   1. Pull the latest config from GitHub (fast-forward only), or clone it
#      if this script is not inside a checkout.
#   2. Back up the current config folder (if any) to <folder>.bak-<timestamp>.
#   3. Copy yearly_updates/2026/ over the config folder, creating it if it
#      does not exist and overwriting files that are already there.
#
# Files in the config folder that the repo does not carry (lazy-lock.json,
# for one) are kept. Pass --clean to replace the folder outright instead.
#
# Usage: ./install.sh [--clean]
set -euo pipefail

REPO_URL="https://github.com/theodoreOnzGit/neovideConfig.git"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
CLEAN=0
[[ "${1:-}" == "--clean" ]] && CLEAN=1

# 1. Find (or fetch) the repo and pull it.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if REPO_DIR="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null)"; then
    echo "Pulling $REPO_DIR ..."
    git -C "$REPO_DIR" pull --ff-only
else
    REPO_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/neovideConfig"
    if [[ -d "$REPO_DIR/.git" ]]; then
        echo "Pulling $REPO_DIR ..."
        git -C "$REPO_DIR" pull --ff-only
    else
        echo "Cloning $REPO_URL into $REPO_DIR ..."
        git clone "$REPO_URL" "$REPO_DIR"
    fi
fi
SRC="$REPO_DIR/yearly_updates/2026"
[[ -f "$SRC/init.lua" ]] || { echo "error: no init.lua in $SRC" >&2; exit 1; }

# 2. Back up what is there.
if [[ -e "$CONFIG_DIR" ]]; then
    BACKUP="$CONFIG_DIR.bak-$(date +%Y%m%d-%H%M%S)"
    cp -a "$CONFIG_DIR" "$BACKUP"
    echo "Backed up $CONFIG_DIR to $BACKUP"
fi

# 3. Install.
if [[ $CLEAN -eq 1 ]]; then
    rm -rf "$CONFIG_DIR"
fi
mkdir -p "$CONFIG_DIR"
# Copy the folder's contents (dotfiles included), not this script itself.
shopt -s dotglob
for item in "$SRC"/*; do
    [[ "$(basename "$item")" == "install.sh" ]] && continue
    cp -a "$item" "$CONFIG_DIR/"
done
echo "Installed $SRC into $CONFIG_DIR"
echo "Start nvim; lazy.nvim installs any missing plugins on first launch."
