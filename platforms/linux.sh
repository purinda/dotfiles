# Shared Linux defaults. Neither the Finder launcher nor launchd runs here.
FONT_DIR="$HOME/.local/share/fonts/MesloNerdFont"
FONT_CACHE=1

install_platform_editor() { :; }

install_platform_services() {
    printf 'Weekly Cargo build pruning is scheduled on macOS only; run %s by hand elsewhere.\n' \
        "$REPO_DIR/cargo/prune-targets"
}
