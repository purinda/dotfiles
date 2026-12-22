#!/usr/bin/env bash
set -euo pipefail
REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
source "$REPO/install"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT

# Never pick up profile paths from the invoking session.
export HOME="$test_root/home"
unset CODEX_HOME CLAUDE_CONFIG_DIR CARGO_HOME XDG_CONFIG_HOME

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
assert_platform() {
    printf '%s\n' "$2" > "$test_root/os-release"
    [[ "$(linux_platform "$test_root/os-release")" == "$1" ]] || fail "$1 detection"
}
assert_platform bluefin $'ID=bluefin-dakota\nNAME="Bluefin"\nID_LIKE=org.gnome.os'
assert_platform bluefin $'ID=fedora\nNAME="Bluefin"\nID_LIKE=fedora'
assert_platform ubuntu $'ID=ubuntu\nNAME=Ubuntu\nID_LIKE=debian'
assert_platform ubuntu $'ID=linuxmint\nNAME="Linux Mint"\nID_LIKE="ubuntu debian"'
printf 'ID=arch\nNAME="Arch Linux"\n' > "$test_root/os-release"
if linux_platform "$test_root/os-release"; then fail 'unsupported distro accepted'; fi

# Exercise the real dispatcher with stub kernels, release metadata and Homebrew.
(
    uname() { printf 'Linux\n'; }
    linux_platform() { printf 'bluefin\n'; }
    brew() { [[ "$1" == shellenv ]]; }
    main --dry-run --with-ngrok > "$test_root/bluefin-commands"
    grep -q 'brew install zsh' "$test_root/bluefin-commands" || fail 'Bluefin missing Homebrew'
    grep -q 'Linux binary' "$test_root/bluefin-commands" || fail 'Bluefin ngrok hint'
    if grep -Eq 'apt-get|rpm-ostree|dnf|snap|--cask' "$test_root/bluefin-commands"; then fail 'Bluefin system mutation'; fi
)
(
    uname() { printf 'Linux\n'; }
    linux_platform() { printf 'ubuntu\n'; }
    main --dry-run --with-ngrok > "$test_root/ubuntu-commands"
    grep -q 'apt-get install -y zsh' "$test_root/ubuntu-commands" || fail 'Ubuntu apt'
    grep -q 'sudo snap install ngrok' "$test_root/ubuntu-commands" || fail 'Ubuntu ngrok'
    if grep -q 'brew install' "$test_root/ubuntu-commands"; then fail 'Ubuntu used Homebrew'; fi
)
for distro in bluefin ubuntu; do
    plan="$test_root/$distro-commands"
    grep -q '.local/share/fonts/MesloNerdFont' "$plan" || fail "$distro font path"
    grep -q 'fc-cache -f' "$plan" || fail "$distro font cache"
    grep -q 'macOS only' "$plan" || fail "$distro missing manual pruning hint"
    if grep -Eq 'launchctl|install-launcher.py|Library/Fonts' "$plan"; then fail "$distro used Apple tools"; fi
done
(
    uname() { printf 'Darwin\n'; }
    brew() { [[ "$1" == shellenv ]]; }
    main --dry-run --with-ngrok > "$test_root/macos-commands"
    grep -q 'brew install --cask ngrok' "$test_root/macos-commands" || fail 'macOS ngrok'
    main --dry-run --skip-packages > "$test_root/macos-plan"
    grep -q 'Setting up dotfiles for macos' "$test_root/macos-plan" || fail 'Darwin detection'
    grep -q 'Library/Fonts/MesloNerdFont' "$test_root/macos-plan" || fail 'macOS font path'
    if grep -Eq 'brew install|fc-cache' "$test_root/macos-plan"; then fail 'macOS skip-packages'; fi
    grep -q 'neovim/install-launcher.py' "$test_root/macos-plan" || fail 'full install skips launcher'
    grep -q 'neovim/init.lua' "$test_root/macos-plan" || fail 'full install skips Neovim config'
    grep -q 'agents/AGENTS.md' "$test_root/macos-plan" || fail 'full install skips agent rules'
)
(
    uname() { printf 'Unsupported\n'; }
    if main --editors-only 2>/dev/null; then fail 'unsupported system accepted'; fi
    [[ ! -e "$HOME" ]] || fail 'dry runs or unsupported system changed HOME'
)

