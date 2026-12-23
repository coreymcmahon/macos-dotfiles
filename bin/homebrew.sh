#!/bin/sh
set -e

##
# Install Homebrew and packages from Brewfile
#
# Homebrew no longer supports Intel Macs: its installer refuses to run there, and
# it no longer builds bottles for them. On Intel this installs Intelbrew instead
# (https://intelbrew.sh), a fork that keeps `brew` working and publishes Intel
# bottles. It installs to /usr/local and is still invoked as `brew`.

INTELBREW_REMOTE="https://github.com/d4rkwyng/brew"

# The same check as Hardware::CPU in bin/Brewfile: both see the architecture of
# the running process, so they agree even under Rosetta.
is_intel() { [ "$(uname -m)" = x86_64 ]; }

# Add Homebrew to PATH for this session. On Apple Silicon it isn't there by default,
# even when installed, so check before deciding whether to install it.
load_brew() {
    if [ -f /opt/homebrew/bin/brew ]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [ -f /usr/local/bin/brew ]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
}

# Intelbrew points brew at its forks through these. Its installer writes them to
# ~/.zshenv, and zsh/.zshenv sets them too, so they survive stowing; this shell
# predates both, so export them here as well.
load_intelbrew_env() {
    export HOMEBREW_NO_INSTALL_FROM_API=1
    export HOMEBREW_CORE_GIT_REMOTE="https://github.com/d4rkwyng/intelbrew-core"
    export HOMEBREW_BREW_GIT_REMOTE="$INTELBREW_REMOTE"
}

# True if the installed brew already tracks Intelbrew rather than upstream Homebrew.
is_intelbrew() {
    [ "$(git -C "$(brew --repository)" remote get-url origin 2>/dev/null)" = "$INTELBREW_REMOTE" ]
}

load_brew

if is_intel; then
    # Also switches an existing upstream Homebrew over in place, keeping its packages.
    # Interactive: it lists its changes and asks before making them. --casks taps
    # homebrew/cask, which Intelbrew leaves out by default and the Brewfile needs.
    if ! command -v brew >/dev/null 2>&1 || ! is_intelbrew; then
        echo "Installing Intelbrew (Homebrew for Intel Macs)..."
        curl -fsSL https://intelbrew.sh | bash -s -- --casks
        load_brew
    else
        echo "Intelbrew already installed"
    fi
    load_intelbrew_env
elif ! command -v brew >/dev/null 2>&1; then
    echo "Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    load_brew
else
    echo "Homebrew already installed"
fi

if ! command -v brew >/dev/null 2>&1; then
    echo "Error: brew is still not on PATH after installing it." >&2
    exit 1
fi

# Homebrew 7+ refuses to load formulae from third-party taps until they are trusted
if brew trust --help >/dev/null 2>&1; then
    brew trust --taps nikitabobko/tap stripe/stripe-cli
fi

# Install packages from Brewfile
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "Installing packages from Brewfile..."
brew bundle --file="$SCRIPT_DIR/Brewfile"
