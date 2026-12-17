#!/usr/bin/env bash
# Regression checks for cargo/prune-targets, using a stub cargo so nothing is compiled.
set -euo pipefail
REPO=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)
PRUNE="$REPO/cargo/prune-targets"
test_root=$(mktemp -d)
trap 'rm -rf -- "$test_root"' EXIT

fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

# The stub records each call and imitates cargo clean: --workspace removes the
# project's own incremental files; a plain clean removes the whole target folder.
mkdir -p "$test_root/bin"
cat > "$test_root/bin/cargo" <<'EOF'
#!/usr/bin/env bash
printf '%s|%s|%s\n' "$PWD" "${RUSTUP_AUTO_INSTALL:-unset}" "$*" >> "$CARGO_CALLS"
[[ -n "${CARGO_FAIL:-}" ]] && exit 1
case " $* " in
    *' --workspace '*) rm -rf target/debug/incremental ;;
    *) rm -rf target ;;
esac
EOF
chmod +x "$test_root/bin/cargo"
export PATH="$test_root/bin:$PATH" CARGO_CALLS="$test_root/calls"

# make_project DIR OWN_MB DEPS_MB: a Cargo project whose target holds the given
# megabytes of the project's own (incremental) and dependency build files.
make_project() {
    mkdir -p "$1/target/debug/incremental" "$1/target/debug/deps"
    touch "$1/Cargo.toml" "$1/target/.rustc_info.json"
    dd if=/dev/zero of="$1/target/debug/incremental/own" bs=1048576 count="$2" 2>/dev/null
    dd if=/dev/zero of="$1/target/debug/deps/third-party" bs=1048576 count="$3" 2>/dev/null
}
reset() { rm -rf "$test_root/src"; : > "$CARGO_CALLS"; }
run_prune() { /bin/bash "$PRUNE" "$@" > "$test_root/out" 2>&1; }
called() { grep -qxF "$test_root/src/$1|0|clean --quiet${2:+ $2}" "$CARGO_CALLS"; }

# A workspace clean that brings the folder under the limit keeps dependencies.
reset
make_project "$test_root/src/own-heavy" 3 1
make_project "$test_root/src/small" 0 1
run_prune --limit 2M "$test_root/src" || fail 'prune exited with an error'
called own-heavy --workspace || fail 'workspace clean not run'
if called own-heavy ''; then fail 'full clean run although the workspace clean sufficed'; fi
[[ -f "$test_root/src/own-heavy/target/debug/deps/third-party" ]] || fail 'dependencies removed'
if grep -q "/small|" "$CARGO_CALLS"; then fail 'project within the limit was cleaned'; fi

# Still over the limit after the workspace clean: everything is cleaned.
reset
make_project "$test_root/src/deps-heavy" 1 3
run_prune --limit 2M "$test_root/src" || fail 'prune exited with an error'
called deps-heavy --workspace || fail 'workspace clean not tried first'
called deps-heavy '' || fail 'full clean not run'
[[ ! -d "$test_root/src/deps-heavy/target" ]] || fail 'target not removed'

# Folders that are not Cargo output, or sit in dependency trees, are never touched.
reset
mkdir -p "$test_root/src/maven/target" "$test_root/src/web/node_modules/pkg"
dd if=/dev/zero of="$test_root/src/maven/target/big" bs=1048576 count=3 2>/dev/null
make_project "$test_root/src/web/node_modules/pkg" 3 0
run_prune --limit 1M "$test_root/src" || fail 'prune exited with an error'
[[ ! -s "$CARGO_CALLS" ]] || fail 'non-Cargo or node_modules target cleaned'

# A dry run reports the plan and changes nothing.
reset
make_project "$test_root/src/proj" 3 0
run_prune --dry-run --limit 1M "$test_root/src" || fail 'dry run exited with an error'
[[ ! -s "$CARGO_CALLS" ]] || fail 'dry run called cargo'
grep -q 'would run cargo clean --workspace' "$test_root/out" || fail 'dry run plan missing'

# A build in progress (a process holding Cargo's lock) is skipped.
if command -v lsof >/dev/null 2>&1; then
    reset
    make_project "$test_root/src/building" 3 0
    exec 9> "$test_root/src/building/target/debug/.cargo-lock"
    run_prune --limit 1M "$test_root/src" || fail 'prune exited with an error'
    exec 9>&-
    [[ ! -s "$CARGO_CALLS" ]] || fail 'project with a build in progress was cleaned'
    grep -q 'build in progress; skipped' "$test_root/out" || fail 'skip not reported'
fi

# A failing cargo is reported, later projects are still pruned, and the exit status is 1.
reset
make_project "$test_root/src/a-broken" 3 0
make_project "$test_root/src/b-fine" 3 0
if CARGO_FAIL=1 run_prune --limit 1M "$test_root/src"; then fail 'failure not reflected in exit status'; fi
grep -q 'a-broken: cargo clean --workspace failed' "$test_root/out" || fail 'failure not logged'
grep -q "/b-fine|" "$CARGO_CALLS" || fail 'later project skipped after a failure'

# Invalid arguments are rejected before anything runs.
reset
if run_prune --limit lots "$test_root/src"; then fail 'invalid size accepted'; fi
if run_prune --bogus; then fail 'unknown option accepted'; fi
[[ ! -s "$CARGO_CALLS" ]] || fail 'cargo called despite invalid arguments'

printf 'prune-targets regression checks passed.\n'
