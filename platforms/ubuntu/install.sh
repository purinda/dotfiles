source "$REPO_DIR/platforms/linux.sh" || return 1

prepare_platform() { :; }

install_packages() {
    run sudo apt-get update
    run sudo apt-get install -y zsh git curl unzip fontconfig gnupg ca-certificates neovim bat btop tmux jq git-lfs
    if (( DRY_RUN )) || apt-cache policy eza | grep -Eq 'Candidate: [0-9]'; then
        run sudo apt-get install -y eza
    else
        # Older Ubuntu releases need eza's upstream apt repository.
        run sudo install -d -m 755 /etc/apt/keyrings
        curl -fsSL https://raw.githubusercontent.com/eza-community/eza/main/deb.asc \
            | gpg --dearmor | sudo tee /etc/apt/keyrings/gierens.gpg >/dev/null
        printf 'deb [signed-by=/etc/apt/keyrings/gierens.gpg] https://deb.gierens.de stable main\n' \
            | sudo tee /etc/apt/sources.list.d/gierens.list >/dev/null
        run sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
        run sudo apt-get update
        run sudo apt-get install -y eza
    fi
    if (( WITH_NGROK )); then
        run sudo snap install ngrok
    fi
}
