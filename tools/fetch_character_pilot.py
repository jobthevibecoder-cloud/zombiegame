#!/usr/bin/env python3
"""Fetch and validate the SIREN ZERO rigged character pilot.

The GLB is intentionally fetched at build time rather than committed as a binary.
This keeps the source repository light while packaging the model into each build.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import struct
import sys
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
ASSET_URL = "https://characters.vinish.dev/h1-base-bodies/man-short.glb"
ASSET_PATH = ROOT / "assets" / "characters" / "job_pilot.glb"
DEFAULT_REPORT = ROOT / "qa" / "evidence" / "character_pilot_asset.json"
LICENSE = "CC BY 4.0"
ATTRIBUTION = '"Base Bodies" by vinish.dev (https://vinish.dev/free-3d-models/), CC BY 4.0'
MAX_BYTES = 6 * 1024 * 1024
MIN_BYTES = 1 * 1024 * 1024
REQUIRED_ANIMATIONS = {"Idle", "Walk", "Run", "Wave"}


def parse_glb_metadata(data: bytes) -> dict[str, Any]:
    """Validate GLB v2 structure and return provenance-relevant model metadata."""
    if len(data) < 20:
        raise ValueError("GLB is too small to contain a complete header and JSON chunk")
    magic, version, declared_length = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF":
        raise ValueError("Downloaded file does not have a GLB header")
    if version != 2:
        raise ValueError(f"Expected GLB version 2, received {version}")
    if declared_length != len(data):
        raise ValueError(f"GLB length mismatch: header={declared_length}, bytes={len(data)}")

    json_length, json_type = struct.unpack_from("<II", data, 12)
    if json_type != 0x4E4F534A:
        raise ValueError("GLB first chunk is not JSON")
    json_end = 20 + json_length
    if json_end > len(data):
        raise ValueError("GLB JSON chunk extends past end of file")
    document = json.loads(data[20:json_end].decode("utf-8").rstrip("\x00 "))

    asset_version = document.get("asset", {}).get("version")
    if asset_version != "2.0":
        raise ValueError(f"Expected glTF asset version 2.0, received {asset_version!r}")

    skins = document.get("skins", [])
    joint_count = max((len(skin.get("joints", [])) for skin in skins), default=0)
    if joint_count < 60:
        raise ValueError(f"Expected a full humanoid rig (at least 60 joints), found {joint_count}")

    animation_names = sorted(
        str(animation.get("name", ""))
        for animation in document.get("animations", [])
        if animation.get("name")
    )
    missing_animations = REQUIRED_ANIMATIONS - set(animation_names)
    if missing_animations:
        raise ValueError("Missing required animation clips: " + ", ".join(sorted(missing_animations)))

    accessors = document.get("accessors", [])
    triangle_count = 0
    for mesh in document.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            if primitive.get("mode", 4) != 4:
                continue
            if "indices" in primitive:
                index = primitive["indices"]
                if not isinstance(index, int) or index >= len(accessors):
                    raise ValueError("Mesh primitive has an invalid index accessor")
                triangle_count += int(accessors[index].get("count", 0)) // 3
            else:
                position = primitive.get("attributes", {}).get("POSITION")
                if isinstance(position, int) and position < len(accessors):
                    triangle_count += int(accessors[position].get("count", 0)) // 3
    if not 30_000 <= triangle_count <= 150_000:
        raise ValueError(f"Unexpected character geometry budget: {triangle_count:,} triangles")

    return {
        "gltf_version": asset_version,
        "joint_count": joint_count,
        "animation_names": animation_names,
        "triangle_count": triangle_count,
    }


def fetch(force: bool = False, report_path: Path = DEFAULT_REPORT) -> dict[str, Any]:
    ASSET_PATH.parent.mkdir(parents=True, exist_ok=True)
    report_path.parent.mkdir(parents=True, exist_ok=True)

    if ASSET_PATH.is_file() and not force:
        existing = ASSET_PATH.read_bytes()
        if not MIN_BYTES <= len(existing) <= MAX_BYTES:
            raise ValueError("Existing pilot asset has an unexpected file size; rerun with --force")
        metadata = parse_glb_metadata(existing)
        data = existing
    else:
        request = urllib.request.Request(
            ASSET_URL,
            headers={"User-Agent": "SIREN-ZERO-character-pilot/1.0", "Accept": "model/gltf-binary"},
        )
        with urllib.request.urlopen(request, timeout=90) as response:
            data = response.read(MAX_BYTES + 1)
        if not MIN_BYTES <= len(data) <= MAX_BYTES:
            raise ValueError(f"Downloaded GLB size is outside the expected range: {len(data):,} bytes")
        metadata = parse_glb_metadata(data)
        temporary_path = ASSET_PATH.with_suffix(".glb.download")
        temporary_path.write_bytes(data)
        os.replace(temporary_path, ASSET_PATH)

    digest = hashlib.sha256(data).hexdigest()
    report = {
        "asset": ASSET_PATH.relative_to(ROOT).as_posix(),
        "source_url": ASSET_URL,
        "author": "vinish.dev",
        "license": LICENSE,
        "attribution": ATTRIBUTION,
        "bytes": len(data),
        "sha256": digest,
        **metadata,
        "retrieved_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    report_path.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    ASSET_PATH.with_suffix(".glb.sha256").write_text(f"{digest}  {ASSET_PATH.name}\n", encoding="utf-8")
    return report


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--force", action="store_true", help="download even when a valid GLB already exists")
    parser.add_argument("--report", type=Path, default=DEFAULT_REPORT, help="write machine-readable asset audit JSON")
    args = parser.parse_args()
    try:
        report = fetch(force=args.force, report_path=args.report)
    except (OSError, ValueError, json.JSONDecodeError, urllib.error.URLError) as error:
        print(f"CHARACTER PILOT FETCH FAILED: {error}", file=sys.stderr)
        return 1
    print(json.dumps(report, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
