"""Deterministic cursor, camera and local recording inputs for shots.json."""
import math
from pathlib import Path
import subprocess
from functools import lru_cache

from PIL import Image, ImageDraw, ImageFont


def ease(x):
    x = max(0, min(1, x))
    return x * x * x * (10 + x * (-15 + 6 * x))


def pointer(start, target, progress):
    """A curved path kept within the image by a bounded quadratic control point."""
    u = ease(progress)
    x, y = start
    a, b = target
    control = (min(1, max(0, (x+a)/2 + .16*(b-y))),
               min(1, max(0, (y+b)/2 - .16*(a-x))))
    return tuple((1-u)**2 * p + 2*u*(1-u)*q + u*u*r
                 for p, q, r in zip(start, control, target))


def motion(scene, t):
    target = scene["focus"]
    click = scene.get("click")
    if click is None:
        return target, ease((t-.05)/.33) * (1-ease((t-.74)/.25))
    pos = pointer(scene.get("start", [.45, .76]), target, (t-.04)/(click-.08))
    return pos, ease((t-.04)/(click-.04)) * (1-ease((t-max(.75, click+.06))/.13))


def draw_pointer(canvas, pos, age):
    # Draw at 4x so the tip and white stroke stay crisp at 720p.
    k = canvas.width/1280
    scale = 4*k*(1 - .17*math.exp(-(age/.069)**2))
    im = Image.new("RGBA", (220, 260))
    d = ImageDraw.Draw(im)
    points = [(40+round(x*scale), 40+round(y*scale))
              for x,y in [(0,0),(3,24),(9,18),(14,28),(19,25),(14,16),(23,15),(0,0)]]
    d.polygon(points, fill="#111827")
    d.line(points, fill="white", width=round(1.8*scale), joint="curve")
    im = im.resize((55,65), Image.Resampling.LANCZOS)
    canvas.paste(im, (round(pos[0])-10, round(pos[1])-10), im)


@lru_cache(maxsize=1)
def system_font():
    paths = ["/System/Library/Fonts/PingFang.ttc",
             "/System/Library/Fonts/STHeiti Medium.ttc",
             "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
             "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
             "C:/Windows/Fonts/msyh.ttc", "C:/Windows/Fonts/YuGothM.ttc"]
    for path in paths:
        if Path(path).is_file():
            try:
                ImageFont.truetype(path, 24)
            except OSError:
                continue
            print("Auto font:", path)
            return path
    raise ValueError("No CJK font found. Set font to a local TTF, OTF or TTC file.")


def clip_frames(path, start, fps, count):
    """Decode exactly the requested interval. No network protocols or audio."""
    import imageio_ffmpeg as ff
    if not path.is_file() or path.suffix.lower() not in (".mp4", ".mov", ".mkv", ".webm"):
        raise ValueError(f"Expected local MP4, MOV, MKV or WebM: {path.name}")
    # PPM gives a size header per frame, including for rotated phone captures.
    args = [ff.get_ffmpeg_exe(), "-nostdin", "-v", "error", "-xerror",
            "-protocol_whitelist", "file", "-ss", str(start), "-i", str(path.resolve()),
            "-map", "0:v:0", "-an", "-vf", f"fps={fps}", "-frames:v", str(count),
            "-pix_fmt", "rgb24", "-c:v", "ppm", "-f", "image2pipe", "-"]
    with subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as process:
        try:
            for i in range(count):
                stream = process.stdout
                if stream.readline(16).strip() != b"P6":
                    raise ValueError(f"{path.name}: missing frame {i}/{count}. Check the recording and cut times.")
                width, height = map(int, stream.readline(80).split())
                if stream.readline(16).strip() != b"255" or not 0 < width*height <= 40000000:
                    raise ValueError("Unsupported frame dimensions or color depth")
                raw = stream.read(width*height*3)
                if len(raw) != width*height*3:
                    raise ValueError("Truncated video frame")
                yield Image.frombytes("RGB", (width, height), raw)
            if process.wait() != 0:
                raise ValueError(f"Failed to decode {path.name}")
        finally:
            if process.poll() is None:
                process.terminate()


def add_clicks(video, destination, cfg):
    """Mux short, deterministic mouse transients at actual output frame boundaries."""
    import array
    import sys
    import wave
    import imageio_ffmpeg as ff
    rate = 44100
    fps = cfg["fps"]
    wav = video.with_suffix(".wav")
    pulse = array.array("h", (round(7300*math.exp(-i/240) *
                                    (math.sin(i*.31)+.47*math.sin(i*.62)))
                               for i in range(1200)))
    if sys.byteorder != "little":
        pulse.byteswap()
    frames = 0
    with wave.open(str(wav), "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", ""))
        for scene in cfg["scenes"]:
            count = round(fps * scene.get("seconds", 2.5))
            if "click" in scene:
                hit = frames + math.ceil(scene["click"] * (count-1))
                out.writeframesraw(bytes(2*(round(hit*rate/fps)-out.tell())))
                out.writeframesraw(pulse.tobytes())
            frames += count
            out.writeframesraw(bytes(2*(round(frames*rate/fps)-out.tell())))
    args = [ff.get_ffmpeg_exe(), "-nostdin", "-v", "error", "-i", str(video),
            "-i", str(wav), "-map", "0:v:0", "-map", "1:a:0", "-c:v", "copy",
            "-c:a", "aac", "-movflags", "+faststart", str(destination)]
    result = subprocess.run(args, capture_output=True)
    if result.returncode:
        raise ValueError(result.stderr.decode(errors="replace")[-500:])
    result = subprocess.run([args[0], "-nostdin", "-v", "error", "-xerror", "-i",
                             str(destination), "-map", "0:a:0", "-f", "s16le", "-"],
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if (result.returncode or abs(len(result.stdout)/2/rate - frames/fps) > .15
            or not any(result.stdout)):
        raise ValueError("Missing, silent or mistimed click track")
