#!/usr/bin/env python3
"""Adaptive transparent-PNG optimization for Aminbookhouse book covers.

Targets ~100 KB per transparent cover while preserving the exact alpha channel
at each candidate resolution. Image dimensions and RGB palette size are reduced
gradually; the highest-resolution candidate meeting the target is selected.
Files that cannot reasonably reach the target are reported and kept at the
smallest tested candidate only when it remains at least 480 px on the long edge.
"""
from __future__ import annotations

import csv
import json
import shutil
import tempfile
from pathlib import Path

from PIL import Image

ROOT = Path("assets/Attachments/COVER")
REPORT = Path("cover-optimization-applied-report")
TARGET_BYTES = 100 * 1024
MIN_DIMENSION = 480
DIMENSIONS = (1000, 900, 800, 720, 640, 560, 480)
PALETTES = (128, 96, 64, 48, 32, 24)


def make_candidate(original: Image.Image, max_dimension: int, colors: int, output: Path) -> tuple[int, int]:
    rgba = original.convert("RGBA")
    if max(rgba.size) > max_dimension:
        ratio = max_dimension / max(rgba.size)
        size = (
            max(1, round(rgba.width * ratio)),
            max(1, round(rgba.height * ratio)),
        )
        rgba = rgba.resize(size, Image.Resampling.LANCZOS)

    # Quantize RGB only; keep the original/resized alpha channel untouched.
    alpha = rgba.getchannel("A")
    rgb = rgba.convert("RGB")
    palette = rgb.quantize(
        colors=colors,
        method=Image.Quantize.MEDIANCUT,
        dither=Image.Dither.FLOYDSTEINBERG,
    )
    result = palette.convert("RGB")
    result.putalpha(alpha)
    result.save(output, format="PNG", optimize=True, compress_level=9)

    with Image.open(output) as check:
        checked = check.convert("RGBA")
        amin, amax = checked.getchannel("A").getextrema()
        if amin >= 255 or amax == 0:
            raise ValueError("usable alpha transparency was not preserved")
        if checked.size != rgba.size:
            raise ValueError("candidate dimensions changed unexpectedly")
    return rgba.width, rgba.height


def main() -> None:
    REPORT.mkdir(parents=True, exist_ok=True)
    rows: list[dict] = []
    staged: list[tuple[Path, Path]] = []
    files = sorted(
        p for p in ROOT.iterdir()
        if p.is_file() and p.suffix.lower() == ".png"
    )

    with tempfile.TemporaryDirectory(prefix="aminbookhouse-png-opt-") as temporary:
        temp_root = Path(temporary)
        for index, path in enumerate(files):
            before_bytes = path.stat().st_size
            if before_bytes <= TARGET_BYTES:
                continue
            try:
                with Image.open(path) as opened:
                    original = opened.convert("RGBA")
                original_alpha = original.getchannel("A")
                amin, amax = original_alpha.getextrema()
                if amin >= 255 or amax == 0:
                    rows.append({
                        "filename": path.name,
                        "status": "SKIPPED: no usable transparency",
                        "before_bytes": before_bytes,
                        "after_bytes": before_bytes,
                    })
                    continue

                best_path: Path | None = None
                best_size = before_bytes
                best_dimensions = original.size
                selected_dimension = max(original.size)
                selected_colors = 0
                met_target = False

                # Prefer the largest dimensions first, then reduce color count.
                for max_dimension in DIMENSIONS:
                    if max(original.size) <= max_dimension and max_dimension != DIMENSIONS[0]:
                        continue
                    for colors in PALETTES:
                        candidate = temp_root / f"{index:05d}-{max_dimension}-{colors}.png"
                        dimensions = make_candidate(original, max_dimension, colors, candidate)
                        candidate_bytes = candidate.stat().st_size
                        if candidate_bytes < best_size:
                            if best_path is not None and best_path.exists():
                                best_path.unlink()
                            best_path = candidate
                            best_size = candidate_bytes
                            best_dimensions = dimensions
                            selected_dimension = max_dimension
                            selected_colors = colors
                        if candidate_bytes <= TARGET_BYTES:
                            best_path = candidate
                            best_size = candidate_bytes
                            best_dimensions = dimensions
                            selected_dimension = max_dimension
                            selected_colors = colors
                            met_target = True
                            break
                        candidate.unlink(missing_ok=True)
                    if met_target:
                        break

                if best_path is None or best_size >= before_bytes:
                    rows.append({
                        "filename": path.name,
                        "status": "KEPT: no smaller verified candidate",
                        "before_bytes": before_bytes,
                        "after_bytes": before_bytes,
                        "before_width": original.width,
                        "before_height": original.height,
                        "after_width": original.width,
                        "after_height": original.height,
                    })
                    continue

                # Avoid severe downscaling merely to hit the byte target.
                if not met_target and min(best_dimensions) < MIN_DIMENSION:
                    rows.append({
                        "filename": path.name,
                        "status": "KEPT: target requires excessive reduction",
                        "before_bytes": before_bytes,
                        "after_bytes": before_bytes,
                        "before_width": original.width,
                        "before_height": original.height,
                        "after_width": original.width,
                        "after_height": original.height,
                    })
                    continue

                staged.append((best_path, path))
                rows.append({
                    "filename": path.name,
                    "status": "OPTIMIZED_TO_TARGET" if met_target else "OPTIMIZED_ABOVE_TARGET",
                    "before_bytes": before_bytes,
                    "after_bytes": best_size,
                    "before_width": original.width,
                    "before_height": original.height,
                    "after_width": best_dimensions[0],
                    "after_height": best_dimensions[1],
                    "palette_colors": selected_colors,
                    "max_dimension_setting": selected_dimension,
                    "alpha_channel_preserved": True,
                })
            except Exception as exc:
                rows.append({
                    "filename": path.name,
                    "status": f"REVIEW: {type(exc).__name__}: {exc}",
                    "before_bytes": before_bytes,
                    "after_bytes": before_bytes,
                })

        for temp_path, destination in staged:
            shutil.copyfile(temp_path, destination)

    fields = [
        "filename", "status", "before_bytes", "after_bytes",
        "before_width", "before_height", "after_width", "after_height",
        "palette_colors", "max_dimension_setting", "alpha_channel_preserved",
    ]
    with (REPORT / "optimization-report.csv").open("w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(rows)

    optimized_rows = [r for r in rows if str(r.get("status", "")).startswith("OPTIMIZED")]
    before_total = sum(int(r.get("before_bytes", 0)) for r in optimized_rows)
    after_total = sum(int(r.get("after_bytes", 0)) for r in optimized_rows)
    summary = {
        "png_files_checked": len(files),
        "transparent_pngs_over_100kb": len(rows),
        "optimized": len(optimized_rows),
        "reached_100kb_or_less": sum(r.get("status") == "OPTIMIZED_TO_TARGET" for r in rows),
        "still_over_100kb": sum(r.get("status") == "OPTIMIZED_ABOVE_TARGET" for r in rows),
        "kept": sum(str(r.get("status", "")).startswith("KEPT:") for r in rows),
        "manual_review": sum(str(r.get("status", "")).startswith("REVIEW:") for r in rows),
        "optimized_before_mb": round(before_total / 1048576, 2),
        "optimized_after_mb": round(after_total / 1048576, 2),
        "estimated_saving_percent": round(100 * (1 - after_total / before_total), 1) if before_total else 0,
        "target_kb": 100,
        "minimum_long_edge_px": MIN_DIMENSION,
        "alpha_channel_preserved": True,
    }
    (REPORT / "summary.json").write_text(
        json.dumps(summary, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    print(json.dumps(summary, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
