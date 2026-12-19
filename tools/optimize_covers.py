#!/usr/bin/env python3
"""Losslessly preserve source files; re-encode only the selected JPEG covers."""

from pathlib import Path
import subprocess
import tempfile
import os

from PIL import Image

REPOSITORY = Path(__file__).resolve().parents[1]
COVER_DIR = REPOSITORY / "assets" / "Attachments" / "COVER"
SOURCE_COMMITS = [
    "9c5a346f460d96eba4d0b99144b10d47966ba8aa",
    "f59d22312631d741e0f469ae7984257f2e39e9c0",
    "00bee821482d3b5947bb241b6403400d9e28a112",
    "a69408cb7d100de0a99fecda556031056e29f394",
    "71f86d9ddbf3ffb1f7e3beae878ea9392aa00ffc",
    "00b6bd63b3095da2caf2e466b085170a947a070f",
]
COVER_PREFIX = "assets/Attachments/COVER/"
JPEG_SUFFIXES = {".jpg", ".jpeg"}
QUALITY = 84


def changed_cover_paths():
    paths = set()
    for commit in SOURCE_COMMITS:
        result = subprocess.run(
            ["git", "diff-tree", "--root", "--no-commit-id", "--name-only", "-r", commit],
            cwd=REPOSITORY,
            check=True,
            capture_output=True,
            text=True,
        )
        for line in result.stdout.splitlines():
            if line.startswith(COVER_PREFIX):
                relative = Path(line)
                if relative.suffix.lower() in JPEG_SUFFIXES:
                    paths.add(relative)
    return sorted(paths)


def optimize(path: Path):
    original_size = path.stat().st_size
    with Image.open(path) as source:
        if source.format != "JPEG" or source.mode not in {"RGB", "L", "CMYK"}:
            return None
        source.load()
        original_dimensions = source.size
        exif = source.info.get("exif")
        icc_profile = source.info.get("icc_profile")
        save_kwargs = {
            "format": "JPEG",
            "quality": QUALITY,
            "optimize": True,
            "progressive": True,
        }
        if exif:
            save_kwargs["exif"] = exif
        if icc_profile:
            save_kwargs["icc_profile"] = icc_profile

        fd, temp_name = tempfile.mkstemp(
            prefix=path.stem + "_optimized_", suffix=path.suffix, dir=path.parent
        )
        os.close(fd)
        temp_path = Path(temp_name)
        try:
            source.save(temp_path, **save_kwargs)
            with Image.open(temp_path) as check:
                check.verify()
            with Image.open(temp_path) as check:
                if check.size != original_dimensions or check.format != "JPEG":
                    raise RuntimeError(f"Validation failed for {path}")
            optimized_size = temp_path.stat().st_size
            if optimized_size >= original_size:
                return (original_size, original_size, False)
            os.replace(temp_path, path)
            return (original_size, optimized_size, True)
        finally:
            if temp_path.exists():
                temp_path.unlink()


def main():
    selected = changed_cover_paths()
    if not selected:
        raise SystemExit("No matching JPEG cover files found in the specified source commits.")

    changed = []
    before_total = 0
    after_total = 0
    for relative in selected:
        path = REPOSITORY / relative
        if not path.is_file():
            continue
        result = optimize(path)
        if result is None:
            continue
        before, after, was_changed = result
        before_total += before
        after_total += after
        if was_changed:
            changed.append((relative.as_posix(), before, after))

    print(f"Selected JPEG covers found: {len(selected)}")
    print(f"JPEG files evaluated: {sum(1 for p in selected if (REPOSITORY / p).is_file())}")
    print(f"JPEG files reduced: {len(changed)}")
    print(f"Total before: {before_total:,} bytes")
    print(f"Total after:  {after_total:,} bytes")
    if before_total:
        saved = before_total - after_total
        print(f"Saved: {saved:,} bytes ({saved / before_total * 100:.1f}%)")
    for name, before, after in changed:
        print(f"{name}: {before:,} -> {after:,} bytes")


if __name__ == "__main__":
    main()
