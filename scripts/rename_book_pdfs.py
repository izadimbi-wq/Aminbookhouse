#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Aminbookhouse - Safe PDF naming by Book ID.

Default mode is PREVIEW only:
    python scripts/rename_book_pdfs.py

Apply only after reviewing the preview:
    python scripts/rename_book_pdfs.py --apply

Rules:
- Reads the latest Windows sync catalog as the mapping source.
- Creates one independent lowercase <bookid>.pdf per catalog record.
- Supports intentionally shared source PDFs.
- Preserves all original PDFs.
- Updates matching Seed records only when the exact record ID exists.
- Updates pubspec.yaml asset declarations.
- Never creates a missing book record in Seed.
"""

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PDF_DIR = ROOT / "lib" / "pdf"
SEED_FILE = ROOT / "assets" / "data" / "catalog_seed.json"
SYNC_FILE = ROOT / "assets" / "data" / "catalog_windows_sync.json"
PUBSPEC_FILE = ROOT / "pubspec.yaml"


def load_json(path: Path):
    if not path.is_file():
        raise FileNotFoundError(f"File not found: {path}")
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def save_json(path: Path, data):
    temporary = path.with_suffix(path.suffix + ".tmp")
    with temporary.open("w", encoding="utf-8", newline="\n") as handle:
        json.dump(data, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
    temporary.replace(path)


def safe_repo_file(value: str) -> Path:
    normalized = value.replace("\\", "/")
    relative = Path(normalized)
    if relative.is_absolute() or ".." in relative.parts:
        raise ValueError(f"Unsafe repository path: {value}")
    resolved = (ROOT / relative).resolve()
    if resolved != ROOT and ROOT not in resolved.parents:
        raise ValueError(f"Path escapes repository: {value}")
    return resolved


def valid_book_id(value: str) -> bool:
    return bool(re.fullmatch(r"[A-Z]{2,3}\d{4}", value.upper()))


def read_pubspec():
    if not PUBSPEC_FILE.is_file():
        raise FileNotFoundError(f"File not found: {PUBSPEC_FILE}")
    return PUBSPEC_FILE.read_text(encoding="utf-8")


def update_pubspec_text(original: str, new_asset_paths: list[str]) -> str:
    lines = original.splitlines()
    result = []
    in_flutter_assets = False
    assets_indent = None
    insertion_index = None

    for line in lines:
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())

        if stripped == "flutter:" and indent == 0:
            in_flutter_assets = False
            assets_indent = None

        if stripped == "assets:" and indent > 0:
            in_flutter_assets = True
            assets_indent = indent
            insertion_index = len(result)
            result.append(line)
            continue

        if in_flutter_assets:
            if stripped and not line.lstrip().startswith("#") and indent <= assets_indent:
                in_flutter_assets = False
                assets_indent = None
            elif line.lstrip().startswith("- lib/pdf/"):
                # Replace only PDF declarations under Flutter assets.
                continue

        result.append(line)

    if insertion_index is None:
        raise ValueError(
            "Could not find Flutter 'assets:' section in pubspec.yaml."
        )

    # Find the assets section in the rebuilt file and insert paths at its end.
    assets_line = next(
        i for i, line in enumerate(result)
        if line.strip() == "assets:" and len(line) - len(line.lstrip()) > 0
    )
    assets_indent = len(result[assets_line]) - len(result[assets_line].lstrip())
    child_indent = assets_indent + 2
    insert_at = assets_line + 1

    while insert_at < len(result):
        line = result[insert_at]
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())
        if stripped and not line.lstrip().startswith("#") and indent <= assets_indent:
            break
        insert_at += 1

    declarations = [(" " * child_indent) + f"- {path}" for path in sorted(set(new_asset_paths))]
    result[insert_at:insert_at] = declarations

    return "\n".join(result) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Apply changes. Without this option, preview only.",
    )
    args = parser.parse_args()

    print("Aminbookhouse - Safe PDF Naming by Book ID")
    print("------------------------------------------")

    seed = load_json(SEED_FILE)
    sync = load_json(SYNC_FILE)
    pubspec_original = read_pubspec()

    seed_records = seed.get("records")
    sync_records = sync.get("records")
    if not isinstance(seed_records, list):
        raise ValueError("Invalid records array in catalog_seed.json.")
    if not isinstance(sync_records, list):
        raise ValueError("Invalid records array in catalog_windows_sync.json.")

    updated_seed = json.loads(json.dumps(seed))
    updated_sync = json.loads(json.dumps(sync))

    seed_by_record_id = {
        record.get("id"): record
        for record in updated_seed["records"]
        if record.get("id")
    }

    seen_book_ids = set()
    plans = []
    missing = []
    sync_updates = 0
    seed_updates = 0

    # Build and validate every mapping before writing or copying anything.
    for record in updated_sync["records"]:
        source_value = record.get("pdfAssetPath")
        if not isinstance(source_value, str) or not source_value.strip():
            continue

        book_id = str(record.get("catalogId") or "").strip().upper()
        if not valid_book_id(book_id):
            raise ValueError(f"Invalid Book ID for PDF record: {book_id!r}")
        if book_id in seen_book_ids:
            raise ValueError(f"Duplicate Book ID in sync catalog: {book_id}")
        seen_book_ids.add(book_id)

        source = safe_repo_file(source_value)
        if not source.is_file():
            missing.append((book_id, source_value))
            continue
        if source.suffix.lower() != ".pdf":
            raise ValueError(f"Non-PDF source assigned to {book_id}: {source_value}")

        # A basic PDF signature check prevents copying a renamed non-PDF file.
        with source.open("rb") as handle:
            if handle.read(5) != b"%PDF-":
                raise ValueError(f"File does not have a PDF signature: {source_value}")

        destination_relative = Path("lib") / "pdf" / f"{book_id.lower()}.pdf"
        destination = ROOT / destination_relative

        if destination.exists() and source.resolve() != destination.resolve():
            if destination.read_bytes() != source.read_bytes():
                raise FileExistsError(
                    f"Target already exists with different content for {book_id}: "
                    f"{destination_relative.as_posix()}"
                )

        new_path = destination_relative.as_posix()
        needs_copy = source.resolve() != destination.resolve() and not destination.exists()

        if record.get("pdfAssetPath") != new_path:
            record["pdfAssetPath"] = new_path
            sync_updates += 1

        # Update an existing Seed record only; never create a new Seed record.
        seed_record = seed_by_record_id.get(record.get("id"))
        if seed_record is not None and seed_record.get("pdfAssetPath") != new_path:
            seed_record["pdfAssetPath"] = new_path
            seed_updates += 1

        plans.append({
            "book_id": book_id,
            "source": source,
            "destination": destination,
            "new_path": new_path,
            "needs_copy": needs_copy,
        })

    if missing:
        print("\nMissing PDF source files:")
        for book_id, path in missing:
            print(f"- {book_id}: {path}")

    new_paths = [item["new_path"] for item in plans]
    updated_pubspec = update_pubspec_text(pubspec_original, new_paths)

    print("\nPlanned PDF copies and path updates:")
    for item in plans:
        action = "COPY" if item["needs_copy"] else "ALREADY EXISTS"
        print(
            f"{item['book_id']}: {action}\n"
            f"  Source: {item['source'].relative_to(ROOT).as_posix()}\n"
            f"  Target: {item['new_path']}"
        )

    copy_count = sum(1 for item in plans if item["needs_copy"])
    print("\n------------------------------------------")
    print(f"PDF records checked: {len(seen_book_ids)}")
    print(f"PDF records resolved: {len(plans)}")
    print(f"New PDF copies required: {copy_count}")
    print(f"Windows Sync records to update: {sync_updates}")
    print(f"Existing Seed records to update: {seed_updates}")
    print(f"Missing PDF files: {len(missing)}")
    print(f"New pubspec PDF asset declarations: {len(set(new_paths))}")

    if not args.apply:
        print("\nDRY RUN ONLY")
        print("No files or catalog records were changed.")
        print("Review this report, then run with --apply.")
        return 0

    if missing:
        raise RuntimeError(
            "Apply stopped because one or more PDF source files are missing."
        )

    # Copy first; originals are never removed or renamed.
    copied = 0
    for item in plans:
        if not item["needs_copy"]:
            continue
        item["destination"].parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(item["source"], item["destination"])
        copied += 1

    # Save catalog files and pubspec only after all copies have succeeded.
    save_json(SYNC_FILE, updated_sync)
    save_json(SEED_FILE, updated_seed)

    temporary_pubspec = PUBSPEC_FILE.with_suffix(".yaml.tmp")
    temporary_pubspec.write_text(updated_pubspec, encoding="utf-8", newline="\n")
    temporary_pubspec.replace(PUBSPEC_FILE)

    print("\nSUCCESS")
    print(f"New PDF copies created: {copied}")
    print(f"Windows Sync records updated: {sync_updates}")
    print(f"Existing Seed records updated: {seed_updates}")
    print("Original PDF files preserved.")
    print("No new Seed records were created.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as error:
        print(f"\nERROR: {error}", file=sys.stderr)
        sys.exit(1)
