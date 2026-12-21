# Resolve the repository through the ~/.zshrc.d link, even outside the checkout.
typeset -U path
() {
    local platform_dir="${${(%):-%x}:A:h:h}/platforms" platform tool_dir
    local -a platform_paths
    # Initialise Homebrew when available, including optional installations.
    eval "$(source "$platform_dir/brew-env.sh" && brew_shellenv)"

    # Keep user tools (including rootless Docker) ahead of system tools.
    path=("$HOME/.local/bin" "$HOME/bin" $path)
    if platform=$(source "$platform_dir/detect.sh" && dotfiles_platform "$OSTYPE"); then
        if [[ -f "$platform_dir/$platform/shell.zsh" ]]; then
            source "$platform_dir/$platform/shell.zsh"
        fi
    fi

    for tool_dir in \
        "$HOME/.cargo/bin" \
        "$HOME/.grok/bin" \
        "$HOME/flutter/bin" \
        "$HOME/.antigravity/antigravity/bin" \
        "$HOME/.antigravity-ide/antigravity-ide/bin" \
        "$HOME/.lmstudio/bin" \
        "${platform_paths[@]}"; do
        [[ ! -d "$tool_dir" ]] || path+=("$tool_dir")
    done
    export PATH
}
