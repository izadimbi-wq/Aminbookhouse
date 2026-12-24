#!/usr/bin/env python3
"""Read-only recursive preview of transparent cover derivatives by language folder."""
from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from process_book_covers import SUPPORTED, normalize_cover_relative_path, remove_outer_background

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
    return {
        normalize_cover_relative_path(value[len(prefix):])
        for record in data.get("records", [])
        if isinstance((value := record.get("coverImagePath")), str) and value.startswith(prefix)
    }


def checkerboard(size: tuple[int, int]) -> Image.Image:
    bg = Image.new("RGB", size, (238, 238, 238))
    draw = ImageDraw.Draw(bg)
    cell = 12
    for y in range(0, size[1], cell):
        for x in range(0, size[0], cell):
            if (x // cell + y // cell) % 2:
                draw.rectangle((x, y, x + cell - 1, y + cell - 1), fill=(205, 205, 205))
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
    sources = sorted(p for p in ROOT.rglob("*") if p.is_file() and p.suffix.lower() in SUPPORTED
                     and "processed" not in p.relative_to(ROOT).parts
                     and not (p.suffix.lower() == ".png" and p.stem.lower().endswith(("__jpeg", "__jpg", "__webp", "__gif"))))
    rows: list[dict[str, object]] = []
    approved: list[tuple[str, Image.Image, Image.Image]] = []
    source_names = set()

    for path in sources:
        relative = path.relative_to(ROOT).as_posix()
        normalized = normalize_cover_relative_path(relative)
        source_names.add(normalized)
        catalog_status = "REFERENCED" if normalized in refs else "UNREFERENCED"
        try:
            with Image.open(path) as opened:
                original = opened.convert("RGBA")
                width, height = original.size
                processed, status = remove_outer_background(original)
            if processed is None:
                rows.append({"filename": relative, "status": f"REVIEW: {status}", "catalog_status": catalog_status,
                             "width": width, "height": height, "transparent_percent": 0, "output": ""})
                continue
            destination = DERIVATIVES / path.relative_to(ROOT).parent / f"{path.stem.upper()}__{path.suffix.lower().lstrip('.')}.png"
            destination.parent.mkdir(parents=True, exist_ok=True)
            processed.save(destination, format="PNG", optimize=True)
            with Image.open(destination) as check:
                alpha = check.getchannel("A")
                if check.mode != "RGBA" or alpha.getextrema()[0] == 255:
                    destination.unlink(missing_ok=True)
                    rows.append({"filename": relative, "status": "REVIEW: no transparent pixels",
                                 "catalog_status": catalog_status, "width": width, "height": height,
                                 "transparent_percent": 0, "output": ""})
                    continue
                transparent = sum(1 for a in alpha.getdata() if a == 0)
                total = alpha.width * alpha.height
            percent = round(100 * transparent / total, 2)
            output_rel = destination.relative_to(OUT).as_posix()
            rows.append({"filename": relative, "status": "PREVIEW_OK", "catalog_status": catalog_status,
                         "width": width, "height": height, "transparent_percent": percent, "output": output_rel})
            approved.append((relative, original.copy(), processed.copy()))
        except Exception as exc:
            rows.append({"filename": relative, "status": f"REVIEW: {type(exc).__name__}: {exc}",
                         "catalog_status": catalog_status, "width": "", "height": "",
                         "transparent_percent": "", "output": ""})

    resolved_refs = set(source_names)
    for name in sorted(refs - source_names):
        original = ROOT / name
        extension = original.suffix.lower().lstrip(".")
        derivative = original.parent / (original.stem.upper() + "__" + extension + ".png")
        if extension != "png" and derivative.is_file():
            try:
                with Image.open(derivative) as opened:
                    image = opened.convert("RGBA")
                    alpha = image.getchannel("A")
                    amin, amax = alpha.getextrema()
                    if amin < 255 and amax > 0:
                        transparent = sum(1 for value in alpha.getdata() if value == 0)
                        percent = round(100 * transparent / (alpha.width * alpha.height), 2)
                        rows.append({"filename": name, "status": "EXISTING_TRANSPARENT_DERIVATIVE",
                                     "catalog_status": "REFERENCED", "width": image.width, "height": image.height,
                                     "transparent_percent": percent,
                                     "output": derivative.relative_to(ROOT).as_posix()})
                        resolved_refs.add(name)
                        continue
            except Exception:
                pass
        rows.append({"filename": name, "status": "MISSING_SOURCE", "catalog_status": "REFERENCED",
                     "width": "", "height": "", "transparent_percent": "", "output": ""})
    missing = sorted(refs - resolved_refs)

    csv_path = OUT / "cover-processing-report.csv"
    with csv_path.open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=["filename", "status", "catalog_status", "width", "height",
                                                     "transparent_percent", "output"])
        writer.writeheader()
        writer.writerows(rows)
    summary = {
        "total_source_images": len(sources),
        "manifest_referenced_images": len(refs),
        "missing_referenced_images": len(missing),
        "processed_preview_ok": sum(r["status"] == "PREVIEW_OK" for r in rows),
        "referenced_processed": sum(r["status"] == "PREVIEW_OK" and r["catalog_status"] == "REFERENCED" for r in rows),
        "unreferenced_processed": sum(r["status"] == "PREVIEW_OK" and r["catalog_status"] == "UNREFERENCED" for r in rows),
        "manual_review": sum(str(r["status"]).startswith("REVIEW:") for r in rows),
        "unreferenced_source_images": sum(r.get("catalog_status") == "UNREFERENCED" for r in rows),
        "originals_modified": False,
        "recursive_language_folder_scan": True,
    }
    (OUT / "cover-processing-summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")

    font = ImageFont.load_default()
    for page_start in range(0, len(approved), PER_PAGE):
        page = approved[page_start:page_start + PER_PAGE]
        cell_w, cell_h = 2 * THUMB[0] + 24, THUMB[1] + 54
        sheet = Image.new("RGB", (4 * cell_w, 6 * cell_h), "white")
        draw = ImageDraw.Draw(sheet)
        for i, (name, before, after) in enumerate(page):
            x, y = (i % 4) * cell_w, (i // 4) * cell_h
            draw.text((x + 4, y + 3), name[:48], fill="black", font=font)
            left, right = fit(before, THUMB), fit(after, THUMB)
            cb = checkerboard(THUMB)
            cb.paste(left, (0, 0), left.getchannel("A"))
            sheet.paste(cb, (x + 4, y + 22))
            cb2 = checkerboard(THUMB)
            cb2.paste(right, (0, 0), right.getchannel("A"))
            sheet.paste(cb2, (x + THUMB[0] + 16, y + 22))
            draw.text((x + 4, y + 22 + THUMB[1]), "BEFORE", fill="black", font=font)
            draw.text((x + 2 * THUMB[0] + 16, y + 22 + THUMB[1]), "AFTER", fill="black", font=font)
        sheet.save(SHEETS / f"contact-sheet-{page_start // PER_PAGE + 1:02d}.jpg", quality=88)
    print(json.dumps(summary, ensure_ascii=False, indent=2))
    print(f"CSV report: {csv_path}")
    print(f"Contact sheets: {len(list(SHEETS.glob('*.jpg')))}")


if __name__ == "__main__":
    main()
