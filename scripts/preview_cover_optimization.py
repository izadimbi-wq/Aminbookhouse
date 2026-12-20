#!/usr/bin/env python3
"""Read-only size/quality preview for transparent main-folder PNG covers."""
from __future__ import annotations

import csv
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path("assets/Attachments/COVER")
OUT = Path("cover-optimization-preview")
SAMPLES = ["AR0005.png", "UR0003.png", "MS0001.png", "TR0002.png", "EN0038.png", "IT0001.png"]
VARIANTS = [("1200px-256c", 1200, 256), ("1000px-128c", 1000, 128)]


def optimize(image: Image.Image, max_dimension: int, colors: int) -> Image.Image:
    rgba = image.convert("RGBA")
    if max(rgba.size) > max_dimension:
        ratio = max_dimension / max(rgba.size)
        size = (max(1, round(rgba.width * ratio)), max(1, round(rgba.height * ratio)))
        rgba = rgba.resize(size, Image.Resampling.LANCZOS)
    return rgba.quantize(colors=colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG)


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
    im = image.copy().convert("RGBA")
    im.thumbnail(size, Image.Resampling.LANCZOS)
    canvas = Image.new("RGBA", size, (0, 0, 0, 0))
    canvas.alpha_composite(im, ((size[0] - im.width) // 2, (size[1] - im.height) // 2))
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    rows = []
    preview_images: dict[str, dict[str, Image.Image]] = {}
    files = sorted(p for p in ROOT.iterdir() if p.is_file() and p.suffix.lower() == ".png")
    for path in files:
        before_size = path.stat().st_size
        if before_size <= 100 * 1024:
            continue
        try:
            with Image.open(path) as opened:
                original = opened.convert("RGBA")
            alpha = original.getchannel("A")
            if alpha.getextrema()[0] >= 255:
                continue
            row = {"filename": path.name, "before_bytes": before_size, "before_width": original.width, "before_height": original.height}
            for label, max_dimension, colors in VARIANTS:
                optimized = optimize(original, max_dimension, colors)
                destination = OUT / label / path.name
                destination.parent.mkdir(parents=True, exist_ok=True)
                optimized.save(destination, format="PNG", optimize=True, compress_level=9)
                with Image.open(destination) as check:
                    check_rgba = check.convert("RGBA")
                    amin, amax = check_rgba.getchannel("A").getextrema()
                    if amin >= 255 or amax == 0:
                        raise ValueError(f"{label}: transparency was not preserved")
                    row[f"{label}_bytes"] = destination.stat().st_size
                    row[f"{label}_width"] = check.width
                    row[f"{label}_height"] = check.height
                    row[f"{label}_alpha_min"] = amin
                if path.name in SAMPLES:
                    preview_images.setdefault(path.name, {})[label] = Image.open(destination).convert("RGBA")
            if path.name in SAMPLES:
                preview_images[path.name]["before"] = original
            rows.append(row)
        except Exception as exc:
            rows.append({"filename": path.name, "status": f"REVIEW: {type(exc).__name__}: {exc}", "before_bytes": before_size})

    fields = ["filename", "before_bytes", "before_width", "before_height",
              "1200px-256c_bytes", "1200px-256c_width", "1200px-256c_height", "1200px-256c_alpha_min",
              "1000px-128c_bytes", "1000px-128c_width", "1000px-128c_height", "1000px-128c_alpha_min", "status"]
    with (OUT / "optimization-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    total_before = sum(int(r.get("before_bytes", 0)) for r in rows if "before_bytes" in r and not str(r.get("status", "")).startswith("REVIEW"))
    summary = {"transparent_pngs_over_100kb": len(rows), "before_total_mb": round(total_before / 1048576, 1)}
    for label, _, _ in VARIANTS:
        total = sum(int(r.get(f"{label}_bytes", 0)) for r in rows)
        summary[f"{label}_total_mb"] = round(total / 1048576, 1)
        summary[f"{label}_estimated_saving_percent"] = round(100 * (1 - total / total_before), 1) if total_before else 0
    (OUT / "summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")

    sample_names = [name for name in SAMPLES if name in preview_images]
    if sample_names:
        thumb = (220, 280)
        labels = ["before", "1200px-256c", "1000px-128c"]
        cell_w, cell_h = 3 * thumb[0] + 30, thumb[1] + 54
        sheet = Image.new("RGB", (cell_w, len(sample_names) * cell_h), "white")
        draw = ImageDraw.Draw(sheet)
        font = ImageFont.load_default()
        for row_index, name in enumerate(sample_names):
            y = row_index * cell_h
            draw.text((5, y + 2), name, fill="black", font=font)
            for col_index, label in enumerate(labels):
                x = col_index * (thumb[0] + 10) + 5
                cb = checkerboard(thumb)
                item = fit(preview_images[name][label], thumb)
                cb.paste(item, (0, 0), item.getchannel("A"))
                sheet.paste(cb, (x, y + 20))
                draw.text((x, y + 20 + thumb[1]), label, fill="black", font=font)
        sheet.save(OUT / "sample-comparison.jpg", quality=90)

    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
