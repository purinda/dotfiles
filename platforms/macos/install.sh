source "$REPO_DIR/platforms/homebrew.sh" || return 1
FONT_DIR="$HOME/Library/Fonts/MesloNerdFont"
FONT_CACHE=0
CARGO_PRUNE_LABEL=local.dotfiles.cargo-prune

install_packages() {
    install_brew_packages
    if (( WITH_NGROK )); then run "$BREW_BIN" install --cask ngrok; fi
}

install_platform_editor() {
    local app="$HOME/Applications/Neovim.app"
    if [[ -e "$app" || -L "$app" ]]; then
        printf 'Keeping existing %s\n' "$app"
        return 0
    fi
    run /usr/bin/python3 "$REPO_DIR/neovim/install-launcher.py"
}

xml_escape() {
    printf '%s' "$1" | sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'
}

# launchd job that runs cargo/prune-targets with the Bash that ships with macOS,
# every Sunday at 03:00 (or at the next wake if the Mac was asleep).
cargo_prune_plist() {
    local script log
    script=$(xml_escape "$REPO_DIR/cargo/prune-targets")
    log=$(xml_escape "$HOME/Library/Logs/cargo-prune.log")
    cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$CARGO_PRUNE_LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$script</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Weekday</key>
        <integer>0</integer>
        <key>Hour</key>
        <integer>3</integer>
        <key>Minute</key>
        <integer>0</integer>
    </dict>
    <key>EnvironmentVariables</key>
    <dict>
        <key>PATH</key>
        <string>/usr/bin:/bin:/usr/sbin:/sbin</string>
    </dict>
    <key>ProcessType</key>
    <string>Background</string>
    <key>LowPriorityIO</key>
    <true/>
    <key>Nice</key>
    <integer>10</integer>
    <key>StandardOutPath</key>
    <string>$log</string>
    <key>StandardErrorPath</key>
    <string>$log</string>
</dict>
</plist>
EOF
}

install_platform_services() {
    local plist="$HOME/Library/LaunchAgents/$CARGO_PRUNE_LABEL.plist" content domain loaded=0
    content=$(cargo_prune_plist)
    domain="gui/$(id -u)"
    if launchctl print "$domain/$CARGO_PRUNE_LABEL" >/dev/null 2>&1; then loaded=1; fi
    if (( loaded )) && [[ -f "$plist" && ! -L "$plist" && "$(cat "$plist")" == "$content" ]]; then return; fi
    # The label is this installer's own, so an outdated job isn't a user conflict.
    write_file "$plist" "$content"
    # Reload so a changed schedule or script path takes effect.
    if (( loaded )); then run launchctl bootout "$domain/$CARGO_PRUNE_LABEL"; fi
    run launchctl bootstrap "$domain" "$plist"
}
