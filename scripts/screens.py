# /// script
# requires-python = ">=3.10"
# dependencies = ["Pillow>=10.1,<14", "imageio-ffmpeg>=0.6,<1"]
# ///
"""Render a local walkthrough with optional click sounds. Python 3.10+, Pillow and imageio-ffmpeg."""
import argparse
from motion import add_clicks, clip_frames, draw_pointer, ease, motion, system_font
import json
import math
import os
from pathlib import Path
import re
import subprocess
import tempfile

from PIL import Image, ImageDraw, ImageFont, ImageOps, ImageFilter


def number(value, lo, hi, label):
    if type(value) not in (int, float) or not lo <= value <= hi:
        raise ValueError(f"{label} must be between {lo} and {hi}")
    return value


def validate(cfg):
    if not isinstance(cfg, dict) or set(cfg) - {"width", "fps", "scenes", "font", "accent", "click_sound"}:
        raise ValueError("Expected width, fps, scenes and optional font or accent")
    for k, choices in (("width", (1280, 1920)), ("fps", (24, 30, 60))):
        if type(cfg.get(k)) is not int or cfg[k] not in choices:
            raise ValueError(f"{k} must be one of {choices}")
    if type(cfg.get("click_sound", False)) is not bool:
        raise ValueError("click_sound must be boolean")
    if "font" in cfg and not isinstance(cfg["font"], str):
        raise ValueError("Expected a font file path")
    if "accent" in cfg and not re.fullmatch(r"#[0-9a-fA-F]{6}", str(cfg["accent"])):
        raise ValueError("Expected #RRGGBB accent")
    scenes = cfg.get("scenes")
    if not isinstance(scenes, list) or not 1 <= len(scenes) <= 60:
        raise ValueError("Expected 1–60 scenes")
    for i, s in enumerate(scenes, 1):
        if not isinstance(s, dict) or set(s) - {"image", "title", "subtitle", "focus", "box", "zoom", "seconds", "frame", "click", "start", "after", "clip", "in"}:
            raise ValueError(f"Scene {i}: unknown field or invalid object")
        if ("clip" in s) == ("image" in s):
            raise ValueError(f"Scene {i}: supply one image or clip")
        if "clip" in s:
            number(s.get("in", 0), 0, 86400, "clip start")
            if set(s) & {"click", "start", "frame", "after"}:
                raise ValueError("Clips preserve recorded motion. Use a still for a synthetic click.")
        elif "in" in s:
            raise ValueError("in requires clip")
        if "click" in s:
            number(s["click"], .2, .8, "click fraction")
        elif "start" in s or "after" in s:
            raise ValueError("start and after require click")
        if "start" in s:
            if not isinstance(s["start"], list) or len(s["start"]) != 2:
                raise ValueError("Expected start [x,y]")
            for v in s["start"]:
                number(v, 0, 1, "start")
        for k in ["title"] + [k for k in ("subtitle", "image", "after", "clip") if k in s]:
            if not isinstance(s.get(k), str) or not s[k].strip() or any(c in s[k] for c in "\r\n\0"):
                raise ValueError(f"Scene {i}: expected nonempty single-line {k}")
        if "box" in s:
            b = s["box"]
            if not isinstance(b, list) or len(b) != 4:
                raise ValueError(f"Scene {i}: expected box [x,y,w,h]")
            bx, by, bw, bh = (number(v, 0, 1, f"Scene {i} box") for v in b)
            if bw <= 0 or bh <= 0 or bx + bw > 1.0001 or by + bh > 1.0001:
                raise ValueError(f"Scene {i}: box must lie inside [0,1]")
        if type(s.get("frame", 0)) is not int or s.get("frame", 0) < 0:
            raise ValueError(f"Scene {i}: invalid frame")
        focus = s.get("focus")
        if not isinstance(focus, list) or len(focus) != 2:
            raise ValueError(f"Scene {i}: expected focus [x,y]")
        for v in focus:
            number(v, 0, 1, f"Scene {i} focus")
        number(s.get("zoom", 1.35), 1, 3, f"Scene {i} zoom")
        number(s.get("seconds", 2.5), .25 if "clip" in s else 1.5, 30, f"Scene {i} seconds")


def read_screen(base, scene):
    path = (base / scene["image"]).resolve()
    with Image.open(path, formats=["JPEG", "PNG", "WEBP", "GIF"]) as im:
        try:
            im.seek(scene.get("frame", 0))
        except EOFError as exc:
            raise ValueError(f"Missing frame for {path.name}") from exc
        oriented = ImageOps.exif_transpose(im).convert("RGBA")
        canvas = Image.new("RGB", oriented.size, "#ffffff")
        canvas.paste(oriented, mask=oriented.getchannel("A"))
        return canvas


