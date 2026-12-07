#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Remove byte-identical, unreferenced duplicate book-cover files.

Run from any directory:
  python scripts/remove_duplicate_book_covers.py          # dry run
  python scripts/remove_duplicate_book_covers.py --apply  # delete safe duplicates

Safety rules:
- Only image files inside assets/books are considered.
- Duplicate means identical SHA-256 bytes, not similar-looking images.
- A file referenced by either catalog is never deleted.
- If every file in a duplicate group is unreferenced, one deterministic
  canonical copy is retained and the rest may be deleted.
- If files have different bytes, none are treated as duplicates.
- No catalog, PDF, book text, audio, or other asset is modified.
"""
import argparse
import hashlib
import json
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOOKS_DIR = ROOT / "assets" / "books"
CATALOG_FILES = (
    ROOT / "assets" / "data" / "catalog_seed.json",
    ROOT / "assets" / "data" / "catalog_windows_sync.json",
)
IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp", ".gif", ".bmp"}


def normalize_repo_path(value):
    if not isinstance(value, str) or not value.strip():
        return ""
    return value.replace("\\", "/").lstrip("./").casefold()


def load_references():
    references = set()
    for catalog_path in CATALOG_FILES:
        if not catalog_path.is_file():
            raise FileNotFoundError(f"Required catalog not found: {catalog_path}")
        with catalog_path.open("r", encoding="utf-8") as file:
            catalog = json.load(file)
        records = catalog.get("records")
        if not isinstance(records, list):
            raise ValueError(f"Invalid records array in {catalog_path}")
        for record in records:
            if not isinstance(record, dict):
                continue
            for key, value in record.items():
                # Cover-specific path fields only; avoid treating unrelated
                # attachment paths as cover references.
                if key.casefold() in {
                    "coverimagepath", "coverpath", "cover_image_path"
                } and isinstance(value, str) and value.strip():
                    references.add(normalize_repo_path(value))
    return references


def sha256(path):
    digest = hashlib.sha256()
    with path.open("rb") as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def canonical_order(path):
    # Prefer the conventional cover_ prefix, then stable case-insensitive name.
    return (0 if path.name.casefold().startswith("cover_") else 1,
            path.name.casefold(), path.name)


def collect_groups(references):
    if not BOOKS_DIR.is_dir():
        raise FileNotFoundError(f"Cover directory not found: {BOOKS_DIR}")

    groups = defaultdict(list)
    image_count = 0
    for path in BOOKS_DIR.rglob("*"):
        if not path.is_file() or path.suffix.casefold() not in IMAGE_EXTENSIONS:
            continue
        image_count += 1
        relative = path.relative_to(ROOT).as_posix()
        groups[sha256(path)].append((path, normalize_repo_path(relative) in references))

    safe_deletions = []
    protected_groups = []
    duplicate_groups = 0

    for digest, entries in groups.items():
        if len(entries) < 2:
            continue
        duplicate_groups += 1
        entries.sort(key=lambda item: canonical_order(item[0]))
        referenced = [item for item in entries if item[1]]
        unreferenced = [item for item in entries if not item[1]]

        # Keep every referenced path. Delete only byte-identical extras
        # that neither catalog points to.
        if referenced:
            deletions = unreferenced
        else:
            # No catalog uses this identical-content group. Retain one copy.
            deletions = unreferenced[1:]

        if deletions:
            safe_deletions.extend(
                (path, digest, len(entries), len(referenced))
                for path, _ in deletions
            )
        if len(referenced) > 1:
            protected_groups.append((digest, [p for p, _ in referenced]))

    return image_count, duplicate_groups, safe_deletions, protected_groups


def main():
    parser = argparse.ArgumentParser(
        description="Remove only byte-identical cover files unused by both catalogs."
    )
    parser.add_argument(
        "--apply", action="store_true",
        help="Actually delete safe duplicate files. Without this flag, only preview."
    )
    args = parser.parse_args()

    references = load_references()
    image_count, duplicate_groups, deletions, protected = collect_groups(references)

    print("Aminbookhouse - Duplicate Cover Cleanup")
    print(f"Image files scanned: {image_count}")
    print(f"Exact duplicate groups: {duplicate_groups}")
    print(f"Safe unreferenced files to delete: {len(deletions)}")
    print(f"Groups with multiple catalog-referenced copies preserved: {len(protected)}")

    if deletions:
        print("\nFILES TO DELETE:")
        for path, digest, group_size, referenced_count in deletions:
            print(f"- {path.relative_to(ROOT).as_posix()} | sha256={digest}")
    else:
        print("\nNo safe duplicate files found.")

    if not args.apply:
        print("\nDRY RUN ONLY - no files were deleted.")
        return 0

    # Re-check all candidate files immediately before deletion.
    deleted = 0
    for path, expected_hash, _, _ in deletions:
        if not path.is_file():
            print(f"SKIP (already absent): {path.relative_to(ROOT)}")
            continue
        if sha256(path) != expected_hash:
            raise RuntimeError(
                f"File changed after scan; refusing to delete: {path.relative_to(ROOT)}"
            )
        relative_key = normalize_repo_path(path.relative_to(ROOT).as_posix())
        if relative_key in references:
            raise RuntimeError(
                f"File is catalog-referenced; refusing to delete: {path.relative_to(ROOT)}"
            )
        path.unlink()
        deleted += 1

    print(f"\nSUCCESS: deleted {deleted} byte-identical, unreferenced cover files.")
    print("Catalogs, referenced covers, PDFs, text, and audio were not modified.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
