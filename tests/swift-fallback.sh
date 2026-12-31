#!/bin/sh
# Run from the repository root with requirements.txt installed.
set -eu
mkdir -p output
dir=$(mktemp -d "$PWD/output/swift-check.XXXXXX")
swiftc -target "$(uname -m)-apple-macos13.0" -O core/DemoEngine.swift examples/09_screenshot_overlay.swift -o "$dir/overlay"
image="$PWD/assets/desk_before.jpg"
cd "$dir"
./overlay --720p --png-seq --image "$image"
python - <<'PY'
from pathlib import Path
import wave
from PIL import Image
root = Path("output")
assert len(list((root/"overlay_frames").glob("frame_*.png"))) == 193
with Image.open(root/"overlay.gif") as image:
    assert image.n_frames == 65
with wave.open(str(root/"overlay_foley.wav")) as wav:
    assert (wav.getnchannels(), wav.getframerate()) == (2, 44100)
    assert abs(wav.getnframes()/44100 - 193/60) < .001
    assert any(wav.readframes(wav.getnframes()))
print("PASS: 193 PNGs, 65 GIF frames and aligned stereo WAV")
PY
