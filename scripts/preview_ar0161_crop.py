from collections import deque
from pathlib import Path

from PIL import Image, ImageFilter

src = Path("assets/Attachments/COVER/AR0161.jpeg")
original = Image.open(src).convert("RGB")
w, h = original.size
pixels = original.load()

# Candidate pixels are near-white and nearly neutral. Only components that
# connect to the canvas edge can be classified as outer background; white
# printing enclosed by the books therefore remains opaque.
candidate = bytearray(w * h)
for y in range(h):
    offset = y * w
    for x in range(w):
        r, g, b = pixels[x, y]
        if min(r, g, b) >= 170 and max(r, g, b) - min(r, g, b) <= 28:
            candidate[offset + x] = 1

# Flood-fill the exterior component with a standard-library queue. This avoids
# Pillow's ImageDraw API (which has no floodfill method).
exterior = bytearray(w * h)
queue = deque()

def seed(index):
    if candidate[index] and not exterior[index]:
        exterior[index] = 1
        queue.append(index)

for x in range(w):
    seed(x)
    seed((h - 1) * w + x)
for y in range(h):
    seed(y * w)
    seed(y * w + (w - 1))

while queue:
    i = queue.popleft()
    x = i % w
    if x > 0:
        seed(i - 1)
    if x + 1 < w:
        seed(i + 1)
    if i >= w:
        seed(i - w)
    if i + w < w * h:
        seed(i + w)

# Convert the exterior's brightness into partial alpha: pure white becomes
# transparent, while darker connected pixels (soft shadows) remain visible.
# All pixels not connected to the outside stay fully opaque.
alpha_bytes = bytearray([255]) * (w * h)
for i, is_exterior in enumerate(exterior):
    if is_exterior:
        x = i % w
        y = i // w
        r, g, b = pixels[x, y]
        luminance = (299 * r + 587 * g + 114 * b) // 1000
        alpha_bytes[i] = max(0, min(255, round((255 - luminance) * 255 / 85)))

alpha = Image.frombytes("L", (w, h), bytes(alpha_bytes))
# A subtle edge softening only; preserve the shape and fine details.
alpha = alpha.filter(ImageFilter.GaussianBlur(radius=0.35))
rgba = original.convert("RGBA")
rgba.putalpha(alpha)

bbox = alpha.point(lambda value: 255 if value > 3 else 0).getbbox()
if bbox is None:
    raise SystemExit("No foreground detected; source was not modified.")
pad_x = max(8, int(w * 0.006))
pad_y = max(8, int(h * 0.006))
x0, y0, x1, y1 = bbox
crop_box = (
    max(0, x0 - pad_x),
    max(0, y0 - pad_y),
    min(w, x1 + pad_x),
    min(h, y1 + pad_y),
)
out = rgba.crop(crop_box)
out.save("/tmp/ar0161-after.png", optimize=True)
original.save("/tmp/ar0161-before.jpg", quality=95, subsampling=0)

transparent_pixels = sum(1 for value in alpha.getdata() if value == 0)
report = (
    f"source={src}\noriginal={w}x{h}\n"
    f"foreground_bounds={bbox}\n"
    f"crop_box={crop_box}\noutput={out.width}x{out.height}\n"
    f"fully_transparent_pixels={transparent_pixels}\n"
    f"original_file_bytes={src.stat().st_size}\n"
    "Source repository file was not modified."
)
Path("/tmp/ar0161-crop-report.txt").write_text(report, encoding="utf-8")
print(report)

# Preview-only workflow: never write back to the repository source image.
