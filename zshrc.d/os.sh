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

# brew shellenv exports FPATH, so child shells (exec zsh, tmux panes) inherit
# a versioned Cellar functions folder that disappears when Homebrew upgrades
# zsh, leaving completion without _arguments. Keep fpath local to this shell,
# drop missing folders and restore the core functions through the stable link.
# zshrc calls this again after /etc/zshrc, which runs brew shellenv on Bluefin.
dotfiles_fpath() {
    typeset +x FPATH
    typeset -gU fpath
    # A compiled function archive can be listed directly or as the .zwc
    # sibling of a directory that no longer exists. Preserve lookup order.
    local entry
    local -a kept=()
    for entry in "${fpath[@]}"; do
        [[ -n "$entry" ]] || continue
        if [[ -d "$entry" || ( "$entry" == *.zwc && -f "$entry" ) || -f "$entry.zwc" ]]; then
            kept+=("$entry")
        fi
    done
    fpath=("${kept[@]}")
    local core="${HOMEBREW_PREFIX:-/nonexistent}/opt/zsh/share/zsh/functions"
    local -a found=(${^fpath}/_arguments(N))
    if (( ! $#found )) && [[ -d "$core" ]]; then fpath+=("$core"); fi
}
dotfiles_fpath
