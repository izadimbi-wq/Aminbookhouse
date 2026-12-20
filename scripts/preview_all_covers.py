#!/usr/bin/env python3
"""Generate a read-only batch preview of transparent cover derivatives.

Uses the same production processor as Android release. Source cover files and
catalog manifest are never modified. Outputs PNG derivatives, CSV/JSON reports,
and paginated contact sheets for manual review.
"""
from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from process_book_covers import SUPPORTED, normalize_cover_filename, remove_outer_background

ROOT = Path("assets/Attachments/COVER")
MANIFEST = Path("assets/data/catalog_windows_sync.json")
OUT = Path("cover-batch-preview")
DERIVATIVES = OUT / "processed"
SHEETS = OUT / "contact-sheets"
PER_PAGE = 24
THUMB = (180, 230)


def referenced_files() -> set[str]:
    data = json.loads(MANIFEST.read_text(encoding="utf-8"))
    prefix = "assets/Attachments/COVER/"
    names: set[str] = set()
    for record in data.get("records", []):
        path = record.get("coverImagePath")
        if isinstance(path, str) and path.startswith(prefix):
            rel = path[len(prefix):]
            if rel and "/" not in rel:
                names.add(normalize_cover_filename(rel))
    return names


def checkerboard(size: tuple[int, int]) -> Image.Image:
    bg = Image.new("RGB", size, (238, 238, 238))
    d = ImageDraw.Draw(bg)
    cell = 12
    for y in range(0, size[1], cell):
        for x in range(0, size[0], cell):
            if (x // cell + y // cell) % 2:
                d.rectangle((x, y, x + cell - 1, y + cell - 1), fill=(205, 205, 205))
    return bg


def fit(image: Image.Image, size: tuple[int, int]) -> Image.Image:
    im = image.copy()
    im.thumbnail(size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.alpha_composite(im.convert("RGBA"), ((size[0] - im.width) // 2, (size[1] - im.height) // 2))
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    DERIVATIVES.mkdir(parents=True, exist_ok=True)
    SHEETS.mkdir(parents=True, exist_ok=True)
    refs = referenced_files()
    sources = sorted(p for p in ROOT.iterdir() if p.is_file() and p.suffix.lower() in SUPPORTED)
    rows: list[dict[str, object]] = []
    approved: list[tuple[str, Image.Image, Image.Image]] = []

    for path in sources:
        catalog_status = "REFERENCED" if normalize_cover_filename(path.name) in refs else "UNREFERENCED"
        try:
            with Image.open(path) as opened:
                original = opened.convert("RGBA")
                width, height = original.size
                processed, status = remove_outer_background(original)
            if processed is None:
                rows.append({"filename": path.name, "status": f"REVIEW: {status}", "catalog_status": catalog_status, "width": width, "height": height, "transparent_percent": 0, "output": ""})
                continue
            destination = DERIVATIVES / f"{path.stem.upper()}__{path.suffix.lower().lstrip('.')}.png"
            processed.save(destination, format="PNG", optimize=True)
            with Image.open(destination) as check:
                alpha = check.getchannel("A")
                if check.mode != "RGBA" or alpha.getextrema()[0] == 255:
                    destination.unlink(missing_ok=True)
                    rows.append({"filename": path.name, "status": "REVIEW: no transparent pixels", "catalog_status": catalog_status, "width": width, "height": height, "transparent_percent": 0, "output": ""})
                    continue
                transparent = sum(1 for a in alpha.getdata() if a == 0)
                total = alpha.width * alpha.height
            percent = round(100 * transparent / total, 2)
            rows.append({"filename": path.name, "status": "PREVIEW_OK", "catalog_status": catalog_status, "width": width, "height": height, "transparent_percent": percent, "output": destination.name})
            approved.append((path.name, original.copy(), processed.copy()))
        except Exception as exc:
            rows.append({"filename": path.name, "status": f"REVIEW: {type(exc).__name__}: {exc}", "catalog_status": catalog_status, "width": "", "height": "", "transparent_percent": "", "output": ""})

    source_names = {normalize_cover_filename(p.name) for p in sources}
    missing_referenced = sorted(refs - source_names)
    for missing_name in missing_referenced:
        rows.append({"filename": missing_name, "status": "MISSING_SOURCE", "catalog_status": "REFERENCED", "width": "", "height": "", "transparent_percent": "", "output": ""})

    csv_path = OUT / "cover-processing-report.csv"
    with csv_path.open("w", newline="", encoding="utf-8-sig") as f:
        writer = csv.DictWriter(f, fieldnames=["filename", "status", "catalog_status", "width", "height", "transparent_percent", "output"])
        writer.writeheader()
        writer.writerows(rows)
    (OUT / "cover-processing-summary.json").write_text(json.dumps({
        "total_source_images": len(sources),
        "manifest_referenced_images": len(refs),
        "missing_referenced_images": len(missing_referenced),
        "processed_preview_ok": sum(r["status"] == "PREVIEW_OK" for r in rows),
        "referenced_processed": sum(r["status"] == "PREVIEW_OK" and r["catalog_status"] == "REFERENCED" for r in rows),
        "unreferenced_processed": sum(r["status"] == "PREVIEW_OK" and r["catalog_status"] == "UNREFERENCED" for r in rows),
        "manual_review": sum(str(r["status"]).startswith("REVIEW:") for r in rows),
        "unreferenced_source_images": sum(r.get("catalog_status") == "UNREFERENCED" for r in rows),
        "originals_modified": False,
        "processor": "scripts/process_book_covers.py (same as Android release)",
    }, ensure_ascii=False, indent=2), encoding="utf-8")

    font = ImageFont.load_default()
    for page_start in range(0, len(approved), PER_PAGE):
        page = approved[page_start:page_start + PER_PAGE]
        cell_w, cell_h = 2 * THUMB[0] + 24, THUMB[1] + 54
        sheet = Image.new("RGB", (4 * cell_w, 6 * cell_h), "white")
        draw = ImageDraw.Draw(sheet)
        for i, (name, before, after) in enumerate(page):
            x = (i % 4) * cell_w
            y = (i // 4) * cell_h
            draw.text((x + 4, y + 3), name[:34], fill="black", font=font)
            left = fit(before, THUMB)
            right = fit(after, THUMB)
            cb = checkerboard(THUMB)
            cb.paste(left, (0, 0), left.getchannel("A"))
            sheet.paste(cb, (x + 4, y + 22))
            cb2 = checkerboard(THUMB)
            cb2.paste(right, (0, 0), right.getchannel("A"))
            sheet.paste(cb2, (x + THUMB[0] + 16, y + 22))
            draw.text((x + 4, y + 22 + THUMB[1]), "BEFORE", fill="black", font=font)
            draw.text((x + 2 * THUMB[0] + 16, y + 22 + THUMB[1]), "AFTER", fill="black", font=font)
        sheet.save(SHEETS / f"contact-sheet-{page_start // PER_PAGE + 1:02d}.jpg", quality=88)

    print((OUT / "cover-processing-summary.json").read_text(encoding="utf-8"))
    print(f"CSV report: {csv_path}")
    print(f"Contact sheets: {len(list(SHEETS.glob('*.jpg')))}")


if __name__ == "__main__":
    main()
