
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Safe duplicate cover cleanup

Default: DRY RUN (no changes)
Apply:   python scripts/cleanup_duplicate_covers.py --apply

Only removes numeric cover files when:
1) Their SHA-256 exactly matches a Book-ID cover.
2) No text/catalog file references the numeric filename.
3) The canonical Book-ID cover still exists.

No catalog, PDF, audio, database, or sync files are modified.
"""

from __future__ import annotations

import argparse
import hashlib
import re
import sys
from pathlib import Path

IMAGE_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
TEXT_EXTENSIONS = {
    ".json", ".dart", ".yaml", ".yml", ".md",
    ".txt", ".csv", ".xml", ".py"
}

NUMERIC_PATTERN = re.compile(
    r"^cover_(\d+)(\.[^.]+)$",
    re.IGNORECASE
)

BOOK_ID_PATTERN = re.compile(
    r"^cover_([a-z]{2,3}\d{4})(\.[^.]+)$",
    re.IGNORECASE
)


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as file:
        for chunk in iter(lambda: file.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def read_text_files(root: Path):
    for path in root.rglob("*"):
        if not path.is_file():
            continue

        if path.suffix.lower() not in TEXT_EXTENSIONS:
            continue

        # Ignore Git internals and generated build folders.
        if any(part in {
            ".git", "build", ".dart_tool",
            ".gradle", "node_modules"
        } for part in path.parts):
            continue

        try:
            yield path, path.read_text(
                encoding="utf-8",
                errors="ignore"
            )
        except OSError:
            continue


def find_references(root: Path, filename: str):
    references = []

    for path, content in read_text_files(root):
        if filename in content:
            references.append(path.relative_to(root))

    return references


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--root",
        default=".",
        help="Repository root directory"
    )
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Actually delete verified duplicate files"
    )
    args = parser.parse_args()

    root = Path(args.root).resolve()
    books_dir = root / "assets" / "books"

    if not books_dir.is_dir():
        print(f"ERROR: folder not found: {books_dir}")
        sys.exit(1)

    files = [
        p for p in books_dir.iterdir()
        if p.is_file()
        and p.suffix.lower() in IMAGE_EXTENSIONS
    ]

    canonical = []
    numeric = []

    for path in files:
        if BOOK_ID_PATTERN.match(path.name):
            canonical.append(path)
        elif NUMERIC_PATTERN.match(path.name):
            numeric.append(path)

    print("=" * 65)
    print("AMINBOOKHOUSE COVER DUPLICATE AUDIT")
    print(f"Repository: {root}")
    print(f"Book-ID covers: {len(canonical)}")
    print(f"Numeric covers: {len(numeric)}")
    print(f"Mode: {'APPLY' if args.apply else 'DRY RUN'}")
    print("=" * 65)

    # Hash index of canonical Book-ID covers.
    canonical_by_hash = {}

    for path in canonical:
        try:
            file_hash = sha256(path)
            canonical_by_hash.setdefault(file_hash, []).append(path)
        except OSError as exc:
            print(f"READ ERROR: {path.name}: {exc}")

    candidates = []
    preserved = 0

    for old_path in sorted(numeric):
        try:
            old_hash = sha256(old_path)
        except OSError as exc:
            print(f"READ ERROR: {old_path.name}: {exc}")
            preserved += 1
            continue

        matches = canonical_by_hash.get(old_hash, [])

        if not matches:
            print(f"PRESERVE - no identical Book-ID cover: {old_path.name}")
            preserved += 1
            continue

        references = find_references(root, old_path.name)

        if references:
            print(f"PRESERVE - still referenced: {old_path.name}")
            for ref in references:
                print(f"    reference: {ref}")
            preserved += 1
            continue

        # Confirm at least one canonical target still exists.
        valid_targets = [p for p in matches if p.is_file()]

        if not valid_targets:
            print(f"PRESERVE - canonical target missing: {old_path.name}")
            preserved += 1
            continue

        target_names = ", ".join(p.name for p in valid_targets)
        candidates.append(old_path)

        print(f"SAFE DUPLICATE: {old_path.name}")
        print(f"    identical to: {target_names}")

    print("-" * 65)
    print(f"Verified deletion candidates: {len(candidates)}")
    print(f"Preserved numeric files: {preserved}")

    if not args.apply:
        print("\nDRY RUN ONLY. No files were deleted.")
        print("After reviewing the report, run with --apply.")
        return

    deleted = 0

    for path in candidates:
        # Recheck immediately before deletion.
        if not path.is_file():
            continue

        current_hash = sha256(path)
        current_matches = canonical_by_hash.get(current_hash, [])
        valid_targets = [p for p in current_matches if p.is_file()]

        if not valid_targets:
            print(f"SKIPPED - target changed or missing: {path.name}")
            continue

        if find_references(root, path.name):
            print(f"SKIPPED - reference appeared: {path.name}")
            continue

        path.unlink()
        deleted += 1
        print(f"DELETED: {path.name}")

    print("-" * 65)
    print(f"Deleted: {deleted}")
    print("Catalogs and Android synchronization were not modified.")


if __name__ == "__main__":
    main()
