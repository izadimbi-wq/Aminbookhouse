#!/usr/bin/env python3
"""Lossy-but-transparent PNG optimization for book-cover assets.

Keeps PNG format and alpha transparency, limits long edge to 1000 px, and
quantizes to a 128-color palette. Each replacement is staged and verified
before any repository image is overwritten.
"""
from __future__ import annotations

import csv
import json
import shutil
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path("assets/Attachments/COVER")
REPORT = Path("cover-optimization-applied-report")
MAX_DIMENSION = 1000
COLORS = 128
# Re-run after the batch transparency pass so new main-folder PNGs are optimized too.
MIN_BYTES = 100 * 1024


def optimize(image: Image.Image) -> Image.Image:
    rgba = image.convert("RGBA")
    if max(rgba.size) > MAX_DIMENSION:
        ratio = MAX_DIMENSION / max(rgba.size)
        size = (max(1, round(rgba.width * ratio)), max(1, round(rgba.height * ratio)))
        rgba = rgba.resize(size, Image.Resampling.LANCZOS)
    return rgba.quantize(
        colors=COLORS,
        method=Image.Quantize.FASTOCTREE,
        dither=Image.Dither.FLOYDSTEINBERG,
    )


def main() -> None:
    REPORT.mkdir(parents=True, exist_ok=True)
    rows = []
    staged = []
    files = sorted(p for p in ROOT.iterdir() if p.is_file() and p.suffix.lower() == ".png")

    with tempfile.TemporaryDirectory(prefix="aminbookhouse-png-opt-") as temporary:
        temp_root = Path(temporary)
        for path in files:
            before_bytes = path.stat().st_size
            if before_bytes < MIN_BYTES:
                continue
            try:
                with Image.open(path) as opened:
                    original = opened.convert("RGBA")
                alpha = original.getchannel("A")
                if alpha.getextrema()[0] >= 255:
                    continue

                optimized = optimize(original)
                temp_path = temp_root / path.name
                optimized.save(temp_path, format="PNG", optimize=True, compress_level=9)
                with Image.open(temp_path) as check:
                    rgba = check.convert("RGBA")
                    amin, amax = rgba.getchannel("A").getextrema()
                    if amin >= 255 or amax == 0:
                        raise ValueError("alpha transparency was not preserved")
                    after_bytes = temp_path.stat().st_size
                    if after_bytes >= before_bytes:
                        rows.append({
                            "filename": path.name, "status": "KEPT: no size reduction",
                            "before_bytes": before_bytes, "after_bytes": before_bytes,
                            "before_width": original.width, "before_height": original.height,
                            "after_width": original.width, "after_height": original.height,
                        })
                        continue
                    staged.append((temp_path, path))
                    rows.append({
                        "filename": path.name, "status": "OPTIMIZED",
                        "before_bytes": before_bytes, "after_bytes": after_bytes,
                        "before_width": original.width, "before_height": original.height,
                        "after_width": check.width, "after_height": check.height,
                        "alpha_min": amin,
                    })
            except Exception as exc:
                rows.append({"filename": path.name, "status": f"REVIEW: {type(exc).__name__}: {exc}", "before_bytes": before_bytes})

        for temp_path, destination in staged:
            shutil.copyfile(temp_path, destination)

    fields = ["filename", "status", "before_bytes", "after_bytes", "before_width", "before_height", "after_width", "after_height", "alpha_min"]
    with (REPORT / "optimization-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    before_total = sum(int(r.get("before_bytes", 0)) for r in rows if r.get("status") == "OPTIMIZED")
    after_total = sum(int(r.get("after_bytes", 0)) for r in rows if r.get("status") == "OPTIMIZED")
    summary = {
        "png_files_checked": len(files),
        "transparent_pngs_over_100kb": len(rows),
        "optimized": sum(r.get("status") == "OPTIMIZED" for r in rows),
        "kept_no_size_reduction": sum(str(r.get("status", "")).startswith("KEPT:") for r in rows),
        "manual_review": sum(str(r.get("status", "")).startswith("REVIEW:") for r in rows),
        "optimized_before_mb": round(before_total / 1048576, 1),
        "optimized_after_mb": round(after_total / 1048576, 1),
        "estimated_saving_percent": round(100 * (1 - after_total / before_total), 1) if before_total else 0,
        "max_dimension": MAX_DIMENSION,
        "palette_colors": COLORS,
        "png_alpha_preserved": True,
    }
    (REPORT / "summary.json").write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding="utf-8")
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
