#!/usr/bin/env python3
"""Gera a arte dos cartões-postais da viagem entre estados (TravelCutscene).

- travel_stamp.png (84x40): carimbo do correio, para o cartão-postal.
- postcards.png + data/postcards.json: céu e chão do cartão de cada estado; os
  marcos (landmarks.png) vão por cima.

O mapa e o avião vêm de make_brazil_map.py.

Uso: python3 tools/art/make_travel.py
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "game"
UI = ROOT / "assets/ui"
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _hash(ix, iy, seed):
    n = (ix * 374761393 + iy * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def _noise(x, y, seed):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = _hash(ix, iy, seed), _hash(ix + 1, iy, seed)
    c, d = _hash(ix, iy + 1, seed), _hash(ix + 1, iy + 1, seed)
    return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy


def fbm(x, y, seed, octaves=4):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total += _noise(x, y, seed + o * 31) * amp
        norm += amp
        x, y, amp = x * 2.03, y * 2.03, amp * 0.5
    return total / norm


def _mix(a, b, t):
    return a + (b - a) * t


# --- Carimbo ------------------------------------------------------------------

def make_stamp():
    img = Image.new("RGBA", (84, 40), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    ink = (34, 40, 96, 255)
    draw.ellipse((0, 0, 39, 39), outline=ink, width=2)
    draw.ellipse((5, 5, 34, 34), outline=ink)
    for k in range(5):
        for x in range(41, 84):
            y = 8 + k * 6 + round(1.6 * math.sin((x - 41) / 14 * math.tau))
            img.putpixel((x, y), ink)
            img.putpixel((x, y + 1), ink)
    # Falhas de tinta.
    rng = random.Random(5)
    px = img.load()
    for _ in range(150):
        px[rng.randrange(84), rng.randrange(40)] = (0, 0, 0, 0)
    img.save(UI / "travel_stamp.png")


# --- Fundos dos cartões ---------------------------------------------------------

CARD = (256, 112)
GROUND_Y = 90  # horizonte; o marco apoia as bases um pouco abaixo
# região: (céu alto, céu baixo, sol, montanhas ao fundo, chão)
# sol: (x, y, raio, cor) ou None; chão: grass, sand, sea ou plaza.
DAY = ((58, 128, 214), (176, 222, 248))
SCENES = {
    "ba": ((30, 112, 206), (170, 226, 244), (128, 24, 12, (255, 246, 190)), (70, 138, 120), "sea"),
    "pe": ((44, 120, 206), (255, 220, 176), (136, 58, 14, (255, 238, 170)), (110, 150, 130), "sea"),
    "ce": ((206, 92, 74), (255, 214, 130), (134, 60, 16, (255, 246, 196)), (196, 128, 96), "sea"),
    "ma": ((58, 120, 196), (206, 232, 236), None, (126, 158, 140), "sand"),
    "to": ((52, 128, 212), (250, 226, 176), (128, 34, 13, (255, 240, 160)), (184, 128, 92), "sand"),
    "pa": ((72, 128, 176), (204, 228, 224), None, (70, 124, 88), "sea"),
    "am": ((58, 116, 160), (196, 226, 212), None, (52, 112, 76), "sea"),
    "mt": ((60, 124, 206), (252, 214, 150), (124, 40, 14, (255, 238, 160)), (170, 122, 88), "grass"),
    "ms": ((44, 122, 208), (190, 230, 236), None, (92, 146, 104), "sea"),
    "go": ((62, 130, 212), (240, 226, 190), None, (156, 138, 96), "grass"),
    "mg": ((84, 136, 200), (226, 226, 216), None, (104, 134, 126), "grass"),
    "rj": ((30, 120, 210), (150, 226, 240), (128, 26, 12, (255, 246, 190)), (52, 128, 104), "sea"),
    "sp": ((96, 104, 168), (246, 196, 170), (128, 56, 13, (255, 230, 180)), (116, 120, 150), "plaza"),
    "pr": ((92, 142, 190), (222, 230, 226), None, (96, 132, 120), "grass"),
    "sc": (*DAY, None, (92, 140, 140), "sea"),
    "rs": ((70, 120, 190), (252, 220, 180), (132, 56, 13, (255, 236, 176)), (116, 142, 112), "grass"),
}
GROUND = {
    "grass": [(112, 178, 72), (84, 150, 58), (62, 122, 48), (46, 98, 42)],
    "sand": [(238, 202, 128), (222, 180, 104), (200, 154, 82), (174, 128, 66)],
    "sea": [(120, 196, 230), (66, 150, 210), (40, 114, 184), (28, 84, 152)],
    "plaza": [(226, 208, 180), (208, 188, 158), (186, 164, 136), (160, 138, 114)],
}


def _lerp(a, b, t):
    return tuple(round(_mix(p, q, t)) for p, q in zip(a, b))


def _scene(name, index):
    high, low, sun, hills, ground = SCENES[name]
    img = Image.new("RGB", CARD)
    px = img.load()
    bands = [_lerp(high, low, k / 9) for k in range(10)]
    for y in range(GROUND_Y):
        for x in range(CARD[0]):
            # Pontilhado entre as faixas do céu, como nas paletas de 16 bits.
            v = y / (GROUND_Y - 1) * 9
            k = int(v)
            up = v - k > (BAYER4[y % 4][x % 4] + 0.5) / 16
            px[x, y] = bands[min(9, k + up)]
    draw = ImageDraw.Draw(img)
    rng = random.Random(100 + index)
    if sun:
        sx, sy, r, color = sun
        halo = _lerp(color, low, 0.55)
        for y in range(max(0, sy - r - 6), min(GROUND_Y, sy + r + 7)):
            for x in range(max(0, sx - r - 6), min(256, sx + r + 7)):
                d = math.hypot(x - sx, y - sy)
                if d <= r:
                    px[x, y] = color
                elif d < r + 6 and (r + 6 - d) / 6 > (BAYER4[y % 4][x % 4] + 0.5) / 16:
                    px[x, y] = halo
    for _ in range(4):
        cx, cy = rng.randrange(256), rng.randrange(12, 46)
        cloud = _lerp((255, 255, 255), low, 0.15)
        for _ in range(6):
            w, dx = rng.randrange(6, 14), rng.randrange(-20, 20)
            draw.ellipse((cx + dx - w, cy - w // 3 - 1, cx + dx + w, cy + w // 3), fill=cloud)
        draw.line((cx - 24, cy + 4, cx + 24, cy + 4), fill=_lerp(cloud, high, 0.25))
    # Duas linhas de montanhas, a de trás mais clara.
    for layer in range(2):
        tone = _lerp(hills, low, 0.45 - 0.35 * layer)
        for x in range(256):
            n = fbm(x / (34.0 - layer * 10), layer * 9.0, 300 + index)
            h = int((n - 0.25) * (54 - layer * 26))
            for y in range(max(0, GROUND_Y - h), GROUND_Y):
                lit = y - (GROUND_Y - h) < 2
                px[x, y] = _lerp(tone, (255, 255, 255), 0.25) if lit else tone
    tones = GROUND[ground]
    for y in range(GROUND_Y, CARD[1]):
        v = (y - GROUND_Y) / (CARD[1] - GROUND_Y) * 3.4
        for x in range(256):
            k = min(3, int(v))
            if v - k > (BAYER4[y % 4][x % 4] + 0.5) / 16:
                k = min(3, k + 1)
            px[x, y] = tones[k]
    for _ in range(46):
        x, y = rng.randrange(256), rng.randrange(GROUND_Y + 2, CARD[1])
        size = 2 + (y - GROUND_Y) // 4
        if ground == "sea":
            draw.line((x, y, x + size * 2, y), fill=_lerp(tones[0], (255, 255, 255), 0.5))
        elif ground == "grass":
            draw.line((x, y, x, y - size // 2), fill=tones[3])
            draw.line((x + 2, y, x + 2, y - size // 2), fill=tones[0])
        else:
            draw.line((x, y, x + size, y), fill=tones[3])
    return img


def make_postcards():
    columns = 4
    rows = math.ceil(len(SCENES) / columns)
    atlas = Image.new("RGB", (CARD[0] * columns, CARD[1] * rows))
    regions = {}
    for i, name in enumerate(SCENES):
        at = (i % columns * CARD[0], i // columns * CARD[1])
        atlas.paste(_scene(name, i), at)
        regions[name] = [*at, *CARD]
    atlas.save(UI / "postcards.png")
    text = "{\n" + ",\n".join(f"\t{json.dumps(k)}: {v}" for k, v in regions.items()) + "\n}\n"
    (ROOT / "data/postcards.json").write_text(text)


if __name__ == "__main__":
    make_stamp()
    make_postcards()
    print("ok: travel_stamp.png e postcards.png")
