#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Safely normalize Aminbookhouse cover filenames to public Book IDs.

Default mode is a complete dry-run report. --apply is all-or-nothing:
if ANY missing or conflicting cover remains, nothing is copied and neither
catalog JSON is written. Original images are never deleted or overwritten.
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
    with path.open("r", encoding="utf-8") as f:
        return json.load(f)


def save_json(path, data):
    temp = path.with_suffix(path.suffix + ".tmp")
    with temp.open("w", encoding="utf-8", newline="\n") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)
        f.write("\n")
    temp.replace(path)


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
    return isinstance(book_id, str) and bool(re.fullmatch(r"[A-Z]{2,3}\d{4}", book_id))


def find_existing_cover(book_id, old_path):
    """Find candidates; report differing case/extension variants as conflicts."""
    if not BOOKS_DIR.is_dir():
        raise FileNotFoundError(f"Books directory not found: {BOOKS_DIR}")
    candidates = {}
    old_file = safe_repo_path(old_path)
    if old_file is not None and old_file.is_file() and old_file.suffix.lower() in SUPPORTED_EXTENSIONS:
        candidates[old_file.resolve()] = old_file

    expected_stem = f"cover_{book_id}".lower()
    for item in BOOKS_DIR.iterdir():
        if item.is_file() and item.suffix.lower() in SUPPORTED_EXTENSIONS and item.stem.lower() == expected_stem:
            candidates[item.resolve()] = item

    if not candidates:
        return None
    contents = {}
    for path in candidates:
        contents.setdefault(path.read_bytes(), []).append(path)
    if len(contents) > 1:
        details = [str(p.relative_to(ROOT)) for p in candidates.values()]
        raise RuntimeError(f"different image contents among candidate files: {details}")

    def preference(path):
        return (0 if path.stem.lower() == expected_stem else 1,
                EXTENSION_PRIORITY.get(path.suffix.lower(), 99), path.name.lower())
    return sorted(candidates.values(), key=preference)[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true", help="Apply only if the full preview has no unresolved records")
    args = parser.parse_args()

    print("Aminbookhouse - Safe Book Cover Renaming")
    seed = load_json(SEED_FILE)
    sync = load_json(SYNC_FILE)
    if not isinstance(seed.get("records"), list) or not isinstance(sync.get("records"), list):
        raise ValueError("Invalid catalog JSON: records must be lists")

    updated_seed = json.loads(json.dumps(seed))
    updated_sync = json.loads(json.dumps(sync))
    # Match catalog rows only by public Book ID, never by internal record/work ID.
    seed_by_book_id = {str(r.get("catalogId") or "").strip().upper(): r
                       for r in updated_seed["records"] if r.get("catalogId")}

    seen = set()
    plans, missing, conflicts = [], [], []
    changed_sync = changed_seed = seed_not_found = 0

    for record in updated_sync["records"]:
        old_path = record.get("coverImagePath")
        if not old_path:
            continue
        book_id = str(record.get("catalogId") or "").strip().upper()
        if not validate_book_id(book_id):
            conflicts.append((book_id or "(empty Book ID)", f"invalid/missing Book ID; path={old_path}"))
            print(f"{book_id or '(empty Book ID)'}: INVALID BOOK ID")
            continue
        if book_id in seen:
            conflicts.append((book_id, "duplicate Book ID in sync catalog"))
            print(f"{book_id}: DUPLICATE BOOK ID")
            continue
        seen.add(book_id)

        try:
            source = find_existing_cover(book_id, old_path)
        except (RuntimeError, FileExistsError, ValueError) as error:
            conflicts.append((book_id, str(error)))
            print(f"{book_id}: CONFLICT - {error}")
            continue
        if source is None:
            missing.append((book_id, old_path))
            print(f"{book_id}: MISSING - {old_path}")
            continue

        ext = source.suffix.lower()
        destination_rel = Path("assets") / "books" / f"cover_{book_id}{ext}"
        destination = ROOT / destination_rel
        if destination.exists() and source.resolve() != destination.resolve() and source.read_bytes() != destination.read_bytes():
            conflicts.append((book_id, f"destination already contains different bytes: {destination_rel.as_posix()}"))
            print(f"{book_id}: CONFLICT - destination differs")
            continue

        new_path = destination_rel.as_posix()
        needs_copy = source.resolve() != destination.resolve() and not destination.exists()
        plans.append({"book_id": book_id, "source": source, "destination": destination,
                      "new_path": new_path, "needs_copy": needs_copy})
        if record.get("coverImagePath") != new_path:
            record["coverImagePath"] = new_path
            changed_sync += 1
        seed_record = seed_by_book_id.get(book_id)
        if seed_record is None:
            seed_not_found += 1
        elif seed_record.get("coverImagePath") != new_path:
            seed_record["coverImagePath"] = new_path
            changed_seed += 1
        print(f"{book_id}: {'COPY' if needs_copy else 'ALREADY CANONICAL'} | {source.relative_to(ROOT)} -> {new_path}")

    copy_count = sum(p["needs_copy"] for p in plans)
    print("\n---------------- SUMMARY ----------------")
    print(f"Books checked: {len(seen)}")
    print(f"Resolved covers: {len(plans)}")
    print(f"New copies required: {copy_count}")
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
        raise RuntimeError("Apply blocked: unresolved missing/conflicting records exist. No copies or catalog writes were performed.")

    # Copy all images before changing either catalog; never delete/overwrite originals.
    for plan in plans:
        if plan["needs_copy"]:
            plan["destination"].parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(plan["source"], plan["destination"])
    save_json(SYNC_FILE, updated_sync)
    save_json(SEED_FILE, updated_seed)
    print("\nSUCCESS - originals preserved; PDF files untouched.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