# Check both profiles before replacing either. No personal settings or backups.
(
    HOME="$test_root/user with spaces"
    unset CODEX_HOME CLAUDE_CONFIG_DIR
    codex="$HOME/.codex/AGENTS.md"
    claude="$HOME/.claude/CLAUDE.md"
    rules="$REPO_DIR/agents/AGENTS.md"
    DRY_RUN=1
    install_agent_rules > "$test_root/agents-plan"
    grep -q 'AGENTS.md' "$test_root/agents-plan" || fail 'agent links missing from plan'
    [[ ! -e "$HOME" ]] || fail 'agent dry run created a directory'

    DRY_RUN=0
    install_agent_rules
    [[ -L "$codex" && "$codex" -ef "$rules" ]] || fail 'Codex instructions'
    [[ -L "$claude" && "$claude" -ef "$rules" ]] || fail 'Claude instructions'
    install_agent_rules

    # Before dotfiles managed these profiles, Claude linked to a real Codex file.
    rm "$codex" "$claude"
    cat "$rules" > "$codex"
    ln -s ../.codex/AGENTS.md "$claude"
    install_agent_rules
    [[ -L "$codex" && "$claude" -ef "$rules" ]] || fail 'linked profile migration'
    [[ "$(readlink "$claude")" == ../.codex/AGENTS.md ]] || fail 'working Claude link replaced'
    [[ -z "$BACKUP_DIR" ]] || fail 'agent migration created a backup'

    CODEX_HOME="$test_root/codex"
    CLAUDE_CONFIG_DIR="$test_root/claude"
    mkdir -p "$CLAUDE_CONFIG_DIR"
    printf 'local edits\n' > "$CLAUDE_CONFIG_DIR/CLAUDE.md"
    if install_agent_rules 2>/dev/null; then fail 'accepted a conflicting profile'; fi
    [[ ! -e "$CODEX_HOME" ]] || fail 'changed Codex before checking Claude'
    [[ "$(cat "$CLAUDE_CONFIG_DIR/CLAUDE.md")" == 'local edits' ]] || fail 'lost local edits'
    rm "$CLAUDE_CONFIG_DIR/CLAUDE.md"
    ln -s missing "$CLAUDE_CONFIG_DIR/CLAUDE.md"
    if install_agent_rules 2>/dev/null; then fail 'overwrote broken link'; fi
    rm "$CLAUDE_CONFIG_DIR/CLAUDE.md"
    install_agent_rules
    [[ "$CODEX_HOME/AGENTS.md" -ef "$rules" && "$CLAUDE_CONFIG_DIR/CLAUDE.md" -ef "$rules" ]] \
        || fail 'custom agent config locations'
)

# Keep custom configurations, including dangling links managed outside dotfiles.
(
    HOME="$test_root/nvim-home"
    XDG_CONFIG_HOME="$test_root/xdg config"
    config="$XDG_CONFIG_HOME/nvim"
    mkdir -p "$config"
    printf 'local settings\n' > "$config/init.vim"
    install_neovim_config
    [[ ! -e "$config/init.lua" && "$(cat "$config/init.vim")" == 'local settings' ]] || fail 'init.vim conflict'
    mv "$config/init.vim" "$config/init.lua"
    install_neovim_config
    [[ "$(cat "$config/init.lua")" == 'local settings' ]] || fail 'init.lua overwritten'
    rm "$config/init.lua"
    ln -s missing "$config/init.lua"
    install_neovim_config
    [[ "$(readlink "$config/init.lua")" == missing ]] || fail 'broken config link replaced'
    rm "$config/init.lua"
    install_neovim_config
    install_neovim_config
    [[ -L "$config/init.lua" && "$config/init.lua" -ef "$REPO_DIR/neovim/init.lua" ]] || fail 'XDG Neovim link'
    [[ ! -e "$HOME" && -z "$BACKUP_DIR" ]] || fail 'unexpected config or backup'
)

# Only macOS builds a Finder app. The focused path skips unrelated installers.
(
    HOME="$test_root/mac-editor"
    uname() { printf 'Darwin\n'; }
    brew() { [[ "$1" == shellenv ]] || fail 'focused setup tried to install packages'; }
    install_prompt() { fail 'focused setup touched Powerlevel10k'; }
    main --editors-only --dry-run > "$test_root/launcher-plan"
    grep -q 'neovim/install-launcher.py' "$test_root/launcher-plan" || fail 'launcher missing'
    grep -q 'neovim/init.lua' "$test_root/launcher-plan" || fail 'Neovim config missing'
    [[ ! -e "$HOME" ]] || fail 'focused dry run wrote files'
    mkdir -p "$HOME/Applications/Neovim.app"
    touch "$HOME/Applications/Neovim.app/keep"
    DRY_RUN=0
    main --editors-only > "$test_root/launcher-existing"
    [[ -f "$HOME/Applications/Neovim.app/keep" ]] || fail 'existing launcher overwritten'
    [[ "$HOME/.config/nvim/init.lua" -ef "$REPO_DIR/neovim/init.lua" ]] || fail 'macOS Neovim link'
    [[ "$HOME/.codex/AGENTS.md" -ef "$HOME/.claude/CLAUDE.md" ]] || fail 'focused agent setup'
)
for distro in ubuntu bluefin; do
    (
        HOME="$test_root/$distro-editor"
        uname() { printf 'Linux\n'; }
        linux_platform() { printf '%s\n' "$distro"; }
        brew() { [[ "$1" == shellenv ]] || fail 'focused setup installed packages'; }
        main --editors-only > "$test_root/$distro-log"
        [[ "$HOME/.claude/CLAUDE.md" -ef "$REPO_DIR/agents/AGENTS.md" ]] || fail "$distro rules"
        [[ "$HOME/.config/nvim/init.lua" -ef "$REPO_DIR/neovim/init.lua" ]] || fail "$distro Neovim link"
        [[ ! -e "$HOME/Applications" ]] || fail "$distro installed Finder launcher"
    )
