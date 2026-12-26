#!/usr/bin/env python3
"""Gera os cenários locais de cada estado (pixel art 16-bit): um marco
à esquerda e outro à direita, com o meio livre para o pódio.

Saídas:
  game/assets/sprites/landmarks.png  16 painéis de W x H (4 por linha), na
                                     ordem das regiões, base no chão e fundo
                                     transparente
  game/data/landmarks.json           order: id de cada região; panels: recorte
                                     [x, y, w, h] por id; flags: cores das
                                     bandeiras por id; bleeds: se o desenho
                                     sangra na borda esquerda e na direita

Luz do alto à esquerda, paleta fechada e contorno escuro de 1 px.

Uso: python3 tools/art/make_landmarks.py [--preview arquivo.png]
"""
import json
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2] / "game"
OUT = ROOT / "assets/sprites/landmarks.png"
META = ROOT / "data/landmarks.json"
W, H, COLS = 320, 104, 4
G = H - 1  # linha do chão
INK = (24, 26, 36)


def rgb(h):
    return tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))


def sh(c, f):
    """f > 0 clareia, f < 0 escurece."""
    c = rgb(c) if isinstance(c, str) else c
    if f >= 0:
        return tuple(round(v + (255 - v) * f) for v in c)
    return tuple(round(v * (1 + f)) for v in c)


