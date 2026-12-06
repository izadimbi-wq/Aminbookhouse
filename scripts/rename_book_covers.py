
#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Rename book cover files using their public Book ID.

Example:
assets/books/cover_763.png
    ->
assets/books/cover_AR0001.png

Updates:
- assets/data/catalog_seed.json
- assets/data/catalog_windows_sync.json

Original cover files are NEVER deleted.
Run without --apply for a dry run.
"""

import argparse
import json
import shutil
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]

BOOKS_DIR = ROOT / "assets" / "books"
SEED_FILE = ROOT / "assets" / "data" / "catalog_seed.json"
SYNC_FILE = ROOT / "assets" / "data" / "catalog_windows_sync.json"

SUPPORTED_EXTENSIONS = {".png", ".jpg", ".jpeg", ".webp"}


def load_json(path):
    if not path.is_file():
        raise FileNotFoundError(f"Required file not found: {path}")

    with path.open("r", encoding="utf-8") as file:
        return json.load(file)


def save_json(path, data):
    with path.open("w", encoding="utf-8", newline="\n") as file:
        json.dump(
            data,
            file,
            ensure_ascii=False,
            indent=2
        )
        file.write("\n")


def safe_repo_path(value):
    """Resolve a repository-relative path without allowing traversal."""
    if not isinstance(value, str) or not value.strip():
        return None

    relative = Path(value.replace("\\", "/"))

    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError(f"Unsafe repository path: {value}")

    resolved = (ROOT / relative).resolve()

    if resolved != ROOT and ROOT not in resolved.parents:
        raise ValueError(f"Path outside repository: {value}")

    return resolved


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply changes. Without this option, only preview."
    )
    args = parser.parse_args()

    print("Aminbookhouse - Book Cover Renaming")
    print("-----------------------------------")

    seed = load_json(SEED_FILE)
    sync = load_json(SYNC_FILE)

    seed_records = seed.get("records")
    sync_records = sync.get("records")

    if not isinstance(seed_records, list):
        raise ValueError("Invalid records in catalog_seed.json")

    if not isinstance(sync_records, list):
        raise ValueError("Invalid records in catalog_windows_sync.json")

    # Public catalog ID -> record
    id_map = {}

    for record in sync_records:
        book_id = record.get("catalogId")

        if not book_id:
            continue

        if book_id in id_map:
            raise ValueError(f"Duplicate Book ID: {book_id}")

        id_map[book_id] = record

    # Plan all file operations before changing anything.
    operations = []
    missing_files = []
    used_destinations = set()

    for record in sync_records:
        old_value = record.get("coverImagePath")
        book_id = record.get("catalogId")

        if not old_value:
            continue

        if not book_id:
            missing_files.append(
                (record.get("id"), old_value, "Missing Book ID")
            )
            continue

        source = safe_repo_path(old_value)

        if source is None or not source.is_file():
            missing_files.append(
                (book_id, old_value, "Source file not found")
            )
            continue

        extension = source.suffix.lower()

        if extension not in SUPPORTED_EXTENSIONS:
            missing_files.append(
                (book_id, old_value, "Unsupported image extension")
            )
            continue

        destination_relative = (
            Path("assets")
            / "books"
            / f"cover_{book_id}{extension}"
        )

        destination = ROOT / destination_relative

        if destination_relative.as_posix() in used_destinations:
            raise ValueError(
                f"Multiple records target the same file: "
                f"{destination_relative}"
            )

        used_destinations.add(destination_relative.as_posix())

        if source.resolve() == destination.resolve():
            continue

        if destination.exists():
            if source.read_bytes() != destination.read_bytes():
                raise FileExistsError(
                    f"Destination exists with different content: "
                    f"{destination_relative}"
                )

        operations.append({
            "record": record,
            "source": source,
            "destination": destination,
            "new_path": destination_relative.as_posix(),
        })

    # Prepare updated JSON in memory.
    updated_sync = json.loads(json.dumps(sync))
    updated_seed = json.loads(json.dumps(seed))

    sync_by_id = {
        record.get("id"): record
        for record in updated_sync["records"]
        if record.get("id")
    }

    changed_paths = {}

    for operation in operations:
        record = operation["record"]
        record_id = record.get("id")
        old_path = record.get("coverImagePath")
        new_path = operation["new_path"]

        changed_paths[record_id] = new_path

        if record_id in sync_by_id:
            sync_by_id[record_id]["coverImagePath"] = new_path

        print(f"{old_path} -> {new_path}")

    # Update seed using the stable internal record ID.
    seed_updates = 0

    for record in updated_seed["records"]:
        record_id = record.get("id")

        if record_id in changed_paths:
            record["coverImagePath"] = changed_paths[record_id]
            seed_updates += 1

    print()
    print(f"Planned cover copies: {len(operations)}")
    print(f"Seed records updated: {seed_updates}")
    print(f"Missing/unusable covers: {len(missing_files)}")

    if missing_files:
        print("\nSkipped items:")
        for book_id, path, reason in missing_files:
            print(f"- {book_id}: {path} ({reason})")

    if not args.apply:
        print("\nDRY RUN ONLY - no files were changed.")
        print("Run again with --apply to perform the operation.")
        return 0

    # Copy images first. Never delete or overwrite a different file.
    copied = 0

    for operation in operations:
        source = operation["source"]
        destination = operation["destination"]

        destination.parent.mkdir(parents=True, exist_ok=True)

        if destination.exists():
            # Identical destination was checked during preflight.
            continue

        shutil.copy2(source, destination)
        copied += 1

    # Write catalog files only after all image copies succeed.
    save_json(SYNC_FILE, updated_sync)
    save_json(SEED_FILE, updated_seed)

    print("\nSUCCESS")
    print(f"New cover files copied: {copied}")
    print(f"Catalog seed records updated: {seed_updates}")
    print("Windows sync catalog updated.")
    print("Original cover files were preserved.")

    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)