done

# Build and validate the real bundle on macOS without opening Terminal.
if [[ "$(uname -s)" == Darwin ]]; then
    (
        HOME="$test_root/mac-fresh"
        export HOME
        mkdir -p "$HOME/bin with spaces"
        ln -s /usr/bin/true "$HOME/bin with spaces/nvim"
        export PATH="$HOME/bin with spaces:$PATH"
        load_platform
        install_editors > "$test_root/launcher-log"
        app="$HOME/Applications/Neovim.app"
        codesign --verify --strict "$app"
        plist="$app/Contents/Info.plist"
        [[ "$(plutil -extract CFBundleDocumentTypes.0.CFBundleTypeRole raw "$plist")" == Editor ]] \
            || fail 'missing macOS editor role'
        osadecompile "$app" | grep -F 'bin with spaces/nvim' >/dev/null || fail 'wrong nvim path'
    )
fi

# Cargo's user configuration is linked into CARGO_HOME, which defaults to ~/.cargo.
(
    DRY_RUN=1
    HOME="$test_root/home"
    unset CARGO_HOME
    install_configs > "$test_root/cargo-plan"
    grep -qF "ln -s $REPO_DIR/cargo/config.toml $HOME/.cargo/config.toml" "$test_root/cargo-plan" \
        || fail 'Cargo config not linked into ~/.cargo'
    CARGO_HOME="$test_root/cargo-home"
    install_configs > "$test_root/cargo-plan"
    grep -qF "ln -s $REPO_DIR/cargo/config.toml $CARGO_HOME/config.toml" "$test_root/cargo-plan" \
        || fail 'Cargo config ignores CARGO_HOME'
)

# The weekly Cargo prune is a LaunchAgent on macOS and only a hint elsewhere.
(
    DRY_RUN=1
    HOME="$test_root/prune-home"
    uname() { printf 'Darwin\n'; }
    load_platform
    plist="$HOME/Library/LaunchAgents/$CARGO_PRUNE_LABEL.plist"
    launchctl() { [[ "$1" != print ]]; }  # Nothing loaded yet.
    install_platform_services > "$test_root/prune-plan"
    grep -qF "Would write $plist" "$test_root/prune-plan" || fail 'LaunchAgent not written'
    grep -q 'launchctl bootstrap gui/[0-9]*' "$test_root/prune-plan" || fail 'LaunchAgent not loaded'
    if grep -q bootout "$test_root/prune-plan"; then fail 'unloaded a job that was not loaded'; fi

    # Loaded with a stale plist: rewrite and reload.
    launchctl() { true; }
    mkdir -p "$(dirname -- "$plist")"
    printf 'stale\n' > "$plist"
    install_platform_services > "$test_root/prune-plan"
    grep -q 'launchctl bootout' "$test_root/prune-plan" || fail 'changed LaunchAgent not reloaded'

    # Loaded and current: nothing to do.
    cargo_prune_plist > "$plist"
    install_platform_services > "$test_root/prune-plan"
    [[ ! -s "$test_root/prune-plan" ]] || fail 'current LaunchAgent changed'
)
(
    uname() { printf 'Darwin\n'; }
    load_platform
    cargo_prune_plist > "$test_root/prune.plist"
    grep -qF "<string>$REPO_DIR/cargo/prune-targets</string>" "$test_root/prune.plist" || fail 'plist script path'
    if command -v plutil >/dev/null 2>&1; then
        plutil -lint -s "$test_root/prune.plist" || fail 'LaunchAgent plist is invalid'
    fi
    REPO_DIR='/tmp/a&b<c>'
    cargo_prune_plist | grep -qF '/tmp/a&amp;b&lt;c&gt;/cargo/prune-targets' || fail 'plist paths not escaped'
)

