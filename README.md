# Dotfiles

A Neovim and Zsh setup for **macOS, Bluefin and Ubuntu**. One installer sets up
the editor, shell, terminal, Git, Cargo and shared instructions for Codex and
Claude Code.

[Neovim](#neovim) · [Shell and terminal](#shell-and-terminal) · [AI coding agents](#ai-coding-agents) · [Cargo](#cargo) · [Add a platform](#add-a-platform) · **[Install](#installation)**

## Neovim

Open a file with `nvim` and the [Netrw sidebar](neovim/init.lua) shows its
directory on the left. The editor keeps keyboard focus and the tree takes up a
quarter of the window. A blue row with a bold filename marks the file you're
editing, even as you move the cursor through the tree. Press Enter on another
file to open it in a new tab. The highlight follows the active tab.

![Neovim editing detect.sh with its filename highlighted in blue below the expanded Bluefin, macOS and Ubuntu folders](docs/images/neovim.png)

[Custom Lua](neovim/tree_icons.lua) draws `├──` for entries with siblings below
and `└──` for the last entry in each folder. Neovim 0.10 and newer show
coloured Nerd Font icons beside each name. Older supported versions use
compact `├─` and `└─` branches with icons in the left sign column.
Unknown file types get a generic icon.

| Normal mode | Action |
| --- | --- |
| `Ctrl+B` | Toggle the tree in the current tab. Use Page Up for the original scrolling action. |
| `Ctrl+W`, then `h` or `l` | Move left into the tree or right into the editor. |
| `Enter` in the tree | Expand or collapse a directory, or open a file in a new tab. |
| `-` in the tree | Browse the parent directory. You can also select `../` and press Enter. |
| `gt` / `gT` | Switch to the next or previous tab. |
| `:q` | Quit the current file and close its sidebar when it is the last editor in that tab. |

### macOS Finder integration

**Open files from Finder.** Select one or more files and choose **Open With → Neovim**.
Allow the launcher to control Terminal if macOS asks. The launcher opens the
same command-line Neovim in a new Terminal window, with one tab per file.
To make it the default for a file type, use **Get Info → Open with → Neovim → Change All**.

![Finder mockup showing two selected Python files opening in separate Neovim tabs in Terminal](docs/images/finder.svg)

*Mockup of the Finder workflow. Installing the launcher leaves file associations unchanged.*

## Shell and terminal

Type `ls` for a colour-coded directory listing, `tree` to explore subdirectories
or `cat` to read source code with syntax highlighting. The [Zsh aliases](zshrc.d/alias.sh)
use eza and bat, both included in the full install.

![A Powerlevel10k prompt with coloured ls output, a tree of platform files and the Bluefin installer highlighted by bat](docs/images/shell.png)

*Terminal capture with a simplified Powerlevel10k prompt. Run `p10k configure` to customise yours.*

### Shell enhancements

| Command or key | Powered by | What it does |
| --- | --- | --- |
| Prompt | Powerlevel10k | Shows context such as the working directory, Git status and active Python environment. |
| `ls`, `la` | eza | List files by colour. Use `la` to include hidden files. |
| `ll`, `l`, `all` | eza | Show details, a detailed grid, or a grid with hidden files and inode numbers. |
| `tree` | eza | Show a directory and its descendants. |
| `cat` | bat | Highlight syntax with plain output and colour enabled even in pipes. Use `command cat` for raw output. |
| `top` | btop | Monitor processes, CPU and memory interactively when btop is available. |
| `sg pattern path` | grep | Search recursively, ignore case and highlight matches with filenames and line numbers. |
| `cp` | cp | Ask before overwriting a file. |
| `df`, `free` | System tools | Show readable disk and memory sizes. `free` requires Linux. |
| `more` | less | Scroll and search through output. |
| `Ctrl+R`, `h` | Zsh history | Search interactively or filter history with grep. Sessions share up to 10,000 entries and skip consecutive duplicates. |
| `Tab` | Zsh completion | Complete commands and arguments, including ngrok and Grok when their completions are available. |

[Zsh startup](zshrc) sets `EDITOR` and `VISUAL` to Neovim when installed.
The short aliases `v`, `s` and `q` run Vim, sudo and exit. Use `lsd` to list
directories or `alert` after a long command for a desktop notification
on systems with `notify-send`.

### Git

[Git settings](git/gitconfig) enable coloured output, use Neovim for editing
and keep HTTPS certificate verification enabled. The installer includes Git LFS.

| Shortcuts | Action |
| --- | --- |
| `g`, `gs`, `gd` | Run Git, check status or inspect a diff. |
| `ga`, `gci`, `gc`, `gp` | Stage, commit, check out or push changes. |
| `gl`, `git ll`, `gsh` | Browse the commit graph, limit it to 30 commits or inspect a commit with merge diffs. |

### Docker and Podman

Install a container runtime separately. The shell prefers Docker when both
runtimes are available. Compose shortcuts require a compatible Compose command.

| Shortcuts | Action |
| --- | --- |
| `dps`, `dpsa`, `di`, `dex` | List running containers, list all containers, list images or run an interactive command. |
| `c`, `cup` | Run Compose or start services in the background. |
| `cl`, `clj` | Follow service logs or use jq to extract the message field from JSON log lines. |

### Development utilities

These [shell helpers](zshrc.d/) use the relevant tools when installed.

| Command | Purpose |
| --- | --- |
| `venv-setup .venv`, `venv-activate .venv`, `venv-deactivate` | Create and activate a Python environment, reuse one or leave it. |
| `ex archive` | Choose an extractor based on the archive extension. |
| `noproxy` | Unset HTTP and HTTPS proxy variables in the current shell. |
| `ssh-k8s namespace pod [container]` | Open Bash in a Kubernetes pod using kubectl. |
| `svndiff` | Browse a coloured Subversion diff with colordiff and less. |
| [`keycheck`](zshrc.d/keycheck.sh) | Check whether OpenAI, xAI or Anthropic accepts a configured API key. |
| [`cicd`](zshrc.d/nerdstorm.sh) | Launch the Nerdstorm deployment toolkit when installed. |

### Alacritty and tmux

[Alacritty](alacritty/alacritty.toml) uses Catppuccin Mocha, MesloLGS Nerd Font
at 13 pt and live configuration reloads. The installer pins Meslo to Nerd Fonts
v3.5.1. Set `NERD_FONTS_VERSION` to select a different release.

| Command or key | Action |
| --- | --- |
| `t`, `ta`, `tn` | Attach or create a tmux session, attach only or start a new one. |
| `Ctrl+A`, then `-` or `_` | Use the [tmux prefix](tmux/tmux.conf.local) to stack panes or put them side by side. |

## AI coding agents

Edit [agents/AGENTS.md](agents/AGENTS.md) once for both tools. The links
respect `CODEX_HOME` and `CLAUDE_CONFIG_DIR`.

![Diagram showing the shared AGENTS.md file used by the Codex and Claude Code profiles](docs/images/agents.svg)

## Development environment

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

See [Finder integration](#macos-finder-integration) to open files in Neovim from Finder.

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

### Installation options

| Command | What it does |
| --- | --- |
| `./install --dry-run` | Prints the plan without installing packages or writing configuration. |
| `./install` | Installs dependencies and fonts, updates Powerlevel10k and configures the tools listed here. |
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
