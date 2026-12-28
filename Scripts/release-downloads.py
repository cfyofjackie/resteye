#!/usr/bin/env python3
"""Print per-release download counts for cfyofjackie/resteye from GitHub Releases."""

import json
import sys
import urllib.request

REPO = "cfyofjackie/resteye"
URL = f"https://api.github.com/repos/{REPO}/releases?per_page=100"


def main() -> int:
    req = urllib.request.Request(
        URL,
        headers={
            "Accept": "application/vnd.github+json",
            "User-Agent": "resteye-release-stats",
        },
    )
    with urllib.request.urlopen(req, timeout=15) as resp:
        releases = json.loads(resp.read().decode("utf-8"))

    grand_total = 0
    print(f"{'Release':<10} {'DMG':>6} {'ZIP':>6} {'Other':>6} {'Total':>7}")
    print("-" * 40)
    for rel in releases:
        tag = rel.get("tag_name", "?")
        dmg = zip_count = other = 0
        for asset in rel.get("assets", []):
            name = asset.get("name", "").lower()
            count = int(asset.get("download_count", 0))
            if name.endswith(".dmg"):
                dmg += count
            elif name.endswith(".zip"):
                zip_count += count
            else:
                other += count
        total = dmg + zip_count + other
        grand_total += total
        print(f"{tag:<10} {dmg:>6} {zip_count:>6} {other:>6} {total:>7}")

    print("-" * 40)
    print(f"{'ALL':<10} {'':>6} {'':>6} {'':>6} {grand_total:>7}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
