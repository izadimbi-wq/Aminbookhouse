#!/usr/bin/env python3
"""Safely apply transparent PNG covers beside source assets and update catalog paths.

Only catalog-referenced cover files are considered. Every image is staged and
validated before any source path is replaced. Uncertain images remain untouched
and are listed for manual review.
"""
from __future__ import annotations

import argparse
import csv
import json
import shutil
import tempfile

import numpy as np
from pathlib import Path

from PIL import Image, ImageSequence

from process_book_covers import SUPPORTED, normalize_cover_filename, remove_outer_background

# Uses the optimized, padded edge-connected flood-fill implementation.

PREFIX = "assets/Attachments/COVER/"


def record_cover_name(value: str) -> str | None:
    if not isinstance(value, str):
        return None
    for prefix in (PREFIX, "Attachments/COVER/"):
        if value.startswith(prefix):
            relative = value[len(prefix):]
            if relative and "/" not in relative:
                return normalize_cover_filename(relative)
    return None


def build_source_index(source: Path) -> dict[str, list[Path]]:
    index: dict[str, list[Path]] = {}
    for path in source.iterdir():
        if path.is_file() and path.suffix.lower() in SUPPORTED:
            index.setdefault(normalize_cover_filename(path.name).casefold(), []).append(path)
    return index


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--report-dir", type=Path, default=Path("cover-batch-applied-report"))
    args = parser.parse_args()

    if not args.input.is_dir() or not args.manifest.is_file():
        raise SystemExit("Cover input directory or catalog manifest is missing.")

    data = json.loads(args.manifest.read_text(encoding="utf-8"))
    records = data.get("records", [])
    source_index = build_source_index(args.input)
    referenced: dict[str, list[dict]] = {}
    for record in records:
        name = record_cover_name(record.get("coverImagePath"))
        if name:
            referenced.setdefault(name.casefold(), []).append(record)

    rows: list[dict[str, object]] = []
    staged: list[tuple[Path, Path, str]] = []
    used_destinations: dict[str, str] = {}

    with tempfile.TemporaryDirectory(prefix="aminbookhouse-covers-") as temporary:
        stage_root = Path(temporary)
        for key, linked_records in sorted(referenced.items()):
            requested_name = record_cover_name(linked_records[0].get("coverImagePath")) or key
            candidates = source_index.get(key, [])
            if not candidates:
                # Legacy records sometimes retain an old extension although
                # the actual BookID image was converted in the source folder.
                requested_stem = Path(requested_name).stem.casefold()
                candidates = [
                    p for values in source_index.values() for p in values
                    if normalize_cover_filename(p.name).rsplit(".", 1)[0].casefold() == requested_stem
                ]
            if len(candidates) != 1:
                rows.append({
                    "requested": requested_name,
                    "status": "MISSING_SOURCE" if not candidates else "REVIEW: ambiguous source filename",
                    "records": len(linked_records),
                    "source": ";".join(p.name for p in candidates),
                    "output": "",
                })
                continue

            source_path = candidates[0]
            target_name = Path(normalize_cover_filename(source_path.name)).stem.upper() + ".png"
            target_path = args.input / target_name
            prior_owner = used_destinations.get(target_name.casefold())
            if prior_owner and prior_owner != source_path.name:
                rows.append({
                    "requested": requested_name, "status": "REVIEW: output filename collision",
                    "records": len(linked_records), "source": source_path.name, "output": "",
                })
                continue
            used_destinations[target_name.casefold()] = source_path.name

            try:
                with Image.open(source_path) as opened:
                    frame = next(ImageSequence.Iterator(opened)).convert("RGBA")
                    source_size = opened.size
                    source_mode = opened.mode
                if source_path.suffix.lower() == ".png" and frame.getchannel("A").getextrema()[0] < 255:
                    rows.append({
                        "requested": requested_name, "status": "ALREADY_TRANSPARENT",
                        "records": len(linked_records), "source": source_path.name, "output": source_path.name,
                    })
                    canonical = PREFIX + source_path.name
                    for record in linked_records:
                        record["coverImagePath"] = canonical
                    continue

                processed, status = remove_outer_background(frame)
                if processed is None:
                    rows.append({
                        "requested": requested_name, "status": "REVIEW: " + status,
                        "records": len(linked_records), "source": source_path.name, "output": "",
                    })
                    continue

                staged_path = stage_root / target_name
                processed.save(staged_path, format="PNG", optimize=True)
                with Image.open(staged_path) as check:
                    alpha = check.getchannel("A")
                    alpha_min, alpha_max = alpha.getextrema()
                    if check.mode != "RGBA" or alpha_min >= 255 or alpha_max == 0:
                        raise ValueError("transparent PNG validation failed")
                    transparent_percent = round(
                        100 * np.count_nonzero(np.asarray(alpha) == 0) / (alpha.width * alpha.height), 2
                    )
                staged.append((staged_path, target_path, source_path.name))
                rows.append({
                    "requested": requested_name, "status": "PROCESSED",
                    "records": len(linked_records), "source": source_path.name,
                    "output": target_name, "width": processed.width, "height": processed.height,
                    "transparent_percent": transparent_percent,
                })
                canonical = PREFIX + target_name
                for record in linked_records:
                    record["coverImagePath"] = canonical
            except Exception as exc:
                rows.append({
                    "requested": requested_name, "status": f"REVIEW: {type(exc).__name__}: {exc}",
                    "records": len(linked_records), "source": source_path.name, "output": "",
                })

        # Only after all images have been staged and validated, publish them.
        for staged_path, target_path, source_name in staged:
            shutil.copyfile(staged_path, target_path)

    args.manifest.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    args.report_dir.mkdir(parents=True, exist_ok=True)
    fields = ["requested", "status", "records", "source", "output", "width", "height", "transparent_percent"]
    with (args.report_dir / "cover-processing-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    summary = {
        "catalog_records": len(records),
        "unique_referenced_covers": len(referenced),
        "processed": sum(row["status"] == "PROCESSED" for row in rows),
        "already_transparent": sum(row["status"] == "ALREADY_TRANSPARENT" for row in rows),
        "manual_review": sum(str(row["status"]).startswith("REVIEW:") for row in rows),
        "missing_source": sum(row["status"] == "MISSING_SOURCE" for row in rows),
        "original_non_png_files_preserved": True,
        "output_directory": str(args.input),
    }
    (args.report_dir / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    print(f"CSV report: {args.report_dir / 'cover-processing-report.csv'}")


if __name__ == "__main__":
    main()
