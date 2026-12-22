#!/usr/bin/env python3
"""Gera o cenário da cena de fim de campanha (CampaignEndCutscene): a garagem
em corte e a cidade ao fundo, à noite.

Saídas, em game/assets/sprites:
  garage.png       a garagem em corte (W x H), com a luz acesa em cima e
                   apagada embaixo; a janela é transparente, para a chuva e os
                   relâmpagos aparecerem por ela
  garage_city.png  duas faixas de prédios que se repetem na horizontal: a
                   distante em cima e a próxima embaixo (CITY_W x CITY_H)

A luminária, a porta de enrolar e a chuva se mexem, então são desenhadas pelo
jogo. As medidas abaixo são repetidas em campaign_end_cutscene.gd.

Uso: python3 tools/art/make_garage.py
"""
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "game/assets/sprites"
W, H = 262, 134
WALL = 10  # parede da esquerda
DOOR = 250  # x do vão da porta (o interior vai de WALL a DOOR)
CEIL = 12
LINTEL = 40  # altura do vão da porta
BASE = 104  # encontro da parede do fundo com o piso
SLAB = 126  # borda da laje, na frente
BULB = (130, 41)  # luminária parada
WINDOW = (92, 28, 141, 60)
CITY_W, CITY_H = 480, 100

INK = (12, 12, 18)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47


def box(d, x0, y0, x1, y1, fill, hi=None, lo=None):
    """Caixa com contorno, filete claro em cima e escuro embaixo."""
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=INK)
    if hi:
        d.line([(x0 + 1, y0 + 1), (x1 - 1, y0 + 1)], fill=hi)
    if lo:
        d.line([(x0 + 1, y1 - 1), (x1 - 1, y1 - 1)], fill=lo)


def walls(d):
    # Blocos pintados: claro em cima, faixa da equipe e barrado escuro.
    d.rectangle([WALL, CEIL, DOOR - 1, BASE], fill=(134, 142, 146))
    d.rectangle([WALL, 76, DOOR - 1, BASE], fill=(82, 92, 104))
    for row, y in enumerate(range(CEIL, BASE, 8)):
        low = y >= 76
        d.line([(WALL, y), (DOOR - 1, y)], fill=(70, 79, 90) if low else (118, 126, 131))
        for x in range(WALL + (row % 2) * 9, DOOR, 18):
            d.line([(x, y), (x, y + 7)], fill=(70, 79, 90) if low else (118, 126, 131))
    d.rectangle([WALL, 72, DOOR - 1, 76], fill=(206, 78, 38))
    d.line([(WALL, 77), (DOOR - 1, 77)], fill=(52, 58, 68))
    # Rodapé e piso de cimento com juntas em perspectiva.
    d.rectangle([WALL, BASE - 3, DOOR - 1, BASE], fill=(48, 52, 62))
    d.rectangle([WALL, BASE + 1, W - 1, SLAB], fill=(112, 112, 118))
    d.line([(WALL, BASE + 9), (W - 1, BASE + 9)], fill=(97, 97, 104))
    for x in range(-60, 330, 48):
        cx = 130 + (x - 130) * 0.88
        d.line([(cx, BASE + 1), (x, SLAB)], fill=(97, 97, 104))
    # Manchas de óleo.
    d.ellipse([66, 113, 96, 118], fill=(82, 82, 90))
    d.ellipse([72, 114, 88, 117], fill=(64, 64, 74))


def shell(d):
    """Laje, telhado, parede da esquerda e verga da porta, em corte."""
    cut, cut_hi = (58, 60, 72), (84, 88, 102)
    d.rectangle([0, 4, W - 1, CEIL - 1], fill=cut, outline=INK)
    d.line([(1, 5), (W - 2, 5)], fill=cut_hi)
    d.rectangle([-1, 0, W, 4], fill=(38, 40, 50), outline=INK)
    d.line([(0, 1), (W - 1, 1)], fill=(92, 98, 116))
    d.rectangle([0, CEIL - 1, WALL - 1, SLAB], fill=cut, outline=INK)
    d.line([(1, CEIL), (1, SLAB - 1)], fill=cut_hi)
    d.rectangle([DOOR, CEIL - 1, W - 1, LINTEL], fill=cut, outline=INK)
    d.line([(W - 2, CEIL), (W - 2, LINTEL - 1)], fill=cut_hi)
    d.rectangle([0, SLAB, W - 1, H - 1], fill=(44, 45, 55), outline=INK)
    d.line([(1, SLAB + 1), (W - 2, SLAB + 1)], fill=(74, 77, 90))
    # Vigas do teto e caixa da porta de enrolar.
    d.rectangle([WALL, CEIL, DOOR - 1, CEIL + 3], fill=(66, 68, 78))
    d.line([(WALL, CEIL + 4), (DOOR - 1, CEIL + 4)], fill=INK)
    d.ellipse([DOOR - 17, LINTEL - 17, DOOR - 1, LINTEL - 1], fill=(108, 114, 124), outline=INK)
    d.ellipse([DOOR - 12, LINTEL - 12, DOOR - 6, LINTEL - 6], fill=(74, 78, 88), outline=INK)


