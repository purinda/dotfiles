# Dotfiles

Personal configuration files and shell environment optimized for macOS and Linux.

---

## Overview

This repository manages configuration files for **Zsh**, **Alacritty**, **Tmux**, **Git**, **Neovim**, **Claude Code** and **Codex**, with a modular architecture that separates concerns and supports cross-platform setups (macOS / Linux).

---

## Repository Structure

```text
.dotfiles/
├── agents/AGENTS.md         # Shared Codex and Claude Code instructions
├── alacritty/               # Alacritty terminal emulator configuration
│   ├── alacritty.toml       # Main configuration (font, window, theme imports)
│   ├── catppuccin-*.toml    # Catppuccin theme flavors (Mocha, Frappe, Latte, Macchiato)
│   └── github_light.toml    # GitHub Light theme
├── cargo/                   # Rust / Cargo user configuration
│   ├── config.toml          # Leaner debug builds (less debug info)
│   └── prune-targets        # Keeps target/ folders under a size limit (weekly on macOS)
├── git/                     # Git global configurations
│   ├── gitconfig            # Global git settings, rich aliases, diff colors
│   └── gitignore_global     # Global ignore rules
├── neovim/                  # Netrw file tree and macOS Finder launcher
├── tmux/                    # Tmux configuration (based on .tmux)
│   ├── tmux.conf            # Core tmux configuration
│   └── tmux.conf.local      # Local customizations & status bar settings
├── zshrc                    # Main Zsh startup script & Powerlevel10k integration
├── zshrc.d/                 # Modular Zsh scripts
│   ├── alias.sh             # Common aliases (Docker/Podman, git, eza, bat, btop)
│   ├── completions.sh       # Shell completions (ngrok, etc.)
│   ├── fn.sh                # Utility functions (archive extraction, git branch parsing)
│   ├── k8s.sh               # Kubernetes helpers (ssh-k8s)
│   ├── nerdstorm.sh         # Platform deployment toolkit & cicd launcher resolution
│   ├── os.sh                # OS-specific paths (Homebrew, Cargo, Anaconda, Node)
│   └── python-venv.sh       # Python virtual environment management
├── install                  # Automated installation and symlink script
└── README.md                # Documentation
```

---

## Key Features & Modules