# Without --backup a conflict stops setup before anything is installed or moved.
(
    HOME="$test_root/conflict home"
    uname() { printf 'Linux\n'; }
    linux_platform() { printf 'ubuntu\n'; }
    sudo() { fail 'installed packages despite a conflict'; }
    install_prompt() { fail 'continued despite a conflict'; }
    mkdir -p "$HOME/.config" "$test_root/old-alacritty"
    touch "$test_root/old-alacritty/alacritty.toml"
    printf 'mine\n' > "$HOME/.zshrc"
    ln -s missing "$HOME/.gitconfig"
    ln -s "$test_root/old-alacritty" "$HOME/.config/alacritty"
    before=$(find "$HOME" | sort)
    for args in '' --dry-run; do
        # shellcheck disable=SC2086
        if (main $args) > "$test_root/conflict-log" 2>&1; then fail "accepted a conflict: $args"; fi
        for name in .zshrc .gitconfig .config/alacritty; do
            grep -qxF "  $HOME/$name" "$test_root/conflict-log" || fail "conflict not listed: $name"
        done
        [[ "$(grep -c '^  ' "$test_root/conflict-log")" == 3 ]] || fail 'listed files that do not conflict'
        grep -q -- '--backup' "$test_root/conflict-log" || fail 'no way forward offered'
        if grep '^FAIL' "$test_root/conflict-log"; then exit 1; fi
    done
    if (link_file "$test_root/any" "$HOME/.zshrc") 2>/dev/null; then fail 'late conflict replaced a file'; fi
    [[ "$(find "$HOME" | sort)" == "$before" && "$(cat "$HOME/.zshrc")" == mine ]] || fail 'conflict check changed HOME'
    install_prompt() { :; }
    (main --dry-run --backup) > "$test_root/backup-plan"
    grep -qF "Would back up $HOME/.zshrc" "$test_root/backup-plan" || fail '--backup not planned'
    [[ "$(find "$HOME" | sort)" == "$before" ]] || fail 'backup preview changed HOME'
    if (main --editors-only --backup) >/dev/null 2>&1; then fail 'accepted --backup with --editors-only'; fi
)

# Once installed, a repeat run finds nothing to change or back up.
(
    HOME="$test_root/repeat-home"
    install_configs
    install_configs
    check_conflicts || fail 'own files reported as conflicts'
    [[ -z "$BACKUP_DIR" && "$HOME/.zshrc" -ef "$REPO_DIR/zshrc" ]] || fail 'repeat install'
    DRY_RUN=1
    [[ -z "$(install_configs)" ]] || fail 'preview lists changes to current files'
)

# Files the installer owns are updated in place, without writing through links.
(
    printf 'target\n' > "$test_root/link-target"
    ln -s "$test_root/link-target" "$test_root/owned"
    write_file "$test_root/owned" new
    [[ ! -L "$test_root/owned" && "$(cat "$test_root/owned")" == new ]] || fail 'owned file not replaced'
    [[ "$(cat "$test_root/link-target")" == target ]] || fail 'wrote through a link'
)

# With --backup, existing directories and broken links are moved, never nested into.
BACKUP=1
BACKUP_DIR="$test_root/backups"
mkdir -p "$test_root/source" "$test_root/destination"
printf 'original\n' > "$test_root/destination/keep"
link_file "$test_root/source" "$test_root/destination"
[[ -L "$test_root/destination" ]] || fail 'directory not replaced by a link'
[[ -f "$BACKUP_DIR/$test_root/destination/keep" ]] || fail 'existing directory lost'
backup_count=$(find "$BACKUP_DIR" -type f | wc -l)
link_file "$test_root/source" "$test_root/destination"
[[ "$(find "$BACKUP_DIR" -type f | wc -l)" == "$backup_count" ]] || fail 'repeat link created backup'
ln -s "$test_root/missing" "$test_root/broken"
link_file "$test_root/source" "$test_root/broken"
[[ -L "$BACKUP_DIR/$test_root/broken" ]] || fail 'broken link not backed up'
printf 'old\n' > "$test_root/generated"
write_config "$test_root/generated" 'new'
[[ "$(cat "$BACKUP_DIR/$test_root/generated")" == old ]] || fail 'generated config not backed up'
write_config "$test_root/generated" 'new'
[[ "$(cat "$BACKUP_DIR/$test_root/generated")" == old ]] || fail 'repeat config overwrote backup'

# A dry run must leave every existing file/link intact.
DRY_RUN=1
link_file "$test_root/other-source" "$test_root/destination" >/dev/null
write_config "$test_root/generated" 'different' >/dev/null
[[ "$(readlink "$test_root/destination")" == "$test_root/source" ]] || fail 'dry run changed link'
[[ "$(cat "$test_root/generated")" == new ]] || fail 'dry run changed file'
printf 'Installer regression checks passed.\n'
