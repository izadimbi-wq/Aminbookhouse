#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Safely normalize Aminbookhouse cover paths to public Book IDs.

Default mode prints a dry-run report. --apply applies only when no missing
or conflicting covers remain. Filename matching is case-insensitive.
The exact path stored in catalog_windows_sync.json is authoritative.
Original cover files are never deleted or overwritten.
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
    """Match case-insensitively; prefer the exact catalog path if it exists."""
    if not BOOKS_DIR.is_dir():
        raise FileNotFoundError(f"Books directory not found: {BOOKS_DIR}")

    catalog_file = safe_repo_path(old_path)
    if catalog_file is not None and catalog_file.is_file():
        if catalog_file.suffix.casefold() in SUPPORTED_EXTENSIONS:
            return catalog_file

    expected_stem = f"cover_{book_id}".casefold()
    candidates = [
        item for item in BOOKS_DIR.iterdir()
        if item.is_file()
        and item.suffix.casefold() in SUPPORTED_EXTENSIONS
        and item.stem.casefold() == expected_stem
    ]
    if not candidates:
        return None

    candidates.sort(key=lambda item: (
        EXTENSION_PRIORITY.get(item.suffix.casefold(), 99),
        item.name.casefold(),
        item.name
    ))
    return candidates[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply only when the full preview has no unresolved covers."
    )
    args = parser.parse_args()

    print("Aminbookhouse - Safe Book Cover Path Normalization")
    seed = load_json(SEED_FILE)
    sync = load_json(SYNC_FILE)
    if not isinstance(seed.get("records"), list):
        raise ValueError("Invalid catalog_seed.json: records must be a list.")
    if not isinstance(sync.get("records"), list):
        raise ValueError("Invalid catalog_windows_sync.json: records must be a list.")

    updated_seed = json.loads(json.dumps(seed))
    updated_sync = json.loads(json.dumps(sync))

    # Public Book ID is the only matching key. Do not use record ID or workId.
    seed_by_book_id = {
        str(record.get("catalogId") or "").strip().upper(): record
        for record in updated_seed["records"]
        if record.get("catalogId")
    }

    seen_ids = set()
    plans = []
    missing = []
    conflicts = []
    changed_sync = 0
    changed_seed = 0
    seed_not_found = 0

    for record in updated_sync["records"]:
        old_path = record.get("coverImagePath")
        if not old_path:
            continue

        book_id = str(record.get("catalogId") or "").strip().upper()
        if not validate_book_id(book_id):
            conflicts.append((book_id or "(empty)", f"invalid Book ID; path={old_path}"))
            print(f"{book_id or '(empty)'}: INVALID BOOK ID")
            continue
        if book_id in seen_ids:
            conflicts.append((book_id, "duplicate Book ID in sync catalog"))
            print(f"{book_id}: DUPLICATE BOOK ID")
            continue
        seen_ids.add(book_id)

        try:
            source = find_existing_cover(book_id, old_path)
        except (ValueError, OSError) as error:
            conflicts.append((book_id, str(error)))
            print(f"{book_id}: CONFLICT - {error}")
            continue

        if source is None:
            missing.append((book_id, old_path))
            print(f"{book_id}: MISSING - {old_path}")
            continue

        # If the source already has a case-insensitive Book-ID filename,
        # preserve its exact spelling. This avoids case-only rename failures
        # on Windows and avoids selecting a different-content case variant.
        if source.stem.casefold() == f"cover_{book_id}".casefold():
            destination_rel = source.relative_to(ROOT)
        else:
            destination_rel = Path("assets") / "books" / f"cover_{book_id}{source.suffix.lower()}"

        destination = ROOT / destination_rel
        if destination.exists() and source.resolve() != destination.resolve():
            if source.read_bytes() != destination.read_bytes():
                conflicts.append((
                    book_id,
                    f"target already exists with different content: {destination_rel.as_posix()}"
                ))
                print(f"{book_id}: CONFLICT - target has different content")
                continue

        new_path = destination_rel.as_posix()
        needs_copy = (
            source.resolve() != destination.resolve()
            and not destination.exists()
        )

        plans.append({
            "book_id": book_id,
            "source": source,
            "destination": destination,
            "new_path": new_path,
            "needs_copy": needs_copy,
        })

        if record.get("coverImagePath") != new_path:
            record["coverImagePath"] = new_path
            changed_sync += 1

        seed_record = seed_by_book_id.get(book_id)
        if seed_record is None:
            seed_not_found += 1
        elif seed_record.get("coverImagePath") != new_path:
            seed_record["coverImagePath"] = new_path
            changed_seed += 1

        action = "COPY" if needs_copy else "KEEP EXISTING FILE"
        print(
            f"{book_id}: {action}\n"
            f"  Source: {source.relative_to(ROOT)}\n"
            f"  Catalog path: {new_path}"
        )

    print("\n---------------- SUMMARY ----------------")
    print(f"Books checked: {len(seen_ids)}")
    print(f"Resolved covers: {len(plans)}")
    print(f"New copies required: {sum(item['needs_copy'] for item in plans)}")
    print(f"Sync records to update: {changed_sync}")
    print(f"Seed records to update: {changed_seed}")
    print(f"Seed records without matching Book ID: {seed_not_found}")
    print(f"Missing covers: {len(missing)}")
    print(f"Conflicting covers: {len(conflicts)}")
    print(f"Skipped records: {len(missing) + len(conflicts)}")

    if missing:
        print("\nMISSING:")
        for book_id, path in missing:
            print(f"- {book_id}: {path}")
    if conflicts:
        print("\nCONFLICTS (left untouched):")
        for book_id, detail in conflicts:
            print(f"- {book_id}: {detail}")

    if not args.apply:
        print("\nDRY RUN ONLY - no files or catalog records changed.")
        return 0

    if missing or conflicts:
        raise RuntimeError(
            "Apply blocked: unresolved missing/conflicting records remain. "
            "No catalog JSON files were written."
        )

    # Copy only genuinely missing canonical files. Never overwrite/delete.
    for item in plans:
        if item["needs_copy"]:
            item["destination"].parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(item["source"], item["destination"])

    save_json(SYNC_FILE, updated_sync)
    save_json(SEED_FILE, updated_seed)
    print("\nSUCCESS - original images preserved; PDF files untouched.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
