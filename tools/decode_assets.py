#!/usr/bin/env python3
"""Decode committed base64 assets into place for CI builds.

Binary files (logo/icon PNGs) cannot be pushed through the GitHub MCP
route — base64 content is stored as a text file. So the PNGs are
committed as `<name>.png.b64` text files and decoded here, on every
runner, with no Pillow/libraqm dependency (Windows/macOS Pillow wheels
lack libraqm, which the কর্য conjunct needs for correct shaping;
tools/make_assets.py remains the generator of record on Linux).

Run from the repo root. Decodes every *.b64 under assets/ and
android-icons/ to the same path without the .b64 suffix, then removes
the .b64 files so they are not copied into the app bundle.
"""
import base64
import glob
import os
import sys

def main() -> int:
    decoded = 0
    for root in ("assets", "android-icons"):
        for path in sorted(glob.glob(os.path.join(root, "**", "*.b64"), recursive=True)):
            out = path[: -len(".b64")]
            with open(path, "r", encoding="ascii") as fh:
                data = base64.b64decode(fh.read())
            with open(out, "wb") as fh:
                fh.write(data)
            os.remove(path)
            decoded += 1
            print(f"decoded {out} ({len(data)} bytes)")
    if decoded == 0:
        print("no .b64 assets found — nothing decoded", file=sys.stderr)
        return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
