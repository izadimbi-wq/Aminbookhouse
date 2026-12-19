#!/usr/bin/env python3
"""Optimize every oversized cover in assets/Attachments/COVER."""

from pathlib import Path
import os
import tempfile

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
COVER_DIR = ROOT / "assets" / "Attachments" / "COVER"
LIMIT = 110 * 1024
JPEG_EXTENSIONS = {".jpg", ".jpeg"}
PNG_EXTENSIONS = {".png"}


def save_temp(path, image, kwargs):
    fd, name = tempfile.mkstemp(prefix=path.stem + "_", suffix=path.suffix, dir=path.parent)
    os.close(fd)
    temp = Path(name)
    try:
        image.save(temp, **kwargs)
        with Image.open(temp) as check:
            check.verify()
        return temp
    except Exception:
        temp.unlink(missing_ok=True)
        raise


def optimize_jpeg(path):
    original = path.stat().st_size
    with Image.open(path) as image:
        if image.format != "JPEG":
            return None
        image.load()
        dimensions = image.size
        kwargs = {}
        if image.info.get("exif"):
            kwargs["exif"] = image.info["exif"]
        if image.info.get("icc_profile"):
            kwargs["icc_profile"] = image.info["icc_profile"]
        if image.info.get("dpi"):
            kwargs["dpi"] = image.info["dpi"]

        best = None
        for quality in (86, 82, 78, 74):
            options = dict(kwargs, format="JPEG", quality=quality, optimize=True, progressive=True)
            candidate = save_temp(path, image, options)
            if best is None or candidate.stat().st_size < best.stat().st_size:
                if best:
                    best.unlink(missing_ok=True)
                best = candidate
            else:
                candidate.unlink(missing_ok=True)
            if best.stat().st_size <= LIMIT:
                break

        if best is None or best.stat().st_size >= original:
            if best:
                best.unlink(missing_ok=True)
            return (original, original, False, dimensions)
        with Image.open(best) as check:
            if check.size != dimensions or check.format != "JPEG":
                best.unlink(missing_ok=True)
                raise RuntimeError(f"JPEG validation failed: {path}")
        reduced = best.stat().st_size
        os.replace(best, path)
        return (original, reduced, True, dimensions)


def optimize_png(path):
    original = path.stat().st_size
    with Image.open(path) as image:
        if image.format != "PNG":
            return None
        image.load()
        dimensions = image.size
        # Re-encode losslessly; keep the image mode, alpha channel, ICC and DPI.
        kwargs = {"format": "PNG", "optimize": True, "compress_level": 9}
        for key in ("icc_profile", "dpi", "transparency", "exif"):
            if key in image.info:
                kwargs[key] = image.info[key]
        candidate = save_temp(path, image, kwargs)
        with Image.open(candidate) as check:
            if check.size != dimensions or check.format != "PNG":
                candidate.unlink(missing_ok=True)
                raise RuntimeError(f"PNG validation failed: {path}")
            if "A" in image.getbands() and "A" not in check.getbands():
                candidate.unlink(missing_ok=True)
                raise RuntimeError(f"PNG alpha channel lost: {path}")
        reduced = candidate.stat().st_size
        if reduced >= original:
            candidate.unlink(missing_ok=True)
            return (original, original, False, dimensions)
        os.replace(candidate, path)
        return (original, reduced, True, dimensions)


def main():
    if not COVER_DIR.is_dir():
        raise SystemExit(f"Cover directory not found: {COVER_DIR}")

    candidates = sorted(
        p for p in COVER_DIR.iterdir()
        if p.is_file() and p.stat().st_size > LIMIT
        and p.suffix.lower() in JPEG_EXTENSIONS | PNG_EXTENSIONS
    )
    print(f"Cover files scanned: {sum(1 for p in COVER_DIR.iterdir() if p.is_file())}")
    print(f"Images larger than 110 KiB: {len(candidates)}")

    changed = []
    unchanged = []
    failed = []
    for path in candidates:
        try:
            result = optimize_jpeg(path) if path.suffix.lower() in JPEG_EXTENSIONS else optimize_png(path)
            if result is None:
                unchanged.append((path.name, "unsupported image encoding"))
                continue
            before, after, did_change, dimensions = result
            if did_change:
                changed.append((path.name, before, after, dimensions))
            else:
                unchanged.append((path.name, f"{before:,} bytes (lossless/safe optimization gave no reduction)"))
        except Exception as error:
            failed.append((path.name, str(error)))
    
    saved = sum(before - after for _, before, after, _ in changed)
    print(f"Successfully reduced: {len(changed)}")
    print(f"Not reduced: {len(unchanged)}")
    print(f"Errors: {len(failed)}")
    print(f"Total saved: {saved:,} bytes ({saved / 1024 / 1024:.2f} MiB)")
    for name, before, after, dimensions in changed:
        print(f"REDUCED {name} {dimensions[0]}x{dimensions[1]}: {before:,} -> {after:,} bytes")
    for name, reason in unchanged:
        print(f"UNCHANGED {name}: {reason}")
    for name, reason in failed:
        print(f"ERROR {name}: {reason}")
    if failed:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
