# Package setup shared by the macOS and Bluefin installers.
source "$REPO_DIR/platforms/brew-env.sh" || return 1

prepare_platform() {
    BREW_BIN=$(find_brew) || BREW_BIN=""
    if [[ -n "$BREW_BIN" ]]; then eval "$("$BREW_BIN" shellenv)"; fi
}

install_brew_packages() {
    if [[ -z "$BREW_BIN" ]]; then
        printf 'Homebrew is required. Install it from https://brew.sh, then rerun ./install.\n' >&2
        return 1
    fi
    run "$BREW_BIN" install zsh neovim eza bat btop tmux jq git-lfs
}
