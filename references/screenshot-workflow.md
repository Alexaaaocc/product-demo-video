# Screenshot & Rough Recording Retake Workflow (Cross-Platform Python)

Use this route on **macOS, Linux, or Windows** when the user supplies real screenshots (especially dense tables, dashboards, or localized tutorials) or a rough screen recording that needs misclicks/pauses repaired without re-recording.

---

## 0. Setup (Python 3.10+ or `uv run`)

`scripts/screens.py` includes PEP 723 inline metadata for zero-setup execution with `uv`:

```bash
# Option A: zero-setup via uv
uv run scripts/screens.py examples/retake.json --preview
uv run scripts/screens.py examples/retake.json

# Option B: standard venv
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python scripts/screens.py examples/retake.json --preview
python scripts/screens.py examples/retake.json
```

---

## 1. Screenshot Walkthroughs & Single-Click Retakes

1. Keep screenshots at consistent resolution in one local working folder; redact private info before sharing.
2. Initialize a shot list from CLI (or use the local browser [scripts/editor.html](../scripts/editor.html)):
   ```bash
   python scripts/screens.py output/walk.json --init captures/before.png captures/after.png
   ```
3. Edit `shots.json` (change `focus`, `box`, `click`, `after`, `title`, `subtitle`, `zoom`, `seconds`), preview first, export a single revised shot with `--scene N`, then export the full video:
   ```bash
   python scripts/screens.py output/walk.json --preview -o output/check.png
   python scripts/screens.py output/walk.json --scene 1
   python scripts/screens.py output/walk.json -o output/review.mp4
   ```

---

## 2. Repair a User-Supplied Rough Recording

Extract clean stills around misclicks and keep smooth moving intervals from the user's recording (never initiate screen recording on the user's behalf):

```bash
python scripts/recording.py captures/raw.mov output/fix 0.8 2.2:4.7 6.1
python scripts/screens.py output/fix/shots.json --preview
python scripts/screens.py output/fix/shots.json --scene 2
python scripts/screens.py output/fix/shots.json
```

- Single timestamps (`0.8`, `6.1`) extract clean stills; ranges (`2.2:4.7`) keep recorded motion.
- Source audio is omitted and original baked cursors remain visible in kept video clips. Replace a misclick with clean before/after stills plus `click` and `after`.

---

## 3. Shot List Schema (`shots.json`)

| Key | Meaning |
| --- | --- |
| `width` / `fps` | `1280` or `1920` (16:9); `24`, `30`, or `60` fps. |
| `font` | Optional TTF/OTF/TTC path. For CJK/non-ASCII titles & subtitles, `screens.py` auto-detects common system CJK fonts and prints the resolved font path in `--preview`. |
| `accent` | Optional `#RRGGBB` theme color (otherwise auto-sampled per screenshot). |
| `click_sound` | Top-level boolean (`false` by default). Adds crisp click audio on shots with `click`. |
| `scenes` | 1–60 scenes. Each scene supplies either `image` (PNG/JPEG/WebP/GIF + optional `frame`) or `clip` (+ optional `in` start seconds). |
| `title` / `subtitle` | Required single-line `title`; optional single-line `subtitle` for concise action context. |
| `focus` / `box` | Required normalized `focus: [x, y]` in `[0, 1]`; optional normalized highlight rectangle `box: [x, y, w, h]` inside `[0, 1]` for precise callouts on dense forms/tables. |
| `zoom` / `seconds` | `zoom` in `1–3` (default `1.35`); `seconds` in `1.5–30` (`0.25–30` for `clip`). |
| `start` / `click` / `after` | Optional cursor origin `[x, y]`, click fraction (`0.20–0.80`), and same-size `after` screenshot switched at `click`. |

---

## 4. Verification & Regression Tests

- **Gate 1 (`--preview`)**: Inspect the 3-frame-per-scene contact sheet (`output/<name>.png`) for CJK glyph rendering, focus/box alignment, and title/subtitle fit.
- **Gate 2 (automatic on MP4 render)**: `screens.py` decodes every output frame via FFmpeg `showinfo`, asserting exact frame count, timestamps, dimensions, and non-blank luma before atomically replacing the destination MP4.
- Run local unit tests:
  ```bash
  python -m unittest discover -s tests
  ```

See [TIMELINE.md](../TIMELINE.md) for optional local Playwright `captureClick` details.
