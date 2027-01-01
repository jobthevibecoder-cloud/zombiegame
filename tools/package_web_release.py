#!/usr/bin/env python3
"""Package a Godot Web export for itch.io HTML5 hosting."""
from __future__ import annotations

import hashlib
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
WEB_DIR = ROOT / "build" / "web"
DIST_DIR = ROOT / "dist"
ZIP_PATH = DIST_DIR / "SIREN_ZERO_web_html5.zip"
SHA_PATH = ZIP_PATH.with_suffix(ZIP_PATH.suffix + ".sha256")
MAX_FILES = 1000
MAX_TOTAL_BYTES = 500 * 1024 * 1024
MAX_FILE_BYTES = 200 * 1024 * 1024
MAX_PATH_CHARS = 240


def package() -> tuple[int, int, str]:
    if not WEB_DIR.is_dir():
        raise FileNotFoundError(f"Web export directory not found: {WEB_DIR}")
    index = WEB_DIR / "index.html"
    if not index.is_file():
        raise FileNotFoundError("Godot Web export must contain build/web/index.html")

    files = sorted(path for path in WEB_DIR.rglob("*") if path.is_file())
    if len(files) > MAX_FILES:
        raise ValueError(f"itch.io file-count limit exceeded: {len(files)} > {MAX_FILES}")

    total_bytes = 0
    for path in files:
        relative = path.relative_to(WEB_DIR).as_posix()
        size = path.stat().st_size
        if len(relative) > MAX_PATH_CHARS:
            raise ValueError(f"itch.io path-length limit exceeded: {relative}")
        if size > MAX_FILE_BYTES:
            raise ValueError(f"itch.io individual-file limit exceeded: {relative} ({size} bytes)")
        total_bytes += size
    if total_bytes > MAX_TOTAL_BYTES:
        raise ValueError(f"itch.io extracted-size limit exceeded: {total_bytes} > {MAX_TOTAL_BYTES}")

    DIST_DIR.mkdir(parents=True, exist_ok=True)
    if ZIP_PATH.exists():
        ZIP_PATH.unlink()
    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as archive:
        for path in files:
            archive.write(path, path.relative_to(WEB_DIR).as_posix())

    digest = hashlib.sha256(ZIP_PATH.read_bytes()).hexdigest()
    SHA_PATH.write_text(f"{digest}  {ZIP_PATH.name}\n", encoding="utf-8")
    return len(files), total_bytes, digest


def main() -> int:
    try:
        count, total, digest = package()
    except Exception as exc:
        print(f"WEB PACKAGE FAILED: {exc}", file=sys.stderr)
        return 1
    print(f"[PASS] itch.io HTML5 package created: {ZIP_PATH}")
    print(f"[INFO] Files: {count}; extracted bytes: {total}; ZIP bytes: {ZIP_PATH.stat().st_size}")
    print(f"[INFO] SHA-256: {digest}")
    print("[PASS] index.html is at ZIP root; itch.io limits are satisfied.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
