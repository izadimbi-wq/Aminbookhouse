#!/usr/bin/env python3
"""Safely remove outer backgrounds from every catalog-referenced book cover.

Transparent PNG sources are kept as-is. Other sources are processed into PNG
files in the main COVER directory. Catalog paths are updated only after a
transparent output has been verified. Uncertain images remain untouched.
"""
from __future__ import annotations

import csv
import json
import re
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
        if not relative or "/" in relative:
            continue
        normalized = normalize_cover_filename(relative)
        referenced.setdefault(normalized, []).append(record)

    source_by_normalized = {
        normalize_cover_filename(path.name): path
        for path in ROOT.iterdir()
        if path.is_file() and path.suffix.lower() in SUPPORTED
    }

    rows = []
    processed = 0
    already_transparent = 0
    review = 0
    missing = 0
    output_names: dict[str, str] = {}

    with tempfile.TemporaryDirectory(prefix="aminbookhouse-covers-") as temp:
        temp_root = Path(temp)
        for source_name in sorted(referenced):
            source = source_by_normalized.get(source_name)
            if source is None or not source.is_file():
                missing += 1
                rows.append({"source": source_name, "status": "MISSING"})
                print(f"MISSING {source_name}")
                continue

            stem = source.stem.upper()
            destination = source if source.suffix.lower() == ".png" else ROOT / f"{stem}.png"
            key = destination.name.casefold()
            prior = output_names.get(key)
            if prior is not None and prior != source_name:
                review += 1
                rows.append({"source": source_name, "status": f"REVIEW: output-name collision with {prior}"})
                print(f"REVIEW {source_name}: output-name collision with {prior}")
                continue
            output_names[key] = source_name

            try:
                with Image.open(source) as opened:
                    frame = next(ImageSequence.Iterator(opened)).convert("RGBA")
                alpha_min, alpha_max = frame.getchannel("A").getextrema()
                if source.suffix.lower() == ".png" and alpha_min < 255 and alpha_max > 0:
                    already_transparent += 1
                    status = "ALREADY_TRANSPARENT"
                    output_path = source
                else:
                    result, message = remove_outer_background(frame)
                    if result is None:
                        review += 1
                        rows.append({"source": source_name, "status": f"REVIEW: {message}"})
                        print(f"REVIEW {source_name}: {message}")
                        continue

                    staged = temp_root / destination.name
                    result.save(staged, format="PNG", optimize=True)
                    with Image.open(staged) as check:
                        check_rgba = check.convert("RGBA")
                        amin, amax = check_rgba.getchannel("A").getextrema()
                        if amin >= 255 or amax == 0:
                            raise ValueError("verified output does not contain usable transparency")
                    if source.suffix.lower() == ".png":
                        staged.replace(source)
                    else:
                        staged.replace(destination)
                    processed += 1
                    status = "PROCESSED"
                    output_path = destination

                for record in referenced[source_name]:
                    record["coverImagePath"] = f"{PREFIX}{output_path.name}"
                rows.append({"source": source_name, "output": output_path.name, "status": status})
                print(f"{status} {source_name} -> {output_path.name}")
            except Exception as exc:
                review += 1
                rows.append({"source": source_name, "status": f"REVIEW: {type(exc).__name__}: {exc}"})
                print(f"REVIEW {source_name}: {type(exc).__name__}: {exc}")

    MANIFEST.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    REPORT.mkdir(parents=True, exist_ok=True)
    fields = ["source", "output", "status"]
    with (REPORT / "cover-processing-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    summary = {
        "catalog_cover_references": sum(len(v) for v in referenced.values()),
        "unique_source_files": len(referenced),
        "processed_to_transparent_png": processed,
        "already_transparent_kept": already_transparent,
        "manual_review_unchanged": review,
        "missing_source_files": missing,
        "catalog_paths_updated_for_verified_outputs": processed + already_transparent,
        "outputs_in_main_cover_folder": True,
    }
    (REPORT / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print("FINAL SUMMARY")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
