
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Safe Book Cover Renaming

Features:
- Uses public Book IDs.
- Finds covers even when their old catalog path is outdated.
- Recognizes already-renamed lowercase and uppercase filenames.
- Preserves all original files.
- Updates both catalog JSON files.
- Stops on ambiguous or conflicting cover files.
- Supports safe dry-run preview.

Default: Preview only.
Apply: python scripts/rename_book_covers.py --apply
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

SUPPORTED_EXTENSIONS = {
    ".png", ".jpg", ".jpeg", ".webp"
}


def load_json(path):
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {path}")

    with path.open("r", encoding="utf-8") as file:
        return json.load(file)


def save_json(path, data):
    temporary = path.with_suffix(path.suffix + ".tmp")

    with temporary.open(
        "w", encoding="utf-8", newline="\n"
    ) as file:
        json.dump(
            data,
            file,
            ensure_ascii=False,
            indent=2
        )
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
    if not isinstance(book_id, str):
        return False

    return bool(
        re.fullmatch(r"[A-Z]{2,3}\d{4}", book_id.upper())
    )


def find_existing_cover(book_id, old_path):
    """
    Find the cover using:
    1. Catalog path, if it exists.
    2. cover_BOOKID.ext
    3. Case-insensitive filename matching.

    Multiple different candidates are treated as an error.
    """

    candidates = {}

    old_file = safe_repo_path(old_path)

    if old_file is not None and old_file.is_file():
        if old_file.suffix.lower() in SUPPORTED_EXTENSIONS:
            candidates[old_file.resolve()] = old_file

    if not BOOKS_DIR.is_dir():
        raise FileNotFoundError(
            f"Books directory not found: {BOOKS_DIR}"
        )

    expected_name = f"cover_{book_id}".lower()

    for item in BOOKS_DIR.iterdir():
        if not item.is_file():
            continue

        if item.suffix.lower() not in SUPPORTED_EXTENSIONS:
            continue

        if item.stem.lower() == expected_name:
            candidates[item.resolve()] = item

    if len(candidates) > 1:
        paths = [str(x) for x in candidates.values()]
        raise RuntimeError(
            f"Ambiguous covers for {book_id}: {paths}"
        )

    if not candidates:
        return None

    return next(iter(candidates.values()))


def main():
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply changes. Default is preview only."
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

    # Phase 1: Validate and prepare all operations.
    for record in updated_sync["records"]:

        book_id = str(
            record.get("catalogId") or ""
        ).strip().upper()

        old_path = record.get("coverImagePath")

        if not old_path:
            continue

        if not validate_book_id(book_id):
            raise ValueError(
                f"Invalid or missing Book ID: {book_id}"
            )

        if book_id in seen_ids:
            raise ValueError(
                f"Duplicate Book ID: {book_id}"
            )

        seen_ids.add(book_id)

        source = find_existing_cover(
            book_id,
            old_path
        )

        if source is None:
            missing.append((book_id, old_path))
            continue

        extension = source.suffix.lower()

        destination_relative = (
            Path("assets")
            / "books"
            / f"cover_{book_id}{extension}"
        )

        destination = ROOT / destination_relative

        if destination.exists():
            if source.resolve() != destination.resolve():
                if source.read_bytes() != destination.read_bytes():
                    raise FileExistsError(
                        f"Different files already exist for "
                        f"{book_id}: {source} and {destination}"
                    )

        new_path = destination_relative.as_posix()

        needs_copy = (
            source.resolve() != destination.resolve()
            and not destination.exists()
        )

        needs_sync_update = (
            record.get("coverImagePath") != new_path
        )

        plans.append({
            "book_id": book_id,
            "record_id": record.get("id"),
            "source": source,
            "destination": destination,
            "new_path": new_path,
            "needs_copy": needs_copy,
            "needs_sync_update": needs_sync_update,
        })

        if needs_sync_update:
            record["coverImagePath"] = new_path
            changed_sync += 1

        # Update seed only when the exact internal record ID matches.
        seed_record = seed_by_id.get(record.get("id"))

        if seed_record is not None:
            if seed_record.get("coverImagePath") != new_path:
                seed_record["coverImagePath"] = new_path
                changed_seed += 1

        action = (
            "COPY"
            if needs_copy
            else "ALREADY EXISTS"
        )

        print(
            f"{book_id}: {action}\n"
            f"  Found: {source.relative_to(ROOT)}\n"
            f"  Target: {new_path}"
        )

    # Phase 2: Summary.
    copy_count = sum(
        1 for item in plans if item["needs_copy"]
    )

    print("\n----------------------------------------")
    print(f"Books checked: {len(seen_ids)}")
    print(f"Resolved covers: {len(plans)}")
    print(f"New copies required: {copy_count}")
    print(f"Sync records to update: {changed_sync}")
    print(f"Seed records to update: {changed_seed}")
    print(f"Missing covers: {len(missing)}")

    if missing:
        print("\nMissing or unresolved covers:")

        for book_id, path in missing:
            print(f"- {book_id}: {path}")

    if not args.apply:
        print("\nDRY RUN ONLY")
        print("No files or catalog records were changed.")
        print("Run with --apply after reviewing the report.")
        return 0

    if missing:
        raise RuntimeError(
            "Apply stopped because some covers are missing. "
            "Resolve them before applying."
        )

    # Phase 3: Copy images without deleting originals.
    copied = 0

    for item in plans:
        if not item["needs_copy"]:
            continue

        destination = item["destination"]

        destination.parent.mkdir(
            parents=True,
            exist_ok=True
        )

        shutil.copy2(
            item["source"],
            destination
        )

        copied += 1

    # Phase 4: Update catalogs.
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
        print(
            f"\nERROR: {error}",
            file=sys.stderr
        )
        sys.exit(1)