def palette(im):
    """Prefer a recurring chromatic color over an isolated bright pixel."""
    thumb = im.resize((96, 64)).quantize(12).convert("RGB")
    colors = sorted(thumb.getcolors(), reverse=True)
    key = lambda pair: math.sqrt(pair[0]) * (max(pair[1]) - min(pair[1]))
    accent = max(colors, key=key)[1]
    if max(accent) - min(accent) < 22:
        accent = (114, 196, 255)
    return {"surface": "#%02x%02x%02x" % colors[0][1], "accent": "#%02x%02x%02x" % accent}


def crop_at(size, focus, zoom):
    # Keep the viewport inside the screenshot even at the outermost pixel.
    origin = [min(max(0, d * (p - 0.5 / zoom)), d - d / zoom) for d, p in zip(size, focus)]
    return tuple(origin + [min(d, o + d / zoom) for d, o in zip(size, origin)])


class Shot:
    def __init__(self, cfg, base, index):
        self.scene = cfg["scenes"][index]
        self.video = (base / self.scene["clip"]).resolve() if "clip" in self.scene else None
        self.fps = cfg["fps"]
        self.offset = self.scene.get("in", 0)
        self.im = (next(clip_frames(self.video, self.offset, self.fps, 1))
                   if self.video else read_screen(base, self.scene))
        self.after = None
        if "after" in self.scene:
            self.after = read_screen(base, {"image": self.scene["after"]})
            if self.after.size != self.im.size:
                raise ValueError("Capture before and after images at the same viewport size")
        self.colors = palette(self.im)
        self.frames = round(cfg["fps"] * self.scene.get("seconds", 2.5))
        w = cfg["width"]
        h = w * 9 // 16
        self.width = w
        # The title and progress remain outside the moving screen.
        factor = min(w * .91 / self.im.width, h * .80 / self.im.height)
        a, b = (round(factor * d) for d in self.im.size)
        if min(a, b) < 32:
            raise ValueError("Crop extreme aspect ratios into separate screenshots")
        self.size = a, b
        self.xy = (w - a) // 2, round(h * .135) + (round(h * .8) - b) // 2
        self.mask = Image.new("L", self.size)
        ImageDraw.Draw(self.mask).rounded_rectangle((0, 0, a - 1, b - 1), w // 85, fill=255)
        accent = cfg.get("accent", self.colors["accent"])
        rgb = Image.new("RGB", (1, 1), accent).getpixel((0, 0))
        self.tint = tuple(round(.62 * v + .38 * 255) for v in rgb)
        glow = Image.new("RGB", (160, 90), (12, 15, 23))
        ImageDraw.Draw(glow).ellipse((15, 0, 190, 105), tuple(16 + int(c * .35) for c in rgb))
        self.base = glow.filter(ImageFilter.GaussianBlur(28)).resize((w, h))
        label = self.scene["title"].strip()
        sub = self.scene.get("subtitle", "").strip()
        path = str(base / cfg["font"]) if cfg.get("font") else None
        if not path and (not label.isascii() or (sub and not sub.isascii())):
            path = system_font()
        self.font_path = path
        def font(px):
            if path:
                return ImageFont.truetype(path, px)
            return ImageFont.load_default(size=px)
        d = ImageDraw.Draw(self.base)
        n = len(cfg["scenes"])
        self.left, self.right = round(.067 * w), round(.933 * w)
        title_font = font(round(.030 * w if sub else .032 * w))
        bounds = d.textbbox((0, 0), label, font=title_font)
        if bounds[2] - bounds[0] > w * .70 or bounds[3] - bounds[1] > h * .09:
            raise ValueError(f"Scene {index+1}: shorten the title")
        title_y = .052 * h if sub else .068 * h
        d.text((self.left, title_y), label, font=title_font, fill="white", anchor="lm")
        if sub:
            sub_font = font(round(.017 * w))
            sb = d.textbbox((0, 0), sub, font=sub_font)
            if sb[2] - sb[0] > w * .76:
                raise ValueError(f"Scene {index+1}: shorten the subtitle")
            d.text((self.left, .095 * h), sub, font=sub_font, fill=(210, 218, 232), anchor="lm")
        d.text((self.right, .068*h), f"{index+1:02d}  /  {n:02d}",
               font=font(round(.018*w)), fill=self.tint, anchor="rm")
        self.index, self.count = index, n

    def frames_rgb(self):
        images = (clip_frames(self.video, self.offset, self.fps, self.frames)
                  if self.video else (None for _ in range(self.frames)))
        for i, image in enumerate(images):
            yield self.draw(i/(self.frames-1), image)

    def draw(self, t, source=None):
        # Move in, hold the detail, then return to full framing.
        (fx, fy), p = motion(self.scene, t)
        click = self.scene.get("click")
        age = (t - (click or 0)) * (self.frames - 1) / self.fps
        z = 1 + (self.scene.get("zoom", 1.35) - 1) * p
        box = crop_at(self.im.size, (fx, fy), z)
        frame = self.base.copy()
        image = source if source is not None else self.im
        if self.after and age >= 0:
            image = self.after
        frame.paste(image.resize(self.size, Image.Resampling.BICUBIC, box=box), self.xy, self.mask)
        d = ImageDraw.Draw(frame, "RGBA")
        cx = self.xy[0] + (fx * self.im.width - box[0]) * self.size[0] / (box[2] - box[0])
        cy = self.xy[1] + (fy * self.im.height - box[1]) * self.size[1] / (box[3] - box[1])
        if "box" in self.scene:
            bx, by, bw, bh = self.scene["box"]
            x0 = self.xy[0] + (bx * self.im.width - box[0]) * self.size[0] / (box[2] - box[0])
            y0 = self.xy[1] + (by * self.im.height - box[1]) * self.size[1] / (box[3] - box[1])
            x1 = self.xy[0] + ((bx + bw) * self.im.width - box[0]) * self.size[0] / (box[2] - box[0])
            y1 = self.xy[1] + ((by + bh) * self.im.height - box[1]) * self.size[1] / (box[3] - box[1])
            ix0, iy0 = max(self.xy[0], x0), max(self.xy[1], y0)
            ix1, iy1 = min(self.xy[0] + self.size[0], x1), min(self.xy[1] + self.size[1], y1)
            if ix1 > ix0 + 2 and iy1 > iy0 + 2:
                rad = max(6, self.width // 160)
                ba = round(235 * max(.25, p))
                d.rounded_rectangle((ix0, iy0, ix1, iy1), radius=rad,
                                    fill=(*self.tint, round(28 * max(.25, p))),
                                    outline=(*self.tint, ba), width=max(2, self.width // 420))
        phase = age / .36 if click else (t - .32) / .30
        if 0 < phase < 1:
            r = self.width * (.014 + .031 * ease(phase))
            alpha = round(250 * math.sin(math.pi * phase))
            bounds = (cx-r, cy-r, cx+r, cy+r)
            d.ellipse(bounds, outline=(0, 0, 0, alpha//2), width=self.width//230)
            d.ellipse(bounds, outline=(*self.tint, alpha), width=self.width//370)
        if click:
            draw_pointer(frame, (cx, cy), age)
        y = round(frame.height * .965)
        length = self.right - self.left
        d.line((self.left, y, self.right, y), fill=(255,255,255,48), width=4)
        d.line((self.left, y, self.left+length*(self.index+t)/self.count, y), fill=self.tint, width=4)
        return frame


def verify(path, size, fps, expected):
    import imageio_ffmpeg as ff
    # Read each decoded frame's timestamp, dimensions and luma variation.
    # Keep only the small diagnostics stream in memory, never a second RGB movie.
    command = [ff.get_ffmpeg_exe(), "-nostdin", "-hide_banner", "-nostats", "-xerror",
               "-i", str(path), "-map", "0:v:0", "-vf", "showinfo", "-f", "null", "-"]
    result = subprocess.run(command, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    log = result.stderr.decode("utf-8", errors="replace")
    if result.returncode:
        raise ValueError(f"Video decode failed: {log[-500:]}")
    timing = re.search(r"config in time_base: (\d+)/(\d+), frame_rate: (\d+)/(\d+)", log)
    if not timing:
        raise ValueError("Missing FFmpeg timing metadata")
    num, den, rate, divisor = map(int, timing.groups())
    if not den or not divisor or rate != fps * divisor:
        raise ValueError(f"Expected {fps} fps, got {rate}/{divisor}")
    count = 0
    for line in log.splitlines():
        if "showinfo" not in line or "pts_time:" not in line:
            continue
        meta = re.search(r"\bn:\s*(\d+)\s+pts:\s*(-?\d+).*\bs:(\d+)x(\d+).*stdev:\[\s*([\d.]+)", line)
        if not meta:
            raise ValueError(f"Unrecognized frame metadata: {line[:180]}")
        index, pts, w, h = map(int, meta.groups()[:4])
        if index != count or abs(pts * num / den - count / fps) > .5 / fps:
            raise ValueError(f"Unexpected timestamp at frame {count}")
        if (w, h) != size or float(meta[5]) < 1:
            raise ValueError(f"Wrong dimensions or blank frame at {count}")
        count += 1
    if count != expected:
        raise ValueError(f"Decoded {count} of {expected} frames")


def render(cfg, base, dest, preview):
    validate(cfg)
    w, fps = cfg["width"], cfg["fps"]
    size = (w, w * 9 // 16)
    n = len(cfg["scenes"])
    total = 0
    sheet = Image.new("RGB", (3 * 480, 270 * n)) if preview else None
    for i in range(n):
        shot = Shot(cfg, base, i)
        font_info = f", font={shot.font_path}" if shot.font_path else ""
        print(f"Scene {i+1}: {shot.im.size}, {shot.frames} frames, sampled {shot.colors}{font_info}")
        total += shot.frames
        if preview:
            click = shot.scene.get("click")
            times = (0, click-.03, click+.09) if click else (0, .46, .7)
            if shot.video:
                wanted = [round(t*(shot.frames-1)) for t in times]
                for k, image in enumerate(shot.frames_rgb()):
                    if k in wanted:
                        sheet.paste(image.resize((480,270)), (wanted.index(k)*480, i*270))
            else:
                for j, t in enumerate(times):
                    sheet.paste(shot.draw(t).resize((480, 270)), (j*480, i*270))
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as folder:
        tmp = Path(folder)
        if preview:
            sheet.save(tmp / "preview.png")
            os.replace(tmp / "preview.png", dest)
        else:
            import imageio_ffmpeg as ff
            video = tmp / "render.mp4"
            sink = ff.write_frames(str(video), size, fps=fps, codec="libx264", quality=8,
                                   macro_block_size=1, output_params=["-movflags", "+faststart"])
            sink.send(None)
            prior = None
            try:
                for i in range(n):
                    shot = Shot(cfg, base, i)
                    fade = round(.15 * fps)
                    for f, frame in enumerate(shot.frames_rgb()):
                        if prior is not None and f < fade:
                            frame = Image.blend(prior, frame, ease((f+1)/fade))
                        sink.send(frame.tobytes())
                    prior = frame
            finally:
                sink.close()
            if cfg.get("click_sound") and any("click" in s for s in cfg["scenes"]):
                add_clicks(video, tmp / "mix.mp4", cfg)
                video = tmp / "mix.mp4"
            verify(video, size, fps, total)
            os.replace(video, dest)
            print(f"Verified {total} frames, {w}×{size[1]} @ {fps} fps")
    print(dest)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("config", type=Path)
    ap.add_argument("--init", nargs="+", type=Path, metavar="IMAGE", help="Create editable JSON from local screenshots")
    ap.add_argument("--scene", type=int, help="Export one 1-based scene to a separate file")
    ap.add_argument("--preview", action="store_true", help="Render a PNG review sheet only")
    ap.add_argument("-o", "--output", type=Path)
    args = ap.parse_args()
    try:
        base = args.config.resolve().parent
        if args.init:
            if args.preview or args.output or args.scene is not None:
                ap.error("Use --init separately from --scene, --preview or --output")
            scenes = []
            for i, path in enumerate(args.init, 1):
                scene = dict(image=os.path.relpath(path.resolve(), base), title=f"Step {i}", focus=[.5, .5],
                             seconds=2.5, zoom=1.35)
                screen = read_screen(base, scene)
                print(path.name, screen.size, palette(screen))
                scenes.append(scene)
            cfg = dict(width=1920, fps=60, scenes=scenes)
            validate(cfg)
            base.mkdir(parents=True, exist_ok=True)
            with args.config.open("x", encoding="utf-8") as out:
                json.dump(cfg, out, indent=2, ensure_ascii=False)
                out.write("\n")
            return
        cfg = json.loads(args.config.read_text(encoding="utf-8"))
        suffix = ".png" if args.preview else ".mp4"
        name = args.config.stem
        if args.scene is not None:
            name += f"-scene-{args.scene:02d}"
        dest = args.output or Path("output") / (name + suffix)
        if dest.suffix.lower() != suffix:
            ap.error(f"Expected {suffix} output")
        validate(cfg)
        if dest.resolve() in [(base / s[k]).resolve() for s in cfg["scenes"] for k in ("image", "after", "clip") if k in s]:
            ap.error("Output would overwrite a source image")
        if args.scene is not None:
            if not 1 <= args.scene <= len(cfg["scenes"]):
                ap.error("Scene number outside the shot list")
            cfg["scenes"] = [cfg["scenes"][args.scene-1]]
        render(cfg, base, dest, args.preview)
    except (OSError, ValueError, RuntimeError, Image.DecompressionBombError) as exc:
        ap.error(str(exc))


if __name__ == "__main__":
    main()
