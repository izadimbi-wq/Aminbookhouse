#!/usr/bin/env python3
"""Safely process every cover image stored directly in the main COVER folder.

Existing transparent PNGs are preserved. Opaque PNGs are processed in place;
JPEG/JPG/WebP/GIF files are converted to transparent PNGs beside the originals.
Catalog paths are changed only after a transparent image has been verified.
Uncertain and missing files are reported without destructive changes.
"""
from __future__ import annotations

import csv
import json
import tempfile
from pathlib import Path

from PIL import Image, ImageSequence

from process_book_covers import SUPPORTED, normalize_cover_filename, remove_outer_background

ROOT = Path("assets/Attachments/COVER")
MANIFEST = Path("assets/data/catalog_windows_sync.json")
REPORT = Path("cover-processing-all-report")
PREFIX = "assets/Attachments/COVER/"


def main() -> None:
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    records = data.get("records", [])
    referenced: dict[str, list[dict]] = {}
    for record in records:
        value = record.get("coverImagePath")
        if not isinstance(value, str) or not value.startswith(PREFIX):
            continue
        relative = value[len(PREFIX):]
        if relative and "/" not in relative:
            referenced.setdefault(normalize_cover_filename(relative), []).append(record)

    sources = sorted(
        path for path in ROOT.iterdir()
        if path.is_file() and path.suffix.lower() in SUPPORTED
    )
    source_by_normalized = {normalize_cover_filename(path.name): path for path in sources}
    missing_refs = sorted(set(referenced) - set(source_by_normalized))

    rows = []
    processed = 0
    already_transparent = 0
    review = 0
    updated_records = 0
    destinations: dict[str, str] = {}

    with tempfile.TemporaryDirectory(prefix="aminbookhouse-covers-") as temp:
        temp_root = Path(temp)
        for index, source in enumerate(sources):
            normalized_name = normalize_cover_filename(source.name)
            matching_records = referenced.get(normalized_name, [])
            try:
                with Image.open(source) as opened:
                    frame = next(ImageSequence.Iterator(opened)).convert("RGBA")
                alpha_min, alpha_max = frame.getchannel("A").getextrema()

                if source.suffix.lower() == ".png" and alpha_min < 255 and alpha_max > 0:
                    output_path = source
                    status = "ALREADY_TRANSPARENT"
                    already_transparent += 1
                else:
                    result, message = remove_outer_background(frame)
                    if result is None:
                        review += 1
                        rows.append({"source": source.name, "status": f"REVIEW: {message}"})
                        print(f"REVIEW {source.name}: {message}")
                        continue

                    if source.suffix.lower() == ".png":
                        output_path = source
                    else:
                        preferred = ROOT / f"{source.stem.upper()}.png"
                        if preferred.exists():
                            preferred = ROOT / f"{source.stem.upper()}__{source.suffix.lower().lstrip('.')}.png"
                        output_path = preferred

                    key = output_path.name.casefold()
                    previous = destinations.get(key)
                    if previous is not None and previous != source.name:
                        review += 1
                        rows.append({"source": source.name, "status": f"REVIEW: output-name collision with {previous}"})
                        print(f"REVIEW {source.name}: output-name collision with {previous}")
                        continue
                    destinations[key] = source.name

                    staged = temp_root / f"{index:05d}.png"
                    result.save(staged, format="PNG", optimize=True)
                    with Image.open(staged) as check:
                        checked = check.convert("RGBA")
                        amin, amax = checked.getchannel("A").getextrema()
                        if amin >= 255 or amax == 0:
                            raise ValueError("verified output does not contain usable transparency")
                    staged.replace(output_path)
                    processed += 1
                    status = "PROCESSED"

                if matching_records:
                    for record in matching_records:
                        record["coverImagePath"] = f"{PREFIX}{output_path.name}"
                        updated_records += 1
                rows.append({"source": source.name, "output": output_path.name, "status": status})
                print(f"{status} {source.name} -> {output_path.name}")
            except Exception as exc:
                review += 1
                rows.append({"source": source.name, "status": f"REVIEW: {type(exc).__name__}: {exc}"})
                print(f"REVIEW {source.name}: {type(exc).__name__}: {exc}")

    MANIFEST.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    REPORT.mkdir(parents=True, exist_ok=True)
    with (REPORT / "cover-processing-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=["source", "output", "status"], extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    summary = {
        "catalog_cover_references": sum(len(v) for v in referenced.values()),
        "cover_files_found_and_checked": len(sources),
        "processed_to_transparent_png": processed,
        "already_transparent_kept": already_transparent,
        "manual_review_unchanged": review,
        "catalog_references_without_source_file": len(missing_refs),
        "missing_reference_examples": missing_refs[:25],
        "catalog_records_updated_to_verified_png": updated_records,
        "outputs_in_main_cover_folder": True,
    }
    (REPORT / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print("FINAL SUMMARY")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
