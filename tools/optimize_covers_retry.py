#!/usr/bin/env python3
"""Safely reduce oversized catalog covers without changing paths or dimensions."""
from pathlib import Path
import os
import tempfile
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
COVER_DIR = ROOT / "assets" / "Attachments" / "COVER"
LIMIT = 100 * 1024
JPEG_EXTENSIONS = {".jpg", ".jpeg"}
PNG_EXTENSIONS = {".png"}

def save_checked(path, image, options, expected_size, expected_format):
    fd, name = tempfile.mkstemp(prefix=path.stem + "_", suffix=path.suffix, dir=path.parent)
    os.close(fd)
    candidate = Path(name)
    try:
        image.save(candidate, **options)
        with Image.open(candidate) as check:
            check.load()
            if check.size != expected_size or check.format != expected_format:
                raise RuntimeError("format/dimension validation failed")
        return candidate
    except Exception:
        candidate.unlink(missing_ok=True)
        raise

def optimize_jpeg(path):
    original_size = path.stat().st_size
    with Image.open(path) as source:
        if source.format != "JPEG":
            return False, original_size, original_size
        source.load()
        dimensions = source.size
        image = source.convert("RGB")
        metadata = {}
        for key in ("exif", "icc_profile", "dpi"):
            if key in source.info:
                metadata[key] = source.info[key]
        best = None
        for quality in (90, 86, 82, 78, 74, 70):
            candidate = save_checked(path, image,
                dict(format="JPEG", quality=quality, optimize=True, progressive=True, **metadata),
                dimensions, "JPEG")
            if best is None or candidate.stat().st_size < best.stat().st_size:
                if best:
                    best.unlink(missing_ok=True)
                best = candidate
            else:
                candidate.unlink(missing_ok=True)
            if best.stat().st_size <= LIMIT:
                break
        if best is None or best.stat().st_size >= original_size:
            if best:
                best.unlink(missing_ok=True)
            return False, original_size, original_size
        new_size = best.stat().st_size
        os.replace(best, path)
        return True, original_size, new_size

def optimize_png(path):
    original_size = path.stat().st_size
    with Image.open(path) as source:
        if source.format != "PNG":
            return False, original_size, original_size
        source.load()
        dimensions = source.size
        has_alpha = "A" in source.getbands() or "transparency" in source.info
        if has_alpha:
            rgba = source.convert("RGBA")
            alpha = rgba.getchannel("A")
            rgb = rgba.convert("RGB")
            # Reduce color palette only; restore the original alpha plane exactly.
            quantized = rgb.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
            quantized.putalpha(alpha)
            image = quantized
        else:
            rgb = source.convert("RGB")
            image = rgb.quantize(colors=256, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        candidate = save_checked(path, image,
            dict(format="PNG", optimize=True, compress_level=9), dimensions, "PNG")
        with Image.open(candidate) as check:
            check.load()
            if has_alpha:
                new_alpha = check.convert("RGBA").getchannel("A")
                if new_alpha.tobytes() != source.convert("RGBA").getchannel("A").tobytes():
                    candidate.unlink(missing_ok=True)
                    raise RuntimeError("alpha/transparency values changed")
        new_size = candidate.stat().st_size
        if new_size >= original_size:
            candidate.unlink(missing_ok=True)
            return False, original_size, original_size
        os.replace(candidate, path)
        return True, original_size, new_size

def main():
    if not COVER_DIR.is_dir():
        raise SystemExit(f"Cover directory missing: {COVER_DIR}")
    files = [p for p in COVER_DIR.iterdir() if p.is_file()]
    candidates = sorted(p for p in files if p.stat().st_size > LIMIT and p.suffix.lower() in JPEG_EXTENSIONS | PNG_EXTENSIONS)
    changed = []
    failed = []
    print(f"Cover files scanned: {len(files)}")
    print(f"Images over 100 KiB: {len(candidates)}")
    for path in candidates:
        try:
            did_change, before, after = optimize_jpeg(path) if path.suffix.lower() in JPEG_EXTENSIONS else optimize_png(path)
            if did_change:
                changed.append((path.name, before, after))
                print(f"REDUCED {path.name}: {before:,} -> {after:,} bytes")
            else:
                print(f"UNCHANGED {path.name}: {before:,} bytes (no safe reduction)")
        except Exception as error:
            failed.append((path.name, str(error)))
            print(f"ERROR {path.name}: {error}")
    saved = sum(a-b for _, a, b in changed)
    print(f"Reduced: {len(changed)}; errors: {len(failed)}; saved: {saved:,} bytes ({saved/1048576:.2f} MiB)")
    if failed:
        raise SystemExit(1)

if __name__ == "__main__":
    main()
