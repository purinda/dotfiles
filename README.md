# Dotfiles

A Zsh and Neovim setup for **macOS, Bluefin and Ubuntu**. One installer sets up
the shell, terminal, editor, Git, Cargo and shared instructions for Codex and
Claude Code.

[macOS](#macos) · [Bluefin](#bluefin) · [Ubuntu](#ubuntu) · [Editor shortcuts](#neovim) · [Add a platform](#add-a-platform)

![Neovim editing the installer with two tabs and the coloured Netrw tree expanded to show the Neovim configuration](docs/images/neovim.png)

*Terminal capture from macOS. The sidebar takes a quarter of the window. Enter opens a file in a new tab.*

## Installation

Start with Bash and Git. Keep the checkout in a permanent location because the
installed configuration links back to it.

```bash
mkdir -p ~/src
git clone https://github.com/purinda/dotfiles.git ~/src/dotfiles
cd ~/src/dotfiles
```

Already have a checkout? Run the commands below from its root.

**Before installing**, review [the Git identity](git/gitconfig), [shell defaults](zshrc)
and [agent instructions](agents/AGENTS.md). These are personal settings. Run
`./install --dry-run` first to inspect the planned changes. A full install moves
conflicting files and links to a unique `~/.dotfiles-backup-<timestamp>-<random>/`
directory. Agent profiles, Neovim startup files and the Finder launcher have
[separate conflict rules](#existing-configurations).

| Supported OS | Package manager | Local configuration |
| --- | --- | --- |
| [macOS](#macos) | Homebrew | Finder launcher, weekly Cargo cleanup, optional Homebrew tool paths |
| [Bluefin](#bluefin) | Homebrew | User fonts and tools without modifying the immutable system image |
| [Ubuntu](#ubuntu) | APT | Fontconfig and a `bat` wrapper for `batcat` |

### macOS

**Install** [Homebrew](https://brew.sh/) and Apple's Command Line Tools first.
The Finder launcher uses the system Python 3, AppleScript compiler and code signing tools.

```bash
./install --dry-run
./install
exec zsh
```

**Configure** Terminal to use **MesloLGS Nerd Font Mono**. The fonts are in
`~/Library/Fonts/MesloNerdFont`. Run `p10k configure` to choose a prompt.
Zsh adds installed Homebrew tools such as Node 22, the MySQL client and SQLite
to the path. Use `./install --with-ngrok` for the optional Homebrew cask.

**Open files from Finder.** Select one or more files and choose **Open With → Neovim**.
Allow the launcher to control Terminal if macOS asks. The launcher opens the
same command-line Neovim in a new Terminal window, with one tab per file.
To make it the default for a file type, use **Get Info → Open with → Neovim → Change All**.

![Finder mockup showing two selected Python files opening in separate Neovim tabs in Terminal](docs/images/finder.svg)

*Mockup of the Finder workflow. Installing the launcher leaves file associations unchanged.*

**Cargo cleanup** runs on Sundays at 03:00 through a user LaunchAgent.
See the [cleanup policy](#cargo) and check `~/Library/Logs/cargo-prune.log` after a run.

[macOS installer](platforms/macos/install.sh) · [macOS shell paths](platforms/macos/shell.zsh)

### Bluefin

**Install** using the Homebrew available on Bluefin, including Bluefin Dakota.
Make sure Git, curl, unzip and `fc-cache` are available. The installer discovers
Homebrew in `/home/linuxbrew/.linuxbrew` even when it is missing from your path.

```bash
./install --dry-run
./install
exec zsh
```

**Configure** your terminal to use **MesloLGS Nerd Font Mono**, then run
`p10k configure`. Fonts go in `~/.local/share/fonts/MesloNerdFont`.
The installer refreshes the font cache and points Alacritty at Homebrew's Zsh.
User tools take precedence on the path. Container shortcuts use Docker when
available and otherwise use Podman. The optional `--with-ngrok` flag prints
the Linux download link. Run [Cargo cleanup](#cargo) manually.

[Bluefin installer](platforms/bluefin/install.sh) · [Homebrew setup](platforms/homebrew.sh) · [Linux defaults](platforms/linux.sh)

### Ubuntu

**Install** with a user that has `sudo` access for APT. The installer uses
Ubuntu's `eza` package when available. If APT has no candidate, it adds
the upstream eza repository and its signing key. The editor setup requires
Neovim 0.7 or newer.

```bash
./install --dry-run
./install
exec zsh
```

**Configure** your terminal to use **MesloLGS Nerd Font Mono**, then run
`p10k configure`. The installer refreshes the font cache after installing fonts
in `~/.local/share/fonts/MesloNerdFont`. Zsh exposes `batcat` as `bat` when
needed. Use `./install --with-ngrok` for the optional Snap package.
Run [Cargo cleanup](#cargo) manually.

[Ubuntu installer](platforms/ubuntu/install.sh) · [Ubuntu shell settings](platforms/ubuntu/shell.zsh) · [Linux defaults](platforms/linux.sh)

## Installation options

| Command | What it does |
| --- | --- |
| `./install --dry-run` | Prints the plan without installing packages or writing configuration. |
| `./install` | Installs dependencies and fonts, updates Powerlevel10k and configures the tools below. |
| `./install --skip-packages` | Uses installed dependencies. Still sets up fonts, the prompt, configuration and platform services. |
| `./install --editors-only` | Links agent rules and Neovim settings and builds the macOS launcher if absent. Skips package installation, fonts, shell setup and scheduled jobs. |
| `./install --with-ngrok` | Runs the full install with the platform-specific ngrok option. |

For an existing setup, preview just the editor changes with
`./install --editors-only --dry-run`. Install Neovim first when using this option.
Start new editor and coding agent sessions to pick up changes.

The full install includes Zsh, Neovim, eza, bat, btop, tmux, jq and Git LFS.
It configures Alacritty, Cargo and coding agents if you use them. Install
those applications and your container runtime separately. The installer
leaves your login shell and terminal preferences unchanged.

The shell links are `~/.zshrc` and `~/.zshrc.d`. Git uses `~/.gitconfig`,
`~/.gitignore` and `~/.gitignore_global`. The installer links `~/.config/tmux`
and writes `~/.config/alacritty/alacritty.toml` with the installed Zsh path
and an import of the shared terminal settings.

### Existing configurations

- **Neovim** links [init.lua](neovim/init.lua) into `~/.config/nvim/` or
  `$XDG_CONFIG_HOME/nvim/`. An existing `init.lua`, `init.vim` or Finder app
  stays in place. Review your own startup file if the tree does not appear.
- **Agent instructions** are checked together before either profile changes.
  Matching files, the recognised prior version and an existing Claude-to-Codex
  link are accepted. Other edits or unexpected links stop setup. Review and
  merge those changes before retrying. Keep credentials out of the repository.
- **Other configuration** keeps matching links and generated files on reruns.
  If setup stops, fix the reported issue and rerun the same command. Check
  the printed backup directory for any displaced files.

## Everyday use

### Neovim

The [Netrw tree](neovim/init.lua) follows the open file's parent directory.
Focus starts in the editor. [Custom Lua mappings](neovim/tree_icons.lua) put
coloured icons in the sign column without changing filenames or requiring a
plugin manager. Unknown types use a generic file icon.

| Normal mode | Action |
| --- | --- |
| `Ctrl+B` | Toggle the tree in the current tab. Use Page Up for the original scrolling action. |
| `Ctrl+W`, then `h` or `l` | Move left into the tree or right into the editor. |
| `Enter` in the tree | Expand or collapse a directory, or open a file in a new tab. |
| `gt` / `gT` | Switch to the next or previous tab. |
| `:q` | Quit the current file and close its sidebar when it is the last editor in that tab. |

### Zsh, Alacritty and tmux

[Zsh](zshrc) loads Powerlevel10k and the [shell modules](zshrc.d/).
It sets `EDITOR` and `VISUAL` to the installed Neovim executable.
[Alacritty](alacritty/alacritty.toml) uses Catppuccin Mocha, MesloLGS Nerd Font
at 13 pt and live configuration reloads. The installer pins Meslo to Nerd Fonts
v3.5.1. Set `NERD_FONTS_VERSION` to select a different release.

![Zsh running tree platforms and cat platforms/bluefin/install.sh, showing the platform modules and syntax-highlighted Bash](docs/images/shell.png)

*Terminal capture with a simplified prompt. The [aliases](zshrc.d/alias.sh) run eza for tree and bat for cat.*

| Task | Commands |
| --- | --- |
| Browse files and processes | `ls`, `ll`, `tree`, `cat`, `top` |
| Attach to tmux or start a session | `t`. The [local tmux prefix](tmux/tmux.conf.local) is `Ctrl+A`. Follow it with `-` to stack panes or `_` to put them side by side. |
| Inspect Git changes | `gs`, `gd`, `git lg`, `git ll`. [Global Git settings](git/gitconfig) use Neovim and enable HTTPS certificate verification. |
| Run Compose | `c` for Compose, `cup` to start services, `cl` to follow logs |
| Work with Python | `venv-setup .venv`, `venv-activate .venv`, `venv-deactivate` |
| Other helpers | `ex` for archives, `ssh-k8s` for a pod shell and `cicd` when the Nerdstorm toolkit is installed |

### Coding agents

Edit [agents/AGENTS.md](agents/AGENTS.md) once for both tools. The links
respect `CODEX_HOME` and `CLAUDE_CONFIG_DIR`.

![Diagram showing the shared AGENTS.md file used by the Codex and Claude Code profiles](docs/images/agents.svg)

### Cargo

[Cargo's user configuration](cargo/config.toml) keeps line tables for your
own debug builds and omits dependency debug info. It links to
`$CARGO_HOME/config.toml`, defaulting to `~/.cargo/config.toml`.
For full debug information on one build, run `CARGO_PROFILE_DEV_DEBUG=true cargo build`.

[prune-targets](cargo/prune-targets) checks Cargo projects under `~/src` by
default. For a target directory over 15 GB, it first runs `cargo clean --workspace`.
If the directory is still over the limit, it runs a full `cargo clean`.
It skips detected builds in progress and avoids installing missing toolchains.

```bash
cargo/prune-targets --dry-run
cargo/prune-targets --limit 10G ~/work
```

## Add a platform

The [installer](install) and [Zsh startup](zshrc.d/os.sh) use the same
[platform detector](platforms/detect.sh). A new distribution that uses the
shared shell defaults needs two implementation files.

1. Register a literal platform name in [platforms/detect.sh](platforms/detect.sh)
   and update the supported systems message. Match specific distributions before
   a broader family fallback.
2. Add `platforms/<name>/install.sh`. Use [Bluefin](platforms/bluefin/install.sh)
   as a small example. Reuse [Linux defaults](platforms/linux.sh) and
   [Homebrew packages](platforms/homebrew.sh) when applicable. Use `run` for
   commands that change the machine so dry runs stay safe.
3. Only if the shell needs custom settings, add `platforms/<name>/shell.zsh`.
   Append optional directories to `platform_paths` or define a compatibility
   function as in [Ubuntu](platforms/ubuntu/shell.zsh). Bluefin uses the
   shared shell defaults without a separate file.

Each installer module supplies `prepare_platform`, `install_packages`,
`install_platform_editor`, `install_platform_services`, `FONT_DIR` and
`FONT_CACHE`. Preparation also runs for editor-only installs and must avoid
system changes. Common links, font downloads and conflict checks stay in
the root installer.

Add detection fixtures and package-plan assertions to [the installer tests](tests/install.sh).
Check shell behaviour in [the Zsh tests](tests/platforms.zsh). Run these checks from the repository root.

```bash
bash tests/install.sh
zsh -f tests/platforms.zsh
bash tests/prune-targets.sh
nvim --headless -u NONE -i NONE -c 'luafile tests/neovim.lua'
```
