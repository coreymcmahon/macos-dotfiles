###
# Variables and settings accessible in non-interactive programs

###
# PATH
# Keep the first occurrence of each entry, so nested shells don't grow PATH.
typeset -U path PATH

# Homebrew on Apple Silicon. Intel's /usr/local/bin is on PATH by default.
path=(/opt/homebrew/bin(N/) /opt/homebrew/sbin(N/) $path)

# Intelbrew (https://intelbrew.sh): Homebrew dropped Intel, so brew there runs
# from these forks. The installer writes this to ~/.zshenv itself, but stowing
# replaces that file with this one, so it has to live here. Keep in sync with
# load_intelbrew_env in bin/homebrew.sh.
if [[ $CPUTYPE == x86_64 ]]; then
    export HOMEBREW_NO_INSTALL_FROM_API=1
    export HOMEBREW_CORE_GIT_REMOTE="https://github.com/d4rkwyng/intelbrew-core"
    export HOMEBREW_BREW_GIT_REMOTE="https://github.com/d4rkwyng/brew"
fi

export PATH="$HOME/.local/bin:$PATH"

# Composer global binaries (laravel-lsp, etc)
export PATH="$HOME/.composer/vendor/bin:$PATH"

# mysql-client is keg-only, so Homebrew doesn't link it into its bin dir
path=(/usr/local/opt/mysql-client/bin(N/) /opt/homebrew/opt/mysql-client/bin(N/) $path)

# mise-managed tools (node, npm, npx). The shims work in non-interactive
# shells and in processes spawned by them, where `mise activate` does not.
export PATH="$HOME/.local/share/mise/shims:$PATH"

###
# Secrets
# - Add export statements to .zshenv.secrets (e.g NPM_TOKEN)
if [ -f "$HOME/.zshenv.secrets" ]; then
    source "$HOME/.zshenv.secrets"
fi