def window(d):
    x0, y0, x1, y1 = WINDOW
    d.rectangle([x0 - 4, y0 - 4, x1 + 4, y1 + 4], fill=(58, 66, 80), outline=INK)
    d.line([(x0 - 3, y0 - 3), (x1 + 3, y0 - 3)], fill=(104, 116, 134))
    d.rectangle([x0 - 6, y1 + 4, x1 + 6, y1 + 6], fill=(88, 98, 114), outline=INK)
    d.rectangle([x0, y0, x1, y1], fill=(0, 0, 0, 0))
    mid = (x0 + x1) // 2
    d.rectangle([mid - 1, y0, mid, y1], fill=(58, 66, 80))
    d.rectangle([x0, y0 + 15, x1, y0 + 16], fill=(58, 66, 80))


def tools(d):
    """Painel de ferramentas sobre a bancada."""
    box(d, 20, 34, 76, 66, (150, 112, 70), (178, 138, 90), (112, 80, 50))
    for y in range(38, 64, 4):
        for x in range(24, 75, 4):
            d.point((x, y), fill=(122, 88, 54))
    steel, dark = (196, 204, 214), (112, 120, 134)
    for i, h in enumerate((19, 16, 13, 10)):  # chaves de boca, da maior à menor
        x = 26 + i * 6
        d.line([(x, 40), (x, 40 + h)], fill=steel, width=2)
        d.rectangle([x - 1, 38, x + 2, 40], fill=steel)
        d.point((x, 38), fill=(150, 112, 70))
        d.line([(x + 1, 41), (x + 1, 40 + h)], fill=dark)
    d.rectangle([52, 38, 60, 41], fill=dark, outline=INK)  # martelo
    d.rectangle([55, 42, 57, 56], fill=(196, 90, 44))
    d.line([(66, 38), (66, 48)], fill=steel, width=2)  # chave de fenda
    d.rectangle([65, 49, 68, 57], fill=(214, 176, 52), outline=INK)
    d.line([(72, 38), (72, 58)], fill=dark, width=2)


def bench(d):
    box(d, 14, 80, 74, 84, (156, 108, 64), (194, 144, 90), (104, 70, 42))
    for x in (17, 67):
        box(d, x, 84, x + 4, 107, (74, 80, 92), (110, 118, 132))
    box(d, 22, 97, 66, 100, (92, 66, 44))
    # Caixa de ferramentas, morsa, lata e caixas na prateleira de baixo.
    box(d, 22, 69, 43, 79, (196, 48, 36), (240, 98, 78), (130, 26, 20))
    d.rectangle([28, 66, 37, 69], outline=INK)
    d.rectangle([31, 73, 34, 75], fill=(226, 206, 120))
    box(d, 52, 73, 62, 79, (96, 108, 126), (142, 156, 176))
    d.line([(49, 76), (65, 76)], fill=(196, 204, 214))
    box(d, 27, 89, 41, 97, (170, 134, 86), (204, 168, 116))
    box(d, 46, 87, 53, 97, (52, 106, 156), (98, 154, 206))
    box(d, 55, 90, 61, 97, (86, 146, 92), (134, 192, 138))


def right_side(d):
    # Quadro com a bandeira quadriculada, extintor, pneus e tambor.
    box(d, 158, 32, 188, 54, (228, 228, 220), (250, 250, 244))
    for r in range(4):
        for c in range(6):
            if (r + c) % 2 == 0:
                d.rectangle([161 + c * 4, 35 + r * 4, 164 + c * 4, 38 + r * 4], fill=(34, 36, 46))
    box(d, 199, 56, 205, 72, (212, 40, 32), (250, 120, 104), (140, 22, 18))
    d.rectangle([200, 53, 204, 56], fill=(40, 42, 52), outline=INK)
    d.line([(206, 55), (208, 62)], fill=INK)
    for i in range(4):
        y = 100 - i * 9
        d.rounded_rectangle([210, y, 236, y + 8], 3, fill=(40, 42, 50), outline=INK)
        d.line([(213, y + 2), (233, y + 2)], fill=(84, 88, 100))
        for x in range(214, 234, 4):
            d.line([(x, y + 4), (x + 1, y + 6)], fill=(24, 25, 32))


