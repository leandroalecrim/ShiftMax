#!/usr/bin/env python3
"""Gera a barra de rotação e os algarismos de velocidade do HUD (pixel art).

Mesmo estilo do carro de dano (make_damage_car.py): contorno escuro, luz em
cima e à esquerda e quatro tons por cor.

Saídas:
  game/assets/ui/rev_bar.png       um quadro por linha: 0 a SEGMENTS
                                   segmentos acesos
  game/assets/ui/speed_digits.png  algarismos 0 a 9 inclinados, lado a lado

Uso: python3 tools/art/make_speedometer.py [--preview arquivo.png]
"""
import sys
from pathlib import Path

from PIL import Image

UI = Path(__file__).resolve().parents[2] / "game/assets/ui"
SEGMENTS = 18
SEG_W, STEP = 4, 5
MIN_H, MAX_H = 4, 14
BAR_W, BAR_H = 97, 18
SLANT = 3  # linhas para cada pixel de inclinação

INK = (16, 16, 24)
RAIL = (112, 116, 132)
RAIL_LO = (70, 72, 84)
# (claro, médio, escuro, vinco), como em make_damage_car.py.
GREEN = ((150, 244, 140), (57, 211, 83), (28, 150, 70), (14, 88, 52))
YELLOW = ((255, 244, 150), (255, 211, 63), (206, 150, 34), (120, 80, 24))
ORANGE = ((255, 196, 120), (255, 138, 36), (200, 86, 22), (112, 44, 20))
RED = ((255, 132, 112), (240, 50, 42), (160, 24, 36), (84, 12, 28))

DIGIT_W, DIGIT_H = 9, 14
CELL_W, CELL_H = 15, 17  # com inclinação, contorno e sombra
# Cromado: céu claro em cima, linha do horizonte e reflexo embaixo.
CHROME = [(255, 255, 255)] * 4 + [(230, 240, 247)] * 3 + [(140, 164, 196)] + [
    (176, 198, 222)] * 2 + [(206, 222, 238)] * 2 + [(230, 240, 247)] * 2
SEGS = {"0": "abcdef", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd",
        "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abcdfg"}
ONE = ["....##...", "...###...", "..####...", "..#.##..."] + ["....##..."] * 8 + ["..######."] * 2


def ramp_for(i):
    if i >= SEGMENTS - 3:
        return RED
    if i >= SEGMENTS - 5:
        return ORANGE
    return YELLOW if i >= SEGMENTS - 8 else GREEN


def height(i):
    """Cresce devagar no começo e mais rápido no fim, como uma rampa."""
    t = i / (SEGMENTS - 1)
    return round(MIN_H + (MAX_H - MIN_H) * (t * t * 0.6 + t * 0.4))


def mix(a, b, t):
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


def outline(pixels, img, shadow=False):
    """Pinta o contorno em volta dos pixels e depois os pixels."""
    around = [(dx, dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)]
    if shadow:
        around += [(0, 2), (1, 2)]
    for x, y in pixels:
        for dx, dy in around:
            if 0 <= x + dx < img.width and 0 <= y + dy < img.height:
                img.putpixel((x + dx, y + dy), (*INK, 255))
    for (x, y), c in pixels.items():
        img.putpixel((x, y), (*c, 255))


def build_bar(lit):
    img = Image.new("RGBA", (BAR_W, BAR_H))
    pixels = {}
    base = BAR_H - 3  # última linha dos segmentos; o trilho vem embaixo
    for i in range(SEGMENTS):
        ramp, h = ramp_for(i), height(i)
        for row in range(h):  # 0 = embaixo
            for col in range(SEG_W):
                if row == h - 1 or col == 0:
                    tone = 0
                elif col == SEG_W - 1 or row == 0:
                    tone = 2
                else:
                    tone = 1
                if i < lit:
                    color = ramp[tone]
                else:  # apagado: vidro escuro com um resto da cor da faixa
                    color = mix((34, 38, 52), ramp[3], 0.45 if tone else 0.8)
                pixels[(1 + i * STEP + col + row // SLANT, base - row)] = color
    for x in range(1, SEGMENTS * STEP):
        pixels[(x, base + 1)] = RAIL if x < lit * STEP else RAIL_LO
    outline(pixels, img)
    return img


def digit_mask(ch):
    if ch == "1":
        return [[c == "#" for c in row] for row in ONE]
    w, h, on = DIGIT_W, DIGIT_H, SEGS[ch]
    m = [[False] * w for _ in range(h)]

    def fill(x0, x1, y0, y1):
        for y in range(y0, y1):
            for x in range(x0, x1):
                m[y][x] = True

    boxes = {"a": (0, w, 0, 2), "g": (0, w, 6, 8), "d": (0, w, h - 2, h),
             "f": (0, 2, 0, 8), "b": (w - 2, w, 0, 8),
             "e": (0, 2, 6, h), "c": (w - 2, w, 6, h)}
    for s in on:
        fill(*boxes[s])
    # Cantos chanfrados onde a curva vira; pontas soltas ficam retas.
    for x, y, pair in ((0, 0, "af"), (w - 1, 0, "ab"), (0, h - 1, "de"), (w - 1, h - 1, "dc")):
        if set(pair) <= set(on):
            m[y][x] = False
    if ch in "3":
        m[6][0] = m[7][0] = m[6][1] = m[7][1] = False
    if ch in "2":
        m[6][0] = m[7][w - 1] = False
    if ch in "5":
        m[6][w - 1] = m[7][0] = False
    if ch in "8":
        m[7][0] = m[7][w - 1] = False
    return m


def build_digit(ch):
    img = Image.new("RGBA", (CELL_W, CELL_H))
    pixels = {}
    for y, row in enumerate(digit_mask(ch)):
        for x, on in enumerate(row):
            if on:
                pixels[(1 + x + (DIGIT_H - 1 - y) // 4, 1 + y)] = CHROME[y]
    outline(pixels, img, shadow=True)
    return img


def main():
    bar = Image.new("RGBA", (BAR_W, BAR_H * (SEGMENTS + 1)))
    for lit in range(SEGMENTS + 1):
        bar.paste(build_bar(lit), (0, lit * BAR_H))
    digits = Image.new("RGBA", (CELL_W * 10, CELL_H))
    for n in range(10):
        digits.paste(build_digit(str(n)), (n * CELL_W, 0))
    UI.mkdir(parents=True, exist_ok=True)
    bar.save(UI / "rev_bar.png", optimize=True)
    digits.save(UI / "speed_digits.png", optimize=True)
    print(f"rev_bar.png: {bar.width}x{bar.height}, speed_digits.png: {digits.width}x{digits.height}")
    if "--preview" in sys.argv:
        bg = Image.new("RGBA", (160, 84), (70, 110, 180, 255))
        for i, lit in enumerate((0, 10, 18)):
            bg.alpha_composite(bar.crop((0, lit * BAR_H, BAR_W, (lit + 1) * BAR_H)), (4, 2 + i * 20))
        bg.alpha_composite(digits, (4, 64))
        bg.resize((bg.width * 8, bg.height * 8), Image.NEAREST).save(
            sys.argv[sys.argv.index("--preview") + 1]
        )


if __name__ == "__main__":
    main()
