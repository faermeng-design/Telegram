#!/bin/bash
set -e
pip install --quiet pillow || true
python3 - <<'PY'
import glob, os, sys
try:
    from PIL import Image
except Exception:
    print("WARNING: Pillow не установился")
    sys.exit(0)
if not os.path.exists("icon.png"):
    print("WARNING: icon.png не найден")
    sys.exit(0)
img = Image.open("icon.png").convert("RGBA")
src_w, src_h = img.size
n = 0
for f in glob.glob("TMessagesProj*/src/*/res/drawable*/intro_tg_plane.*"):
    ext = os.path.splitext(f)[1].lower()
    fmt = {".webp": "WEBP", ".png": "PNG"}.get(ext)
    try:
        w, h = Image.open(f).size
    except Exception:
        fmt = None
    if not fmt:
        print("пропущен:", f)
        continue
    # "cover" fit: scale up so the logo fully bleeds to every edge of the frame
    # (no transparent margin left anywhere), then crop the overflow from the
    # center, so the round frame around it never shows empty background.
    scale = max(w / src_w, h / src_h)
    new_w, new_h = max(1, round(src_w * scale)), max(1, round(src_h * scale))
    resized = img.resize((new_w, new_h), Image.LANCZOS)
    left = (new_w - w) // 2
    top = (new_h - h) // 2
    out = resized.crop((left, top, left + w, top + h))
    out.save(f, fmt)
    print("заменён:", f, w, h)
    n += 1
print("Приветственный экран: заменено файлов =", n)
PY
