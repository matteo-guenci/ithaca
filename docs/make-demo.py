#!/usr/bin/env python3
"""Renders docs/demo.gif: an illustrated (not recorded) walk-through of Ithaca.

A stylised desktop: click the sailboat in the tray, Odysseus starts (the icon blinks), its window
opens and the taskbar launcher lights up; then Stop from the tray menu, both sailboats go grey,
the window is closed. The sailboat is drawn here, it is not the Odysseus logo.

Needs Pillow and ffmpeg.   Usage: python3 docs/make-demo.py [out.gif]
"""
import math
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 800, 450          # output size
S = 2                    # supersampling factor
FPS = 15
DUR = 14.0
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "demo.gif")

CORAL, CORAL_LIGHT = (224, 108, 117), (242, 172, 178)
GREY, GREY_LIGHT = (122, 128, 138), (163, 168, 176)
PANEL = (20, 24, 31)
P = 56                   # panel height
TEXT, TEXT_DIM = (232, 236, 242), (150, 158, 170)


def font(size, weight="Regular"):
    for path in (f"/usr/share/fonts/google-noto/NotoSans-{weight}.ttf",
                 f"/usr/share/fonts/noto/NotoSans-{weight}.ttf",
                 f"/usr/share/fonts/truetype/noto/NotoSans-{weight}.ttf",
                 "/usr/share/fonts/open-sans/OpenSans-Regular.ttf"):
        if os.path.exists(path):
            return ImageFont.truetype(path, size * S)
    return ImageFont.load_default()


F_CAPTION, F_TITLE, F_BODY, F_MENU, F_CLOCK = font(16, "Medium"), font(12, "SemiBold"), font(11), font(12), font(13, "Medium")


def s(*v):
    return tuple(int(round(x * S)) for x in v)


def ease(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def between(t, a, b):
    return ease((t - a) / (b - a)) if b > a else float(t >= b)


def lerp(a, b, k):
    return a + (b - a) * k


def with_alpha(img, k):
    if k >= 1:
        return img
    out = img.copy()
    out.putalpha(img.getchannel("A").point(lambda a: int(a * k)))
    return out


def shadowed(w, h, radius, fill, blur=14, offset=6, border=None):
    """A rounded panel with a soft drop shadow, as an RGBA image (pad = 3*blur around it)."""
    pad = 3 * blur * S
    img = Image.new("RGBA", (w * S + 2 * pad, h * S + 2 * pad), (0, 0, 0, 0))
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((pad, pad + offset * S, pad + w * S, pad + h * S + offset * S),
                                         radius * S, fill=(0, 0, 0, 150))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(blur * S)))
    ImageDraw.Draw(img).rounded_rectangle((pad, pad, pad + w * S, pad + h * S), radius * S, fill=fill,
                                          outline=border, width=S if border else 0)
    return img, pad


# ---------------------------------------------------------------- the sailboat (drawn, not the logo)
def sailboat(size, on=True, alpha=1.0):
    z = size * S
    img = Image.new("RGBA", (z, z), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    main, light = (CORAL, CORAL_LIGHT) if on else (GREY, GREY_LIGHT)
    a = int(255 * alpha)
    d.polygon([(0.50 * z, 0.08 * z), (0.50 * z, 0.66 * z), (0.16 * z, 0.66 * z)], fill=main + (a,))       # mainsail
    d.polygon([(0.55 * z, 0.22 * z), (0.55 * z, 0.66 * z), (0.84 * z, 0.66 * z)], fill=light + (a,))      # jib
    d.polygon([(0.10 * z, 0.72 * z), (0.90 * z, 0.72 * z), (0.76 * z, 0.86 * z), (0.24 * z, 0.86 * z)],
              fill=main + (a,))                                                                           # hull
    return img


# ---------------------------------------------------------------- static scene
def background():
    img = Image.new("RGBA", s(W, H), (0, 0, 0, 255))
    top, bottom = (22, 28, 44), (44, 56, 86)
    d = ImageDraw.Draw(img)
    for y in range(H * S):
        k = y / (H * S)
        d.line([(0, y), (W * S, y)], fill=tuple(int(lerp(a, b, k)) for a, b in zip(top, bottom)) + (255,))
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse(s(170, 40, 630, 380), fill=(120, 90, 160, 70))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(90 * S)))
    d = ImageDraw.Draw(img)
    # panel
    cy = H - P / 2
    d.rectangle(s(0, H - P, W, H), fill=PANEL + (255,))
    d.line(s(0, H - P, W, H - P), fill=(46, 52, 64, 255), width=S)
    # app launcher + generic apps
    d.ellipse(s(14, cy - 15, 44, cy + 15), fill=(59, 130, 246, 255))
    for i, c in enumerate([(96, 104, 120), (245, 158, 11), (16, 185, 129), (139, 92, 246)]):
        x = 62 + i * 46
        d.rounded_rectangle(s(x, cy - 16, x + 32, cy + 16), 7 * S, fill=c + (255,))
    # tray: generic glyphs + clock
    for x in (560, 592):
        d.ellipse(s(x, cy - 9, x + 18, cy + 9), outline=(150, 156, 168, 255), width=2 * S)
    d.rounded_rectangle(s(660, cy - 9, 678, cy + 9), 4 * S, outline=(150, 156, 168, 255), width=2 * S)
    d.text(s(735, cy), "12:00", font=F_CLOCK, fill=TEXT + (255,), anchor="mm")
    return img


