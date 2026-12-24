#!/usr/bin/env python3
"""Gera o carro visto de cima do HUD, que mostra o dano (pixel art 16-bit).

A frente fica à direita. O carro é montado em camadas do mesmo tamanho: uma
base (contorno, pneus e vidros) e seis partes da lataria. Cada parte tem
quatro estados, da esquerda para a direita na folha:
  0 inteira (verde), 1 riscada (amarelo), 2 amassada (laranja) e
  3 destruída (vermelho, com rasgos, trincas e faróis ou lanternas apagados).

Saída:
  game/assets/ui/damage_car.png  linha 0 = base (coluna 0 com os vidros
                                 inteiros, coluna 1 com eles trincados),
                                 linhas 1 a 6 = partes, na ordem de PARTS

Uso: python3 tools/art/make_damage_car.py [--preview arquivo.png]
"""
import sys
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/ui/damage_car.png"
FW, FH = 46, 20
MID = FH // 2  # a metade de cima (linhas 0 a MID - 1) é espelhada embaixo
STATES = 4
PARTS = ["nose", "hood", "doors", "roof", "trunk", "tail"]

INK = (16, 16, 24)
TIRE = (70, 72, 84)
TIRE_HI = (112, 116, 132)
GLASS = (44, 72, 108)
GLASS_HI = (143, 196, 255)
GLASS_LO = (28, 44, 70)
LAMP = (255, 246, 200)
TAIL = (255, 72, 56)
LAMP_OFF = (74, 70, 72)
# Do brilho à sombra: (claro, médio, escuro, vinco).
RAMPS = [
    ((150, 244, 140), (57, 211, 83), (28, 150, 70), (14, 88, 52)),
    ((255, 244, 150), (255, 211, 63), (206, 150, 34), (120, 80, 24)),
    ((255, 196, 120), (255, 138, 36), (200, 86, 22), (112, 44, 20)),
    ((255, 132, 112), (240, 50, 42), (160, 24, 36), (84, 12, 28)),
]
# Riscos, amassados e rasgos: não são espelhados, para o estrago parecer real.
SCRATCHES = [(42, 6), (41, 7), (36, 5), (35, 6), (34, 7), (24, 3), (23, 4), (22, 8), (21, 9),
             (20, 10), (10, 6), (9, 7), (8, 8), (3, 12), (3, 13), (25, 16)]
DENTS = [(42, 7), (43, 7), (41, 12), (37, 12), (36, 13), (35, 13), (36, 12), (27, 16), (26, 16),
         (20, 3), (21, 3), (23, 11), (24, 11), (23, 12), (9, 13), (10, 13), (10, 12), (2, 6), (3, 6)]
HOLES = [(44, 7), (43, 8), (43, 14), (42, 14), (44, 13), (40, 9), (38, 7), (37, 7), (37, 8),
         (34, 11), (33, 12), (22, 17), (23, 17), (28, 3), (19, 12), (20, 12), (21, 13), (7, 5),
         (8, 5), (8, 6), (7, 14), (1, 5), (1, 6), (2, 14), (1, 14)]


def half_width(x):
    """Meia largura da lataria na coluna x (0 = fora do carro)."""
    if x < 1 or x > 44:
        return 0
    if x <= 4:
        return 8  # aerofólio, da largura do carro
    if x == 5:
        return 6  # vão entre o aerofólio e a tampa traseira
    if 17 <= x <= 28:
        return 7  # cintura
    return {41: 7, 42: 7, 43: 6, 44: 4}.get(x, 8)


def glass(x, d):
    """Vidro na coluna x, a d pixels do centro (0 a 9), ou None."""
    if 28 <= x <= 32 and d <= 5 - (x - 28) // 3 and d <= 5:  # para-brisa
        return GLASS_HI if x == 31 else GLASS
    if 13 <= x <= 16 and d <= 3 + (x - 13) // 2:  # vidro traseiro
        return GLASS_LO if x < 15 else GLASS
    if 18 <= x <= 26 and d == 5 and x != 22:  # janelas laterais
        return GLASS
    return None


