#!/bin/bash
set -euo pipefail

##
# Stow dotfiles packages to home directory

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DOTFILES_DIR="$(dirname "$SCRIPT_DIR")"

# Packages to stow
PACKAGES=(aerospace claude ghostty git nvim scripts starship tmux zsh)

DOTFILES_REAL="$(cd -P "$DOTFILES_DIR" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

# True if a path, once symlinks are followed, lands inside this repo. That covers
# links stow made and files reached through a stowed directory (~/.config/nvim/...),
# so a re-run never moves the stowed copy.
in_repo() {
    local path="$1" dir
    if [[ -L "$path" ]]; then
        local link
        link="$(readlink "$path")"
        [[ "$link" == /* ]] || link="$(dirname "$path")/$link"
        path="$link"
    fi
    dir="$(cd -P "$(dirname "$path")" 2>/dev/null && pwd)" || return 1
    [[ "$dir/" == "$DOTFILES_REAL/"* ]]
}

# Move anything in ~ that would block stowing a package (a real file, or a link
# stow doesn't own) into $BACKUP_DIR, keeping its path relative to ~.
backup_conflicts() {
    local pkg="$1" rel target
    while IFS= read -r -d '' rel; do
        rel="${rel#"$pkg"/}"
        target="$HOME/$rel"
        [[ -e "$target" || -L "$target" ]] || continue
        [[ -d "$target" && ! -L "$target" ]] && continue
        in_repo "$target" && continue

        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        mv "$target" "$BACKUP_DIR/$rel"
        echo "[BACKUP] ~/$rel -> $BACKUP_DIR/$rel"
    done < <(find "$pkg" -mindepth 1 \( -type f -o -type l \) -print0)
}

cd "$DOTFILES_DIR"

# Without a real ~/.local/bin, stow symlinks the whole directory into this repo,
# and anything that installs there (pipx, Claude Code) writes into the working tree.
mkdir -p "$HOME/.local/bin"

for pkg in "${PACKAGES[@]}"; do
    if [[ ! -d "$pkg" ]]; then
        echo "[SKIP] Package '$pkg' not found"
        continue
    fi

    backup_conflicts "$pkg"

    # Stowing an already stowed package changes nothing, and picks up files added since.
    echo "[STOW] $pkg"
    stow -t ~ "$pkg"
done

if [[ -d "$BACKUP_DIR" ]]; then
    echo
    echo "Existing files were moved to $BACKUP_DIR."
    echo "Merge anything worth keeping into the repo's version, then delete the backup."
fi
