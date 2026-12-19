#!/usr/bin/env python3
"""Create conservative transparent PNG derivatives for book-cover assets.

Original files are never modified. Only files directly inside the input folder
are processed; the generated "processed" directory is therefore never scanned
as a source on a later run.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageSequence

SUPPORTED = {".png", ".jpg", ".jpeg", ".webp", ".gif"}
BACKGROUND_LIMIT = 34.0
FULL_TRANSPARENCY_LIMIT = 7.0
MIN_EDGE_MATCH = 0.18


def _border_pixels(rgb: np.ndarray) -> np.ndarray:
    return np.concatenate(
        [rgb[0, :, :], rgb[-1, :, :], rgb[:, 0, :], rgb[:, -1, :]],
        axis=0,
    )


def remove_outer_background(image: Image.Image) -> tuple[Image.Image | None, str]:
    rgba = image.convert("RGBA")
    if rgba.width < 40 or rgba.height < 40:
        return None, "image is too small for safe edge detection"

    pixels = np.asarray(rgba, dtype=np.uint8)
    rgb = pixels[:, :, :3].astype(np.float32)
    alpha = pixels[:, :, 3].copy()
    border = _border_pixels(rgb)
    background = np.median(border, axis=0)

    distances = np.sqrt(np.sum((rgb - background) ** 2, axis=2))
    edge_distances = _border_pixels(distances[:, :, None]).reshape(-1)
    edge_match = float(np.mean(edge_distances <= BACKGROUND_LIMIT))

    corners = np.array(
        [distances[0, 0], distances[0, -1],
         distances[-1, 0], distances[-1, -1]]
    )
    matching_corners = int(np.sum(corners <= BACKGROUND_LIMIT))

    # Fail closed: uncertain images remain untouched and use the original asset.
    if edge_match < MIN_EDGE_MATCH or matching_corners < 2:
        return None, "background is not confidently distinguishable from the cover"

    background_like = (distances <= BACKGROUND_LIMIT).astype(np.uint8) * 255
    exterior = Image.fromarray(background_like, mode="L").copy()

    # Flood only background-like pixels connected to the image border. White
    # regions enclosed by the book remain intact.
    seeds = []
    for x in range(rgba.width):
        seeds.extend(((x, 0), (x, rgba.height - 1)))
    for y in range(1, rgba.height - 1):
        seeds.extend(((0, y), (rgba.width - 1, y)))

    for seed in seeds:
        if exterior.getpixel(seed) == 255:
            ImageDraw.floodfill(exterior, seed, 128, thresh=0)

    exterior_mask = np.asarray(exterior, dtype=np.uint8) == 128
    if not np.any(exterior_mask):
        return None, "no connected outer background was detected"

    # Feather the outer background so soft shadows and anti-aliased edges can
    # remain translucent rather than being cut into a hard rectangle.
    feather = np.clip(
        (distances - FULL_TRANSPARENCY_LIMIT)
        / (BACKGROUND_LIMIT - FULL_TRANSPARENCY_LIMIT) * 255.0,
        0,
        255,
    ).astype(np.uint8)
    alpha[exterior_mask] = np.minimum(alpha[exterior_mask], feather[exterior_mask])

    result = Image.fromarray(
        np.dstack((pixels[:, :, :3], alpha)).astype(np.uint8),
        mode="RGBA",
    )
    bbox = result.getchannel("A").getbbox()
    if bbox is None:
        return None, "background removal produced an empty image"

    # Keep a small transparent margin around the natural book silhouette.
    margin = max(4, round(min(rgba.size) * 0.008))
    left = max(0, bbox[0] - margin)
    top = max(0, bbox[1] - margin)
    right = min(rgba.width, bbox[2] + margin)
    bottom = min(rgba.height, bbox[3] + margin)
    return result.crop((left, top, right, bottom)), "processed"


def process_folder(
    source: Path,
    output: Path,
    referenced_names: set[str] | None = None,
) -> int:
    output.mkdir(parents=True, exist_ok=True)
    succeeded = 0
    if referenced_names is not None:
        available_names = {
            path.name for path in source.iterdir()
            if path.is_file() and path.suffix.lower() in SUPPORTED
        }
        for missing_name in sorted(referenced_names - available_names):
            print(f"MISSING {missing_name}: referenced by catalog but source file is absent")

    for path in sorted(source.iterdir()):
        if not path.is_file() or path.suffix.lower() not in SUPPORTED:
            continue
        if referenced_names is not None and path.name not in referenced_names:
            continue
        try:
            with Image.open(path) as opened:
                frame = next(ImageSequence.Iterator(opened)).convert("RGBA")
                processed, status = remove_outer_background(frame)
            if processed is None:
                print(f"REVIEW {path.name}: {status}")
                continue
            # Resize only oversized derivatives; never touch source artwork.
            if max(processed.size) > 800:
                ratio = 800 / max(processed.size)
                resized = processed.resize(
                    (max(1, round(processed.width * ratio)),
                     max(1, round(processed.height * ratio))),
                    Image.Resampling.LANCZOS,
                )
            else:
                resized = processed

            destination = output / f"{path.stem}__{path.suffix.lower().lstrip('.')}.webp"
            # WebP supports full 8-bit alpha (including soft shadows). Reduce
            # colour quality progressively, while keeping alpha lossless.
            chosen_quality = 92
            for quality in (92, 88, 84, 80, 76, 72):
                resized.save(
                    destination,
                    format="WEBP",
                    quality=quality,
                    method=6,
                    lossless=False,
                    exact=True,
                )
                chosen_quality = quality
                if destination.stat().st_size <= 100 * 1024:
                    break

            # Verify alpha survives encoding. If it does not, fall back to a
            # lossless WebP; never publish an opaque derivative.
            with Image.open(destination) as check:
                alpha_extrema = check.convert("RGBA").getchannel("A").getextrema()
                if alpha_extrema[0] >= 255:
                    destination.unlink(missing_ok=True)
                    resized.save(destination, format="WEBP", lossless=True, exact=True, method=6)
                    with Image.open(destination) as fallback:
                        if fallback.convert("RGBA").getchannel("A").getextrema()[0] >= 255:
                            destination.unlink(missing_ok=True)
                            print(f"REVIEW {path.name}: transparent alpha channel was not produced")
                            continue

            size_kb = destination.stat().st_size / 1024
            if size_kb > 100:
                print(f"WARNING {path.name}: {size_kb:.1f} KB; transparency/quality preserved above target")
            else:
                print(f"OK {path.name}: {size_kb:.1f} KB, WebP q{chosen_quality}, alpha retained")
            succeeded += 1
        except Exception as error:  # A bad image must not stop other covers.
            print(f"REVIEW {path.name}: {error}")
    print(f"Processed {succeeded} cover(s); originals were not changed.")
    return succeeded


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--manifest", type=Path)
    args = parser.parse_args()
    if not args.input.is_dir():
        raise SystemExit(f"Input folder does not exist: {args.input}")

    referenced_names = None
    if args.manifest is not None:
        data = json.loads(args.manifest.read_text(encoding="utf-8"))
        prefix = "assets/Attachments/COVER/"
        referenced_names = set()
        for record in data.get("records", []):
            cover_path = record.get("coverImagePath")
            if not isinstance(cover_path, str) or not cover_path.startswith(prefix):
                continue
            relative = cover_path[len(prefix):]
            if relative and "/" not in relative:
                referenced_names.add(relative)
        print(f"Manifest references {len(referenced_names)} cover file(s).")

    process_folder(args.input, args.output, referenced_names)


if __name__ == "__main__":
    main()
