import unittest

from PIL import Image, ImageDraw

from process_book_covers import remove_outer_background


class CoverProcessingTests(unittest.TestCase):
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


if __name__ == "__main__":
    unittest.main()
