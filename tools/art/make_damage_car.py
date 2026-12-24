#!/usr/bin/env python3
"""Gera o carro visto de cima do HUD, que mostra o dano (pixel art 16-bit).

Só o contorno e as linhas principais (para-brisa, teto, capô e emendas), com
a frente à direita e um fundo escuro translúcido que deixa ver a pista. O
carro é montado em camadas do mesmo tamanho: uma base (fundo, borda escura e
pneus) e seis partes do traçado. Cada parte tem quatro estados, da esquerda
para a direita na folha:
  0 inteira (verde), 1 riscada (amarelo), 2 amassada (laranja, com o traço
  afundado) e 3 destruída (vermelho, com o traço quebrado).

Saída:
  game/assets/ui/damage_car.png  linha 0 = base, linhas 1 a 6 = partes, na
                                 ordem de PARTS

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

INK = (16, 16, 24, 255)
FILL = (16, 16, 24, 190)  # dentro do carro: escurece sem esconder a pista
TIRE = (112, 116, 132, 255)
TIRE_LO = (70, 72, 84, 255)
# Do brilho à sombra: (claro, médio, escuro).
RAMPS = [
    ((150, 244, 140), (57, 211, 83), (28, 150, 70)),
    ((255, 244, 150), (255, 211, 63), (206, 150, 34)),
    ((255, 196, 120), (255, 138, 36), (200, 86, 22)),
    ((255, 132, 112), (240, 50, 42), (176, 28, 38)),
]
# O estrago não é espelhado, para parecer real. Colunas em que o contorno
# perde o pixel de fora (amassado) e em que some (quebrado), em cima e embaixo.
DENTS = {"top": {8, 9, 10, 21, 22, 23, 35, 36}, "bottom": {11, 12, 25, 26, 32, 33, 34}}
GAPS = {"top": {9, 21, 35, 42}, "bottom": {3, 12, 13, 26, 33, 41}}
# Riscos soltos dentro do carro, a partir do estado indicado.
SCRATCHES = [(36, 8, 1), (35, 9, 1), (24, 8, 1), (23, 9, 1), (22, 10, 1), (10, 8, 1), (9, 9, 1),
             (37, 12, 2), (36, 12, 2), (25, 12, 2), (9, 12, 2), (8, 11, 2),
             (30, 8, 3), (31, 9, 3), (30, 10, 3), (20, 7, 3), (42, 10, 3), (41, 9, 3)]
END_GAPS = {(44, 8), (44, 9), (43, 9), (1, 12), (2, 12), (1, 6)}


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


def depth(y):
    """Distância da linha y ao eixo do carro."""
    return MID - 1 - y if y < MID else y - MID


def inside(x, y):
    return 0 <= y < FH and depth(y) < half_width(x)


def is_wheel(x, y):
    return depth(y) == 8 and (7 <= x <= 14 or 31 <= x <= 38)


def part_of(x, d):
    if x >= 40:
        return "nose"
    if x >= 33 or (x >= 29 and d > 5):
        return "hood"
    if x <= 5:
        return "tail"
    if x <= 12 or (x <= 16 and d > 4):
        return "trunk"
    return "roof" if d <= 5 else "doors"


def is_contour(x, y, reach=1):
    """A menos de reach pixels da borda: o contorno tem 2 pixels."""
    near = range(-reach, reach + 1)
    return any(not inside(x + dx, y + dy) for dx in near for dy in near)


def is_detail(x, d):
    """Linhas de dentro: vidros, teto, capô e emendas."""
    if x == 32:
        return d <= 4  # base do para-brisa
    if x == 28:
        return d <= 3  # topo do para-brisa
    if x == 16 and d < 3:
        return True
    if 16 <= x <= 31:
        return d == (4 if x > 29 else 3)  # laterais do teto e colunas
    if x == 13:
        return d <= 3  # vidro traseiro
    if 13 < x < 16:
        return d == 3
    return d == 2 and 35 <= x <= 39  # vincos do capô


def build_base():
    img = Image.new("RGBA", (FW, FH))
    solid = {(x, y) for x in range(FW) for y in range(FH) if inside(x, y) or is_wheel(x, y)}
    for x, y in solid:
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + dx, y + dy) not in solid and 0 <= x + dx < FW and 0 <= y + dy < FH:
                img.putpixel((x + dx, y + dy), INK)
    for x, y in solid:
        img.putpixel((x, y), (TIRE if x % 2 else TIRE_LO) if is_wheel(x, y) else FILL)
    return img


def build_part(name, state):
    img = Image.new("RGBA", (FW, FH))
    light, mid, dark = RAMPS[state]

    def put(x, y, color):
        if inside(x, y) and part_of(x, depth(y)) == name:
            img.putpixel((x, y), (*color, 255))

    for x in range(FW):
        for y in range(FH):
            if not inside(x, y):
                continue
            d = depth(y)
            side = "top" if y < MID else "bottom"
            if is_contour(x, y, 2):
                outer = is_contour(x, y)
                edge = d >= half_width(x) - 2
                if state == 3 and ((edge and x in GAPS[side]) or (x, y) in END_GAPS):
                    continue
                if state >= 2 and outer and edge and x in DENTS[side]:
                    continue
                put(x, y, (light if side == "top" and edge else mid) if outer else
                    (mid if side == "top" else dark))
            elif is_detail(x, d):
                put(x, y, mid)
    for x, y, since in SCRATCHES:
        if state >= since:
            put(x, y, light)
    return img


def main():
    sheet = Image.new("RGBA", (FW * STATES, FH * (len(PARTS) + 1)))
    sheet.paste(build_base(), (0, 0))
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
    bg = Image.new("RGBA", (FW + 6, (FH + 4) * STATES), (92, 134, 190, 255))
    for state in range(STATES):
        for row in range(len(PARTS) + 1):
            col = state if row else 0
            cell = sheet.crop((col * FW, row * FH, (col + 1) * FW, (row + 1) * FH))
            bg.alpha_composite(cell, (3, 2 + state * (FH + 4)))
    bg.resize((bg.width * 12, bg.height * 12), Image.NEAREST).save(path)


if __name__ == "__main__":
    main()
