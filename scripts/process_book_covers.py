#!/usr/bin/env python3
"""Create conservative transparent PNG derivatives for covers, recursively by language folder.

Originals are never modified. The output mirrors the source folder structure.
"""
from __future__ import annotations

import argparse
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageSequence

SUPPORTED = {".png", ".jpg", ".jpeg", ".webp", ".gif"}
BACKGROUND_LIMIT = 34.0
FULL_TRANSPARENCY_LIMIT = 7.0
MIN_EDGE_MATCH = 0.18


def normalize_cover_filename(value: str) -> str:
    name = Path(value).name
    name = re.sub(r"\.\.(?=[^.]+$)", ".", name)
    match = re.fullmatch(r"([A-Za-z]{2,8}\d{4})(\.[^.]+)", name)
    if match:
        name = f"{match.group(1).upper()}{match.group(2).lower()}"
    return name


def normalize_cover_relative_path(value: str) -> str:
    path = Path(value.replace("\\", "/"))
    parts = list(path.parts)
    if parts and parts[0] == "assets":
        parts = parts[3:] if len(parts) >= 3 else parts
    if not parts:
        return ""
    filename = normalize_cover_filename(parts[-1])
    if len(parts) > 1:
        parts[-1] = filename
        parts[-2] = parts[-2].upper()
    else:
        parts[-1] = filename
    return "/".join(parts)


def _border_pixels(rgb: np.ndarray) -> np.ndarray:
    return np.concatenate([rgb[0, :, :], rgb[-1, :, :], rgb[:, 0, :], rgb[:, -1, :]], axis=0)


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
    corners = np.array([distances[0, 0], distances[0, -1], distances[-1, 0], distances[-1, -1]])
    if edge_match < MIN_EDGE_MATCH or int(np.sum(corners <= BACKGROUND_LIMIT)) < 2:
        return None, "background is not confidently distinguishable from the cover"
    background_like = (distances <= BACKGROUND_LIMIT).astype(np.uint8) * 255
    padded = np.pad(background_like, 2, mode="constant", constant_values=255)
    exterior = Image.fromarray(padded, mode="L").copy()
    ImageDraw.floodfill(exterior, (1, 1), 128, thresh=0)
    exterior_mask = np.asarray(exterior, dtype=np.uint8)[2:-2, 2:-2] == 128
    if not np.any(exterior_mask):
        return None, "no connected outer background was detected"
    feather = np.clip(
        (distances - FULL_TRANSPARENCY_LIMIT) /
        (BACKGROUND_LIMIT - FULL_TRANSPARENCY_LIMIT) * 255.0, 0, 255
    ).astype(np.uint8)
    alpha[exterior_mask] = np.minimum(alpha[exterior_mask], feather[exterior_mask])
    result = Image.fromarray(np.dstack((pixels[:, :, :3], alpha)).astype(np.uint8), mode="RGBA")
    bbox = result.getchannel("A").getbbox()
    if bbox is None:
        return None, "background removal produced an empty image"
    margin = max(4, round(min(rgba.size) * 0.008))
    left, top = max(0, bbox[0] - margin), max(0, bbox[1] - margin)
    right, bottom = min(rgba.width, bbox[2] + margin), min(rgba.height, bbox[3] + margin)
    return result.crop((left, top, right, bottom)), "processed"


def process_folder(source: Path, output: Path, referenced_names: set[str] | None = None,
                   only_filename: str | None = None) -> int:
    output.mkdir(parents=True, exist_ok=True)
    sources = sorted(p for p in source.rglob("*") if p.is_file()
                     and p.suffix.lower() in SUPPORTED
                     and "processed" not in p.relative_to(source).parts
                     and not (p.suffix.lower() == ".png" and p.stem.lower().endswith(("__jpeg", "__jpg", "__webp", "__gif"))))
    available = {normalize_cover_relative_path(p.relative_to(source).as_posix()) for p in sources}
    if referenced_names is not None:
        for missing in sorted(referenced_names - available):
            print(f"MISSING {missing}: referenced by catalog but source file is absent")
    succeeded = 0
    for path in sources:
        relative = path.relative_to(source)
        normalized = normalize_cover_relative_path(relative.as_posix())
        if only_filename is not None and path.name.upper() != only_filename.upper():
            continue
        if referenced_names is not None and normalized not in referenced_names and normalize_cover_filename(path.name) not in referenced_names:
            continue
        try:
            with Image.open(path) as opened:
                frame = next(ImageSequence.Iterator(opened)).convert("RGBA")
                processed, status = remove_outer_background(frame)
            if processed is None:
                print(f"REVIEW {relative}: {status}")
                continue
            destination = output / relative.parent / f"{path.stem.upper()}__{path.suffix.lower().lstrip('.')}.png"
            destination.parent.mkdir(parents=True, exist_ok=True)
            processed.save(destination, format="PNG", optimize=True)
            with Image.open(destination) as check:
                if check.mode != "RGBA" or check.getchannel("A").getextrema()[0] >= 255:
                    destination.unlink(missing_ok=True)
                    print(f"REVIEW {relative}: transparent alpha channel was not produced")
                    continue
            succeeded += 1
            print(f"OK {relative} -> {destination.relative_to(output)}")
        except Exception as error:
            print(f"REVIEW {relative}: {error}")
    print(f"Processed {succeeded} cover(s); originals were not changed.")
    return succeeded


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--manifest", type=Path)
    parser.add_argument("--only", help="Process only this exact source filename")
    args = parser.parse_args()
    if not args.input.is_dir():
        raise SystemExit(f"Input folder does not exist: {args.input}")
    referenced = None
    if args.manifest is not None:
        data = json.loads(args.manifest.read_text(encoding="utf-8"))
        prefix = "assets/Attachments/COVER/"
        referenced = set()
        for record in data.get("records", []):
            value = record.get("coverImagePath")
            if isinstance(value, str) and value.startswith(prefix):
                referenced.add(normalize_cover_relative_path(value[len(prefix):]))
        print(f"Manifest references {len(referenced)} cover path(s).")
    print("Release validation: AR0161 is a required sample derivative.")
    process_folder(args.input, args.output, referenced, args.only)


if __name__ == "__main__":
    main()