class Art:
    def __init__(self, seed):
        self.img = Image.new("RGBA", (W, H))
        self.d = ImageDraw.Draw(self.img)
        self.rng = random.Random(seed)

    def r(self, x, y, w, h, c):
        """Retângulo a partir do canto de cima, em pixels exatos."""
        if w > 0 and h > 0:
            self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=sh(c, 0))

    def p(self, pts, c):
        self.d.polygon(pts, fill=sh(c, 0))

    def e(self, x0, y0, x1, y1, c):
        self.d.ellipse([x0, y0, x1, y1], fill=sh(c, 0))

    def l(self, pts, c, w=1):
        self.d.line(pts, fill=sh(c, 0), width=w)

    def block(self, x, y, w, c, h=None, side=0.22):
        """Volume com face clara à esquerda e sombra à direita, até o chão."""
        h = G - y + 1 if h is None else h
        self.r(x, y, w, h, c)
        self.r(x, y, max(1, w // 6), h, sh(c, 0.2))
        s = max(1, int(w * side))
        self.r(x + w - s, y, s, h, sh(c, -0.25))

    def cone(self, cx, y, half, h, c):
        self.p([(cx, y), (cx - half, y + h), (cx + half, y + h)], c)
        self.p([(cx, y), (cx + half // 3, y + h), (cx + half, y + h)], sh(c, -0.28))
        self.l([(cx, y), (cx - half, y + h)], sh(c, 0.25))

    def windows(self, x, y, w, h, c, dx=4, dy=5, lit=None):
        for yy in range(y, y + h - 1, dy):
            for xx in range(x, x + w - 1, dx):
                on = lit and self.rng.random() < 0.3
                self.r(xx, yy, 2, 3, lit if on else c)

    def tower(self, x, y, w, c, win="2c3a55", lit="ffe29a", step=0):
        self.block(x, y, w, c)
        self.windows(x + 3, y + 4, w - 6, G - y - 4, win, lit=lit)
        self.r(x, y, w, 1, sh(c, 0.4))
        if step:
            self.block(x + step, y - 8, w - 2 * step, c, 8)

    def arch(self, x, y, w, h, c):
        """Vão em arco (redondo em cima)."""
        self.r(x, y + w // 2, w, h - w // 2, c)
        self.e(x, y, x + w - 1, y + w - 1, c)

    def peak(self, pts, c, snow=None, lit=0.16):
        """Montanha: pts do contorno; o cume divide luz e sombra."""
        top = min(pts, key=lambda q: q[1])
        self.p(pts, c)
        right = [top] + [q for q in pts if q[0] > top[0]]
        foot = (top[0] + (pts[-1][0] - top[0]) // 4, G)
        self.p(right + [foot], sh(c, -0.25))
        if snow:
            self.p(snow, "eef4fa")
            cut = [q for q in snow if q[0] >= top[0]]
            self.p([top] + [q for q in cut if q != top], "b9c9dc")

    def tree(self, x, h, c="3c8a4a"):
        self.r(x - 1, G - h // 3, 2, h // 3 + 1, "5a3d26")
        r = max(3, h // 3)
        self.e(x - r, G - h, x + r, G - h // 4, c)
        self.e(x - r + 1, G - h + 1, x, G - h // 2, sh(c, 0.18))

    def pine(self, x, h, c="2f6e48", snow=False):
        self.r(x - 1, G - 3, 2, 4, "5a3d26")
        for k in range(3):
            y = G - h + k * h // 4
            half = 3 + k * h // 11
            self.cone(x, y, half, h // 3 + 2, c)
            if snow:
                self.p([(x, y), (x - half // 2, y + h // 7), (x + half // 2, y + h // 7)], "eef4fa")

    def palm(self, x, h):
        for i in range(h):
            self.r(x + int(3 * math.sin(i / h * 1.4)), G - i, 2, 1, "8a6438" if i % 3 else "5f4324")
        tx = x + 3
        for a in (-2.9, -2.4, -1.9, -1.2, -0.7, -0.2):
            q = [(tx + 13 * t * math.cos(a), G - h + 13 * t * math.sin(a) + 11 * t * t) for t in (0, 0.35, 0.7, 1)]
            self.l(q, "2f8a45", 2)

    def finish(self):
        """Contorno escuro de 1 px por fora."""
        a = self.img.load()
        edge = []
        for y in range(H):
            for x in range(W):
                if a[x, y][3]:
                    continue
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < W and 0 <= ny < H and a[nx, ny][3]:
                        edge.append((x, y))
                        break
        for q in edge:
            a[q] = INK + (255,)
        return self.img


# --- Marcos -------------------------------------------------------------------


def colonial(a, x, y, w, wall, floors=2):
    """Sobrado colonial: portas e janelas em arco, cimalha e telha de barro."""
    a.block(x, y, w, wall, side=0.1)
    a.r(x - 1, y - 2, w + 2, 2, "f4efe2")
    a.p([(x - 2, y - 2), (x + 3, y - 9), (x + w - 4, y - 9), (x + w + 1, y - 2)], "b0552f")
    a.l([(x + 3, y - 9), (x + w - 4, y - 9)], sh("b0552f", 0.3))
    step = (G - y) // floors
    for f in range(floors):
        for k in range(max(1, (w - 3) // 9)):
            xx, yy = x + 3 + k * 9, y + 4 + f * step
            tall = step - 8 if f < floors - 1 else G - yy + 1
            a.arch(xx, yy, 7, tall, "f4efe2")
            a.arch(xx + 1, yy + 1, 5, tall - 1, "2f6a58")
        if f < floors - 1:
            a.r(x, y + (f + 1) * step - 1, w, 1, "f4efe2")


def baroque(a, x, y, w, trim="d8a83c"):
    """Igreja barroca: duas torres com bulbo e frontão curvo."""
    s = "f4eee0"
    t = w // 4
    a.block(x + t, y + 22, w - 2 * t, s, side=0.08)
    a.e(x + t, y + 12, x + w - t - 1, y + 34, s)
    a.e(x + w // 2 - 3, y + 17, x + w // 2 + 3, y + 23, "5a7ca8")
    a.r(x + w // 2, y + 5, 1, 8, trim)
    a.r(x + w // 2 - 2, y + 7, 5, 1, trim)
    for x0 in (x, x + w - t):
        a.block(x0, y + 14, t, s)
        a.e(x0 + 1, y + 5, x0 + t - 2, y + 17, trim)
        a.r(x0 + t // 2, y, 1, 6, trim)
        a.arch(x0 + t // 2 - 2, y + 20, 5, 9, "4a4038")
        a.r(x0 - 1, y + 14, t + 2, 2, trim)
        a.r(x0 - 1, y + 36, t + 2, 2, trim)
    a.r(x + t, y + 37, w - 2 * t, 1, trim)
    for k in (-1, 0, 1):
        a.arch(x + w // 2 - 3 + k * 9, y + 42, 6, 11, "5a7ca8")
    a.arch(x + w // 2 - 5, G - 21, 11, 22, "6a4428")


def coconut(a, x, h, lean=8):
    """Coqueiro inclinado para a direita."""
    for i in range(h):
        t = i / h
        a.r(x + int(lean * t * t), G - i, 3 if t < 0.4 else 2, 1, "94754c" if i % 4 else "664c2e")
    tx, ty = x + lean, G - h
    for ang in (-3.2, -2.7, -2.2, -1.6, -1.0, -0.5, 0.0):
        q = [(tx + 17 * t * math.cos(ang), ty + 14 * t * math.sin(ang) + 13 * t * t) for t in (0, 0.3, 0.6, 1)]
        a.l(q, "2f8a45" if ang > -1.7 else "46a85a", 2)
    a.r(tx - 1, ty + 1, 4, 3, "7a8a3a")


def bahia(a):
    """Elevador Lacerda com o casario do Pelourinho e o Farol da Barra."""
    for x, y, w, c in ((2, 50, 22, "e9b440"), (24, 44, 22, "4f96c8"), (90, 48, 26, "dc7c8c")):
        colonial(a, x, y, w, c)
    s = "efe6d0"
    a.block(52, 14, 20, s)
    a.r(50, 12, 24, 3, sh(s, 0.4))
    a.r(55, 5, 14, 7, s)
    a.r(55, 4, 14, 1, sh(s, -0.3))
    for y in range(20, 96, 8):
        a.r(56, y, 3, 5, "4a5870")
        a.r(63, y, 3, 5, "4a5870")
    a.r(66, 24, 52, 7, s)
    a.r(66, 24, 52, 1, sh(s, 0.5))
    a.r(66, 31, 52, 2, sh(s, -0.35))
    for x in range(74, 116, 6):
        a.r(x, 26, 3, 3, "4a5870")
    a.block(106, 33, 7, sh(s, -0.1))
    a.p([(214, G), (222, 90), (250, 84), (296, 86), (318, 94), (319, G)], "8a7a66")
    a.p([(296, 86), (318, 94), (319, G), (286, G)], "6a5c4c")
    a.block(232, 70, 76, "f2ecdc", 22, side=0.1)
    for x in range(238, 302, 11):
        a.r(x, 76, 5, 7, "4a5870")
    a.r(231, 68, 78, 2, "c8b898")
    a.p([(260, 70), (264, 20), (278, 20), (282, 70)], "f6f4ec")
    for k, y in enumerate((20, 32, 44, 56)):
        half = 7 + (y - 20) * 0.08
        a.p([(271 - half, y), (271 + half, y), (271 + half + 0.5, y + 6), (271 - half - 0.5, y + 6)], "22262e")
    a.r(262, 17, 18, 3, "f6f4ec")
    a.r(265, 8, 12, 9, "ffe28a")
    a.r(270, 8, 2, 9, "8a6a2a")
    a.p([(263, 8), (271, 1), (279, 8)], "c8382e")
    coconut(a, 298, 46)
    coconut(a, 214, 38, 6)


def pernambuco(a):
    """Igreja no alto de Olinda e a sombrinha de frevo com o Marco Zero."""
    a.p([(0, G), (0, 82), (30, 74), (88, 76), (122, G)], "4a9a4e")
    a.p([(88, 76), (122, G), (84, G)], "357a3c")
    baroque(a, 26, 14, 48)
    colonial(a, 0, 72, 20, "dc7c8c", 1)
    colonial(a, 80, 74, 22, "e9b440", 1)
    coconut(a, 104, 52, 9)
    colors = ["e8382e", "f6c832", "2f8ad0", "3aa850"]
    cx, cy = 252, 46  # sombrinha de frevo, aberta e inclinada
    for k in range(8):
        x0 = cx - 36 + k * 9
        dome = [(x0 + i, cy - 30 * math.sqrt(max(0, 1 - ((x0 + i - cx) / 36) ** 2))) for i in range(0, 10, 3)]
        a.p([(cx, cy - 31)] + dome + [(x0 + 9, cy), (x0 + 4, cy + 4), (x0, cy)], colors[k % 4])
    for k in range(1, 8):
        a.l([(cx, cy - 31), (cx - 36 + k * 9, cy)], sh(colors[k % 4], -0.35))
    a.r(cx - 1, cy + 2, 3, 48, "d8dde4")
    a.r(cx - 1, cy + 2, 1, 48, "ffffff")
    a.d.arc([cx - 9, cy + 44, cx + 1, cy + 56], 0, 180, fill=sh("d8a83c", 0), width=3)
    a.r(cx, cy - 36, 1, 6, "d8a83c")
    s = "5a9a8c"  # coluna do Marco Zero
    a.block(290, 88, 24, "c9c0ac")
    a.block(295, 30, 13, s, 58)
    for y in range(32, 88, 7):
        a.r(295, y, 13, 2, sh(s, 0.35))
        a.r(299, y + 3, 4, 2, "d8a83c")
    for ang in (-2.6, -2.1, -1.57, -1.0, -0.5):
        a.l([(301, 28), (301 + 12 * math.cos(ang), 28 + 14 * math.sin(ang))], "d8a83c", 3)
    a.e(297, 22, 305, 30, "e8c25a")


def ceara(a):
    """Jangadas na areia e a Pedra Furada de Jericoacoara."""
    a.p([(0, G), (0, 94), (60, 90), (126, G)], "ecd8a8")
    for x, y, w, c in ((8, 28, 40, "f6efdc"), (62, 12, 48, "f2883c")):
        a.l([(x + w - 6, y), (x + w - 9, 92)], "7a5230", 3)
        a.p([(x + w - 7, y + 2), (x + w * 0.55, y + 26), (x + 2, 82), (x + w - 9, 84)], c)
        a.p([(x + w - 7, y + 2), (x + w - 9, 84), (x + w - 17, 84)], sh(c, -0.2))
        a.l([(x + w * 0.45, y + 34), (x + w - 9, y + 40)], "2f86b4", 3)
        a.p([(x - 6, 88), (x + w + 8, 88), (x + w + 2, 97), (x, 97)], "a8703c")
        a.r(x - 6, 88, w + 14, 2, sh("a8703c", 0.3))
        a.r(x + w - 4, 82, 8, 6, "8a5a30")
    r = "b8815a"
    a.p([(208, G), (212, 66), (222, 40), (238, 24), (262, 16), (286, 22), (302, 38), (312, 62), (319, G)], r)
    a.p([(286, 22), (302, 38), (312, 62), (319, G), (296, G), (294, 64)], sh(r, -0.28))
    a.p([(212, 66), (222, 40), (238, 24), (262, 16), (258, 26), (238, 40), (228, 66)], sh(r, 0.2))
    for k in range(26):
        x, y = a.rng.randint(214, 308), a.rng.randint(28, 98)
        if a.img.getpixel((x, y))[3] and a.img.getpixel((min(319, x + 7), y))[3]:
            a.r(x, y, a.rng.randint(4, 8), 1, sh(r, a.rng.choice([-0.35, 0.25])))
    a.d.polygon([(240, G), (238, 76), (246, 56), (262, 46), (278, 54), (284, 74), (282, G)], fill=(0, 0, 0, 0))
    a.l([(238, 76), (246, 56), (262, 46), (278, 54)], sh(r, -0.4), 2)
    a.p([(196, G), (206, 96), (244, 98), (250, G)], "ecd8a8")
    a.p([(276, G), (284, 96), (319, 94), (319, G)], "ecd8a8")


def maranhao(a):
    """Sobrados de azulejo de São Luís e o bumba meu boi diante das dunas."""
    for x, y, w, c in ((2, 40, 34, "5f9ecb"), (37, 32, 40, "eee6d2"), (78, 44, 34, "e2b04a")):
        colonial(a, x, y, w, c)
        for yy in range(y + 2, G - 6, 4):  # azulejos entre as janelas
            for xx in range(x + 2, x + w - 3, 4):
                if a.img.getpixel((xx, yy))[:3] == rgb(c):
                    a.r(xx, yy, 2, 2, sh("3f78b0" if c != "e2b04a" else "c88a2c", 0))
    a.r(37, 66, 40, 3, "3a4048")  # sacada de ferro
    for x in range(37, 77, 3):
        a.r(x, 60, 1, 7, "3a4048")
    a.p([(196, G), (232, 78), (252, 72), (276, 84), (300, 64), (319, 70), (319, G)], "f4e8cc")
    a.p([(252, 72), (276, 84), (290, G), (244, G)], "cdb58a")
    k = "17181f"
    a.p([(222, 58), (232, 52), (286, 52), (294, 60), (294, 84), (222, 84)], k)  # boi
    a.p([(222, 56), (212, 54), (204, 64), (206, 74), (214, 76), (226, 70)], k)
    a.l([(212, 55), (206, 46), (200, 44)], "f4efe2", 3)
    a.l([(219, 54), (219, 44), (214, 40)], "f4efe2", 3)
    a.r(208, 62, 3, 3, "f4efe2")
    a.r(214, 58, 5, 2, "ffd23c")
    a.p([(228, 54), (288, 54), (292, 80), (226, 80)], "a8283c")  # couro bordado
    a.r(226, 80, 67, 4, "ffd23c")
    for x in range(226, 293, 4):
        a.r(x, 84, 2, 14, ("e8483c", "f6c832", "3a8ad0", "4aac58")[x // 4 % 4])
    a.e(248, 58, 268, 76, "2f6fb8")
    for ang in range(0, 360, 45):
        t = math.radians(ang)
        a.l([(258, 67), (258 + 8 * math.cos(t), 67 + 7 * math.sin(t))], "ffe9a0")
    for x in (232, 278):
        a.e(x, 60, x + 9, 69, "f6c832")
        a.r(x + 3, 63, 3, 3, "e8483c")
    a.l([(294, 60), (302, 70), (301, 80)], k, 2)
    coconut(a, 304, 58, 6)


def tocantins(a):
    """Mesa de pedra do Jalapão com dunas e o Palácio Araguaia de Palmas."""
    r = "c07a50"
    a.p([(0, G), (0, 34), (6, 26), (84, 26), (90, 36), (96, 62), (120, G)], r)
    a.p([(70, 26), (84, 26), (90, 36), (96, 62), (120, G), (76, G)], sh(r, -0.3))
    for x in range(4, 84, 9):
        a.r(x + a.rng.randint(0, 4), 30, 2, 28, sh(r, a.rng.choice([-0.22, 0.2])))
    a.r(4, 24, 82, 3, "8aa850")
    a.p([(0, G), (0, 60), (40, 66), (98, 62), (122, G)], "8a9a4e")
    a.p([(0, G), (0, 84), (22, 76), (46, 86), (74, 78), (126, G)], "e8a850")
    a.p([(22, 76), (46, 86), (40, G), (30, G)], "c07c38")
    a.p([(74, 78), (126, G), (84, G)], "c07c38")
    for x in (12, 60, 102):  # capim dourado
        for k in range(9):
            a.l([(x, G), (x - 9 + k * 2, G - 17 + abs(k - 4))], ("f0c858", "c8923a")[k % 2])
    s = "efe6d2"  # palácio: colunata, cúpula dourada e escadaria
    a.r(200, 92, 119, 12, "c9bea6")
    a.r(206, 88, 113, 4, "ddd3bd")
    a.block(236, 34, 56, s, 10, side=0.12)
    a.e(246, 14, 282, 52, "e0ac38")
    a.r(246, 34, 37, 10, s)
    a.block(212, 48, 107, s, 40, side=0.12)
    a.r(208, 44, 111, 5, sh(s, 0.4))
    a.r(208, 49, 111, 1, sh(s, -0.35))
    for x in range(216, 316, 14):
        a.arch(x, 54, 10, 34, "4a6078")
        a.arch(x + 2, 57, 6, 31, "33465c")
    a.p([(268, 15), (280, 24), (282, 33), (270, 33)], "b88426")
    a.e(254, 18, 263, 26, "f8dc88")
    a.r(263, 4, 2, 11, "8a9098")
    a.p([(265, 4), (276, 7), (265, 10)], "2c5ab4")
    a.palm(200, 48)


def para(a):
    """Mercado Ver-o-Peso com barco de vela e a palafita no rio."""
    w, roof = "7fa8c8", "42648a"
    a.block(12, 58, 92, w, side=0.06)
    a.p([(8, 58), (16, 46), (100, 46), (108, 58)], roof)
    a.l([(16, 46), (100, 46)], sh(roof, 0.4))
    for x in range(26, 90, 11):
        a.arch(x, 66, 8, 38, "dce8ee")
        a.arch(x + 1, 68, 6, 36, "3a5068")
    for x in (2, 92):
        a.block(x, 40, 20, w)
        a.r(x - 1, 38, 22, 3, "dce8ee")
        a.arch(x + 6, 50, 8, 16, "dce8ee")
        a.arch(x + 7, 52, 6, 14, "3a5068")
        a.arch(x + 5, 78, 10, 26, "3a5068")
        for k in range(24):  # agulha de escamas
            half = max(0, round(10 * (1 - k / 24) ** 0.8))
            a.r(x + 10 - half, 37 - k, half * 2 + 1, 1, sh(roof, 0.25 if k % 4 == 0 else 0))
            a.r(x + 10 + half // 3, 37 - k, half - half // 3, 1, sh(roof, -0.25))
        a.r(x + 10, 8, 1, 6, "e8c040")
    a.p([(206, 90), (300, 90), (290, 102), (216, 102)], "2f7a9a")  # barco
    a.r(206, 88, 95, 3, "f4efe2")
    a.r(214, 95, 78, 2, "e8c040")
    a.r(249, 6, 3, 83, "6a4a30")
    a.p([(252, 8), (296, 62), (252, 82)], "e2703a")
    a.p([(252, 36), (274, 36), (290, 54), (252, 56)], "f2b04a")
    a.p([(252, 60), (294, 60), (280, 70), (252, 80)], "b8502a")
    a.p([(247, 14), (247, 80), (214, 80)], "f4ead2")
    a.p([(247, 60), (247, 80), (232, 80)], sh("f4ead2", -0.2))
    a.r(268, 78, 22, 10, "d8dde0")
    a.r(271, 80, 6, 5, "3a5068")
    a.r(280, 80, 6, 5, "3a5068")
    a.palm(304, 60)
    a.palm(312, 44)


def amazonas(a):
    """Teatro Amazonas e a arara no galho sobre a vitória-régia."""
    p, white = "d8887c", "f6ece0"
    a.r(0, 94, 118, 10, "c8bca8")
    a.r(4, 90, 110, 4, "ddd2be")
    a.block(6, 56, 104, p, 34, side=0.1)
    a.r(4, 53, 108, 4, white)
    a.r(4, 73, 108, 2, white)
    for x in range(10, 106, 12):
        a.arch(x, 59, 8, 13, white)
        a.arch(x + 1, 60, 6, 12, "3a5068")
        a.arch(x, 76, 8, 14, white)
        a.arch(x + 1, 78, 6, 12, "3a5068")
    a.p([(36, 53), (58, 42), (80, 53)], white)
    a.r(42, 40, 32, 6, white)
    colors = ("2a8a5a", "e8c040", "2f68b0", "c8483c")
    for y in range(28):  # cúpula de escamas
        half = round(19 * math.sqrt(1 - ((27 - y) / 28) ** 2))
        for x in range(-half, half + 1):
            c = colors[(x // 4 + y // 4 * 3) % 4]
            a.r(58 + x, 12 + y, 1, 1, sh(c, -0.28 if x > 7 else 0.12 if x < -8 else 0))
    a.r(54, 6, 8, 7, white)
    a.r(57, 1, 2, 6, "e8c040")
    a.palm(112, 50)
    a.e(200, 92, 262, G + 6, "3f9a4a")  # vitórias-régias
    a.e(204, 91, 258, 101, "5ab85a")
    a.e(268, 96, 318, G + 6, "3f9a4a")
    a.e(272, 95, 314, 103, "5ab85a")
    for k in range(7):
        ang = math.pi * k / 6
        a.p([(231, 95), (231 + 12 * math.cos(ang) - 3, 92 - 9 * math.sin(ang)), (231 + 12 * math.cos(ang) + 3, 92 - 9 * math.sin(ang))], ("f4c8dc", "fff0f6")[k % 2])
    a.r(228, 90, 7, 4, "f0c040")
    a.l([(319, 34), (286, 44), (250, 42)], "7a5638", 5)  # galho
    a.l([(319, 32), (286, 42), (250, 40)], "a07a50", 1)
    for x, y in ((308, 26), (298, 34), (316, 44)):
        a.e(x - 9, y - 5, x + 9, y + 5, "2f8a48")
        a.l([(x - 8, y), (x + 8, y)], "57b068")
    red = "d8323a"  # arara
    a.p([(262, 40), (268, 88), (276, 90), (278, 44)], red)
    a.p([(270, 44), (276, 90), (281, 80), (279, 44)], "2f62c8")
    a.e(258, 10, 280, 48, red)
    a.p([(270, 20), (282, 26), (284, 58), (276, 66), (268, 44)], "f0c040")
    a.p([(272, 34), (283, 34), (284, 58), (277, 68)], "2f62c8")
    a.e(256, 2, 276, 22, red)
    a.e(256, 7, 267, 17, "f4efe6")
    a.r(261, 10, 2, 2, INK)
    a.p([(258, 7), (250, 12), (252, 21), (258, 16)], "2a2c34")


def mato_grosso(a):
    """Paredão com a queda do Véu de Noiva e dois tuiuiús do Pantanal."""
    r = "c8623c"
    a.p([(0, G), (0, 14), (30, 10), (52, 16), (86, 12), (96, 30), (100, 66), (124, G)], r)
    a.p([(86, 12), (96, 30), (100, 66), (124, G), (84, G), (80, 40)], sh(r, -0.3))
    for x in range(3, 84, 8):
        x += a.rng.randint(0, 4)
        a.r(x, 18, a.rng.randint(2, 4), 48, sh(r, a.rng.choice([-0.24, 0.16, -0.12])))
    for y in (30, 44, 55):
        a.l([(0, y), (30, y - 3), (60, y + 2), (92, y - 2)], sh(r, -0.3))
    a.p([(0, 14), (30, 10), (52, 16), (86, 12), (90, 19), (52, 21), (30, 15), (0, 19)], "6a9a48")
    a.r(43, 17, 7, 66, "f2f9fb")  # queda
    a.r(43, 17, 2, 66, "ffffff")
    a.r(47, 20, 1, 60, "bcd8e4")
    a.p([(0, G), (0, 68), (34, 78), (62, 80), (98, 66), (126, G)], "4a8a44")
    a.e(34, 78, 60, 88, "dceef2")
    for i in range(34):
        x, y = a.rng.randint(2, 112), a.rng.randint(76, G)
        if a.img.getpixel((x, y))[3]:
            a.e(x - 4, y - 3, x + 4, y + 3, a.rng.choice(["5a9a4c", "3c7638"]))
    a.p([(196, G), (206, 96), (319, 94), (319, G)], "8aaa48")  # brejo
    a.r(214, 98, 88, 3, "5a9cc0")
    a.r(222, 98, 60, 1, "a8dcea")
    for x, k in ((212, 1.0), (262, 0.8)):
        def q(dx, dy):
            return (x + dx * k, G - 4 - dy * k)
        for dx in (16, 24):
            a.l([q(dx, 0), q(dx, 40)], "24262e", 2)
            a.l([q(dx, 0), q(dx + 5, 0)], "24262e", 2)
        a.p([q(-2, 34), q(10, 52), q(32, 60), q(38, 48), q(30, 36), q(12, 32)], "f4f2ea")
        a.p([q(-2, 34), q(12, 32), q(30, 36), q(34, 42), q(12, 40)], "bcb8ac")
        a.p([q(28, 54), q(33, 66), q(41, 66), q(39, 50)], "d8323a")
        a.p([q(32, 64), q(33, 80), q(41, 80), q(41, 64)], "24262e")
        a.e(*q(30, 90), *q(43, 77), "24262e")
        a.p([q(40, 88), q(62, 76), q(62, 73), q(40, 80)], "3a3d48")
        a.r(round(q(37, 86)[0]), round(q(37, 86)[1]), 2, 2, "f4f4f0")
    for x in range(200, 318, 9):
        a.l([(x, G), (x + a.rng.randint(-3, 3), G - a.rng.randint(8, 16))], "a8bc5c", 2)


def mato_grosso_do_sul(a):
    """Ipê-roxo com araras-azuis e a onça-pintada na beira do rio."""
    a.p([(0, G), (0, 92), (60, 88), (124, G)], "6a9a48")
    for i in range(62):
        w = 5 + max(0, i - 44) // 4
        a.r(48 - w // 2 + round(3 * math.sin(i / 14)), 40 + i, w, 1, "6a5444")
        a.r(48 - w // 2 + round(3 * math.sin(i / 14)) + w - 2, 40 + i, 2, 1, "4a3a30")
    for x1, y1 in ((16, 38), (82, 36), (34, 22), (66, 20)):
        a.l([(48, 56), (x1, y1)], "5a4638", 4)
    p = "b45ac0"
    for x, y, r in ((16, 38, 17), (84, 36, 17), (32, 22, 19), (68, 20, 19), (50, 34, 18), (50, 14, 14)):
        a.e(x - r, y - r * 0.8, x + r, y + r * 0.8, p)
        a.e(x - r + 2, y - r * 0.8 + 1, x + r * 0.4, y + r * 0.2, sh(p, 0.16))
    for _ in range(170):
        x, y = a.rng.randint(0, 102), a.rng.randint(0, 52)
        if a.img.getpixel((x, y))[3]:
            a.r(x, y, 2, 2, sh(p, a.rng.choice([0.45, 0.3, -0.2, -0.3])))
    for x, y in ((24, 46), (76, 44)):  # araras-azuis
        b = "2a48c0"
        a.p([(x, y), (x + 9, y + 2), (x + 8, y + 22), (x + 5, y + 36), (x + 2, y + 22)], b)
        a.p([(x + 5, y + 2), (x + 9, y + 2), (x + 8, y + 22), (x + 5, y + 34)], sh(b, -0.3))
        a.e(x - 1, y - 6, x + 10, y + 7, b)
        a.p([(x - 1, y - 3), (x - 6, y + 2), (x - 3, y + 6), (x + 1, y + 2)], "24262e")
        a.r(x + 2, y - 2, 3, 3, "f4d040")
        a.r(x + 3, y - 1, 1, 1, INK)
        a.r(x, y + 3, 2, 2, "f4d040")
    o = "dc9a3c"  # onça sentada de frente
    a.p([(232, G), (228, 78), (240, 58), (280, 58), (292, 78), (290, G)], o)
    a.p([(268, 58), (280, 58), (292, 78), (290, G), (276, G)], sh(o, -0.22))
    a.p([(250, 62), (270, 62), (274, G), (246, G)], "f6ecd8")
    for x in (238, 270):
        a.r(x, 84, 13, 20, o)
        a.r(x + 10, 84, 3, 20, sh(o, -0.22))
        a.r(x, 100, 13, 4, "f6ecd8")
    for x in (232, 272):
        a.e(x, 10, x + 17, 26, o)
        a.e(x + 4, 13, x + 13, 23, "3a2c24")
    a.e(230, 14, 290, 66, o)
    a.p([(268, 18), (284, 26), (290, 42), (282, 58), (268, 64)], sh(o, -0.16))
    a.e(244, 42, 276, 66, "f6ecd8")
    for x in (240, 268):
        a.e(x, 32, x + 12, 41, "f4e48a")
        a.r(x + 5, 33, 3, 8, INK)
        a.l([(x - 1, 32), (x + 12, 31)], "3a2c24", 2)
    a.p([(254, 45), (266, 45), (260, 52)], "c86a5a")
    a.l([(260, 52), (260, 57)], "3a2c24", 2)
    a.l([(252, 60), (260, 57), (268, 60)], "3a2c24", 2)
    spots = [(244, 24), (252, 19), (260, 23), (268, 19), (276, 24), (236, 34), (284, 36), (236, 46), (284, 48),
             (260, 31), (234, 72), (240, 80), (284, 74), (286, 86), (242, 92), (274, 91), (278, 66), (238, 64)]
    for x, y in spots:
        a.e(x - 3, y - 2, x + 3, y + 2, "3a2c24")
        a.r(x - 1, y, 2, 1, sh(o, -0.2))
    for x in range(204, 318, 6):
        h = a.rng.randint(8, 20)
        a.l([(x, G), (x + a.rng.randint(-4, 4), G - h)], a.rng.choice(["5a9a48", "86b04e", "3f7a3c"]), 3)


def goias(a):
    """Matriz de Pirenópolis, ipê-amarelo e o relógio art déco de Goiânia."""
    w, t = "f6f2e6", "b0552f"
    a.block(24, 48, 56, w, side=0.06)
    a.p([(20, 48), (52, 26), (84, 48)], t)
    a.p([(28, 47), (52, 31), (76, 47)], w)
    a.e(47, 35, 57, 45, "2f6ab0")
    for x in (2, 78):
        a.block(x, 30, 24, w)
        a.p([(x - 3, 30), (x + 12, 14), (x + 26, 30)], t)
        a.p([(x + 12, 14), (x + 26, 30), (x + 12, 30)], sh(t, -0.25))
        a.r(x + 11, 6, 2, 9, "5a4a3a")
        a.r(x + 8, 8, 8, 2, "5a4a3a")
        a.arch(x + 8, 36, 8, 13, "2f6ab0")
        a.r(x + 8, 62, 8, 12, "2f6ab0")
        a.r(x, 54, 24, 2, sh(w, -0.18))
    for x in (32, 48, 64):
        a.r(x - 1, 57, 10, 15, "2f6ab0")
        a.r(x + 1, 59, 6, 11, "dceaf4")
        a.r(x + 3, 59, 1, 11, "2f6ab0")
    a.arch(44, 80, 16, 24, "8a5230")
    a.r(51, 86, 2, 18, sh("8a5230", -0.35))
    c = "efe4c8"  # relógio art déco
    a.block(262, 92, 46, sh(c, -0.12))
    a.block(268, 82, 34, c)
    for i, (x, y, ww) in enumerate(((272, 58, 26), (275, 36, 20), (278, 18, 14))):
        a.block(x, y, ww, c, 104 - y if not i else None)
        for k in range(x + 5, x + ww - 4, 4):
            a.r(k, y + 4, 1, 90 - y, sh(c, -0.3))
        a.r(x - 1, y, ww + 2, 2, sh(c, 0.4))
    a.r(276, 20, 18, 18, sh(c, 0.3))
    a.e(277, 21, 292, 36, "2a3040")
    a.e(279, 23, 290, 34, "fdf6dc")
    a.l([(285, 28), (285, 24)], INK)
    a.l([(285, 28), (288, 30)], INK)
    a.r(282, 10, 6, 9, c)
    a.r(284, 2, 2, 9, "8a9098")
    y = "f0c42e"  # ipê-amarelo
    a.l([(226, G), (228, 74), (224, 56)], "5a4638", 5)
    a.l([(228, 74), (244, 54)], "5a4638", 3)
    a.l([(227, 78), (210, 60)], "5a4638", 3)
    for cx, cy, r in ((210, 58, 13), (246, 54, 13), (222, 42, 16), (238, 40, 15), (229, 58, 13)):
        a.e(cx - r, cy - r * 0.8, cx + r, cy + r * 0.8, y)
        a.e(cx - r + 2, cy - r * 0.8 + 1, cx + r * 0.3, cy, sh(y, 0.25))
    for _ in range(110):
        x, yy = a.rng.randint(196, 260), a.rng.randint(28, 70)
        if a.img.getpixel((x, yy))[3]:
            a.r(x, yy, 2, 2, sh(y, a.rng.choice([0.5, -0.16, -0.26])))
    for _ in range(16):
        a.r(a.rng.randint(204, 256), G - a.rng.randint(0, 2), 3, 1, y)


def rio(a):
    """Cristo no alto do morro e o Pão de Açúcar com o bondinho."""
    a.p([(0, G), (0, 80), (18, 66), (34, 46), (48, 42), (60, 50), (80, 78), (112, G)], "3f7f4a")
    a.p([(48, 42), (60, 50), (80, 78), (112, G), (58, G)], "2f6439")
    for i in range(70):
        x, y = a.rng.randint(4, 100), a.rng.randint(56, G)
        if a.img.getpixel((x, y))[3]:
            a.r(x, y, 3, 2, a.rng.choice(["56995a", "357041"]))
    s = "e6e2d6"
    a.r(44, 36, 9, 7, "b5ae9c")
    a.p([(45, 36), (46, 14), (51, 14), (52, 36)], s)
    a.r(50, 15, 2, 21, sh(s, -0.22))
    a.r(31, 16, 35, 4, s)
    a.r(31, 19, 35, 1, sh(s, -0.22))
    a.r(46, 8, 5, 6, s)
    a.r(50, 9, 1, 5, sh(s, -0.22))
    c = "7d7468"
    a.p([(226, G), (232, 60), (240, 36), (250, 25), (262, 26), (272, 40), (280, 66), (288, G)], c)
    a.p([(262, 26), (272, 40), (280, 66), (288, G), (262, G), (258, 50)], sh(c, -0.25))
    a.l([(246, 34), (240, 60), (240, 84)], sh(c, 0.2))
    a.l([(253, 32), (250, 70)], sh(c, -0.15))
    a.p([(280, G), (292, 78), (306, 70), (319, 76), (319, G)], sh(c, -0.1))
    for x in range(228, 319, 7):
        a.e(x, 90, x + 9, G + 3, "3f8a48")
    a.l([(262, 26), (306, 70)], "2a2d38")
    a.r(280, 45, 9, 6, "ffd23c")
    a.r(281, 46, 7, 2, "3a4660")


def minas(a):
    """Igreja barroca numa ladeira de Ouro Preto e a igrejinha da Pampulha."""
    a.p([(0, G), (0, 84), (26, 76), (86, 80), (124, G)], "4a8a4e")
    a.p([(86, 80), (124, G), (80, G)], "357040")
    baroque(a, 28, 10, 50, "c8a24c")
    colonial(a, 0, 70, 24, "f4f0e4", 1)
    colonial(a, 82, 76, 26, "f4f0e4", 1)
    a.p([(196, G), (204, 98), (319, 98), (319, G)], "6ab04e")
    b = "4f7fc4"
    for x, w, h in ((206, 22, 30), (226, 44, 58), (268, 26, 38), (292, 24, 28)):
        for px in range(w):
            u = (px + 0.5) / w * 2 - 1
            tall = round(h * math.sqrt(1 - abs(u) ** 2.3))
            a.r(x + px, 98 - tall, 1, tall + 1, sh(b, 0.12 if u < -0.3 else -0.18 if u > 0.5 else 0))
            a.r(x + px, 95 - tall, 1, 4, "f8f8f4")
        for k in range(5, w - 4, 6):  # azulejos em curvas brancas
            u = (k + 0.5) / w * 2 - 1
            top = 98 - round(h * math.sqrt(1 - abs(u) ** 2.3)) + 9
            for y in range(top, 96):
                if (y + k) % 7 < 5:
                    a.r(x + k + round(1.4 * math.sin(y * 0.5 + k)), y, 2, 1, "dcecf6")
    a.p([(199, 28), (211, 28), (207, 98), (203, 98)], "f0eee6")
    a.p([(207, 28), (211, 28), (207, 98), (205, 98)], "c4c0b4")
    for y in range(34, 90, 6):
        a.r(202, y, 6, 2, "8a9098")
    a.r(248, 26, 2, 13, "5a6068")
    a.r(245, 29, 8, 2, "5a6068")


def sao_paulo(a):
    """O museu suspenso da Paulista com a torre de TV e a ponte estaiada."""
    for x, y, w, c in ((0, 34, 18, "8d97a8"), (16, 22, 20, "c9b89c"), (88, 28, 22, "a4b0bc")):
        a.tower(x, y, w, c)
    for y in range(2, 40):  # antena
        half = 1 + y // 9
        c = "e2483c" if y // 5 % 2 == 0 else "f0f0ec"
        a.r(62 - half, y, 2, 1, c)
        a.r(62 + half, y, 2, 1, c)
        if y % 5 == 0:
            a.r(62 - half, y, half * 2 + 2, 1, c)
    a.block(48, 40, 30, "b8a890")
    a.windows(51, 44, 24, 24, "3a5068", lit="ffe29a")
    red = "d8342e"
    a.r(4, 62, 108, 7, red)
    a.r(4, 62, 108, 2, sh(red, 0.25))
    a.r(12, 69, 92, 20, "aab0ac")
    a.r(12, 72, 92, 12, "33506a")
    for x in range(14, 103, 7):
        a.r(x, 73, 5, 10, "6a9ab8" if x // 7 % 3 else "ffe29a")
    a.r(12, 87, 92, 2, "80868a")
    for x in (4, 102):
        a.r(x, 62, 10, 42, red)
        a.r(x + 7, 62, 3, 42, sh(red, -0.3))
    deck = 86
    for side in (-1, 1):  # cabos amarelos
        for i in range(11):
            a.l([(262 + side * (14 - i // 3), 10 + i * 3), (262 + side * (18 + i * 6), deck)], "f0c838")
    s = "e4e6e4"
    a.p([(243, 4), (249, 4), (283, G), (274, G)], sh(s, -0.22))
    a.p([(275, 4), (281, 4), (250, G), (241, G)], s)
    a.p([(279, 4), (281, 4), (250, G), (247, G)], sh(s, -0.25))
    a.r(251, 44, 22, 5, s)
    a.r(192, deck, 127, 5, "d0d4d4")
    a.r(192, deck + 4, 127, 2, "80868a")
    a.r(192, deck, 127, 1, "ffffff")
    for x in (206, 306):
        a.r(x, deck + 6, 6, 14, "a8aeb0")


def araucaria(a, x, h):
    a.r(x - 1, G - h, 3, h, "6a4a34")
    for k, half in enumerate((13, 10, 7)):
        y = G - h + k * 7
        a.p([(x - half, y - 3), (x - half + 3, y + 2), (x + half - 2, y + 2), (x + half + 1, y - 3), (x, y)], "2f6e48")
        a.l([(x - half, y - 3), (x, y)], "4a9060")


def parana(a):
    """As Cataratas do Iguaçu e a estufa do Jardim Botânico."""
    rock = "7d6656"
    a.p([(0, G), (0, 26), (20, 20), (90, 24), (134, 38), (150, G)], rock)
    a.p([(90, 24), (134, 38), (150, G), (112, G)], sh(rock, -0.25))
    for x0, x1, y0 in ((4, 26, 22), (32, 60, 21), (66, 86, 24), (92, 108, 29), (114, 126, 36)):
        for x in range(x0, x1):
            a.r(x, y0, 1, 38, "f2fafa" if x % 4 else "bcdce8")
        a.r(x0 - 2, y0 + 38, x1 - x0 + 6, 4, sh(rock, 0.1))
        for x in range(x0 - 1, x1 + 3):
            a.r(x, y0 + 41, 1, G - y0 - 40, "f2fafa" if x % 3 else "bcdce8")
    for x in (0, 27, 61, 87, 109, 127):
        a.e(x - 4, 12 + x // 9, x + 8, 24 + x // 9, "3f8a44")
    for i in range(60):
        a.r(a.rng.randint(0, 146), a.rng.randint(92, G - 1), a.rng.randint(4, 10), 2,
            a.rng.choice(["ffffff", "e2f2f6"]))
    a.r(190, 97, 129, G - 97, "6ab04e")
    for x in (192, 310):
        araucaria(a, x + 2, 52 if x < 200 else 46)
    for x0, w, base, rise in ((204, 40, 24, 12), (270, 40, 24, 12), (230, 54, 38, 24)):
        for px in range(w):
            u = (px + 0.5) / w * 2 - 1
            tall = base + round(rise * math.sqrt(1 - u * u))
            a.r(x0 + px, 97 - tall, 1, tall, "7aa8b4" if px % 6 == 0 else "d4eef4" if u < 0.4 else "b0d4de")
            a.r(x0 + px, 96 - tall, 1, 2, "ffffff")
        for y in range(8, base + 1, 8):
            a.r(x0, 97 - y, w, 1, "7aa8b4")
    a.r(250, 80, 14, 17, "f8f8f4")
    a.r(252, 82, 10, 15, "5a8a98")
    for x in range(196, 316, 10):
        a.r(x, 99, 8, 2, ("e2485a", "f4d048", "f4f0f0")[x // 10 % 3])


def santa_catarina(a):
    """Moinho e casas de enxaimel, e a ponte Hercílio Luz."""
    beam = "5a3a28"
    a.p([(0, G), (0, 82), (40, 70), (100, 76), (134, G)], "4a8a4e")
    a.p([(34, 40), (54, 40), (62, G), (26, G)], "f2e8d2")
    a.p([(48, 40), (54, 40), (62, G), (52, G)], "c8bca4")
    for y, half in ((40, 11), (60, 14), (82, 17)):
        a.r(44 - half, y, half * 2, 2, beam)
    a.l([(34, 40), (26, G)], beam, 2)
    a.l([(54, 40), (62, G)], beam, 2)
    a.p([(30, 40), (44, 22), (58, 40)], "a8482f")
    a.p([(44, 22), (58, 40), (46, 40)], "7a3424")
    a.r(39, 88, 10, G - 88, beam)
    a.r(41, 66, 7, 8, "5a8aa0")
    for k in range(4):
        t = math.pi / 2 * k + 0.5
        dx, dy = math.cos(t), math.sin(t)
        q = [(44 + dx * i - dy * j, 34 + dy * i + dx * j) for i, j in ((8, 1), (32, 1), (32, 7), (8, 7))]
        a.p(q, "f8f4ea")
        a.l([(44, 34), (44 + dx * 33, 34 + dy * 33)], beam, 2)
    a.r(76, 74, 42, G - 74, "f2e8d2")
    a.p([(70, 75), (97, 42), (124, 75)], "a8482f")
    a.p([(97, 42), (124, 75), (112, 75), (97, 56)], "7a3424")
    a.p([(80, 74), (97, 53), (114, 74)], "f2e8d2")
    for x in (76, 96, 116):
        a.r(x, 74, 2, G - 74, beam)
    a.r(76, 74, 42, 2, beam)
    a.r(84, 66, 26, 2, beam)
    for x in (82, 104):
        a.r(x, 82, 9, 9, "5a8aa0")
        a.r(x - 1, 92, 11, 2, "e2485a")
    s, d = "e4e8e8", "98a0a6"
    a.r(176, 95, 143, G - 95, "3a9ac0")
    for x in range(180, 316, 13):
        a.r(x, 98 + x % 3, 7, 1, "c8f0f4")
    a.r(176, 80, 143, 4, s)
    a.r(176, 83, 143, 2, d)
    for x in range(180, 318, 7):
        a.l([(x, 85), (x + 3, 89)], d)
    for i in range(140):
        if i < 34:
            top = 58 * i / 34
        elif i < 106:
            u = (i - 70) / 36
            top = 10 + 48 * u * u
        else:
            top = 58 * (140 - i) / 34
        a.r(178 + i, 80 - round(top), 1, 2, s)
        if i % 6 == 3:
            a.r(178 + i, 80 - round(top), 1, round(top), d)
    for x in (207, 279):
        a.r(x, 14, 3, 84, s)
        a.r(x + 8, 14, 3, 84, d)
        for y in range(16, 90, 11):
            a.r(x, y, 11, 2, s)
            a.l([(x + 2, y + 2), (x + 8, y + 10)], d)
            a.l([(x + 8, y + 2), (x + 2, y + 10)], d)
        a.r(x - 3, 94, 17, G - 94, "b0a898")


def rio_grande_do_sul(a):
    """O Gasômetro de Porto Alegre e a igreja de pedra da serra."""
    b = "d8a87c"
    a.block(4, 50, 86, b)
    a.r(2, 47, 90, 4, sh(b, 0.25))
    for x in range(10, 82, 10):
        a.r(x, 56, 6, 36, "4a3e38")
        for y in range(58, 90, 6):
            a.r(x, y, 6, 4, "ffe29a" if (x + y) % 7 == 0 else "6a8aa0")
    a.r(4, 96, 86, G - 96, sh(b, -0.2))
    a.p([(103, 2), (113, 2), (118, G), (98, G)], sh(b, -0.05))
    a.p([(110, 2), (113, 2), (118, G), (112, G)], sh(b, -0.3))
    for y in range(2, G - 6, 15):
        half = 5 + y * 5 // G
        a.r(108 - half, y, half * 2, 2, sh(b, -0.35))
    c = "a08c7c"
    for x, h in ((196, 60), (306, 68)):
        araucaria(a, x, h)
    a.block(216, 62, 76, c)
    a.p([(212, 63), (228, 44), (280, 44), (296, 63)], "5a6268")
    for x in (222, 232, 270, 280):
        a.r(x, 72, 6, 20, "3a4a5a")
        a.p([(x, 72), (x + 3, 67), (x + 6, 72)], "3a4a5a")
        a.r(x + 2, 76, 2, 12, "f0b850")
    a.block(242, 34, 24, sh(c, 0.1))
    a.p([(241, 35), (254, 2), (267, 35)], sh(c, -0.12))
    a.p([(254, 2), (267, 35), (256, 35)], sh(c, -0.35))
    for x in (240, 265):
        a.p([(x - 1, 38), (x + 1, 24), (x + 4, 38)], sh(c, -0.1))
    a.e(247, 42, 260, 55, "3a4a5a")
    a.e(250, 45, 257, 52, "f0b850")
    a.r(248, 82, 12, G - 82, "5a3a28")
    a.p([(248, 82), (254, 75), (260, 82)], "5a3a28")
    for i in range(70):
        a.r(a.rng.randint(217, 288), a.rng.randint(64, G - 2), 3, 1, sh(c, -0.16))
    for x in range(204, 316, 9):
        if not 242 < x < 262:
            a.e(x, 95, x + 9, G + 3, "3f8a48")
            a.r(x + 2, 97, 3, 2, "8a92f0")
            a.r(x + 5, 99, 3, 2, "c88ad0")


# Ordem dos estados em championship.json: (id, desenho, cores da bandeira).
REGIONS = [
    ("ba", bahia, ["d8343c", "f4f4f4", "2c5ab4"]),
    ("pe", pernambuco, ["2c5ab4", "f4f4f4", "ffc83c"]),
    ("ce", ceara, ["2a9a4a", "ffd83c", "2a9a4a"]),
    ("ma", maranhao, ["d8343c", "f4f4f4", "22222a"]),
    ("to", tocantins, ["2c5ab4", "f4f4f4", "ffc83c"]),
    ("pa", para, ["d8343c", "f4f4f4", "2c5ab4"]),
    ("am", amazonas, ["f4f4f4", "d8343c", "2c5ab4"]),
    ("mt", mato_grosso, ["2c5ab4", "f4f4f4", "2a9a4a"]),
    ("ms", mato_grosso_do_sul, ["2a9a4a", "f4f4f4", "2c5ab4"]),
    ("go", goias, ["2a9a4a", "ffd83c", "2c5ab4"]),
    ("mg", minas, ["f4f4f4", "d8343c", "f4f4f4"]),
    ("rj", rio, ["2c6ab8", "f4f4f4", "2c6ab8"]),
    ("sp", sao_paulo, ["22222a", "f4f4f4", "d8343c"]),
    ("pr", parana, ["2a9a4a", "f4f4f4", "2c5ab4"]),
    ("sc", santa_catarina, ["d8343c", "f4f4f4", "2a9a4a"]),
    ("rs", rio_grande_do_sul, ["2a9a4a", "d8343c", "ffd83c"]),
]


def main():
    rows = math.ceil(len(REGIONS) / COLS)
    sheet = Image.new("RGBA", (W * COLS, H * rows))
    bleeds = {}
    for i, (key, draw, _) in enumerate(REGIONS):
        art = Art(i)
        draw(art)
        img = art.finish()
        bleeds[key] = [any(img.getpixel((x, y))[3] for y in range(H - 8)) for x in (0, W - 1)]
        sheet.paste(img, (i % COLS * W, i // COLS * H))
    sheet.save(OUT, optimize=True)
    meta = {
        "order": [k for k, _, _ in REGIONS],
        "panels": {k: [i % COLS * W, i // COLS * H, W, H] for i, (k, _, _) in enumerate(REGIONS)},
        "bleeds": bleeds,
        "flags": {k: colors for k, _, colors in REGIONS},
    }
    META.write_text(json.dumps(meta) + "\n")
    if "--preview" in sys.argv:
        bg = Image.new("RGBA", sheet.size, (134, 178, 214, 255))
        bg.alpha_composite(sheet)
        bg.save(sys.argv[sys.argv.index("--preview") + 1])
    print(f"landmarks: {sheet.width}x{sheet.height}")


if __name__ == "__main__":
    main()
