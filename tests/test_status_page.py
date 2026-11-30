import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

import status_page  # noqa: E402


class RenderTests(unittest.TestCase):
    def test_version_appears(self):
        self.assertIn("1.2.3", status_page.render("1.2.3", "dev"))

    def test_token_left_in_place_by_default(self):
        self.assertIn(status_page.ENV_TOKEN, status_page.render("1.0.0"))

    def test_html_is_escaped(self):
        page = status_page.render("<script>", "dev")
        self.assertNotIn("<script>", page)
        self.assertIn("&lt;script&gt;", page)

    def test_version_required(self):
        with self.assertRaises(ValueError):
            status_page.render("")


class BadgeTests(unittest.TestCase):
    def test_known_environments(self):
        self.assertEqual(status_page.badge_colour("prod"), "#cf222e")
        self.assertEqual(status_page.badge_colour(" QA "), "#bf8700")

    def test_unknown_environment_is_grey(self):
        self.assertEqual(status_page.badge_colour("sandbox"), status_page.DEFAULT_COLOUR)


class CliTests(unittest.TestCase):
    def test_main_writes_site(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(status_page.main(["--version", "9.9.9", "--out", tmp]), 0)
            self.assertTrue((Path(tmp) / "index.html").exists())
            self.assertTrue((Path(tmp) / "build-info.json").exists())


if __name__ == "__main__":
    unittest.main()
