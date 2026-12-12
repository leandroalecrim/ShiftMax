#!/usr/bin/env python3
"""Gera o sprite original do carro visto de trás (pixel art 16-bit).

Saída: game/assets/sprites/car_rear.png com 5 quadros lado a lado
(inclinação -2, -1, 0, 1, 2 para as curvas), cada um com FRAME_W x FRAME_H.

A carroceria e as lanternas usam cores-marcador que o jogo troca em tempo
de execução (CarSprite): assim um único desenho serve para todas as cores
de carro e para lanterna acesa/apagada.

Uso: python3 tools/art/make_cars.py
"""
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/sprites/car_rear.png"
W, H = 80, 44  # desenho
PAD = 3  # margem para contorno e inclinação
FRAME_W, FRAME_H = W + PAD * 2 + 4, H + PAD
LEANS = [-2, -1, 0, 1, 2]

# Marcadores (trocados no jogo)
B0, B1, B2, B3, B4 = (250, 0, 250), (200, 0, 200), (150, 0, 150), (100, 0, 100), (60, 0, 60)
L1, L2, L3 = (0, 250, 0), (0, 180, 0), (0, 110, 0)
# Cores fixas
INK = (16, 16, 22)
TIRE = (30, 30, 36)
TIRE_HI = (62, 62, 72)
TIRE_LO = (20, 20, 24)
GLASS = (26, 38, 58)
GLASS_HI = (76, 104, 140)
GLASS_LO = (16, 24, 38)
BLACK = (22, 22, 28)
FIN = (46, 46, 56)
CHROME = (196, 200, 210)
CHROME_LO = (110, 114, 126)
PLATE = (232, 232, 220)
PLATE_INK = (60, 60, 70)


def blank():
    return [[None] * W for _ in range(H)]


def hline(px, y, x0, x1, c):
    for x in range(max(0, x0), min(W - 1, x1) + 1):
        px[y][x] = c


def rect(px, x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        hline(px, y, x0, x1, c)


def trap(px, y0, y1, top, bottom, colors):
    """Trapézio simétrico; top/bottom = meia-largura; colors por linha (último repete)."""
    for i, y in enumerate(range(y0, y1 + 1)):
        t = (y - y0) / max(1, y1 - y0)
        half = round(top + (bottom - top) * t)
        c = colors[min(i, len(colors) - 1)]
        hline(px, y, 40 - half, 39 + half, c)


def draw_car():
    """Camadas que se inclinam (carroceria) e fixas (pneus)."""
    body = blank()
    fixed = blank()
    # Pneus
    for x0 in (3, 65):
        rect(fixed, x0, 30, x0 + 11, 43, TIRE)
        for y in range(31, 43, 2):
            hline(fixed, y, x0 + 1, x0 + 10, TIRE_LO)
        rect(fixed, x0 + (1 if x0 < 40 else 9), 31, x0 + (2 if x0 < 40 else 10), 42, TIRE_HI)
        hline(fixed, 43, x0, x0 + 11, INK)
    # Cabine e vidro traseiro
    trap(body, 0, 12, 14, 25, [B0, B1, B1, B2])
    trap(body, 2, 11, 11, 21, [GLASS_LO, GLASS])
    for i in range(6):  # reflexo diagonal
        y = 3 + i
        x = 40 - 12 + i - 1
        for dx in range(2):
            if body[y][x + dx] in (GLASS, GLASS_LO):
                body[y][x + dx] = GLASS_HI
        x2 = x + 6
        if body[y][x2] in (GLASS, GLASS_LO):
            body[y][x2] = GLASS_HI
    hline(body, 11, 40 - 21, 39 + 21, B3)
    # Tampa do motor
    trap(body, 12, 17, 28, 38, [B1, B1, B2, B2, B2, B2])
    # Painel traseiro
    rect(body, 1, 17, 78, 29, B2)
    hline(body, 17, 2, 77, B0)
    hline(body, 18, 1, 78, B1)
    rect(body, 1, 19, 2, 29, B3)
    rect(body, 77, 19, 78, 29, B3)
    hline(body, 27, 3, 76, B3)
    hline(body, 28, 1, 78, B2)
    hline(body, 29, 1, 78, B3)
    # Lanternas (inclinadas para fora)
    for side in (-1, 1):
        for y in range(20, 26):
            inner = 26 - (y - 20) // 2
            xs = range(5 + (y - 20) // 3, inner + 1)
            for x in xs:
                c = L2
                if y in (20, 25) or x in (xs[0], xs[-1]):
                    c = L3
                elif y in (22, 23) and xs[0] + 2 <= x <= xs[-1] - 3:
                    c = L1
                body[y][x if side < 0 else 79 - x] = c
    # Faixa preta central com placa
    rect(body, 28, 20, 51, 25, BLACK)
    hline(body, 20, 28, 51, B4)
    rect(body, 32, 25, 47, 29, PLATE_INK)
    rect(body, 33, 26, 46, 28, PLATE)
    for x in range(35, 45, 3):
        body[27][x] = PLATE_INK
    # Para-choque e difusor
    rect(body, 2, 30, 77, 33, B3)
    hline(body, 30, 2, 77, B2)
    rect(body, 15, 34, 64, 38, BLACK)
    for x in range(18, 63, 4):
        rect(body, x, 34, x, 37, FIN)
    for cx in (23, 56):  # escapamentos
        rect(body, cx - 2, 34, cx + 2, 37, CHROME_LO)
        rect(body, cx - 1, 35, cx + 1, 36, INK)
        hline(body, 34, cx - 2, cx + 2, CHROME)
    # Aerofólio
    rect(body, 19, 15, 21, 17, B4)
    rect(body, 58, 15, 60, 17, B4)
    rect(body, 4, 11, 75, 14, B2)
    hline(body, 11, 5, 74, B0)
    hline(body, 12, 4, 75, B1)
    hline(body, 14, 4, 75, B4)
    rect(body, 2, 9, 4, 15, B3)
    rect(body, 75, 9, 77, 15, B3)
    hline(body, 9, 2, 4, B1)
    hline(body, 9, 75, 77, B1)
    return body, fixed


def frame(body, fixed, lean):
    img = [[None] * FRAME_W for _ in range(FRAME_H)]
    ox = PAD + 2
    for y in range(H):
        shift = round(lean * 2.0 * (30 - y) / 29) if y < 30 else 0
        for x in range(W):
            if fixed[y][x]:
                img[y][x + ox] = fixed[y][x]
        for x in range(W):
            if body[y][x]:
                img[y][x + ox + shift] = body[y][x]
    # Contorno escuro de 1 px
    out = [row[:] for row in img]
    for y in range(FRAME_H):
        for x in range(FRAME_W):
            if img[y][x] is None:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < FRAME_W and 0 <= ny < FRAME_H and img[ny][nx]:
                        out[y][x] = INK
                        break
    return out


def main():
    body, fixed = draw_car()
    sheet = Image.new("RGBA", (FRAME_W * len(LEANS), FRAME_H), (0, 0, 0, 0))
    for i, lean in enumerate(LEANS):
        f = frame(body, fixed, lean)
        for y in range(FRAME_H):
            for x in range(FRAME_W):
                if f[y][x]:
                    sheet.putpixel((i * FRAME_W + x, y), f[y][x] + (255,))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    print(f"{OUT.name}: {len(LEANS)} quadros de {FRAME_W}x{FRAME_H}")


if __name__ == "__main__":
    main()
