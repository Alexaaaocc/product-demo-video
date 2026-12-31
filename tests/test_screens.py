"""Offline geometry, input, preview and H.264 round-trip tests."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import screens


class ScreenTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        self.shot = dict(image="app view.png", focus=[.8,.25], title="Choose a color", seconds=1.5)
        self.cfg = dict(width=1280, fps=24, scenes=[self.shot])
        im = Image.new("RGB", (600, 360), "white")
        im.paste("#1867ed", (420, 10, 540, 160))
        im.save(self.base / self.shot["image"])

    def test_visible_focus_and_no_edge_overshoot(self):
        for size in ((1920,1080), (380,820), (1345,769)):
            for x in (0, .03, .5, .97, 1):
                for z in (1, 1.6, 3):
                    left, top, right, bottom = screens.crop_at(size, (x, 1-x), z)
                    self.assertTrue(0 <= left <= x*size[0] <= right <= size[0])
                    self.assertTrue(0 <= top <= (1-x)*size[1] <= bottom <= size[1])
                    self.assertAlmostEqual(right-left, size[0]/z)
                    self.assertAlmostEqual(bottom-top, size[1]/z)

    def test_palette_and_zoom(self):
        shot = screens.Shot(self.cfg, self.base, 0)
        self.assertEqual(shot.colors["surface"], "#ffffff")
        self.assertNotEqual(shot.colors["accent"], "#72c4ff")
        self.assertEqual(shot.draw(0).size, (1280,720))
        self.assertNotEqual(shot.draw(.65).crop((0,100,1280,640)).tobytes(),
                            shot.draw(0).crop((0,100,1280,640)).tobytes())

    def test_reject_bad_config(self):
        for bad in [dict(focus=[1.01,.3]), dict(seconds=float("nan")), dict(frame=-1),
                    dict(zoom=0), dict(title="a\nb"), dict(typo=True), dict(title=" ")]:
            with self.subTest(bad=bad), self.assertRaises(ValueError):
                screens.validate(dict(self.cfg, scenes=[{**self.shot, **bad}]))

    def test_missing_or_invalid_source(self):
        for bad in [dict(image="missing.jpg"), dict(frame=10), dict(title="Z"*200)]:
            with self.subTest(bad=bad), self.assertRaises((ValueError, OSError)):
                screens.Shot(dict(self.cfg, scenes=[{**self.shot, **bad}]), self.base, 0)

    def test_cli_init_preserves_config(self):
        path = self.base / "notes" / "shots.json"
        args = [sys.executable, ROOT / "scripts/screens.py", path, "--init", self.base / self.shot["image"]]
        subprocess.run(args, check=True, capture_output=True)
        saved = path.read_bytes()
        scene = json.loads(saved)["scenes"][0]
        self.assertEqual((path.parent / scene["image"]).resolve(), (self.base / self.shot["image"]).resolve())
        self.assertNotEqual(subprocess.run(args, capture_output=True).returncode, 0)
        self.assertEqual(saved, path.read_bytes())

    def test_preview(self):
        dest = self.base / "preview.png"
        screens.render(self.cfg, self.base, dest, True)
        with Image.open(dest) as im:
            self.assertEqual(im.size, (1440,270))

    def test_mp4_roundtrip_and_frame_mismatch(self):
        dest = self.base / "test.mp4"
        screens.render(self.cfg, self.base, dest, False)
        self.assertGreater(dest.stat().st_size, 1024)
        with self.assertRaisesRegex(ValueError, "36 of 37"):
            screens.verify(dest, (1280,720), 24, 37)

    def test_failed_verification_preserves_last_export(self):
        dest = self.base / "test.mp4"
        dest.write_bytes(b"previous")
        with patch.object(screens, "verify", side_effect=ValueError("failed check")):
            with self.assertRaisesRegex(ValueError, "failed check"):
                screens.render(self.cfg, self.base, dest, False)
        self.assertEqual(dest.read_bytes(), b"previous")

    def test_box_highlight_and_subtitle(self):
        rich = dict(self.shot, subtitle="Highlight target control", box=[.65, .05, .25, .35])
        cfg = dict(self.cfg, scenes=[rich])
        screens.validate(cfg)
        shot = screens.Shot(cfg, self.base, 0)
        plain = screens.Shot(self.cfg, self.base, 0)
        self.assertNotEqual(shot.draw(.5).tobytes(), plain.draw(.5).tobytes())
        for bad_box in ([.8, .1, .3, .2], [0, 0, 0, .2], [.1, .2, .3]):
            with self.subTest(bad_box=bad_box), self.assertRaises(ValueError):
                screens.validate(dict(self.cfg, scenes=[{**self.shot, "box": bad_box}]))

    def test_cjk_auto_font_preview(self):
        cjk = dict(self.shot, title="选择颜色", subtitle="自动匹配系统中文字体")
        cfg = dict(self.cfg, scenes=[cjk])
        dest = self.base / "cjk_preview.png"
        screens.render(cfg, self.base, dest, True)
        with Image.open(dest) as im:
            self.assertEqual(im.size, (1440, 270))


if __name__ == "__main__":
    unittest.main()
