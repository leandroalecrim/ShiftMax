#!/usr/bin/env python3
"""Gera a taça e os ícones da interface do Shift Max (as placas dos menus
saem de make_signs.py).

Saídas (em game/):
  assets/ui/trophy.png     taça dourada da cena de campeão (48x64)
  assets/ui/icons.png      ícones 24x24 (peças da oficina e clima)
  data/ui_icons.json       posição de cada ícone no atlas

Uso: python3 tools/art/make_ui.py
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_scenery import INK, Canvas, hexc, ramp, shade  # noqa: E402

ROOT = Path(__file__).resolve().parents[2] / "game"

# --- Taça do campeão --------------------------------------------------------------
def trophy():
    """Taça dourada de duas alças sobre pedestal escuro com plaqueta, luz do
    alto à esquerda e brilho vertical na copa."""
    W, H = 48, 64
    gold = [hexc("fff6c0"), hexc("ffe066"), hexc("f5b82a"), hexc("c47f12"), hexc("7a4608")]
    c = Canvas(W, H)
    cx = W / 2
    # Copa: meia elipse larga em cima, afinando até a haste.
    top, cup_h = 6, 26
    for y in range(top, top + cup_h):
        t = (y - top) / cup_h
        half = 15 * math.sqrt(max(0.0, 1 - t * t)) + 2
        for x in range(int(cx - half), int(cx + half) + 1):
            u = (x + 0.5 - cx) / half
            light = -u * 0.8 + 0.3 - t * 0.35
            idx = 0 if light > 0.75 else 1 if light > 0.35 else 2 if light > -0.15 else 3 if light > -0.6 else 4
            c.set(x, y, gold[idx])
    # Boca da taça: elipse escura por dentro com aro claro.
    for x in range(int(cx - 16), int(cx + 17)):
        c.set(x, top, gold[1])
    for x in range(int(cx - 14), int(cx + 15)):
        c.set(x, top + 1, gold[4])
        if abs(x + 0.5 - cx) < 11:
            c.set(x, top + 2, gold[3])
    # Alças: arcos dos dois lados.
    for side in (-1, 1):
        for a in range(0, 181, 6):
            r = math.radians(a - 90)
            hx = cx + side * (16 + 6 * math.cos(r))
            hy = top + 10 + 7 * math.sin(r)
            c.set(hx, hy, gold[2 if side < 0 else 3])
            c.set(hx + side, hy, gold[3 if side < 0 else 4])
    # Haste e nó.
    c.rect(cx - 2, top + cup_h, cx + 1, top + cup_h + 7, gold[2])
    c.rect(cx - 2, top + cup_h, cx - 2, top + cup_h + 7, gold[1])
    c.rect(cx + 1, top + cup_h, cx + 1, top + cup_h + 7, gold[3])
    c.rect(cx - 5, top + cup_h + 3, cx + 4, top + cup_h + 4, gold[2])
    c.rect(cx - 5, top + cup_h + 3, cx + 4, top + cup_h + 3, gold[1])
    # Pé dourado.
    base_y = top + cup_h + 8
    for i, y in enumerate(range(base_y, base_y + 4)):
        half = 6 + i * 2
        for x in range(int(cx - half), int(cx + half)):
            c.set(x, y, gold[1 if x < cx - half + 3 else 2 if x < cx + half - 4 else 3])
    # Pedestal escuro com plaqueta.
    ped_top = base_y + 4
    dark = [hexc("4a4f5c"), hexc("30343d"), hexc("1d2027")]
    c.rect(cx - 15, ped_top, cx + 14, H - 3, dark[1])
    c.rect(cx - 15, ped_top, cx + 14, ped_top, dark[0])
    c.rect(cx + 12, ped_top + 1, cx + 14, H - 3, dark[2])
    c.rect(cx - 8, ped_top + 5, cx + 7, ped_top + 9, gold[3])
    c.rect(cx - 7, ped_top + 6, cx + 6, ped_top + 8, gold[2])
    c.rect(cx - 4, ped_top + 7, cx + 3, ped_top + 7, gold[4])
    # Brilho vertical na copa.
    for y in range(top + 4, top + 18):
        c.set(cx - 8, y, gold[0])
    c.set(cx - 7, top + 5, gold[0])
    c.outline()
    return c


# --- Ícones ---------------------------------------------------------------------
def icon(kind):
    n = 24
    c = Canvas(n, n)
    metal = ramp(hexc("9aa3b2"))
    if kind == "engine":
        c.rect(5, 9, 19, 19, metal[2])
        c.rect(5, 9, 19, 9, metal[0])
        c.rect(5, 19, 19, 19, metal[4])
        for i in range(3):
            x = 6 + i * 5
            c.rect(x, 4, x + 3, 8, metal[1])
            c.rect(x, 4, x + 3, 4, metal[0])
            c.rect(x + 3, 4, x + 3, 8, metal[3])
        c.rect(7, 12, 17, 13, metal[4])
        c.rect(7, 15, 17, 16, metal[4])
        c.ball(4, 15, 3.5, ramp(hexc("5a6070")))
        c.rect(19, 12, 21, 14, metal[3])
    elif kind == "gearbox":
        gate = hexc("c8ced8")
        for x in (6, 12, 18):
            c.rect(x, 5, x, 19, gate)
        c.rect(6, 12, 18, 12, gate)
        c.rect(12, 12, 12, 20, metal[3])
        c.ball(12, 8, 4.5, ramp(hexc("e8361c")))
    elif kind in ("dry_tires", "wet_tires"):
        tire = ramp(hexc("3a3d45"))
        c.ball(12, 12, 10.5, tire)
        c.ball(12, 12, 5.5, ramp(hexc("c8ced8")))
        c.ball(12, 12, 2.0, ramp(hexc("5a6070")))
        if kind == "wet_tires":
            for a in range(0, 360, 30):
                r = math.radians(a)
                c.set(12 + math.cos(r) * 9, 12 + math.sin(r) * 9, tire[4])
                c.set(12 + math.cos(r) * 8, 12 + math.sin(r) * 8, tire[4])
            drop = ramp(hexc("3fa9ff"))
            c.poly([(19, 13), (16.5, 18), (21.5, 18)], drop[1])
            c.ball(19, 19, 2.6, drop)
        else:
            for a in range(200, 260, 6):
                r = math.radians(a)
                c.set(12 + math.cos(r) * 9, 12 + math.sin(r) * 9, tire[0])
            c.ball(19, 5, 3.0, ramp(hexc("ffd23f")))
    elif kind == "nitro":
        bottle = ramp(hexc("2f7fe0"))
        c.rect(8, 6, 15, 21, bottle[2])
        c.rect(8, 6, 9, 21, bottle[1])
        c.rect(14, 6, 15, 21, bottle[3])
        c.rect(10, 7, 10, 19, bottle[0])
        c.rect(10, 2, 13, 5, metal[2])
        c.rect(14, 3, 17, 3, metal[3])
        c.rect(8, 11, 15, 13, hexc("f4f4f4"))
        c.rect(9, 12, 14, 12, hexc("e8361c"))
        flame = [hexc("ffe14d"), hexc("ff8a00")]
        c.poly([(17, 4), (22, 1), (20, 5), (23, 6), (18, 6)], flame[1])
        c.set(19, 4, flame[0])
        c.set(20, 4, flame[0])
    elif kind == "body":
        plate = ramp(hexc("8a96a8"))
        c.poly([(4, 4), (20, 4), (20, 12), (12, 21), (4, 12)], plate[2])
        c.poly([(4, 4), (12, 4), (12, 21), (4, 12)], plate[1])
        c.rect(4, 4, 20, 4, plate[0])
        for x, y in ((7, 7), (17, 7), (12, 16)):
            c.set(x, y, plate[4])
        c.rect(11, 8, 13, 13, hexc("ffd23f"))
    elif kind == "repair":
        w = ramp(hexc("c8ced8"))
        c.line(6, 18, 15, 9, w[2], 3)
        c.ball(16.5, 7.5, 4.5, w)
        c.rect(16, 5, 18, 8, None)
        c.ball(6, 18, 2.2, w)
    elif kind == "back":
        a = ramp(hexc("ffd23f"))
        c.poly([(4, 12), (12, 4), (12, 9), (20, 9), (20, 15), (12, 15), (12, 20)], a[2])
        c.rect(12, 9, 20, 9, a[0])
    elif kind.startswith("w_"):
        weather_icon(c, *kind[2:].split("+"))
        return c
    c.outline()
    return c


# Céu de cada período (alto e baixo), nos ícones que não são do meio do dia.
PERIOD_SKY = {
    "morning": ("7f9ad8", "ffd0b0"), "afternoon": ("5a4a92", "ff8a3a"), "night": ("0c1230", "2a3668"),
}


def low_sun(c, period, x):
    """Sol nascendo ou se pondo, meio escondido pelos morros."""
    color = hexc("ffe27a" if period == "morning" else "ff5a2a")
    for a in range(180, 361, 30):
        r = math.radians(a)
        c.set(x + math.cos(r) * 7.5, 18 + math.sin(r) * 7.5, color)
    c.ball(x, 18, 5, ramp(color))


def mix(a, b, t):
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


# Climas combinados: o ícone do principal, com vento ou neblina embaixo.
MIXES = {
    "rain_wind": ("rain", "wind"), "storm_wind": ("storm", "wind"), "snow_wind": ("snow", "wind"),
    "hot_sun_wind": ("hot_sun", "wind"), "rain_fog": ("rain", "fog"),
}


def weather_icon(c, w, period=""):
    n = 24
    w, extra = MIXES.get(w, (w, ""))
    sky = {
        "clear": "3f8fe8", "hot_sun": "f0a040", "cloudy": "6f9cc8", "rain": "5a6b80", "storm": "353d4c",
        "snow": "8fa6bf", "fog": "9aa4ad", "night": "141c3d", "windy": "9a9a86",
    }[w]
    top, bot = hexc(sky), shade(hexc(sky), 0.35)
    if period:
        high, low = (hexc(k) for k in PERIOD_SKY[period])
        amount = 1.0 if w == "clear" else 0.65
        top, bot = mix(top, high, amount), mix(bot, low, amount)
    for y in range(n):
        t = y / (n - 1)
        for x in range(n):
            col = tuple(round(a + (b - a) * t) for a, b in zip(top, bot))
            c.set(x, y, col)
    if period in ("morning", "afternoon"):
        low_sun(c, period, 12 if w == "clear" else 6)
    elif period == "night":
        c.ball(20, 5, 2.6, ramp(hexc("f2f0d0")))
        for x, y in ((3, 3), (12, 2), (3, 14)):
            c.set(x, y, hexc("ffffff"))
    hills = ramp(hexc({"snow": "e8eef4", "hot_sun": "b8803c"}.get(w, "3b8f47")))
    for x in range(n):
        hy = 19 + round(math.sin(x * 0.5) * 1.5)
        c.rect(x, hy, x, n - 1, hills[2] if "night" not in (w, period) else shade(hills[2], -0.6))
    cloud = hexc("eef2f6") if w not in ("storm",) else hexc("6b7484")
    cloud = ramp(shade(cloud, -0.35) if period == "night" else cloud)
    sun = ramp(hexc("ffd23f"))
    if w == "clear" and not period:
        c.ball(12, 10, 5, sun)
        for a in range(0, 360, 45):
            r = math.radians(a)
            c.set(12 + math.cos(r) * 8, 10 + math.sin(r) * 8, sun[1])
    if w == "hot_sun":
        for a in range(0, 360, 30):
            r = math.radians(a)
            for d in (8.5, 9.5):
                c.set(12 + math.cos(r) * d, 10 + math.sin(r) * d, hexc("fff4c0"))
        c.ball(12, 10, 6.5, sun)
        c.ball(12, 10, 4.5, [hexc("fffbe6")] * 5)
    if w == "cloudy" and not period:
        c.ball(16, 7, 4, sun)
    if w == "night":
        c.ball(14, 8, 5, ramp(hexc("f2f0d0")))
        c.ball(16.5, 6.5, 4.2, [top] * 5)
        for x, y in ((4, 4), (7, 12), (20, 14), (3, 15)):
            c.set(x, y, hexc("ffffff"))
    if w in ("cloudy", "rain", "storm", "snow"):
        c.ball(8, 10, 4, cloud)
        c.ball(13, 8, 5, cloud)
        c.ball(17, 11, 3.5, cloud)
        c.rect(5, 11, 19, 13, cloud[2])
    if w == "rain":
        for x in (7, 11, 15, 19):
            c.line(x, 15, x - 1, 18, hexc("9fd0ff"))
    if w == "windy":
        # Três rajadas que se enrolam na ponta e folhas levadas por elas.
        gust = hexc("f4f0e2")
        for x0, x1, y, up in ((3, 15, 7, True), (5, 19, 11, True), (3, 13, 15, False)):
            c.line(x0, y, x1, y, gust)
            d = -1 if up else 1
            for dx, dy in ((1, 1), (2, 2), (1, 3), (0, 3)):
                c.set(x1 + dx, y + d * dy, gust)
        for x, y in ((5, 4), (18, 15), (10, 13), (20, 6)):
            c.rect(x, y, x + 1, y, hexc("8a5a2a"))
    if w == "storm":
        c.poly([(13, 13), (10, 18), (12, 18), (10, 22), (15, 16), (13, 16), (15, 13)], sun[1])
    if w == "snow":
        for x, y in ((7, 16), (12, 17), (17, 16), (9, 20), (15, 20)):
            c.set(x, y, hexc("ffffff"))
            c.set(x + 1, y, hexc("ffffff"))
    if w == "fog":
        for i, y in enumerate((7, 11, 15)):
            c.rect(3 + i * 2, y, 20 - i, y + 1, hexc("e4e8ec"))
    if extra == "wind":
        gust = hexc("f4f0e2")
        for x0, x1, y in ((2, 9, 16), (4, 16, 20)):
            c.line(x0, y, x1, y, gust)
            for dx, dy in ((1, 1), (2, 2), (1, 3), (0, 3)):
                c.set(x1 + dx, y - dy, gust)
            c.line(x0, y + 1, x1, y + 1, hexc("56606e"))
    if extra == "fog":
        for i, y in enumerate((17, 20)):
            c.rect(2 + i * 3, y, 18 + i * 3, y + 1, hexc("e4e8ec"))
    # moldura
    for i in range(n):
        for p in ((i, 0), (i, n - 1), (0, i), (n - 1, i)):
            c.set(p[0], p[1], INK)


ICONS = [
    "engine", "gearbox", "dry_tires", "wet_tires", "nitro", "body", "repair", "back",
    "w_clear", "w_cloudy", "w_rain", "w_storm", "w_snow", "w_fog", "w_night",
    "w_hot_sun", "w_windy", "w_clear+morning", "w_clear+afternoon",
] + [
    f"w_{w}+{period}"
    for w in ("cloudy", "rain", "storm", "snow", "fog", "windy")
    for period in ("morning", "afternoon", "night")
] + [f"w_{w}" for w in MIXES] + [
    # O sol forte com vento só existe de dia: depois vira ventania.
    f"w_{w}+{period}"
    for w in MIXES if w != "hot_sun_wind"
    for period in ("morning", "afternoon", "night")
]


def save(canvas, path):
    img = Image.new("RGBA", (canvas.w, canvas.h), (0, 0, 0, 0))
    for y in range(canvas.h):
        for x in range(canvas.w):
            p = canvas.px[y][x]
            if p is not None:
                img.putpixel((x, y), p + (255,))
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    return img


def main():
    ui = ROOT / "assets/ui"
    save(trophy(), ui / "trophy.png")
    cols = 8
    sheet = Image.new("RGBA", (cols * 24, ((len(ICONS) + cols - 1) // cols) * 24), (0, 0, 0, 0))
    regions = {}
    for i, k in enumerate(ICONS):
        tmp = ROOT / "assets/ui/_tmp.png"
        img = save(icon(k), tmp)
        x, y = (i % cols) * 24, (i // cols) * 24
        sheet.alpha_composite(img, (x, y))
        regions[k] = [x, y, 24, 24]
        tmp.unlink()
    sheet.save(ui / "icons.png")
    (ROOT / "data/ui_icons.json").write_text(json.dumps(regions, sort_keys=True) + "\n")
    print(f"{len(ICONS)} ícones")


if __name__ == "__main__":
    main()
