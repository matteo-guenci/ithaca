#!/usr/bin/env python3
"""Renders docs/icons.gif: a close-up of Ithaca's two icons, the launcher on the taskbar and the tray
icon, going through off -> starting -> running (window open) -> stopping -> off.

It is a reconstruction, not a screen recording: it uses the real icon files (Odysseus's sailboat as
installed, the grey "off" variant install.sh generates, and the same 35 % "dim" frame the tray blinks
with) on a KDE Plasma (Breeze Dark) style taskbar button and tray, drawn at twice the display size.

Needs Pillow and ffmpeg.
Usage: python3 docs/make-icons.py [out.gif] [coloured-icon.png] [grey-icon.png]
"""
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.environ.get("XDG_DATA_HOME") or os.path.expanduser("~/.local/share")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "icons.gif")
ON = sys.argv[2] if len(sys.argv) > 2 else os.path.join(DATA, "icons/hicolor/512x512/apps/odysseus.png")
OFF = sys.argv[3] if len(sys.argv) > 3 else os.path.join(DATA, "odysseus-app/odysseus-off.png")

W, H = 840, 400          # twice the size shown in the README (420 x 200)
FPS = 20
BG = (13, 17, 23)                       # page background (GitHub dark)
PANEL = (28, 34, 37)                    # Plasma panel
ACTIVE = (44, 86, 104)                  # task button of the active window
ACCENT = (61, 174, 233)                 # Breeze blue indicator line
TEXT, TEXT_DIM = (230, 234, 240), (140, 150, 165)


def font(size, weight="Regular"):
    for path in (f"/usr/share/fonts/google-noto/NotoSans-{weight}.ttf",
                 f"/usr/share/fonts/noto/NotoSans-{weight}.ttf",
                 f"/usr/share/fonts/truetype/noto/NotoSans-{weight}.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


F_STATE, F_LABEL = font(30, "SemiBold"), font(24, "Medium")


def icon(path, size, alpha=1.0):
    im = Image.open(path).convert("RGBA").resize((size, size), Image.LANCZOS)
    if alpha < 1:
        im.putalpha(im.getchannel("A").point(lambda a: int(a * alpha)))
    return im


TASK_ICON, TRAY_ICON = 112, 76          # icon sizes (the taskbar's is bigger, as in Plasma)
ICONS = {
    ("task", "on"): icon(ON, TASK_ICON), ("task", "off"): icon(OFF, TASK_ICON),
    ("tray", "on"): icon(ON, TRAY_ICON), ("tray", "off"): icon(OFF, TRAY_ICON),
    ("tray", "dim"): icon(ON, TRAY_ICON, 0.35),
}

# two panel snippets, side by side, with a label under each
CARD_W, CARD_H, GAP = 300, 200, 60
CARD_Y = 92
CARDS = {"task": ((W - 2 * CARD_W - GAP) // 2, CARD_Y), "tray": ((W + GAP) // 2, CARD_Y)}
BUTTON = 160                            # the task button (square)

# timeline: (duration in s, state caption, taskbar icon, task button active?, tray icon or "blink")
TIMELINE = [
    (1.8, "Off", "off", False, "off"),
    (3.2, "Starting…", "off", False, "blink"),
    (1.0, "Running", "on", False, "on"),
    (2.4, "Running · window open", "on", True, "on"),
    (1.6, "Stopping…", "on", True, "blink"),
    (1.4, "Off · window still open", "off", True, "off"),
    (1.6, "Off", "off", False, "off"),
]
BLINK = 0.4                             # seconds per blink phase
FADE = 0.15                             # cross-fade between states


def scene(caption, task, active, tray, blink_phase=0):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    for name, (x, y) in CARDS.items():
        d.rounded_rectangle((x, y, x + CARD_W, y + CARD_H), 22, fill=PANEL)
        d.text((x + CARD_W / 2, y + CARD_H + 34), "Taskbar" if name == "task" else "System tray",
               font=F_LABEL, fill=TEXT_DIM, anchor="mm")
    # taskbar button
    x, y = CARDS["task"]
    bx, by = x + (CARD_W - BUTTON) // 2, y + (CARD_H - BUTTON) // 2
    if active:
        d.rounded_rectangle((bx, by, bx + BUTTON, by + BUTTON), 14, fill=ACTIVE)
        d.rounded_rectangle((bx + 18, by, bx + BUTTON - 18, by + 6), 3, fill=ACCENT)
    img.paste(ICONS[("task", task)], (bx + (BUTTON - TASK_ICON) // 2, by + (BUTTON - TASK_ICON) // 2 + 2),
              ICONS[("task", task)])
    # tray icon
    x, y = CARDS["tray"]
    state = ("on", "dim")[blink_phase] if tray == "blink" else tray
    ti = ICONS[("tray", state)]
    img.paste(ti, (x + (CARD_W - TRAY_ICON) // 2, y + (CARD_H - TRAY_ICON) // 2), ti)
    d.text((W / 2, 44), caption, font=F_STATE, fill=TEXT, anchor="mm")
    return img


def main():
    frames, fade = [], round(FADE * FPS)
    for dur, caption, task, active, tray in TIMELINE:
        prev = frames[-1] if frames else None
        for k in range(round(dur * FPS)):
            img = scene(caption, task, active, tray, int(k / FPS / BLINK) % 2)
            if prev is not None and k < fade:              # cross-fade the icons from the previous state;
                img = Image.blend(prev, img, (k + 1) / (fade + 1))   # the caption switches at once
                d = ImageDraw.Draw(img)
                d.rectangle((0, 0, W, CARD_Y - 6), fill=BG)
                d.text((W / 2, 44), caption, font=F_STATE, fill=TEXT, anchor="mm")
            frames.append(img)
    tmp = tempfile.mkdtemp(prefix="ithaca-icons-")
    try:
        for i, f in enumerate(frames):
            f.save(os.path.join(tmp, f"{i:04d}.png"))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", os.path.join(tmp, "%04d.png"),
                        "-filter_complex", "split[a][b];[a]palettegen=max_colors=256:stats_mode=full[p];"
                        "[b][p]paletteuse=dither=none:diff_mode=rectangle", OUT], check=True)
    finally:
        shutil.rmtree(tmp)
    print(OUT)


if __name__ == "__main__":
    main()
