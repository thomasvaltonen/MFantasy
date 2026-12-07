"""Add player instructions to the macOS export zip.

Usage: python tools/package_mac.py [build/mac/Gorbave.zip]

Godot writes an ad-hoc signed Gorbave.app into the zip. Without an Apple
Developer ID the first launch is blocked by Gatekeeper, but the player can
allow it from System Settings without any Terminal commands. This script
rewrites the zip in place, copying every entry with its original metadata
(Unix permissions, so the signed executable stays executable) and adding a
short instruction file next to the app.
"""
import os
import shutil
import sys
import zipfile

README_NAME = "How to open on Mac.txt"
README = """GORBAVE FOR MAC
===============

1. Double-click the downloaded zip file to unpack it (if it was not unpacked
   automatically). You will get "Gorbave".
2. Optional: drag Gorbave into your Applications folder.
3. Double-click Gorbave. The first time, macOS says it cannot check the app
   for malicious software (the game is not registered with Apple).
   Click "Done" (or "OK").
4. Open System Settings > Privacy & Security. Scroll down to the Security
   section, where it says "Gorbave" was blocked. Click "Open Anyway" and
   confirm with your password or Touch ID, then click "Open".
5. That's it. From now on Gorbave opens normally with a double-click.

On macOS 14 (Sonoma) or older you can instead right-click (or Control-click)
Gorbave, choose "Open", and then click "Open" in the message.

The game runs on both Apple Silicon (M1 and newer) and Intel Macs.
"""


def main() -> None:
    src = sys.argv[1] if len(sys.argv) > 1 else "build/mac/Gorbave.zip"
    tmp = src + ".tmp"
    with zipfile.ZipFile(src) as zin, zipfile.ZipFile(tmp, "w") as zout:
        for info in zin.infolist():
            if info.filename == README_NAME:
                continue
            with zin.open(info) as r, zout.open(info, "w") as w:
                shutil.copyfileobj(r, w, 1 << 20)
        readme = zipfile.ZipInfo(README_NAME, date_time=zin.infolist()[0].date_time)
        readme.external_attr = 0o100644 << 16
        readme.compress_type = zipfile.ZIP_DEFLATED
        readme.create_system = 3  # Unix, so permissions are honoured
        zout.writestr(readme, README)
    os.replace(tmp, src)
    print("packaged", src)


if __name__ == "__main__":
    main()
