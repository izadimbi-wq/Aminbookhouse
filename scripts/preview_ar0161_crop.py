from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path

src = Path("assets/Attachments/COVER/AR0161.jpeg")
original = Image.open(src).convert("RGB")
w, h = original.size

# Mark only near-white, low-chroma pixels as possible background. Flood-fill
# from the canvas edges so white areas inside the books remain untouched.
candidate = bytearray(w * h)
px = original.load()
for y in range(h):
    row = y * w
    for x in range(w):
        r, g, b = px[x, y]
        if min(r, g, b) >= 224 and max(r, g, b) - min(r, g, b) <= 22:
            candidate[row + x] = 255

mask = Image.frombytes("L", (w, h), bytes(candidate))
draw = ImageDraw.Draw(mask)
# A single flood fill marks the connected exterior background. Check all edge
# pixels because the source may have slight JPEG variation along its borders.
for x in range(w):
    if mask.getpixel((x, 0)) == 255:
        draw.floodfill(mask, (x, 0), 0, thresh=0)
    if mask.getpixel((x, h - 1)) == 255:
        draw.floodfill(mask, (x, h - 1), 0, thresh=0)
for y in range(h):
    if mask.getpixel((0, y)) == 255:
        draw.floodfill(mask, (0, y), 0, thresh=0)
    if mask.getpixel((w - 1, y)) == 255:
        draw.floodfill(mask, (w - 1, y), 0, thresh=0)

# The remaining pixels are the books and their darker soft shadows. A very
# small blur smooths anti-aliased edges without erasing fine book details.
alpha = mask.filter(ImageFilter.GaussianBlur(radius=0.8))
rgba = original.convert("RGBA")
rgba.putalpha(alpha)

# Tight crop around all visible content, retaining the natural shadow.
bbox = alpha.point(lambda value: 255 if value > 5 else 0).getbbox()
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
    f"source={src}\\noriginal={w}x{h}\\n"
    f"foreground_bounds={bbox}\\n"
    f"crop_box={crop_box}\\noutput={out.width}x{out.height}\\n"
    f"fully_transparent_pixels={transparent_pixels}\\n"
    f"original_file_bytes={src.stat().st_size}\\n"
    "Source repository file was not modified."
)
Path("/tmp/ar0161-crop-report.txt").write_text(report, encoding="utf-8")
print(report)

# Preview-only workflow: never write back to the repository source image.
