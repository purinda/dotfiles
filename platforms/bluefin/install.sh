# Use Homebrew without changing the immutable system image.
source "$REPO_DIR/platforms/linux.sh" || return 1
source "$REPO_DIR/platforms/homebrew.sh" || return 1

install_packages() {
    install_brew_packages
    if (( WITH_NGROK )); then
        printf 'ngrok is optional; install its Linux binary from https://ngrok.com/download.\n'
    fi
}
