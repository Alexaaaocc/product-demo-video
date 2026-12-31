"""Offline re-editing tests. No site access, browser, or Swift required."""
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
from motion import motion, pointer
from recording import import_recording


class RetakeTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        for name, color in [("a.png","navy"), ("b.png","orange")]:
            Image.new("RGB",(640,360),color).save(self.base/name)
        self.scene = dict(image="a.png", after="b.png", title="Click", seconds=1.5,
                          start=[.1,.85], focus=[.7,.25], click=.48)
        self.cfg = dict(width=1280, fps=24, scenes=[self.scene], click_sound=True)

    def test_motion_lands_before_click(self):
        for t in (.2, .48, .8):
            self.scene["click"] = t
            self.assertEqual(motion(self.scene, t)[0], (.7,.25))
            self.assertEqual(motion(self.scene, 1)[1], 0)
        for i in range(101):
            self.assertTrue(all(0 <= x <= 1 for x in pointer([0,1],[1,0],i/100)))

    def test_retime_without_recapture(self):
        shot = screens.Shot(self.cfg,self.base,0)
        before = shot.draw(.5).getpixel((640,360))
        self.scene["click"] = .72
        later = screens.Shot(self.cfg,self.base,0)
        self.assertNotEqual(before, later.draw(.5).getpixel((640,360)))
        self.assertEqual(before, later.draw(.75).getpixel((640,360)))

    def test_invalid_timeline(self):
        for change in (dict(click=.95), dict(start=[0]), dict(start=[-1,1]),
                       dict(clip="a.mp4"), dict(after=""), {"in":1}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                screens.validate(dict(self.cfg,scenes=[{**self.scene,**change}]))

    def test_wrong_viewport(self):
        Image.new("RGB",(300,300)).save(self.base/"b.png")
        with self.assertRaisesRegex(ValueError, "viewport"):
            screens.Shot(self.cfg,self.base,0)

    def test_font_fallback(self):
        self.scene["title"]="点击"
        with patch.object(screens,"system_font",side_effect=ValueError("missing font")) as fallback:
            with self.assertRaisesRegex(ValueError,"missing font"):
                screens.Shot(self.cfg,self.base,0)
            fallback.assert_called_once()

    def test_clip_and_still(self):
        src = self.base/"source.mp4"
        screens.render(self.cfg,self.base,src,False)
        root = self.base/"cuts"
        import_recording(src,root,["0.1","0.2:1.2"])
        cfg = json.loads((root/"shots.json").read_text())
        screens.validate(cfg)
        self.assertTrue((root/"still-01.png").is_file())
        self.assertEqual(cfg["scenes"][1]["seconds"],1)
        cfg.update(width=1280, fps=24)
        frames=list(screens.Shot(cfg,root,1).frames_rgb())
        self.assertEqual(len(frames),24)
        self.assertNotEqual(frames[0].getpixel((640,360)),frames[-1].getpixel((640,360)))
        with self.assertRaises(ValueError):
            import_recording(src,root,[".3"])
        with self.assertRaises((ValueError,RuntimeError,OSError)):
            import_recording(src,self.base/"bad",["1.1:3.0"])
        self.assertFalse((self.base/"bad").exists())

    def test_single_shot_export(self):
        path=self.base/"list.json"
        path.write_text(json.dumps({**self.cfg,"scenes":[dict(self.scene,image="absent.jpg"),self.scene]}))
        args=[sys.executable,ROOT/"scripts/screens.py",path,"--scene","2","--preview"]
        subprocess.run(args,cwd=self.base,check=True,capture_output=True)
        self.assertTrue((self.base/"output/list-scene-02.png").exists())
        self.assertEqual(subprocess.run(args[:-2]+["0","--preview"],cwd=self.base,capture_output=True).returncode,2)
