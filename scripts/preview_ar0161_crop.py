from PIL import Image
from pathlib import Path

src = Path("assets/Attachments/COVER/AR0161.jpeg")
im = Image.open(src).convert("RGB")
w, h = im.size
pixels = im.load()

# Detect the complete book stack and its soft shadow while ignoring small JPEG
# artifacts. Pillow alone is sufficient; no NumPy dependency is required.
row_hits = [0] * h
col_hits = [0] * w
for y in range(h):
    for x in range(w):
        r, g, b = pixels[x, y]
        if min(r, g, b) < 248:
            row_hits[y] += 1
            col_hits[x] += 1

row_threshold = max(4, int(w * 0.002))
col_threshold = max(4, int(h * 0.002))
rows = [i for i, count in enumerate(row_hits) if count >= row_threshold]
cols = [i for i, count in enumerate(col_hits) if count >= col_threshold]
if not rows or not cols:
    raise SystemExit("Could not safely detect cover bounds; no crop produced.")

x0, x1 = cols[0], cols[-1] + 1
y0, y1 = rows[0], rows[-1] + 1

# Retain a generous margin so book edges and soft shadows are not clipped.
mx = max(12, int(w * 0.018))
my = max(12, int(h * 0.018))
box = (
    max(0, x0 - mx),
    max(0, y0 - my),
    min(w, x1 + mx),
    min(h, y1 + my),
)

out = im.crop(box)
out.save("/tmp/ar0161-after.jpg", quality=95, subsampling=0)
im.save("/tmp/ar0161-before.jpg", quality=95, subsampling=0)
report = (
    f"source={src}\noriginal={w}x{h}\n"
    f"detected_bounds={(x0, y0, x1, y1)}\n"
    f"crop_box={box}\noutput={out.width}x{out.height}\n"
    f"original_file_bytes={src.stat().st_size}\n"
    "Source repository file was not modified."
)
Path("/tmp/ar0161-crop-report.txt").write_text(report, encoding="utf-8")
print(report)
