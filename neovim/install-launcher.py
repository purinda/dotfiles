#!/usr/bin/python3
"""Build a local Finder launcher for CLI Neovim. No changes to file associations."""
import os
from pathlib import Path
import plistlib
import shutil
import subprocess
import sys
import tempfile

TERMINAL = Path("/System/Applications/Utilities/Terminal.app")
BUNDLE_ID = "local.dotfiles.NeovimTerminal"
TYPES = [
    "public.plain-text", "public.source-code", "public.script",
    "public.json", "public.xml", "public.yaml", "net.daringfireball.markdown",
]

SCRIPT = '''
on commandFor(selectedFiles)
    set cmd to (quoted form of "@NVIM@") & " -p --"
    repeat with f in selectedFiles
        set filePath to POSIX path of f
        repeat with ch in (id of filePath)
            if (ch as integer) < 32 or (ch as integer) = 127 then
                error "Neovim cannot pass a filename with control characters to Terminal."
            end if
        end repeat
        set cmd to cmd & " " & quoted form of filePath
    end repeat
    return cmd
end commandFor

on open selectedFiles
    set cmd to my commandFor(selectedFiles)
    tell application "@TERMINAL@"
        do script cmd
        activate
    end tell
end open

on run
    open {}
end run
'''.replace("@TERMINAL@", str(TERMINAL))


def launcher_source():
    # Keep the stable Homebrew bin path rather than resolving a versioned Cellar symlink.
    executable = shutil.which("nvim")
    if not executable:
        raise RuntimeError("Neovim is missing. Install it or run the full dotfiles installer.")
    executable = os.path.abspath(executable)
    if any(ord(ch) < 32 or ord(ch) == 127 for ch in executable):
        raise ValueError("Invalid character in Neovim executable path.")
    literal = executable.replace("\\", "\\\\").replace('"', '\\"')
    return SCRIPT.replace("@NVIM@", literal)


def install(applications):
    script = launcher_source()
    if not TERMINAL.is_dir():
        raise RuntimeError(f"Apple Terminal was not found at {TERMINAL}.")
    applications.mkdir(parents=True, exist_ok=True)
    target = applications / "Neovim.app"
    if os.path.lexists(target):
        raise FileExistsError(f"{target} already exists. Nothing was replaced.")

    with tempfile.TemporaryDirectory(dir=applications, prefix=".neovim-build-") as folder:
        app = Path(folder) / target.name
        subprocess.run(["/usr/bin/osacompile", "-o", str(app)],
                       text=True, input=script, check=True)
        path = app / "Contents/Info.plist"
        info = plistlib.loads(path.read_bytes())
        info.update({
            "CFBundleIdentifier": BUNDLE_ID,
            "CFBundleName": "Neovim",
            "CFBundleDisplayName": "Neovim",
            "CFBundleShortVersionString": "1.0",
            "CFBundleVersion": "1",
            "NSAppleEventsUsageDescription":
                "Open the files you select in command-line Neovim in a new Terminal window.",
            "CFBundleDocumentTypes": [{
                "CFBundleTypeName": "Text and source code",
                "CFBundleTypeRole": "Editor",
                "LSHandlerRank": "Alternate",
                "LSItemContentTypes": TYPES,
            }],
        })
        path.write_bytes(plistlib.dumps(info))
        subprocess.run(["/usr/bin/codesign", "--force", "--sign", "-", str(app)], check=True)
        subprocess.run(["/usr/bin/codesign", "--verify", "--strict", str(app)], check=True)
        if os.path.lexists(target):
            raise FileExistsError(f"{target} already exists. Nothing was replaced.")
        app.rename(target)
    return target


if __name__ == "__main__":
    try:
        installed = install(Path.home() / "Applications")
    except (OSError, RuntimeError, ValueError, subprocess.CalledProcessError) as exc:
        sys.exit(f"Stopped. {exc}")
    print(f"Installed {installed}")
    print("No file associations changed. In Finder select a file and press Command-I.")
    print("Under Open with, choose Neovim, then Change All for that type.")
