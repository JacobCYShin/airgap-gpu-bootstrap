#!/usr/bin/env python3
import csv
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
MATRIX = ROOT / "config" / "images.tsv"
EXPECTED_COLUMNS = 6
ID_RE = re.compile(r"^cuda\d+\.\d+-py3\.1[01]$")
DIGEST_RE = re.compile(r"@sha256:[0-9a-f]{64}$")


def main() -> int:
    ids: set[str] = set()
    tags: set[str] = set()
    files: set[str] = set()
    with MATRIX.open(encoding="utf-8", newline="") as stream:
        for line_number, row in enumerate(csv.reader(stream, delimiter="\t"), 1):
            if not row or row[0].startswith("#"):
                continue
            if len(row) != EXPECTED_COLUMNS:
                raise ValueError(f"line {line_number}: expected {EXPECTED_COLUMNS} columns")
            image_id, base, python, tag, tar_name, free_gib = row
            if not ID_RE.fullmatch(image_id):
                raise ValueError(f"line {line_number}: invalid id {image_id}")
            if not DIGEST_RE.search(base):
                raise ValueError(f"line {line_number}: base image is not digest-pinned")
            if python not in {"3.10", "3.11"}:
                raise ValueError(f"line {line_number}: unsupported Python {python}")
            if not tar_name.endswith(".tar"):
                raise ValueError(f"line {line_number}: tar name must end in .tar")
            if int(free_gib) < 1:
                raise ValueError(f"line {line_number}: invalid free-space requirement")
            if image_id in ids or tag in tags or tar_name in files:
                raise ValueError(f"line {line_number}: duplicate id, tag, or tar name")
            ids.add(image_id)
            tags.add(tag)
            files.add(tar_name)
    if len(ids) != 6:
        raise ValueError(f"expected 6 image rows, found {len(ids)}")
    print(f"validated {len(ids)} image rows")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError) as exc:
        print(f"error: {exc}", file=sys.stderr)
        raise SystemExit(1)