def light(rgb, lamp):
    """Multiplica o desenho pela luz, em degraus com pontilhado (16 bits)."""
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    dither = np.tile(BAYER, (H // 4 + 1, W // 4 + 1))[:H, :W]
    if lamp:
        dx, dy = xx - BULB[0], (yy - BULB[1]) * 1.15
        level = 1.22 / (1.0 + (dx**2 + dy**2) / 78.0**2)
        cone = np.abs(dx) < 26 + (yy - BULB[1]) * 1.25
        level *= np.where((yy > BULB[1]) & cone, 1.0, 0.8)
        level = np.clip(level + 0.22, 0, 1.3)
        level = np.round(level * 9 + dither * 0.6) / 9
        tint = np.stack([level * 1.06, level * 0.95, level * 0.72], -1) + [0.0, 0.01, 0.06]
    else:
        # Só o azul da noite entrando pela janela e caindo no piso.
        level = np.full((H, W), 0.13)
        near = np.hypot(xx - 116, (yy - 44) * 1.2)
        level += 0.13 * np.clip(1 - near / 70, 0, 1)
        slant = xx + (yy - BASE) * 0.9
        level += np.where((yy > BASE) & (yy < SLAB) & (slant > 92) & (slant < 150), 0.2, 0)
        level = np.round(level * 14 + dither * 0.6) / 14
        tint = np.stack([level * 0.62, level * 0.82, level * 1.5], -1)
    # A parte cortada (telhado, paredes e laje) quase não recebe a luz de dentro.
    cut = (yy < CEIL) | (xx < WALL) | (yy >= SLAB) | ((xx >= DOOR) & (yy <= LINTEL))
    tint[cut] = (0.52, 0.58, 0.82)
    return np.clip(rgb * tint, 0, 255)


def garage():
    img = Image.new("RGBA", (W, H))
    d = ImageDraw.Draw(img)
    walls(d)
    shell(d)
    window(d)
    tools(d)
    bench(d)
    right_side(d)
    a = np.array(img)
    out = []
    for lamp in (True, False):
        lit = a.copy()
        lit[..., :3] = light(a[..., :3].astype(float), lamp).astype(np.uint8)
        lit[a[..., 3] == 0] = 0
        out.append(lit)
    return np.vstack(out)


def city():
    rng = random.Random(6)
    img = Image.new("RGBA", (CITY_W, CITY_H * 2))
    d = ImageDraw.Draw(img)
    rows = (
        # y da base, cor, topo, altura, largura, janelas, chance de acesa
        (CITY_H - 1, (24, 28, 52), (36, 42, 72), (40, 92), (18, 40), [(88, 84, 92), (60, 76, 116)], 0.16),
        (CITY_H * 2 - 1, (15, 17, 32), (30, 34, 58), (26, 58), (34, 66), [(206, 150, 74), (98, 128, 170)], 0.12),
    )
    for base, wall, edge, heights, widths, lights, chance in rows:
        x = 0
        while x < CITY_W:
            w = rng.randint(*widths)
            if CITY_W - x - w < widths[0]:
                w = CITY_W - x
            top = base - rng.randint(*heights)
            d.rectangle([x, top, x + w - 1, base], fill=wall)
            d.line([(x, top), (x + w - 1, top)], fill=edge)
            d.line([(x, top), (x, base)], fill=edge)
            if rng.random() < 0.5:  # caixa d'água ou antena
                ax = x + rng.randint(4, w - 9)
                if rng.random() < 0.5:
                    d.rectangle([ax, top - 6, ax + 6, top - 1], fill=wall)
                    d.line([(ax, top - 6), (ax + 6, top - 6)], fill=edge)
                else:
                    d.line([(ax, top - 9), (ax, top)], fill=edge)
            for wy in range(top + 5, base - 6, 7):
                for wx in range(x + 4, x + w - 4, 6):
                    lit = rng.random() < chance
                    c = rng.choice(lights) if lit else tuple(int(v * 0.72) for v in wall)
                    d.rectangle([wx, wy, wx + 2, wy + 3], fill=c)
            x += w
    return img


def main():
    Image.fromarray(garage(), "RGBA").save(OUT / "garage.png", optimize=True)
    city().save(OUT / "garage_city.png", optimize=True)
    print(f"garage.png {W}x{H * 2}, garage_city.png {CITY_W}x{CITY_H * 2}")


if __name__ == "__main__":
    main()