def part_of(x, d):
    if x >= 40:
        return "nose"
    if x >= 33 or (x >= 29 and d > 5):
        return "hood"
    if x <= 5:
        return "tail"
    if x <= 12 or (x <= 16 and d > 4):
        return "trunk"
    return "roof" if d <= 4 else "doors"


def tone(x, y, d):
    """Tom da lataria: 0 claro, 1 médio, 2 escuro, 3 vinco."""
    if x == 40 or x == 5:
        return 3  # emenda dos para-choques
    if x in (17, 28) and d >= 6:
        return 3  # emendas das portas
    if d == 3 and 35 <= x <= 37:
        return 3  # saídas de ar do capô
    if x <= 4:  # aerofólio
        return 3 if d == 7 and x < 4 else (0 if x == 3 else 1)
    if d == half_width(x) - 1:  # borda: luz em cima, sombra embaixo
        return 0 if y < MID else 2
    if d <= 1 and (x >= 33 or 18 <= x <= 26 or 7 <= x <= 11):
        return 0 if y < MID else 1  # vinco central, com brilho
    if y >= MID and d >= 5:
        return 2
    return 1


def lamp(x, d):
    if x in (42, 43) and d in (4, 5):
        return LAMP
    if x == 4 and 3 <= d <= 5:
        return TAIL
    return None


def put(img, x, y, c):
    img.putpixel((x, y), (*c, 255))


def build_base(cracked):
    img = Image.new("RGBA", (FW, FH))
    solid = set()
    for x in range(FW):
        for y in range(FH):
            d = MID - 1 - y if y < MID else y - MID
            wheel = d == 8 and (7 <= x <= 14 or 31 <= x <= 38)
            if d < half_width(x) or wheel:
                solid.add((x, y))
    for x, y in solid:
        for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
            if 0 <= x + dx < FW and 0 <= y + dy < FH:
                put(img, x + dx, y + dy, INK)
    for x, y in solid:
        d = MID - 1 - y if y < MID else y - MID
        if d == 8:
            put(img, x, y, TIRE_HI if x % 2 else TIRE)
        elif glass(x, d):
            put(img, x, y, glass(x, d))
    if cracked:
        for x, y in ((29, 6), (30, 7), (31, 8), (30, 9), (29, 10), (31, 7), (15, 11), (14, 12)):
            put(img, x, y, (222, 236, 250))
    return img


def build_part(name, state):
    img = Image.new("RGBA", (FW, FH))
    ramp = RAMPS[state]
    for x in range(FW):
        for y in range(FH):
            d = MID - 1 - y if y < MID else y - MID
            if d >= half_width(x) or glass(x, d) or part_of(x, d) != name:
                continue
            light = lamp(x, d)
            if state == 3 and (x, y) in HOLES:
                color = INK
            elif light:
                color = light if state < 3 else LAMP_OFF
            elif state >= 2 and (x, y) in DENTS:
                color = ramp[3]
            elif state >= 1 and (x, y) in SCRATCHES:
                color = ramp[3 if state == 1 else 2]
            else:
                color = ramp[tone(x, y, d)]
            put(img, x, y, color)
    return img


def main():
    sheet = Image.new("RGBA", (FW * STATES, FH * (len(PARTS) + 1)))
    for col in range(2):
        sheet.paste(build_base(col == 1), (col * FW, 0))
    for row, name in enumerate(PARTS, 1):
        for state in range(STATES):
            sheet.paste(build_part(name, state), (state * FW, row * FH))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT, optimize=True)
    print(f"{OUT.name}: {sheet.width}x{sheet.height}")
    if "--preview" in sys.argv:
        preview(sheet, sys.argv[sys.argv.index("--preview") + 1])


def preview(sheet, path):
    """O carro inteiro em cada estado, ampliado."""
    bg = Image.new("RGBA", (FW + 6, (FH + 4) * STATES), (92, 104, 120, 255))
    for state in range(STATES):
        for row in range(len(PARTS) + 1):
            col = state if row else int(state == 3)
            cell = sheet.crop((col * FW, row * FH, (col + 1) * FW, (row + 1) * FH))
            bg.alpha_composite(cell, (3, 2 + state * (FH + 4)))
    bg.resize((bg.width * 12, bg.height * 12), Image.NEAREST).save(path)


if __name__ == "__main__":
    main()