TASK = (246, H - P + 4, 298, H - 4)     # taskbar button of the Odysseus launcher
TRAY = (636, H - P / 2)                  # centre of the tray icon


def odysseus_window():
    w, h = 470, 280
    img, pad = shadowed(w, h, 10, (30, 34, 42, 255), border=(60, 66, 80, 255))
    d = ImageDraw.Draw(img)
    ox, oy = pad, pad
    d.rounded_rectangle((ox, oy, ox + w * S, oy + 30 * S), 10 * S, fill=(38, 43, 53, 255))
    d.rectangle((ox, oy + 20 * S, ox + w * S, oy + 30 * S), fill=(38, 43, 53, 255))
    img.alpha_composite(sailboat(16), (ox + 10 * S, oy + 7 * S))
    d.text((ox + 32 * S, oy + 15 * S), "Odysseus", font=F_TITLE, fill=TEXT + (255,), anchor="lm")
    for i, c in enumerate([(110, 116, 128), (110, 116, 128), (224, 108, 117)]):
        cx = ox + (w - 50 + i * 17) * S
        d.ellipse((cx, oy + 9 * S, cx + 11 * S, oy + 20 * S), fill=c + (255,))
    # sidebar with conversations
    d.rectangle((ox, oy + 30 * S, ox + 120 * S, oy + h * S - 10 * S), fill=(25, 29, 36, 255))
    d.rounded_rectangle((ox + 10 * S, oy + 42 * S, ox + 110 * S, oy + 62 * S), 6 * S, fill=CORAL + (255,))
    for i in range(5):
        y = oy + (72 + i * 26) * S
        d.rounded_rectangle((ox + 12 * S, y, ox + (108 - 14 * (i % 3)) * S, y + 12 * S), 5 * S, fill=(48, 54, 66, 255))
    # chat
    bubbles = [(150, 50, 330, 30, (48, 54, 66)), (230, 92, 440, 46, (88, 60, 70)), (150, 150, 380, 30, (48, 54, 66))]
    for x0, y0, x1, hh, c in bubbles:
        d.rounded_rectangle((ox + x0 * S, oy + y0 * S, ox + x1 * S, oy + (y0 + hh) * S), 10 * S, fill=c + (255,))
    d.rounded_rectangle((ox + 140 * S, oy + 228 * S, ox + 450 * S, oy + 258 * S), 10 * S,
                        fill=(38, 43, 53, 255), outline=(70, 76, 90, 255), width=S)
    d.text((ox + 154 * S, oy + 243 * S), "Ask Odysseus…", font=F_BODY, fill=TEXT_DIM + (255,), anchor="lm")
    return img, pad, (w, h)


