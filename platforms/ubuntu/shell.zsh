# Ubuntu packages bat as batcat. Prefer a native bat executable when present.
if ! command -v bat >/dev/null 2>&1 && command -v batcat >/dev/null 2>&1; then
    bat() { command batcat "$@"; }
fi
