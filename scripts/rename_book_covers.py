#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Safe Book Cover Renaming by public Book ID.

Default: dry-run preview only.
Apply: python scripts/rename_book_covers.py --apply

Safety:
- Uses catalogId (public Book ID), never workId or internal record id.
- Accepts old numeric paths and canonical Book-ID filenames.
- If duplicate candidate files exist, their bytes must be identical.
- Prefers an existing canonical Book-ID filename.
- Copies missing canonical files without deleting originals.
- Updates both Android catalog JSON files.
- Stops on missing or genuinely conflicting covers.
"""

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BOOKS_DIR = ROOT / "assets" / "books"
SEED_FILE = ROOT / "assets" / "data" / "catalog_seed.json"
SYNC_FILE = ROOT / "assets" / "data" / "catalog_windows_sync.json"

SUPPORTED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}
EXTENSION_PRIORITY = {".png": 0, ".jpg": 1, ".jpeg": 2, ".webp": 3}


def load_json(path):
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {path}")
    with path.open("r", encoding="utf-8") as file:
        return json.load(file)


def save_json(path, data):
    temporary = path.with_suffix(path.suffix + ".tmp")
    with temporary.open("w", encoding="utf-8", newline="\n") as file:
        json.dump(data, file, ensure_ascii=False, indent=2)
        file.write("\n")
    temporary.replace(path)


def safe_repo_path(value):
    if not isinstance(value, str) or not value.strip():
        return None
    relative = Path(value.replace("\\", "/"))
    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError(f"Unsafe path: {value}")
    resolved = (ROOT / relative).resolve()
    if resolved != ROOT and ROOT not in resolved.parents:
        raise ValueError(f"Path outside repository: {value}")
    return resolved


def validate_book_id(book_id):
    return isinstance(book_id, str) and bool(
        re.fullmatch(r"[A-Z]{2,3}\d{4}", book_id.upper())
    )


def find_existing_cover(book_id, old_path):
    """Resolve numeric and Book-ID names, rejecting only different image bytes."""
    if not BOOKS_DIR.is_dir():
        raise FileNotFoundError(f"Books directory not found: {BOOKS_DIR}")

    candidates = {}

    old_file = safe_repo_path(old_path)
    if old_file is not None and old_file.is_file():
        if old_file.suffix.lower() in SUPPORTED_EXTENSIONS:
            candidates[old_file.resolve()] = old_file

    expected_stem = f"cover_{book_id}".lower()
    for item in BOOKS_DIR.iterdir():
        if not item.is_file():
            continue
        if item.suffix.lower() not in SUPPORTED_EXTENSIONS:
            continue
        if item.stem.lower() == expected_stem:
            candidates[item.resolve()] = item

    if not candidates:
        return None

    # Multiple names/extensions are acceptable only if all contain identical bytes.
    distinct_contents = {path.read_bytes() for path in candidates}
    if len(distinct_contents) > 1:
        details = [str(path.relative_to(ROOT)) for path in candidates.values()]
        raise RuntimeError(
            f"Conflicting cover contents for {book_id}: {details}"
        )

    def preference(path):
        canonical = path.stem.lower() == expected_stem
        return (
            0 if canonical else 1,
            EXTENSION_PRIORITY.get(path.suffix.lower(), 99),
            path.name.lower(),
        )

    return sorted(candidates.values(), key=preference)[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply changes. Default is preview only.",
    )
    args = parser.parse_args()

    print("Aminbookhouse - Safe Book Cover Renaming")
    print("----------------------------------------")

    seed = load_json(SEED_FILE)
    sync = load_json(SYNC_FILE)

    seed_records = seed.get("records")
    sync_records = sync.get("records")
    if not isinstance(seed_records, list):
        raise ValueError("Invalid seed records.")
    if not isinstance(sync_records, list):
        raise ValueError("Invalid sync records.")

    updated_seed = json.loads(json.dumps(seed))
    updated_sync = json.loads(json.dumps(sync))
    seed_by_id = {
        record.get("id"): record
        for record in updated_seed["records"]
        if record.get("id")
    }

    seen_ids = set()
    plans = []
    missing = []
    changed_sync = 0
    changed_seed = 0
    seed_record_not_found = 0

    # Prepare and validate every mapping before writing anything.
    for record in updated_sync["records"]:
        old_path = record.get("coverImagePath")
        if not old_path:
            continue

        book_id = str(record.get("catalogId") or "").strip().upper()
        if not validate_book_id(book_id):
            raise ValueError(f"Invalid or missing Book ID: {book_id}")
        if book_id in seen_ids:
            raise ValueError(f"Duplicate Book ID in sync catalog: {book_id}")
        seen_ids.add(book_id)

        source = find_existing_cover(book_id, old_path)
        if source is None:
            missing.append((book_id, old_path))
            continue

        extension = source.suffix.lower()
        destination_relative = Path("assets") / "books" / f"cover_{book_id}{extension}"
        destination = ROOT / destination_relative

        if destination.exists() and source.resolve() != destination.resolve():
            if source.read_bytes() != destination.read_bytes():
                raise FileExistsError(
                    f"Different files already exist for {book_id}: "
                    f"{source} and {destination}"
                )

        new_path = destination_relative.as_posix()
        needs_copy = (
            source.resolve() != destination.resolve()
            and not destination.exists()
        )
        needs_sync_update = record.get("coverImagePath") != new_path

        plans.append({
            "book_id": book_id,
            "source": source,
            "destination": destination,
            "new_path": new_path,
            "needs_copy": needs_copy,
        })

        if needs_sync_update:
            record["coverImagePath"] = new_path
            changed_sync += 1

        seed_record = seed_by_id.get(record.get("id"))
        if seed_record is None:
            seed_record_not_found += 1
        elif seed_record.get("coverImagePath") != new_path:
            seed_record["coverImagePath"] = new_path
            changed_seed += 1

        action = "COPY" if needs_copy else "ALREADY EXISTS"
        print(
            f"{book_id}: {action}\n"
            f"  Found: {source.relative_to(ROOT)}\n"
            f"  Target: {new_path}"
        )

    copy_count = sum(1 for item in plans if item["needs_copy"])
    print("\n----------------------------------------")
    print(f"Books checked: {len(seen_ids)}")
    print(f"Resolved covers: {len(plans)}")
    print(f"New copies required: {copy_count}")
    print(f"Sync records to update: {changed_sync}")
    print(f"Seed records to update: {changed_seed}")
    print(f"Seed records without matching internal record ID: {seed_record_not_found}")
    print(f"Missing covers: {len(missing)}")

    if missing:
        print("\nMissing or unresolved covers:")
        for book_id, path in missing:
            print(f"- {book_id}: {path}")

    if not args.apply:
        print("\nDRY RUN ONLY")
        print("No files or catalog records were changed.")
        print("Run with --apply only after reviewing the report.")
        return 0

    if missing:
        raise RuntimeError(
            "Apply stopped because some covers are missing. "
            "Resolve them before applying."
        )

    # Copy first; never delete or overwrite an original image.
    copied = 0
    for item in plans:
        if not item["needs_copy"]:
            continue
        item["destination"].parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(item["source"], item["destination"])
        copied += 1

    # Update catalog files only after all image copies succeed.
    save_json(SYNC_FILE, updated_sync)
    save_json(SEED_FILE, updated_seed)

    print("\nSUCCESS")
    print(f"New covers copied: {copied}")
    print(f"Sync records updated: {changed_sync}")
    print(f"Seed records updated: {changed_seed}")
    print("Original files preserved.")
    print("PDF files untouched.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