WIN_IMG, WIN_PAD, (WIN_W, WIN_H) = odysseus_window()
WIN_POS = ((W - WIN_W) // 2, 46)


def toast(title, body):
    w, h = 230, 56
    img, pad = shadowed(w, h, 9, (36, 41, 51, 255), border=(64, 70, 84, 255), blur=10, offset=4)
    d = ImageDraw.Draw(img)
    img.alpha_composite(sailboat(26), (pad + 12 * S, pad + 14 * S))
    d.text((pad + 48 * S, pad + 19 * S), title, font=F_TITLE, fill=TEXT + (255,), anchor="lm")
    d.text((pad + 48 * S, pad + 37 * S), body, font=F_BODY, fill=TEXT_DIM + (255,), anchor="lm")
    return img, pad


TOAST_START = toast("Starting Odysseus…", "Starting the containers…")
TOAST_READY = toast("Odysseus is ready", "http://localhost:7011")
TOAST_POS = (W - 240, H - P - 70)

MENU_ITEMS = ["Odysseus: running for 1 min", None, "Open Odysseus", None, "Start", "Stop", "Restart", None, "Show log"]
MENU_W, ROW, SEP = 190, 24, 9


def menu(hover=None):
    h = 8 + sum(SEP if i is None else ROW for i in MENU_ITEMS) + 8
    img, pad = shadowed(MENU_W, h, 8, (36, 41, 51, 255), border=(64, 70, 84, 255), blur=10, offset=4)
    d = ImageDraw.Draw(img)
    y = 8
    for item in MENU_ITEMS:
        if item is None:
            d.line((pad + 10 * S, pad + (y + SEP // 2) * S, pad + (MENU_W - 10) * S, pad + (y + SEP // 2) * S),
                   fill=(64, 70, 84, 255), width=S)
            y += SEP
            continue
        if item == hover:
            d.rounded_rectangle((pad + 5 * S, pad + y * S, pad + (MENU_W - 5) * S, pad + (y + ROW) * S), 5 * S,
                                fill=(70, 110, 170, 255))
        dim = item.startswith("Odysseus:") or item == "Start"
        d.text((pad + 16 * S, pad + (y + ROW / 2) * S), item, font=F_MENU, fill=(TEXT_DIM if dim else TEXT) + (255,),
               anchor="lm")
        y += ROW
    return img, pad, h


MENU_IMG, MENU_PAD, MENU_H = menu()
MENU_HOVER = menu("Stop")[0]
MENU_POS = (TRAY[0] - MENU_W + 30, H - P - MENU_H - 6)


def menu_item_center(label):
    y = 8
    for item in MENU_ITEMS:
        if item == label:
            return (MENU_POS[0] + 60, MENU_POS[1] + y + ROW / 2)
        y += SEP if item is None else ROW


def cursor():
    pts = [(0, 0), (0, 17), (4.5, 13), (7.5, 20), (10, 19), (7, 12.5), (12.5, 12.5)]
    img = Image.new("RGBA", s(16, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(x * S + S, y * S + S) for x, y in pts], fill=(255, 255, 255, 255), outline=(20, 20, 20, 255))
    return img


CURSOR = cursor()
BG = background()
SAIL = {(size, state): sailboat(size, on, alpha) for size in (38, 28)
        for state, (on, alpha) in {"on": (True, 1), "off": (False, 0.75), "dim": (True, 0.3)}.items()}

# ---------------------------------------------------------------- timeline
CAPTIONS = [
    (0.0, 1.2, "Odysseus is off: both sailboats are grey"),
    (1.2, 5.1, "Click the sailboat in the tray: Odysseus starts"),
    (5.1, 7.6, "…and opens as an app, in its own window"),
    (7.6, 10.0, "Stop it from the tray menu"),
    (10.0, 14.0, "Off again: both sailboats go grey"),
]
CENTER = (W / 2, H / 2 + 40)
CLOSE_BTN = (WIN_POS[0] + WIN_W - 50 + 2 * 17 + 5.5, WIN_POS[1] + 14.5)
STOP = menu_item_center("Stop")
CURSOR_PATH = [  # (t0, t1, from, to)
    (1.2, 2.1, CENTER, TRAY), (6.8, 7.6, TRAY, (TRAY[0] + 2, TRAY[1])), (8.1, 8.8, (TRAY[0] + 2, TRAY[1]), STOP),
    (10.6, 11.4, STOP, CLOSE_BTN), (12.4, 13.6, CLOSE_BTN, CENTER),
]
CLICKS = [2.2, 7.7, 9.0, 11.5]


def cursor_pos(t):
    pos = CENTER
    for t0, t1, a, b in CURSOR_PATH:
        if t >= t0:
            k = between(t, t0, t1)
            pos = (lerp(a[0], b[0], k), lerp(a[1], b[1], k))
    return pos


def frame(t):
    img = BG.copy()
    d = ImageDraw.Draw(img)
    starting, running = 2.3 <= t < 5.0, 5.0 <= t < 9.1
    stopping = 9.1 <= t < 10.0
    window = between(t, 5.2, 5.55) * (1 - between(t, 11.6, 11.95))
    # taskbar launcher: active while the window is open, coloured while running
    if window > 0.5:
        d.rounded_rectangle(s(*TASK), 7 * S, fill=(52, 66, 92, 255))
        d.line(s(TASK[0] + 6, TASK[1], TASK[2] - 6, TASK[1]), fill=(96, 165, 250, 255), width=3 * S)
    # (the real launcher follows the tray's 5-second poll, so it turns grey a moment after the tray)
    img.alpha_composite(SAIL[(38, "on" if 5.0 <= t < 10.4 else "off")], s(TASK[0] + 7, TASK[1] + 6))
    # tray icon: blinking while starting / stopping
    if starting or stopping:
        state = "dim" if int(t / 0.35) % 2 else "on"
    else:
        state = "on" if running else "off"
    img.alpha_composite(SAIL[(28, state)], s(TRAY[0] - 14, TRAY[1] - 15))
    # window
    if window > 0:
        win = with_alpha(WIN_IMG, window)
        dy = int((1 - between(t, 5.2, 5.55)) * 12 * S) if t < 6 else 0
        img.alpha_composite(win, (WIN_POS[0] * S - WIN_PAD, WIN_POS[1] * S - WIN_PAD + dy))
    # notifications
    for (timg, tpad), a, b in ((TOAST_START, 2.35, 5.0), (TOAST_READY, 5.0, 6.6)):
        k = between(t, a, a + 0.25) * (1 - between(t, b - 0.25, b))
        if k > 0:
            img.alpha_composite(with_alpha(timg, k), (TOAST_POS[0] * S - tpad, TOAST_POS[1] * S - tpad))
    # tray menu
    k = between(t, 7.75, 7.95) * (1 - between(t, 9.0, 9.15))
    if k > 0:
        m = MENU_HOVER if t >= 8.75 else MENU_IMG
        img.alpha_composite(with_alpha(m, k), (MENU_POS[0] * S - MENU_PAD, MENU_POS[1] * S - MENU_PAD))
    # click ripples
    for c in CLICKS:
        if c <= t < c + 0.45:
            k = (t - c) / 0.45
            x, y = cursor_pos(c)
            r = (6 + 16 * k) * S
            ring = Image.new("RGBA", img.size, (0, 0, 0, 0))
            ImageDraw.Draw(ring).ellipse((x * S - r, y * S - r, x * S + r, y * S + r), outline=(255, 255, 255, int(200 * (1 - k))),
                                         width=2 * S)
            img = Image.alpha_composite(img, ring)
    # cursor
    x, y = cursor_pos(t)
    img.alpha_composite(CURSOR, (int(x * S), int(y * S)))
    # caption
    for a, b, text in CAPTIONS:
        k = (1 if a == 0 else between(t, a, a + 0.3)) * (1 if b >= DUR else 1 - between(t, b - 0.3, b))
        if k > 0:
            cap = Image.new("RGBA", img.size, (0, 0, 0, 0))
            cd = ImageDraw.Draw(cap)
            tw = cd.textlength(text, font=F_CAPTION) / S
            cd.rounded_rectangle(s(W / 2 - tw / 2 - 16, 10, W / 2 + tw / 2 + 16, 38), 14 * S, fill=(10, 12, 18, int(190 * k)))
            cd.text(s(W / 2, 24), text, font=F_CAPTION, fill=TEXT + (int(255 * k),), anchor="mm")
            img = Image.alpha_composite(img, cap)
    return img.resize((W, H), Image.LANCZOS).convert("RGB")


def main():
    tmp = tempfile.mkdtemp(prefix="ithaca-demo-")
    try:
        n = int(DUR * FPS)
        for i in range(n):
            frame(i / FPS).save(os.path.join(tmp, f"{i:04d}.png"))
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-framerate", str(FPS), "-i", os.path.join(tmp, "%04d.png"),
                        "-filter_complex", "split[a][b];[a]palettegen=max_colors=128:stats_mode=full[p];"
                        "[b][p]paletteuse=dither=bayer:bayer_scale=5", OUT], check=True)
    finally:
        shutil.rmtree(tmp)
    print(OUT)


if __name__ == "__main__":
    main()
