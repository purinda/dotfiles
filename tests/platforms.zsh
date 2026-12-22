#!/usr/bin/env zsh
# Run with zsh -f to exercise shell startup without personal configuration.
set -eu
repo=${0:A:h:h}
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT
export HOME="$test_root/home"
mkdir -p "$HOME/.local/bin" "$test_root/bin" "$test_root/brew/opt/node@22/bin"
ln -s "$repo/zshrc.d" "$HOME/.zshrc.d"
source "$repo/platforms/detect.sh"
[[ $(dotfiles_platform darwin25) == macos ]]
print 'ID=bluefin-dakota' > "$test_root/release"
[[ $(dotfiles_platform linux-gnu "$test_root/release") == bluefin ]]
print 'ID=ubuntu' > "$test_root/release"
[[ $(dotfiles_platform linux-gnu "$test_root/release") == ubuntu ]]
if dotfiles_platform linux-gnu "$test_root/missing"; then exit 1; fi

# No real Homebrew installation or bat executable is required.
cat > "$test_root/bin/brew" <<'BREW'
#!/bin/sh
test "$1" = shellenv || exit 1
echo "export HOMEBREW_PREFIX='$TEST_BREW_PREFIX'"
BREW
cat > "$test_root/bin/batcat" <<'BAT'
#!/bin/sh
printf '%s\n' "$1"
BAT
chmod +x "$test_root/bin/"*
export TEST_BREW_PREFIX="$test_root/brew"
(
    OSTYPE=darwin25
    PATH="$test_root/bin"
    source "$HOME/.zshrc.d/os.sh"
    source "$HOME/.zshrc.d/os.sh"
    [[ "$path[1]" == "$HOME/.local/bin" && "$path[2]" == "$HOME/bin" ]]
    [[ "$path[-1]" == "$TEST_BREW_PREFIX/opt/node@22/bin" && $#path == 4 ]]
)
(
    PATH="$test_root/bin"
    source "$repo/platforms/ubuntu/shell.zsh"
    [[ "$(bat 'two words')" == 'two words' ]]
)
(
    PATH="$test_root/bin"
    bat() { print native; }
    source "$repo/platforms/ubuntu/shell.zsh"
    [[ "$(bat)" == native ]]
)
(
    # An inherited FPATH can name a Cellar folder removed by a zsh upgrade.
    mkdir -p "$TEST_BREW_PREFIX/opt/zsh/share/zsh/functions"
    touch "$TEST_BREW_PREFIX/opt/zsh/share/zsh/functions/_arguments"
    export FPATH="$test_root/missing:$test_root/bin"
    PATH="$test_root/bin"
    source "$HOME/.zshrc.d/os.sh"
    [[ "$fpath" == "$test_root/bin $TEST_BREW_PREFIX/opt/zsh/share/zsh/functions" ]]
    [[ ${(t)FPATH} != *export* ]]
)
print 'Platform shell checks passed.'
