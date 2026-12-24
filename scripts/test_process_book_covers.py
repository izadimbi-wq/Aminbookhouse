import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw

from process_book_covers import normalize_cover_filename, normalize_cover_relative_path, process_folder, remove_outer_background


class CoverProcessingTests(unittest.TestCase):
    def test_normalizes_duplicate_dot_manifest_paths(self):
        self.assertEqual(normalize_cover_filename('AR0002..jpeg'), 'AR0002.jpeg')
        self.assertEqual(normalize_cover_filename('ur0067..PNG'), 'UR0067.png')

    def test_normalizes_language_folder_paths(self):
        self.assertEqual(normalize_cover_relative_path("sq/sq0001..PNG"), "SQ/SQ0001.png")
        self.assertEqual(normalize_cover_relative_path("cover_1052.png"), "cover_1052.png")

    def test_process_folder_scans_language_folders_and_preserves_output_folder(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source"
            output = root / "processed"
            nested = source / "SQ"
            nested.mkdir(parents=True)
            image = Image.new("RGB", (120, 160), "white")
            ImageDraw.Draw(image).rectangle((25, 15, 95, 145), fill=(30, 60, 90))
            image.save(nested / "SQ0001.jpeg")

            count = process_folder(source, output, {"SQ/SQ0001.jpeg"})

            self.assertEqual(count, 1)
            self.assertTrue((output / "SQ" / "SQ0001__jpeg.png").is_file())
            self.assertTrue((nested / "SQ0001.jpeg").is_file())

    def test_removes_only_border_connected_background(self):
        image = Image.new("RGB", (240, 320), "white")
        draw = ImageDraw.Draw(image)

        # A dark cover frame encloses a white page area. The inner white area
        # must remain opaque even though it matches the outer background.
        draw.rectangle((48, 24, 192, 296), fill=(35, 62, 88))
        draw.rectangle((66, 42, 174, 278), fill="white")
        draw.rectangle((66, 42, 174, 278), outline=(20, 30, 40), width=3)

        result, status = remove_outer_background(image)
        self.assertIsNotNone(result, status)
        assert result is not None

        alpha = result.getchannel("A")
        self.assertEqual(alpha.getpixel((0, 0)), 0)
        self.assertEqual(alpha.getpixel((result.width // 2, result.height // 2)), 255)
        self.assertEqual(alpha.getpixel((20, 20)), 255)

    def test_uncertain_background_is_not_modified(self):
        image = Image.new("RGB", (160, 180))
        pixels = image.load()
        for y in range(image.height):
            for x in range(image.width):
                pixels[x, y] = (
                    (x * 3) % 255,
                    (y * 5) % 255,
                    ((x + y) * 7) % 255,
                )

        result, status = remove_outer_background(image)
        self.assertIsNone(result)
        self.assertIn("not confidently", status)

    def test_process_folder_keeps_originals_and_only_writes_referenced_covers(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            source = root / "source"
            output = root / "processed"
            source.mkdir()

            for name in ("cover.jpeg", "unused.jpeg"):
                image = Image.new("RGB", (120, 160), "white")
                ImageDraw.Draw(image).rectangle((25, 15, 95, 145), fill=(30, 60, 90))
                image.save(source / name)

            original_bytes = (source / "cover.jpeg").read_bytes()
            count = process_folder(source, output, {"cover.jpeg"})

            self.assertEqual(count, 1)
            self.assertTrue((output / "COVER__jpeg.png").is_file())
            self.assertFalse((output / "unused.jpeg").exists())
            self.assertEqual((source / "cover.jpeg").read_bytes(), original_bytes)


if __name__ == "__main__":
    unittest.main()
