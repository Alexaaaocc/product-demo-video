"""Build a silent, editable timeline from good moments in a local capture."""
import argparse
import json
from pathlib import Path
import tempfile

from motion import clip_frames
from screens import number, validate


def import_recording(source, dest, cuts):
    if dest.exists():
        raise ValueError("Choose a new project folder")
    if not 1 <= len(cuts) <= 60:
        raise ValueError("Expected 1–60 cuts")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as tmp:
        root = Path(tmp) / "project"
        root.mkdir()
        scenes = []
        fps = 60
        for index, cut in enumerate(cuts, 1):
            parts = cut.split(":")
            start = number(float(parts[0]), 0, 86400, "start")
            scene = dict(title=f"Step {index}", focus=[.5,.5], zoom=1.35, seconds=2.5)
            if len(parts) == 1:
                frame = next(clip_frames(source, start, fps, 1))
                name = f"still-{index:02d}.png"
                frame.save(root / name)
                scene["image"] = name
            elif len(parts) == 2:
                length = number(float(parts[1])-start, .25, 30, "clip duration")
                # Reference the original. Do not include the full private recording in exports.
                scene.update({"clip": str(source), "in": start, "seconds": length, "zoom": 1})
                for _ in clip_frames(source, start, fps, round(length*fps)):
                    pass
            else:
                raise ValueError("Use seconds or start:end in decimal seconds")
            scenes.append(scene)
        cfg = dict(width=1920, fps=fps, scenes=scenes)
        validate(cfg)
        (root/"shots.json").write_text(json.dumps(cfg, indent=2)+"\n", encoding="utf-8")
        root.rename(dest)
    print(dest/"shots.json")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("project", type=Path)
    parser.add_argument("cuts", nargs="+", help="Still at 2.4 or live range 3.2:5.8 (seconds)")
    args = parser.parse_args()
    try:
        import_recording(args.source.resolve(), args.project.resolve(), args.cuts)
    except (OSError, ValueError, RuntimeError) as exc:
        parser.error(str(exc))
