#!/usr/bin/env python3
"""Build the Android update manifest from a built APK."""

from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
from pathlib import Path


def read_badging(aapt2: str, apk: Path) -> tuple[int, str]:
    output = subprocess.run(
        [aapt2, "dump", "badging", str(apk)],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    first_line = output.splitlines()[0]
    version_code = re.search(r"versionCode='(\d+)'", first_line)
    version_name = re.search(r"versionName='([^']+)'", first_line)
    if version_code is None or version_name is None:
        raise SystemExit(f"无法从 APK 读取 versionCode/versionName: {first_line}")
    code = int(version_code.group(1))
    name = version_name.group(1)
    if code <= 0 or not name:
        raise SystemExit("APK 的 versionCode/versionName 无效")
    return code, name


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--apk", required=True, type=Path)
    parser.add_argument("--aapt2", required=True)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--repo", required=True)
    parser.add_argument("--abi", default="arm64-v8a")
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    if not args.apk.is_file():
        raise SystemExit(f"APK 不存在: {args.apk}")
    if not args.tag.startswith("v"):
        raise SystemExit(f"tag 必须以 v 开头: {args.tag}")

    version_code, version_name = read_badging(args.aapt2, args.apk)
    manifest = {
        "schema": 1,
        "versionCode": version_code,
        "versionName": version_name,
        "abi": args.abi,
        "apkUrl": (
            f"https://github.com/{args.repo}/releases/download/"
            f"{args.tag}/{args.apk.name}"
        ),
        "sha256": sha256(args.apk),
        "size": args.apk.stat().st_size,
        "releaseUrl": f"https://github.com/{args.repo}/releases/tag/{args.tag}",
    }
    args.output.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(json.dumps(manifest, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