### 1. Zsh & Shell Modules (`zshrc`, `zshrc.d/`)
- **Theme & Prompt**: [Powerlevel10k](https://github.com/romkatv/powerlevel10k) prompt with instant-prompt initialization.
- **`alias.sh`**:
  - Modern CLI replacements: `ls` &rarr; `eza`, `cat` &rarr; `bat`, `top` &rarr; `btop`.
  - Container shortcuts: Auto-detects `docker` or `podman` and aliases `c` &rarr; `compose`, `cup` &rarr; `compose up -d`, `cl` &rarr; `logs -f`, `clj` &rarr; JSON log parser.
  - Git and system shortcuts (`g`, `gs`, `gsh`, `gd`, `gp`, `t` for tmux session attach/new).
- **`python-venv.sh`**: Helper functions `venv-setup <path> [python_version]`, `venv-activate <path>`, and `venv-deactivate`.
- **`k8s.sh`**: `ssh-k8s <namespace> <pod> [container]` for fast container shells.
- **`nerdstorm.sh`**: Automatically resolves and exposes the `cicd` launcher from the platform deployment toolkit.
- **`fn.sh`**: `ex <file>` universal archive extractor (tar, zip, bz2, 7z, gz, etc.), `noproxy`, `svndiff`.

### 2. Alacritty (`alacritty/`)
- GPU-accelerated terminal configured with **MesloLGS Nerd Font** (size 13.0).
- Includes **Catppuccin** color schemes (defaulting to Catppuccin Mocha) with live config reloading.

### 3. Tmux (`tmux/`)
- Enhanced tmux setup with dual prefix keys (`Ctrl-b` and `Ctrl-a`).
- Intuitive pane splitting (`-` for horizontal, `_` for vertical), vi-mode copying, and system clipboard integration (`pbcopy`, `xclip`, `wl-copy`).
- Custom status bar and theme configuration in `tmux/tmux.conf.local`.

### 4. Git (`git/`)
- Global `gitconfig` featuring:
  - Pretty log graphs: `git lg`, `git ll`, `git me`, `git wk`.
  - Stage/unstage helpers: `git us`, `git usa`, `git uf`.
  - Colored diffs and diff-highlight support.
  - Neovim as default editor (`editor = nvim`).

### 5. Cargo (`cargo/`)
- `config.toml` keeps debug builds small: a workspace's own crates keep line
  tables (backtraces still show file and line) and third-party crates carry no
  debug info. On a mid-sized workspace this cut a fresh debug build from 5.7 GB to
  3.9 GB with the same build time.
- It overrides projects' `Cargo.toml` profiles on this machine only; release
  builds, CI and teammates are unaffected. For full debug info in one session,
  run `CARGO_PROFILE_DEV_DEBUG=true cargo build`.
- `prune-targets` keeps Cargo `target/` folders in check, because Cargo never
  removes stale build output. For each Cargo project under `~/src` (or the
  folders given) whose `target/` exceeds 15 GB, it runs `cargo clean --workspace`,
  which removes only the project's own crates and keeps compiled dependencies,
  then `cargo clean` if the folder is still over the limit. Projects with a
  build in progress are skipped, and it never installs a missing toolchain.
  On macOS a LaunchAgent runs it every Sunday at 03:00 and logs to
  `~/Library/Logs/cargo-prune.log`.

  ```bash
  cargo/prune-targets --dry-run              # Show what would be cleaned
  cargo/prune-targets --limit 10G ~/work     # Other limit and folders
  ```

### 6. Coding agents (`agents/AGENTS.md`)

Edit `agents/AGENTS.md` once for both tools. The installer links
`~/.codex/AGENTS.md` and `~/.claude/CLAUDE.md` to this file on macOS and Linux.
It respects `CODEX_HOME` and `CLAUDE_CONFIG_DIR`. An existing Claude link to
the Codex file continues to work. Start fresh sessions after changing the rules.

The installer checks both files before linking either. It accepts matching
files and the previous shared version from before the simulator rule. It stops
on other local changes or unexpected links so you can review them first.
Agent profiles are never backed up automatically. Only the shared Markdown
file belongs in this public repo. Keep credentials and local settings out of it.

### 7. Neovim

On macOS, Ubuntu/Debian and Bluefin, Zsh sets `EDITOR` and `VISUAL` to the
`nvim` executable on your PATH. Git already uses `nvim`.

The installer links `neovim/init.lua` to `~/.config/nvim/init.lua`, respecting
`XDG_CONFIG_HOME`. It skips this step if you have your own `init.lua` or
`init.vim`. The configuration uses Neovim 0.7 or newer and the bundled Netrw
explorer. No plugin manager is needed.

Opening a file shows its directory in a tree on the left, using 25% of the
window. Focus stays in the file. In Normal mode, **Ctrl+B** toggles the tree
for the current tab and replaces the usual page-up shortcut (**Page Up** still
works). Use **Ctrl+W**, then **h** to move into the tree. Press **Enter** to
expand a folder or open a file in a new tab. Use **gt** and **gT** to switch
to the next and previous tabs. Use **Ctrl+W**, then **l** to move from the
tree to the editor.

The tree shows coloured folder and file icons in Neovim's sign column.
Choose a Nerd Font such as **MesloLGS Nerd Font Mono** in your terminal
profile if you see boxes. Finder uses the Terminal app's font. To customise
the icons, edit the filename and extension tables in `neovim/tree_icons.lua`.
Unknown file types use a generic file icon.

On macOS, the installer also builds `~/Applications/Neovim.app` with the
Apple command line tools. The launcher opens files in Terminal using the same
Neovim installation. Selecting multiple files opens them in tabs. The installer
preserves any existing app at that path and leaves Finder defaults unchanged.

To use it by default, select a file in Finder, press **Command-I**, choose
**Neovim** under **Open with** and click **Change All**. Repeat for each file
type you want. Allow Neovim to control Terminal when macOS asks on first use.
Linux skips the launcher and leaves desktop associations unchanged.

---

## Installation

Works on **Bluefin** (including Dakota), **Ubuntu/Debian**, and **macOS**.
The installer uses Bash, so Zsh does not need to be installed beforehand.
Clone anywhere; paths are resolved from the installer, not the current directory:

```bash
mkdir -p ~/src
git clone https://github.com/purinda/dotfiles.git ~/src/dotfiles
cd ~/src/dotfiles
./install
```

| Platform | Package manager | Prerequisites |
| --- | --- | --- |
| Bluefin / Bluefin Dakota | Homebrew | Bluefin's included Homebrew; no changes to the immutable system image |
| Ubuntu / Debian | apt | sudo access for packages; upstream eza repository added only on older releases without eza |
| macOS | Homebrew | Install Homebrew from https://brew.sh first |

The installer installs Zsh, Neovim, eza, bat, btop, tmux, jq, and Git LFS;
clones or updates Powerlevel10k with a fast-forward-only pull; and installs the
Regular, Bold, Italic, and Bold Italic variants of **MesloLGS Nerd Font** and
**MesloLGS Nerd Font Mono**. Meslo is pinned to Nerd Fonts v3.5.1; override with
`NERD_FONTS_VERSION=vX.Y.Z ./install` to select another release.

Except for the agent profiles, Neovim config and Finder launcher, existing files,
directories and conflicting symlinks are moved into a unique
`~/.dotfiles-backup-<timestamp>-<random>/` directory before replacement.
Rerunning keeps matching links and generated configuration in place, skips
already installed font releases, and never appends duplicate prompt lines or
modifies files in this repository.

Installed configuration:

- `~/.zshrc` and `~/.zshrc.d` link to this repository.
- `~/.gitconfig` links to `git/gitconfig`; HTTPS certificate verification stays enabled.
- `~/.gitignore` and `~/.gitignore_global` link to `git/gitignore_global`.
- `~/.config/tmux` links to `tmux`.
- `~/.cargo/config.toml` (or `$CARGO_HOME/config.toml`) links to `cargo/config.toml`.
- On macOS, `~/Library/LaunchAgents/local.dotfiles.cargo-prune.plist` runs
  `cargo/prune-targets` weekly; it is reloaded only when its contents change.
- `~/.config/alacritty/alacritty.toml` imports the repository configuration and
  sets the installed Zsh executable, including Homebrew's path on Bluefin.
  Theme files are linked individually.
- `~/bin` is linked only when this repository contains a `bin/` directory.

Useful options:

```bash
./install --dry-run        # Preview without installing packages or changing files
./install --skip-packages  # Configure using dependencies already installed
./install --with-ngrok     # Optional ngrok: Homebrew cask on macOS, snap on Ubuntu
./install --editors-only   # Set up agent rules, the Neovim tree and the macOS launcher
```

For an existing dotfiles installation, run `./install --editors-only --dry-run`
to preview the update, then `./install --editors-only`. This uses the installed
Neovim and skips packages, fonts, shell setup and scheduled jobs. Start a new
Zsh session to pick up the updated editor variables from the linked `zshrc`.

On Bluefin, `--with-ngrok` prints the Linux download link instead of attempting
an unsupported Homebrew cask. Docker installation is separate; the shell aliases
prefer an existing Docker installation and fall back to Podman. User-local
binaries stay on PATH, including rootless Docker.

Start the configured shell with `exec zsh`, then run `p10k configure`.
Select **MesloLGS Nerd Font Mono** in your terminal preferences. Alacritty already
selects Meslo in the imported configuration. The installer does not change your
account's login shell or terminal preferences. To make Zsh the login shell, use
`chsh -s "$(command -v zsh)"` where the shell is listed in `/etc/shells`; Homebrew
shells may need administrator setup on Bluefin or macOS.

Run the regression checks with:

```bash
bash tests/install.sh
bash tests/prune-targets.sh
nvim --headless -u NONE -i NONE -c 'luafile tests/neovim.lua'
```
