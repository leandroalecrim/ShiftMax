#!/usr/bin/env python3
"""Gera as ilustrações das peças da oficina (pixel art 16-bit, tons de cinza).

Uma linha por categoria de upgrade e uma coluna por nível (0 = de fábrica).
Cada nível acrescenta peças ao desenho anterior (filtro, turbo, compressor;
mais engrenagens; rodas melhores; mais cilindros de nitro; mais reforços), e
o contorno escuro de 1 px é posto no fim, como nos carros.

Saídas:
  game/assets/ui/parts.png    quadros de FW x FH
  game/data/part_sprites.json quadro e linha de cada categoria

Uso: python3 tools/art/make_parts.py [--preview arquivo.png]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
OUT = ROOT / "assets/ui/parts.png"
META = ROOT / "data/part_sprites.json"
FW, FH = 40, 32
LEVELS = 4

INK = (8, 9, 14)
# Rampa de metal (escuro → claro) e cores de apoio.
M = [(34, 36, 44), (64, 68, 80), (104, 110, 124), (150, 156, 170), (198, 204, 214), (244, 246, 250)]
RUBBER = [(22, 22, 28), (40, 40, 48), (60, 60, 70)]
RED = (214, 52, 40)
RED_DARK = (130, 24, 22)
BLUE = (96, 176, 236)


class Canvas:
    def __init__(self):
        self.px = np.zeros((FH, FW, 4), np.uint8)

    def put(self, x, y, c):
        if 0 <= x < FW and 0 <= y < FH:
            self.px[y, x] = (*c, 255)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, c)

    def shaded_rect(self, x0, y0, x1, y1, base=2):
        """Caixa com luz de cima/esquerda: topo claro, base escura."""
        self.rect(x0, y0, x1, y1, M[base])
        self.rect(x0, y0, x1, y0, M[min(base + 2, 5)])
        self.rect(x0, y0 + 1, x0, y1, M[min(base + 1, 5)])
        self.rect(x0, y1, x1, y1, M[max(base - 2, 0)])
        self.rect(x1, y0 + 1, x1, y1, M[max(base - 1, 0)])

    def disc(self, cx, cy, r, ramp=M, lo=1, hi=4):
        """Disco com sombreado esférico (luz de cima à esquerda)."""
        for y in range(math.floor(cy - r), math.ceil(cy + r) + 1):
            for x in range(math.floor(cx - r), math.ceil(cx + r) + 1):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                if dx * dx + dy * dy <= r * r:
                    t = 0.5 - (dx + dy) / (2.8 * r)
                    self.put(x, y, ramp[lo + min(hi - lo, max(0, round(t * (hi - lo))))])

    def ring(self, cx, cy, r0, r1, c):
        for y in range(math.floor(cy - r1), math.ceil(cy + r1) + 1):
            for x in range(math.floor(cx - r1), math.ceil(cx + r1) + 1):
                d = math.hypot(x + 0.5 - cx, y + 0.5 - cy)
                if r0 <= d <= r1:
                    self.put(x, y, c)

    def spokes(self, cx, cy, r, n, c, phase=0.0, width=0.7):
        for k in range(n):
            a = phase + k * 2 * math.pi / n
            for s in np.linspace(0, r, int(r * 3)):
                for w in (-width, 0, width):
                    x = cx + math.cos(a) * s - math.sin(a) * w
                    y = cy + math.sin(a) * s + math.cos(a) * w
                    self.put(int(x), int(y), c)

    def line(self, x0, y0, x1, y1, c):
        n = max(abs(x1 - x0), abs(y1 - y0)) * 2 + 1
        for t in np.linspace(0, 1, int(n)):
            self.put(round(x0 + (x1 - x0) * t), round(y0 + (y1 - y0) * t), c)

    def finish(self):
        solid = self.px[..., 3] > 0
        near = np.zeros_like(solid)
        near[1:, :] |= solid[:-1, :]
        near[:-1, :] |= solid[1:, :]
        near[:, 1:] |= solid[:, :-1]
        near[:, :-1] |= solid[:, 1:]
        self.px[near & ~solid] = (*INK, 255)
        return self.px


# --- Motor -----------------------------------------------------------------


def engine(c, lv):
    # Cárter, bloco, cabeçote e tampa de válvulas com aletas.
    c.shaded_rect(10, 25, 30, 27, 1)
    c.shaded_rect(8, 15, 32, 25, 2)
    for x in (13, 19, 25):
        c.rect(x, 18, x + 3, 22, M[1])
        c.rect(x, 18, x + 3, 18, M[0])
    c.shaded_rect(9, 11, 31, 15, 3)
    for x in range(11, 30, 3):
        c.rect(x, 12, x, 14, M[5])
    # Polia e correia à esquerda.
    c.disc(6, 21, 3.5)
    c.put(6, 21, M[0])
    if lv >= 1:  # filtro de ar cromado
        c.rect(15, 6, 25, 10, M[4])
        c.rect(14, 7, 26, 9, M[3])
        c.rect(15, 6, 25, 6, M[5])
        c.rect(19, 8, 21, 8, RED)
    if lv >= 2:  # turbo (caracol) com cano até o filtro
        c.disc(34, 19, 5)
        c.ring(34, 19, 1.5, 2.6, M[1])
        c.put(34, 19, M[0])
        c.rect(29, 9, 32, 10, M[3])
        c.rect(32, 9, 33, 14, M[3])
    if lv >= 3:  # compressor no topo, com aletas e boca
        c.shaded_rect(11, 1, 29, 6, 3)
        for x in range(13, 28, 2):
            c.rect(x, 2, x, 5, M[1])
        c.rect(17, 0, 23, 0, M[4])
        c.rect(5, 13, 8, 15, M[3])  # 2º turbo à esquerda
        c.disc(5, 13, 3)
        c.put(5, 13, M[0])


# --- Câmbio ----------------------------------------------------------------


def gear(c, cx, cy, r, teeth):
    for k in range(teeth):
        a = k * 2 * math.pi / teeth
        c.rect(round(cx + math.cos(a) * (r + 0.5)) - 1, round(cy + math.sin(a) * (r + 0.5)) - 1,
               round(cx + math.cos(a) * (r + 0.5)), round(cy + math.sin(a) * (r + 0.5)), M[3])
    c.disc(cx, cy, r, lo=2, hi=5)
    c.disc(cx, cy, max(1.0, r * 0.35), lo=0, hi=1)


def gearbox(c, lv):
    # Carcaça: sino largo à esquerda afinando até o eixo à direita.
    for x in range(4, 34):
        t = (x - 4) / 29
        half = round(11 - 6 * t)
        for y in range(18 - half, 18 + half + 1):
            shade = 3 if y < 18 - half + 2 else (1 if y > 18 + half - 2 else 2)
            c.put(x, y, M[shade])
    c.rect(34, 16, 38, 19, M[3])
    c.rect(34, 19, 38, 19, M[1])
    for y in (9, 15, 21, 27):
        c.put(6, y, M[5])
    if lv >= 1:  # janela de inspeção mostrando as engrenagens
        c.rect(8, 12, 27, 24, M[0])
        c.rect(8, 12, 27, 12, INK)
        gear(c, 13, 18, 4.5, 10)
    if lv >= 2:
        gear(c, 21, 20, 3, 8)
    if lv >= 3:
        gear(c, 24, 15, 2, 6)
        # Alavanca de engate rápido.
        c.line(20, 8, 24, 0, M[4])
        c.line(21, 8, 25, 0, M[3])
        c.disc(25, 1.5, 2, ramp=[RED_DARK, RED_DARK, RED, RED, RED], lo=1, hi=3)


# --- Pneus -----------------------------------------------------------------


def tire(c, lv, wet):
    cx, cy, r = 20, 16, 14.5
    c.disc(cx, cy, r, ramp=RUBBER + [RUBBER[2]] * 3, lo=0, hi=2)
    # Banda de rodagem na borda.
    for k in range(28):
        a = k * 2 * math.pi / 28
        d = r - 1 if not wet else r - 1.5
        c.put(round(cx + math.cos(a) * d), round(cy + math.sin(a) * d), RUBBER[0])
        if wet:
            c.put(round(cx + math.cos(a + 0.06) * (r - 0.4)), round(cy + math.sin(a + 0.06) * (r - 0.4)), RUBBER[0])
    rim = 6.5 + lv * 1.5  # perfil mais baixo, aro maior
    c.disc(cx, cy, rim, lo=2, hi=4)
    c.ring(cx, cy, rim - 1, rim, M[5])
    if lv == 0:  # roda de aço com furos
        for k in range(4):
            a = k * math.pi / 2 + math.pi / 4
            c.put(round(cx + math.cos(a) * 3.5), round(cy + math.sin(a) * 3.5), M[0])
    else:
        c.disc(cx, cy, rim - 1.2, lo=0, hi=1)
        c.spokes(cx, cy, rim - 1, 5 if lv == 1 else 10, M[4] if lv == 1 else M[5],
                 phase=-math.pi / 2, width=0.9 if lv == 1 else 0.4)
    c.disc(cx, cy, 2, lo=3, hi=5)
    if lv >= 2:  # pinça de freio
        c.rect(cx + 3, cy - 6, cx + 5, cy - 3, RED)
    if wet:  # gotas d'água
        for x, y in ((3, 3), (35, 5), (4, 26)):
            c.put(x, y, BLUE)
            c.put(x, y + 1, BLUE)
            c.put(x - 1, y + 1, BLUE)
            c.put(x + 1, y + 1, BLUE)
            c.put(x, y + 2, BLUE)


def dry_tires(c, lv):
    tire(c, lv, False)


def wet_tires(c, lv):
    tire(c, lv, True)


# --- Nitro -----------------------------------------------------------------


def bottle(c, x, top, h):
    c.rect(x + 2, top - 3, x + 4, top - 1, M[4])  # válvula
    c.rect(x + 1, top - 4, x + 5, top - 4, M[3])
    c.rect(x, top, x + 6, top + h, M[3])
    c.rect(x, top, x, top + h, M[5])
    c.rect(x + 1, top, x + 1, top + h, M[4])
    c.rect(x + 5, top, x + 6, top + h, M[1])
    c.rect(x, top + 4, x + 6, top + 6, RED)
    c.rect(x + 5, top + 4, x + 6, top + 6, RED_DARK)


def nitro(c, lv):
    n = lv + 1
    gap = 9
    x0 = 20 - (n * gap - 2) // 2
    for k in range(n):
        bottle(c, x0 + k * gap, 8, 21)
    if n > 1:  # tubulação ligando os cilindros
        c.rect(x0 + 3, 3, x0 + (n - 1) * gap + 3, 3, M[2])


# --- Carroceria ------------------------------------------------------------


def body(c, lv):
    # Painel de porta com vinco e parafusos.
    c.shaded_rect(4, 8, 35, 27, 2)
    c.rect(6, 14, 33, 14, M[4])
    c.rect(6, 15, 33, 15, M[1])
    for x, y in ((6, 10), (33, 10), (6, 25), (33, 25)):
        c.put(x, y, M[5])
    if lv >= 1:  # chapa de reforço em X
        c.line(7, 17, 32, 25, M[4])
        c.line(7, 25, 32, 17, M[4])
        c.line(7, 18, 32, 26, M[1])
        c.line(7, 26, 32, 18, M[1])
    if lv >= 2:  # santantônio (gaiola) por cima
        for x0, x1 in ((2, 9), (30, 37)):
            c.rect(x0, 2, x0 + 1, 29, M[4])
            c.rect(x0 + 1, 2, x0 + 1, 29, M[2])
        c.rect(2, 2, 37, 3, M[4])
        c.rect(2, 3, 37, 3, M[2])
        c.line(4, 4, 35, 29, M[5])
        c.line(5, 4, 36, 29, M[2])


PARTS = {
    "engine": engine,
    "gearbox": gearbox,
    "dry_tires": dry_tires,
    "wet_tires": wet_tires,
    "nitro": nitro,
    "body": body,
}


def main():
    sheet = np.zeros((FH * len(PARTS), FW * LEVELS, 4), np.uint8)
    for row, draw in enumerate(PARTS.values()):
        for lv in range(LEVELS):
            c = Canvas()
            draw(c, lv)
            sheet[row * FH : (row + 1) * FH, lv * FW : (lv + 1) * FW] = c.finish()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet, "RGBA").save(OUT, optimize=True)
    meta = {"frame": [FW, FH], "levels": LEVELS, "rows": {k: i for i, k in enumerate(PARTS)}}
    META.write_text(json.dumps(meta, separators=(",", ":")) + "\n")
    print(f"{OUT.name}: {len(PARTS)} peças x {LEVELS} níveis de {FW}x{FH}")
    if "--preview" in sys.argv:
        img = Image.fromarray(sheet, "RGBA")
        bg = Image.new("RGBA", img.size, (30, 60, 170, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 4, img.height * 4), Image.NEAREST).save(
            sys.argv[sys.argv.index("--preview") + 1]
        )


if __name__ == "__main__":
    main()
