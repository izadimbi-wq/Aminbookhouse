from PIL import Image
from pathlib import Path
import numpy as np

src = Path("assets/Attachments/COVER/AR0161.jpeg")
im = Image.open(src).convert("RGB")
a = np.asarray(im)
h, w = a.shape[:2]

# Locate the actual object/shadow while ignoring JPEG noise on the white canvas.
# Require a meaningful run of pixels per row/column so isolated compression specks
# cannot pull the crop out to the image boundary.
gray = a.min(axis=2)
mask = gray < 248
row_hits = mask.sum(axis=1)
col_hits = mask.sum(axis=0)
rows = np.where(row_hits >= max(4, int(w * 0.002)))[0]
cols = np.where(col_hits >= max(4, int(h * 0.002)))[0]
if not len(rows) or not len(cols):
    raise SystemExit("Could not safely detect cover bounds; no crop produced.")

x0, x1 = int(cols[0]), int(cols[-1] + 1)
y0, y1 = int(rows[0]), int(rows[-1] + 1)
# Preserve a generous safety margin around the full stack and its soft shadow.
mx = max(12, int(w * 0.018))
my = max(12, int(h * 0.018))
box = (max(0, x0-mx), max(0, y0-my), min(w, x1+mx), min(h, y1+my))
out = im.crop(box)
out.save("/tmp/ar0161-after.jpg", quality=95, subsampling=0)
im.save("/tmp/ar0161-before.jpg", quality=95, subsampling=0)
report = (
    f"source={src}\noriginal={w}x{h}\n"
    f"detected_bounds={(x0,y0,x1,y1)}\n"
    f"crop_box={box}\noutput={out.width}x{out.height}\n"
    f"original_file_bytes={src.stat().st_size}\n"
    "Source repository file was not modified."
)
Path("/tmp/ar0161-crop-report.txt").write_text(report, encoding="utf-8")
print(report)
