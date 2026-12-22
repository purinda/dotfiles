# Dotfiles

Neovim, Zsh and terminal tools for **macOS, Bluefin and Ubuntu**.

## Contents

- [Neovim](#neovim)
- [Shell and terminal](#shell-and-terminal)
- [AI coding agents](#ai-coding-agents)
- [Cargo](#cargo)
- [Add a platform](#add-a-platform)
- [Installation](#installation)
  - [macOS](#macos)
  - [Bluefin](#bluefin)
  - [Ubuntu](#ubuntu)
  - [Installation options](#installation-options)
  - [Existing configurations](#existing-configurations)

## Neovim

Open a file to see its directory in the sidebar. Opening a nested file in a new
tab keeps the original tree, expanded folders and scroll position. The blue row
follows the active file.

Every file shows line numbers and highlights the whole current line. Tabs are one
and a half rows high and appear once two files are open. `‹` and `›` mean there are
more tabs on that side.

![Neovim with five tabs, line numbers, the current line highlighted, coloured Swift code and Git changes in the sidebar](docs/images/neovim.png)

**Git status** · `M` modified · `A` added · `?` untracked · `R` renamed · `U` conflict

Collapsed folders summarise changes at every depth. Expand a folder to see which files changed.

| Control | Action |
| --- | --- |
| `Ctrl+B` | Toggle the sidebar |
| Drag the vertical divider in Normal mode | Resize the sidebar. New tabs inherit its width. |
| `Ctrl+W`, then `h` or `l` | Move between the tree and editor |
| Click a tree entry or press `Enter` | Expand or collapse a folder, or open a file in a new tab |
| `-` or `../` | Browse the parent directory |
| Click a tab, or the `X` on the right | Switch to that tab, or close the current one |
| `gt` / `gT` | Next or previous tab |
| `:q` | Quit the file and close its sidebar if it's the last editor in the tab |

### Syntax highlighting

Keywords, types, functions, strings, numbers and comments each get their own colour.
This uses the rules and Catppuccin theme built into Neovim, so there are no plugins to
install. [syntax.lua](neovim/syntax.lua) also colours function calls and type names,
which the built-in rules leave plain in many languages.

| Used for | Languages |
| --- | --- |
| Apps | Swift, Kotlin, Java, C#, Dart, Scala |
| Systems | C, C++, Rust, Go |
| Web | TypeScript, TSX, JavaScript, HTML, CSS, PHP |
| Scripting | Python, Ruby, Lua, shell |
| Data and configuration | SQL, JSON, YAML, TOML, Dockerfile, Terraform |
| Writing | Markdown |

[The tests](tests/neovim-look.lua) check every language in this table. Neovim highlights
many others with the same theme.

**Older versions** · Neovim 0.9 and 0.7 use a simpler theme and have no rules for Kotlin
or Terraform. Tabs are one row high before 0.8.

### macOS Finder integration

Select one or more files in Finder and choose **Open With → Neovim**.
Each file opens in its own tab. Allow Terminal access if prompted.

![Finder mockup showing two Python files opening in separate Neovim tabs](docs/images/finder.svg)

## Shell and terminal

[Zsh](zshrc) with Powerlevel10k, colourful file listings and syntax highlighting.

![Zsh showing ls, tree and cat output with a simplified Powerlevel10k prompt](docs/images/shell.png)

### Shell enhancements

| Command | Tool | Feature |
| --- | --- | --- |
| Prompt | Powerlevel10k | Directory, Git status and Python environment |
| `ls`, `la` | eza | Colour listings, optionally including hidden files |
| `ll`, `l`, `all` | eza | Detailed list, grid or grid with hidden files and inodes |
| `tree` | eza | Directory tree |
| `cat` | bat | Syntax highlighting. Use `command cat` for raw output |
| `top` | btop | Interactive resource monitor |
| `sg` | grep | Recursive search with highlighted matches |
| `cp` | cp | Confirm overwrites |
| `df`, `free` | System tools | Readable disk and memory sizes (`free` on Linux) |
| `more` | less | Scroll and search output |
| `Ctrl+R`, `h` | Zsh | Search shared command history |
| `Tab` | Zsh | Completion, including ngrok and Grok when available |

### Developer shortcuts

| Tool | [Shortcuts](zshrc.d/alias.sh) | Actions |
| --- | --- | --- |
| Git | `g`, `gs`, `gd` | Git, status, diff |
| Git | `ga`, `gci`, `gc`, `gp` | Add, commit, checkout, push |
| Git history | `gl`, `git ll`, `gsh` | Graph, last 30 commits, commit details |
| Docker or Podman | `dps`, `dpsa`, `di`, `dex` | Running containers, all containers, images, interactive exec |
| Compose | `c`, `cup`, `cl`, `clj` | Compose, start services, follow logs, extract JSON messages |
| Python | `venv-setup .venv`, `venv-activate .venv`, `venv-deactivate` | Create, activate or leave a virtual environment |
| tmux | `t`, `ta`, `tn` | Attach or create, attach only, new session |
| tmux | `Ctrl+A`, then `-` or `_` | Stack panes or place them side by side |

[More helpers](zshrc.d/) include `ex` for archives, `ssh-k8s` for pod shells,
`noproxy`, `svndiff`, `alert`, [`keycheck`](zshrc.d/keycheck.sh) for AI provider
keys and [`cicd`](zshrc.d/nerdstorm.sh) for Nerdstorm. These require the relevant tools.

[Alacritty](alacritty/alacritty.toml) uses Catppuccin Mocha, MesloLGS Nerd Font
at 13 pt and live reload. Neovim is the default editor for Zsh and [Git](git/gitconfig).

## AI coding agents

Codex and Claude Code share one [set of instructions](agents/AGENTS.md).

![Shared instructions for Codex and Claude Code](docs/images/agents.svg)

## Cargo

[Lean debug builds](cargo/config.toml) and [cleanup](cargo/prune-targets)
for target directories over 15 GB under `~/src`. Cleanup can remove all build
artifacts in a project. Preview it before running manually.

```bash
cargo/prune-targets --dry-run
```

## Add a platform

1. Register the OS in [platforms/detect.sh](platforms/detect.sh).
2. Add `platforms/<name>/install.sh` using [Bluefin](platforms/bluefin/install.sh) as a template.
3. Add `shell.zsh` only for [platform-specific shell settings](platforms/ubuntu/shell.zsh).

<details>
<summary>Test the installer, shell and editor</summary>

```bash
bash tests/install.sh
zsh -f tests/platforms.zsh
bash tests/prune-targets.sh
nvim --headless -u NONE -i NONE -c 'luafile tests/neovim.lua'
nvim --headless -u NONE -i NONE -c 'luafile tests/neovim-git.lua'
nvim --headless -u NONE -i NONE -c 'luafile tests/neovim-look.lua'
```

</details>

## Installation

Keep the checkout in a permanent location. If you already have one, run the
commands for your OS from its root.

```bash
mkdir -p ~/src
git clone https://github.com/purinda/dotfiles.git ~/src/dotfiles
cd ~/src/dotfiles
```

**Before installing**, review the [Git identity](git/gitconfig), [shell defaults](zshrc)
and [agent instructions](agents/AGENTS.md). Check the dry run and
[conflict rules](#existing-configurations).

The full install includes Zsh, Powerlevel10k, Neovim, eza, bat, btop, tmux, jq,
Git LFS and Nerd Fonts. Install Alacritty, Cargo, coding agents and container
tools separately. Your login shell and terminal preferences stay unchanged.

### macOS

Install [Homebrew](https://brew.sh/) and Apple's Command Line Tools first.

```bash
./install --dry-run
./install
exec zsh
```

Select **MesloLGS Nerd Font Mono** in Terminal and run `p10k configure`.
Includes [Finder integration](#macos-finder-integration) and Sunday [Cargo cleanup](#cargo)
at 03:00. Logs go to `~/Library/Logs/cargo-prune.log`.

### Bluefin

Requires Homebrew, Git, curl, unzip and `fc-cache`. Supports Bluefin Dakota.

```bash
./install --dry-run
./install
exec zsh
```

Select **MesloLGS Nerd Font Mono** and run `p10k configure`.
Alacritty uses Homebrew's Zsh. Run [Cargo cleanup](#cargo) manually.

### Ubuntu

Requires APT and `sudo`. If APT lacks eza, the installer adds the upstream
eza repository and signing key. Use Neovim 0.10+ for inline icons or 0.7+
for icons in the left column.

```bash
./install --dry-run
./install
exec zsh
```

Select **MesloLGS Nerd Font Mono** and run `p10k configure`.
Zsh exposes `batcat` as `bat`. Run [Cargo cleanup](#cargo) manually.

### Installation options

| Command | Action |
| --- | --- |
| `./install --dry-run` | Preview changes |
| `./install --skip-packages` | Skip packages, keep fonts, prompt, configuration and services |
| `./install --editors-only` | Link agent rules and Neovim settings, add the macOS launcher if absent |
| `./install --backup` | Move conflicting files to a backup folder instead of stopping |
| `./install --with-ngrok` | Install ngrok via Homebrew on macOS or Snap on Ubuntu, or print the Bluefin download link |

### Existing configurations

- Existing Neovim startup files and Finder apps stay in place.
- Conflicting agent instructions stop setup. Merge your changes and rerun the installer.
- Other conflicting files and links stop a full install before it changes anything.
  Merge or move the files it lists, or rerun with `--backup` to move them to
  `~/.dotfiles-backup-<timestamp>-<random>/`.
