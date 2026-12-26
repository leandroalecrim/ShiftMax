#!/usr/bin/env python3
"""Gera a identidade visual dos menus: placas de estrada do Shift Max.

Saídas (em game/assets/ui/):
  logo.png        placa de rodovia com SHIFT MAX e o escudo BR 26
  logo_small.png  a mesma placa, pequena, para o alto dos menus
  signs.png       placas para esticar em nove partes, uma por cor, em duas
                  larguras de moldura (30x30 cada; ver UiKit.board)
  shield.png      escudo de rodovia em branco, para o número da BR
  diamond.png     losango amarelo de advertência (oficina)
  menu_sky.png    céu do entardecer com serras; o sol fica no meio
  lot_wall.png    parede de concreto (ladrilho)
  lot_stripe.png  faixa zebrada de garagem (ladrilho)
  lot_floor.png   piso de asfalto (ladrilho)

Tudo é desenhado ampliado e reduzido com limiar, sem suavização.

Uso: python3 tools/art/make_signs.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "game/assets/ui"
SS = 4  # ampliação usada para desenhar as formas
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def rgb(code):
    return tuple(int(code[i : i + 2], 16) for i in (0, 2, 4)) + (255,)


INK, WHITE = rgb("14161a"), rgb("eef6ee")
GREEN, GREEN_DARK, GREEN_LIGHT = rgb("0a6b3f"), rgb("07502f"), rgb("1f8f58")
YELLOW = rgb("ffc726")
# Placas de signs.png, na ordem de UiKit.Sign: (fundo, filete).
SIGNS = [
    (GREEN, WHITE),
    (YELLOW, INK),
    (rgb("1c5fb0"), WHITE),
    (rgb("b3262b"), WHITE),
    (rgb("4b525c"), rgb("9aa3ad")),
    (rgb("23262d"), WHITE),
]
SKY = ["1b1f4a", "3d2c6b", "8a3b78", "e0605c", "ffa94f", "ffd98a"]


# --- Formas -----------------------------------------------------------------
def shape(size, draw):
    """Máscara de 1 bit do que [draw] desenha, em coordenadas ampliadas."""
    big = Image.new("L", (size[0] * SS, size[1] * SS), 0)
    draw(ImageDraw.Draw(big))
    return big.resize(size, Image.BOX).point(lambda v: 255 if v >= 128 else 0)


def rounded(img, box, radius, color):
    x0, y0, x1, y1 = (v * SS for v in box)
    area = [x0, y0, x1 - 1, y1 - 1]
    mask = shape(img.size, lambda d: d.rounded_rectangle(area, radius * SS, fill=255))
    img.paste(color, (0, 0), mask)


def polygon(img, points, color):
    big = [(x * SS, y * SS) for x, y in points]
    img.paste(color, (0, 0), shape(img.size, lambda d: d.polygon(big, fill=255)))


def plate(img, box, face, edge, radius=5, inset=2):
    """Placa: sombra, contorno preto, fundo e filete a [inset] da borda."""
    x0, y0, x1, y1 = box
    rounded(img, (x0 + 2, y0 + 3, x1 + 2, y1 + 3), radius, INK)
    rounded(img, (x0 - 1, y0 - 1, x1 + 1, y1 + 1), radius + 1, INK)
    rounded(img, box, radius, face)
    n = inset
    rounded(img, (x0 + n, y0 + n, x1 - n, y1 - n), max(1, radius - n), edge)
    n += 1
    rounded(img, (x0 + n, y0 + n, x1 - n, y1 - n), max(1, radius - n), face)


# --- Letras do logotipo -------------------------------------------------------
def arc(cx, cy, rx, ry, start, end, steps=28):
    out = []
    for i in range(steps + 1):
        a = math.radians(start + (end - start) * i / steps)
        out.append((cx + rx * math.cos(a), cy + ry * math.sin(a)))
    return out


def strokes(letter, w):
    """Traços da letra numa caixa de largura [w] e altura 1."""
    if letter == "S":
        half = w / 2
        top = arc(half, 0.27, half, 0.27, -25, -180) + arc(half, 0.27, half, 0.23, 180, 90, 14)
        low = arc(half, 0.73, half, 0.23, -90, 0, 14) + arc(half, 0.73, half, 0.27, 0, 155)
        return [top + low]
    return {
        "H": [[(0, 0), (0, 1)], [(w, 0), (w, 1)], [(0, 0.5), (w, 0.5)]],
        "I": [[(0, 0), (0, 1)]],
        "F": [[(w, 0), (0, 0), (0, 1)], [(0, 0.48), (w * 0.86, 0.48)]],
        "T": [[(0, 0), (w, 0)], [(w / 2, 0), (w / 2, 1)]],
        "M": [[(0, 1), (0, 0), (w / 2, 0.62), (w, 0), (w, 1)]],
        "A": [[(0, 1), (w / 2, 0), (w, 1)], [(w * 0.2, 0.68), (w * 0.8, 0.68)]],
        "X": [[(0, 0), (w, 1)], [(w, 0), (0, 1)]],
    }[letter]


def word(size, text, x, y, height, stroke, width=0.52, gap=5):
    """Máscara de [text] em letras de placa; devolve também onde termina."""
    inner = height - stroke
    big = Image.new("L", (size[0] * SS, size[1] * SS), 0)
    draw = ImageDraw.Draw(big)
    r = stroke * SS / 2
    for ch in text:
        if ch == " ":
            x += gap * 3
            continue
        w = 0 if ch == "I" else width * (1.25 if ch == "M" else 1)
        for path in strokes(ch, w):
            pts = [
                ((x + stroke / 2 + px * inner) * SS, (y + stroke / 2 + py * inner) * SS)
                for px, py in path
            ]
            draw.line(pts, fill=255, width=int(stroke * SS), joint="curve")
            if ch != "S":  # pontas quadradas
                for ex, ey in (pts[0], pts[-1]):
                    draw.rectangle([ex - r, ey - r, ex + r - 1, ey + r - 1], fill=255)
        x += w * inner + stroke + gap
    return big.resize(size, Image.BOX).point(lambda v: 255 if v >= 128 else 0), x - gap


SHIELD = [(-14, 2), (-9, 0), (0, 3), (9, 0), (14, 2), (15, 14), (10, 24), (0, 31), (-10, 24)]
SHIELD += [(-15, 14)]


def shield(img, cx, y, scale):
    mid = 15.5
    for grow, color in ((1.12, INK), (1.0, WHITE), (0.86, INK), (0.76, WHITE)):
        s = scale * grow
        pts = [(cx + px * s, y + mid * scale + (py - mid) * s) for px, py in SHIELD]
        polygon(img, pts, color)


# Algarismos e letras do escudo do logotipo.
SMALL = {
    "B": ["###.", "#..#", "###.", "#..#", "###."],
    "R": ["###.", "#..#", "###.", "#.#.", "#..#"],
}
DIGITS = {
    "2": ["#####.", "....##", "....##", ".####.", "##....", "##....", "######"],
    "6": [".####.", "##....", "##....", "#####.", "##..##", "##..##", ".####."],
}


def stamp(img, x, y, glyphs, text, color):
    for ch in text:
        for j, row in enumerate(glyphs[ch]):
            for i, v in enumerate(row):
                if v == "#":
                    img.putpixel((x + i, y + j), color)
        x += len(glyphs[ch][0]) + 1


def logo():
    size = (318, 82)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    plate(img, (2, 2, 314, 78), GREEN, WHITE, 8)
    shield(img, 30, 18, 1.3)
    stamp(img, 26, 27, SMALL, "BR", INK)
    stamp(img, 24, 36, DIGITS, "26", INK)
    end = word(size, "SHIFT MAX", 0, 20, 38, 8)[1]
    x = round(182 - end / 2)
    mask = word(size, "SHIFT MAX", x, 20, 38, 8)[0]
    img.paste(GREEN_DARK, (2, 2), mask)
    img.paste(WHITE, (0, 0), mask)
    ImageDraw.Draw(img).line([(x, 64), (x + int(end) - 1, 64)], fill=GREEN_LIGHT)
    return img


def logo_small():
    size = (124, 31)
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    plate(img, (2, 2, 120, 27), GREEN, WHITE, 5)
    end = word(size, "SHIFT MAX", 0, 8, 13, 3, 0.62, 3)[1]
    x = round(61 - end / 2)
    img.paste(WHITE, (0, 0), word(size, "SHIFT MAX", x, 8, 13, 3, 0.62, 3)[0])
    return img


def signs():
    tile = 30
    sheet = Image.new("RGBA", (tile * len(SIGNS), tile * 2), (0, 0, 0, 0))
    for i, (face, edge) in enumerate(SIGNS):
        for row, inset in enumerate((2, 1)):
            img = Image.new("RGBA", (tile, tile), (0, 0, 0, 0))
            plate(img, (2, 2, 22, 22), face, edge, 5 - row, inset)
            sheet.paste(img, (i * tile, row * tile))
    return sheet


def shield_blank():
    img = Image.new("RGBA", (46, 48), (0, 0, 0, 0))
    shield(img, 23, 3, 1.35)
    return img


def diamond():
    n = 116
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    c = n / 2
    for r, color in ((57, INK), (55, YELLOW), (51, INK), (49, YELLOW)):
        polygon(img, [(c, c - r), (c + r, c), (c, c + r), (c - r, c)], color)
    return img


# --- Fundos --------------------------------------------------------------------
def hills(img, base, height, color, seed):
    rng = random.Random(seed)
    waves = [
        (rng.uniform(0.006, 0.05), rng.uniform(0, 6), rng.uniform(0.3, 1)) for _ in range(5)
    ]
    draw = ImageDraw.Draw(img)
    for x in range(img.width):
        h = sum(math.sin(x * f + p) * a / (1 + f * 30) for f, p, a in waves)
        draw.line([(x, int(base - height * (0.5 + h * 0.5))), (x, img.height)], fill=color)


def menu_sky():
    w, h = 960, 158
    img = Image.new("RGBA", (w, h))
    px = img.load()
    colors = [rgb(c) for c in SKY]
    last = len(colors) - 1
    for y in range(h):
        t = y / (h - 1) * last
        i = min(last - 1, int(t))
        for x in range(w):
            on = t - i > (BAYER[y % 4][x % 4] + 0.5) / 16
            px[x, y] = colors[i + 1] if on else colors[i]
    # O sol fica um pouco à direita do meio, onde a estrada some.
    cx, cy, r = w // 2 + 46, h - 14, 22
    area = [(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS]
    img.paste(rgb("fff0b0"), (0, 0), shape((w, h), lambda d: d.ellipse(area, fill=255)))
    hills(img, h - 6, 26, rgb("8c4470"), 3)
    hills(img, h + 4, 20, rgb("54305c"), 8)
    return img


def speckled(size, base, marks, count, seed):
    img = Image.new("RGBA", size, rgb(base))
    rng = random.Random(seed)
    for _ in range(count):
        at = (rng.randrange(size[0]), rng.randrange(size[1]))
        img.putpixel(at, rgb(marks[rng.randrange(len(marks))]))
    return img


def lot_wall():
    img = speckled((64, 64), "2b2e36", ["30343d"], 80, 4)
    draw = ImageDraw.Draw(img)
    draw.line([(0, 62), (63, 62)], fill=rgb("20232a"))
    draw.line([(0, 63), (63, 63)], fill=rgb("363a44"))
    return img


def lot_stripe():
    """Faixa amarela e preta com contorno em cima e embaixo (16x14)."""
    img = Image.new("RGBA", (16, 14), INK)
    for y in range(12):
        for x in range(16):
            if (x + y) % 16 >= 8:
                img.putpixel((x, y + 1), YELLOW)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    art = {
        "logo": logo(),
        "logo_small": logo_small(),
        "signs": signs(),
        "shield": shield_blank(),
        "diamond": diamond(),
        "menu_sky": menu_sky(),
        "lot_wall": lot_wall(),
        "lot_stripe": lot_stripe(),
        "lot_floor": speckled((64, 64), "34363f", ["3d404a", "2c2e36"], 90, 9),
    }
    for name, img in art.items():
        img.save(OUT / f"{name}.png")
        print(name, img.size)


if __name__ == "__main__":
    main()
