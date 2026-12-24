#!/usr/bin/env python3
"""Gera os bônus que flutuam sobre a pista (pixel art 16-bit).

Uma linha por bônus, na ordem de RoadBonus.Kind, e uma coluna por quadro:
  0 nitro     cilindro azul com um raio na faixa branca e um brilho que passa
  1 dinheiro  moeda de ouro girando
  2 turbo     duas setas para a frente que acendem de baixo para cima

Saída: game/assets/sprites/bonus.png

Uso: python3 tools/art/make_bonus.py [--preview arquivo.png]
"""
import math
import sys
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/sprites/bonus.png"
CELL = 48
FRAMES = 8
INK = (16, 16, 24, 255)
CX = CELL / 2

BLUE = [(206, 238, 255), (110, 196, 255), (48, 140, 240), (28, 92, 196), (18, 54, 130)]
STEEL = [(240, 246, 250), (190, 200, 212), (132, 144, 160), (84, 94, 110)]
LABEL = [(255, 255, 255), (232, 240, 248), (196, 208, 222), (150, 164, 184)]
GOLD = [(255, 250, 190), (255, 222, 84), (244, 178, 36), (196, 124, 20), (132, 76, 16)]
HOT = [(255, 252, 214), (255, 214, 74), (255, 138, 28), (226, 62, 24)]
COLD = [(255, 176, 88), (232, 96, 30), (176, 48, 22), (118, 26, 20)]

BOLT = ["....###", "...###.", "..###..", ".######", "...###.", "..###..", ".###...", ".#....."]
DOLLAR = ["...##...", ".######.", "##.##.##", "##.##...", ".######.", "...##.##",
          "##.##.##", ".######.", "...##..."]


def bit(rows, u, v):
    """O ponto (u, v), de 0 a 1, cai num pixel aceso do desenho?"""
    if not (0 <= u < 1 and 0 <= v < 1):
        return False
    row = rows[int(v * len(rows))]
    return row[int(u * len(row))] == "#"


def ramp(colors, t):
    return colors[max(0, min(len(colors) - 1, int(t * len(colors))))] + (255,)


def cylinder_shade(u):
    """Sombra de um cilindro iluminado da esquerda; u de -1 a 1."""
    return min(0.99, abs(u + 0.35) / 1.35)


def nitro(px, frame):
    shine = -1.4 + 2.8 * frame / (FRAMES - 1)
    for y in range(3, 46):
        if y < 8:
            half, colors = 3.5, STEEL  # válvula
        elif y < 11:
            half, colors = 5.5, STEEL  # gola
        elif y < 19:
            half = 9.5 * math.sqrt(1 - ((19 - y) / 9.5) ** 2)  # ombro
            colors = BLUE
        else:
            half, colors = 9.5, BLUE
        if 24 <= y < 37:
            colors = LABEL
        if y >= 43:
            half, colors = 8.5, STEEL
        for x in range(CELL):
            u = (x + 0.5 - CX) / half
            if abs(u) > 1:
                continue
            t = cylinder_shade(u)
            if y >= 11 and abs(u - shine + (y - 28) * 0.02) < 0.16:
                t = 0.0
            c = ramp(colors, t)
            if 25 <= y < 36 and bit(BOLT, (x - 19.5) / 9, (y - 25) / 11):
                c = (255, 120, 24, 255) if y < 31 else (226, 62, 24, 255)
            px[x, y] = c
    # Alça da válvula.
    for x in range(17, 31):
        px[x, 3] = ramp(STEEL, abs(x - 21) / 12)


def coin(px, frame):
    turn = math.cos(math.pi * frame / FRAMES)
    r = 20.0
    half = max(2.5, r * abs(turn))
    edge = 3.0 * math.sqrt(1 - turn * turn)  # espessura vista de lado
    side = -1 if turn > 0 else 1
    for y in range(CELL):
        v = (y + 0.5 - CX) / r
        if abs(v) > 1:
            continue
        w = math.sqrt(1 - v * v)
        for x in range(CELL):
            dx = x + 0.5 - CX
            if abs(dx - side * edge) <= half * w:
                px[x, y] = ramp(GOLD, 0.62 + 0.3 * (y % 4 < 2))
        for x in range(CELL):
            u = (x + 0.5 - CX) / half
            d = math.hypot(u, v)
            if d > 1:
                continue
            light = (u * (1 if turn > 0 else -1) + v) * 0.35 + 0.42
            if d > 0.84:
                c = ramp(GOLD, light * 0.75)
            elif d > 0.74:
                c = ramp(GOLD, 0.7)
            else:
                c = ramp(GOLD, 0.22 + light * 0.4)
                if bit(DOLLAR, (u + 0.5), (v + 0.55) / 1.1):
                    c = ramp(GOLD, 0.95)
                elif bit(DOLLAR, u + 0.5 + 0.06, (v + 0.55) / 1.1 + 0.05):
                    c = ramp(GOLD, 0.0)
            px[x, y] = c


def turbo(px, frame):
    # Duas setas grossas; o brilho sobe da de baixo para a de cima.
    for k, top in enumerate((24, 5)):
        phase = (frame / FRAMES - 0.35 * k) % 1.0
        colors = HOT if phase < 0.5 else COLD
        for x in range(4, 44):
            d = abs(x + 0.5 - CX)
            y0 = top + int(d * 0.62)
            for y in range(y0, y0 + 11):
                px[x, y] = ramp(colors, (y - y0) / 11)


def outline(img):
    """Contorno escuro de 1 pixel em volta do desenho."""
    src = img.copy().load()
    px = img.load()
    for y in range(CELL):
        for x in range(CELL):
            if src[x, y][3]:
                continue
            near = [(x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)]
            if any(0 <= a < CELL and 0 <= b < CELL and src[a, b][3] for a, b in near):
                px[x, y] = INK


def main():
    sheet = Image.new("RGBA", (CELL * FRAMES, CELL * 3), (0, 0, 0, 0))
    for row, paint in enumerate((nitro, coin, turbo)):
        for frame in range(FRAMES):
            cell = Image.new("RGBA", (CELL, CELL), (0, 0, 0, 0))
            paint(cell.load(), frame)
            outline(cell)
            sheet.paste(cell, (frame * CELL, row * CELL))
    sheet.save(OUT)
    if "--preview" in sys.argv:
        big = Image.new("RGBA", sheet.size, (104, 104, 114, 255))
        big.alpha_composite(sheet)
        big.resize((sheet.width * 3, sheet.height * 3), 0).save(sys.argv[-1])


if __name__ == "__main__":
    main()
