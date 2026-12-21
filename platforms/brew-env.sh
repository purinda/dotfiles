# Bash installer and interactive Zsh may start before Homebrew is on PATH.
find_brew() {
    local candidate
    if command -v brew >/dev/null 2>&1; then
        command -v brew
        return
    fi
    for candidate in /home/linuxbrew/.linuxbrew/bin/brew /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [[ -x "$candidate" ]]; then printf '%s\n' "$candidate"; return; fi
    done
    return 1
}

brew_shellenv() {
    local brew_bin
    if brew_bin=$(find_brew); then "$brew_bin" shellenv; fi
}
