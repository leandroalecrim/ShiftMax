#!/usr/bin/env python3
"""Gera os cenários locais de cada região (pixel art 16-bit): um marco do país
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


def usa(a):
    """Estátua da Liberdade e arranha-céus de Nova York."""
    g = "6fae9c"
    a.block(26, 84, 44, "b9a88c")
    a.block(32, 70, 32, "cdbd9f", 14)
    a.r(30, 69, 36, 2, "a08f73")
    a.r(42, 76, 12, 6, "7b6d57")
    a.p([(41, 69), (43, 42), (46, 36), (52, 36), (55, 44), (57, 69)], g)
    a.p([(51, 69), (52, 37), (55, 44), (57, 69)], sh(g, -0.28))
    for x in (45, 48):
        a.l([(x, 44), (x - 1, 68)], sh(g, -0.2))
    a.l([(44, 46), (54, 56)], sh(g, 0.3))
    a.l([(43, 43), (38, 22)], g, 3)  # braço da tocha
    a.r(35, 19, 6, 3, sh(g, -0.2))
    a.p([(36, 18), (38, 11), (41, 18)], "ffc83c")
    a.r(38, 14, 1, 4, "fff0b0")
    a.p([(54, 42), (60, 46), (58, 54), (53, 50)], sh(g, -0.1))  # tábua
    a.e(45, 28, 52, 37, g)
    a.r(50, 30, 2, 5, sh(g, -0.28))
    for k in range(5):
        t = math.radians(-150 + k * 30)
        a.l([(48, 31), (48 + 9 * math.cos(t), 31 + 9 * math.sin(t))], sh(g, 0.25))
    a.r(45, 28, 7, 2, sh(g, -0.15))
    a.tower(226, 58, 22, "8d97a8")
    a.tower(292, 48, 24, "a48f7a")
    a.block(252, 36, 32, "b8b2a4")
    a.block(257, 22, 22, "b8b2a4", 14)
    a.block(262, 12, 12, "c6c0b2", 10)
    a.r(267, 1, 2, 11, "d5dbe4")
    a.windows(256, 40, 26, 60, "39465f", lit="ffe29a")
    a.windows(260, 25, 18, 10, "39465f", lit="ffe29a")


def canada(a):
    """Montanhas Rochosas com pinheiros e a torre de Toronto."""
    a.peak([(0, G), (0, 60), (22, 34), (34, 46), (58, 12), (84, 48), (112, G)], "72829a",
           [(58, 12), (44, 31), (50, 29), (55, 37), (62, 30), (68, 38), (72, 31)])
    for x, h in ((8, 26), (22, 34), (40, 24), (78, 30), (94, 22)):
        a.pine(x, h, snow=True)
    a.tower(222, 62, 18, "7f93ad")
    a.tower(286, 54, 20, "6f8098")
    a.tower(304, 70, 16, "9aa5b4")
    a.p([(258, 34), (264, 34), (268, G), (254, G)], "c5ccd6")
    a.p([(262, 34), (264, 34), (268, G), (263, G)], "8f9aaa")
    a.e(250, 26, 272, 38, "aab4c2")
    a.r(250, 31, 23, 2, "3a4660")
    a.r(252, 34, 19, 1, "d0402f")
    a.block(258, 14, 6, "c5ccd6", 12)
    a.r(260, 1, 2, 13, "d0402f")
    a.block(236, 84, 18, "d8dde4")


def south_america(a):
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


def britain(a):
    """Parlamento com o Big Ben e o ônibus de dois andares."""
    s = "c9a368"
    a.block(0, 70, 64, s)
    for x in range(3, 62, 8):
        a.arch(x, 76, 4, 10, "5a4a36")
        a.arch(x, 90, 4, 12, "5a4a36")
        a.cone(x + 5, 60, 2, 10, s)
    a.r(0, 70, 64, 1, sh(s, 0.4))
    a.r(0, 87, 64, 1, sh(s, -0.3))
    a.block(66, 34, 20, s)
    a.r(64, 32, 24, 2, sh(s, -0.3))
    for y in range(52, G, 8):
        for x in (70, 75, 80):
            a.r(x, y, 2, 5, "5a4a36")
    a.block(66, 14, 20, sh(s, 0.12), 18)
    a.e(69, 16, 83, 30, "f6f2e2")
    a.d.ellipse([69, 16, 83, 30], outline=sh("2c3a55", 0))
    a.l([(76, 23), (76, 18)], INK)
    a.l([(76, 23), (80, 25)], INK)
    a.cone(76, 1, 10, 13, "4a6a62")
    a.block(222, 60, 34, "b9705a")
    a.windows(226, 66, 28, 34, "f0e8d8", 7, 9)
    a.block(258, 50, 30, "d8cdb8")
    a.windows(262, 56, 24, 42, "3a4660", 7, 9)
    a.p([(222, 60), (239, 48), (256, 60)], "5b4a4a")
    r = "d0302c"
    a.r(276, 68, 42, 32, r)
    a.r(276, 68, 42, 2, sh(r, 0.3))
    a.r(314, 68, 4, 32, sh(r, -0.3))
    for y in (72, 85):
        for x in range(279, 312, 8):
            a.r(x, y, 6, 7, "b9dcea")
            a.r(x, y + 5, 6, 2, "7fa9bd")
    a.r(276, 81, 42, 2, "f6e8c0")
    for x in (284, 306):
        a.e(x, 95, x + 8, G, "1c1e26")
        a.r(x + 3, 98, 2, 2, "aab4c2")


def ireland(a):
    """Castelo de pedra, torre redonda e cruz celta nas colinas verdes."""
    a.e(-40, 78, 130, 150, "3f9a4e")
    a.e(200, 82, 360, 150, "4bab58")
    s = "9c9a90"
    a.block(18, 40, 26, s)
    a.block(44, 54, 40, sh(s, -0.05), 40)
    a.block(76, 46, 18, s)
    for x0, y, w in ((18, 36, 26), (44, 50, 32), (76, 42, 18)):
        for x in range(x0, x0 + w - 2, 6):
            a.r(x, y, 4, 5, s)
    for _ in range(60):
        x, y = a.rng.randint(20, 90), a.rng.randint(44, 98)
        if a.img.getpixel((x, y))[3] and a.img.getpixel((x + 2, y))[3]:
            a.r(x, y, 3, 1, sh(s, a.rng.choice([-0.2, 0.15])))
    a.arch(56, 76, 12, 26, "3a3228")
    for x, y in ((29, 52), (29, 68), (84, 60)):
        a.r(x, y, 3, 7, "2c2a2a")
    a.r(31, 22, 1, 14, "4a4038")
    a.p([(32, 22), (42, 25), (32, 29)], "2e9a4e")
    a.block(238, 30, 16, "a8a498")
    a.cone(246, 14, 10, 17, "7f7b70")
    for y in (40, 58, 76):
        a.r(245, y, 3, 6, "2c2a2a")
    c = "b4b2a6"
    a.block(281, 58, 8, c)
    a.r(271, 66, 28, 7, c)
    a.d.ellipse([274, 58, 296, 80], outline=sh(c, -0.2), width=3)
    a.r(283, 58, 4, 40, sh(c, 0.15))
    a.block(275, 96, 20, sh(c, -0.1))
    a.e(300, 88, 319, G + 4, "f0eee4")  # ovelha
    a.r(299, 91, 6, 6, "2c2a2a")
    a.tree(222, 26, "3c8a4a")


def france(a):
    """Torre Eiffel e o Arco do Triunfo."""
    c = "8a6a4c"
    cx = 50
    a.p([(cx - 2, 14), (cx + 2, 14), (cx + 5, 50), (cx + 12, 72), (cx + 28, G), (cx - 28, G), (cx - 12, 72), (cx - 5, 50)], c)
    a.p([(cx, 14), (cx + 2, 14), (cx + 5, 50), (cx + 12, 72), (cx + 28, G), (cx + 14, G), (cx + 4, 72)], sh(c, -0.25))
    clear = (0, 0, 0, 0)
    a.d.pieslice([cx - 17, 84, cx + 17, 122], 180, 360, fill=clear)
    a.d.polygon([(cx - 5, 80), (cx + 5, 80), (cx + 2, 60), (cx - 2, 60)], fill=clear)
    for y in range(22, 58, 5):
        a.r(cx - 1, y, 2, 2, sh(c, 0.35))
    for k in range(4):
        y = 74 + k * 7
        for s in (-1, 1):
            a.l([(cx + s * (11 + k * 4), y), (cx + s * (17 + k * 4), y + 5)], sh(c, 0.3))
    a.r(cx - 15, 70, 31, 3, sh(c, 0.2))
    a.r(cx - 7, 48, 15, 3, sh(c, 0.2))
    a.r(cx - 3, 12, 7, 3, sh(c, 0.2))
    a.r(cx, 2, 1, 10, c)
    s = "d8c9a4"
    a.block(238, 50, 64, s)
    a.r(235, 47, 70, 4, sh(s, 0.25))
    a.r(235, 60, 70, 3, sh(s, -0.2))
    a.r(238, 53, 64, 1, sh(s, -0.2))
    a.arch(260, 66, 20, 40, "54607a")
    a.r(276, 74, 4, 30, "3c465c")
    for x in (242, 288):
        a.r(x, 70, 11, 18, sh(s, -0.12))
        a.r(x + 2, 72, 6, 14, sh(s, 0.2))
    for x in (214, 226, 312):
        a.tree(x, 30, "4a9150")


def spain(a):
    """Sagrada Família e um touro no alto da colina seca."""
    s = "c9a070"
    for x, y, h in ((22, 22, 0), (36, 10, 0), (52, 10, 0), (66, 22, 0)):
        for i in range(G - y + 1):
            half = min(5.5, 1 + i / 7.0)
            a.r(int(x - half), y + i, int(half * 2 + 1), 1, s)
            a.r(int(x - half), y + i, 1, 1, sh(s, 0.3))
            a.r(int(x + half * 0.4), y + i, int(half * 0.6) + 1, 1, sh(s, -0.25))
        for yy in range(y + 14, 74, 6):
            a.r(x - 1, yy, 2, 3, "5a4028")
        a.r(x - 1, y - 4, 3, 4, "ffd23c")
        a.r(x, y - 6, 1, 2, "d0402f")
    a.block(12, 74, 66, sh(s, -0.05))
    a.p([(30, 74), (45, 52), (59, 74)], s)
    for x in (19, 38, 58):
        a.arch(x, 80, 12, 24, "5a4028")
    a.e(42, 62, 48, 68, "6fb0c8")
    a.e(210, 74, 350, 150, "b98a4e")
    a.e(214, 78, 300, 150, "c99a5a")
    k = "17181f"
    a.p([(242, 40), (262, 36), (286, 42), (292, 54), (288, 64), (246, 62), (240, 52)], k)  # touro
    a.p([(242, 40), (232, 44), (226, 54), (231, 58), (240, 54)], k)
    a.l([(231, 45), (225, 40), (225, 36)], k, 2)
    a.l([(234, 44), (234, 37)], k, 2)
    for x in (246, 254, 278, 285):
        a.r(x, 60, 4, 18, k)
    a.l([(291, 48), (296, 58), (295, 68)], k)
    for x in (304, 314):
        a.r(x, 82, 2, 20, "5a3d26")
        a.e(x - 5, 72, x + 6, 86, "7d8f4a")


def italy(a):
    """Coliseu e a torre inclinada de Pisa."""
    s = "d2ad7c"
    a.p([(6, 54), (60, 46), (104, 62), (104, G), (6, G)], s)
    a.p([(60, 46), (104, 62), (104, G), (74, G), (74, 51)], sh(s, -0.16))
    a.d.polygon([(76, 44), (108, 44), (108, 72), (88, 64)], fill=(0, 0, 0, 0))
    for row, y in enumerate((58, 73, 88)):
        a.r(6, y - 3, 98 if row else 74, 1, sh(s, 0.3))
        for x in range(10, 100, 9):
            if row == 0 and x > 72:
                continue
            a.arch(x, y, 6, 12, "6b4a30")
            a.r(x, y + 3, 1, 9, "4a3322")
    lean = 0.13
    c = "efe8d8"
    for lv in range(8):
        y1 = G - lv * 11
        half = 11 if lv < 7 else 8
        for i in range(11):
            x = 262 + (G - (y1 - i)) * lean
            a.r(int(x - half), y1 - i, half * 2, 1, c)
            a.r(int(x + half * 0.4), y1 - i, int(half * 0.6), 1, sh(c, -0.2))
            if 2 < i < 9 and lv:
                for k in range(-half + 2, half - 1, 4):
                    a.r(int(x + k), y1 - i, 2, 1, "8c7f6c")
        x = 262 + (G - y1 + 10) * lean
        a.r(int(x - half - 1), y1 - 10, half * 2 + 2, 2, sh(c, -0.12))
    a.arch(258, 92, 6, 12, "5a4632")
    for x, h in ((236, 36), (298, 40), (308, 32)):  # ciprestes
        a.e(x - 4, G - h, x + 4, G + 6, "2f6a40")
        a.e(x - 3, G - h + 2, x, G, "468a54")


def switzerland(a):
    """Matterhorn nevado e um chalé."""
    a.peak([(0, G), (0, 78), (20, 62), (38, 40), (54, 6), (62, 14), (70, 38), (92, 70), (118, G)], "6d7f98",
           [(54, 6), (38, 40), (44, 38), (47, 48), (54, 36), (59, 46), (64, 34), (70, 38), (62, 14)])
    for x, h in ((10, 30), (26, 22), (84, 28), (98, 22)):
        a.pine(x, h)
    a.peak([(206, G), (240, 58), (262, 74), (300, 46), (319, 62), (319, G)], "8496ae",
           [(300, 46), (288, 56), (294, 55), (299, 61), (306, 53), (312, 58)])
    w = "a8683c"
    a.r(240, 74, 50, 30, w)
    a.r(240, 90, 50, 14, "ece4d4")
    for y in range(76, 90, 3):
        a.r(240, y, 50, 1, sh(w, -0.2))
    a.p([(232, 76), (265, 54), (298, 76), (294, 80), (265, 61), (236, 80)], "6a3a22")
    a.p([(265, 61), (240, 78), (290, 78)], w)
    a.p([(233, 74), (265, 52), (297, 74), (265, 57)], "f2f6fb")
    a.r(238, 86, 54, 2, "6a3a22")
    for x in (246, 260, 276):
        a.r(x, 79, 7, 6, "ffe29a")
        a.r(x - 1, 85, 9, 2, "d0402f")
    a.r(261, 92, 8, 12, "6a3a22")
    a.pine(308, 30)
    a.pine(224, 26)


def germany(a):
    """Castelo de contos de fadas na Baviera e a floresta."""
    a.p([(0, G), (0, 90), (14, 78), (90, 76), (112, G)], "5f7a5a")
    s, roof = "e8e6de", "4a6488"
    a.block(18, 52, 58, s, 34)
    a.p([(18, 52), (24, 40), (70, 40), (76, 52)], roof)
    a.r(24, 40, 46, 1, sh(roof, 0.3))
    for x, y, w in ((12, 40, 12), (34, 26, 12), (70, 34, 13), (86, 58, 9)):
        a.block(x, y, w, s, 86 - y)
        a.cone(x + w // 2, y - 19, w // 2 + 2, 19, roof)
        a.r(x + w // 2 - 1, y + 5, 2, 5, "3a4660")
    for x in range(28, 70, 8):
        a.arch(x, 58, 4, 9, "3a4660")
        a.arch(x, 71, 4, 9, "3a4660")
    for x, h in ((6, 22), (22, 18), (38, 22), (56, 17), (74, 22), (92, 20), (104, 16)):
        a.pine(x, h)
    b = "d9c8a0"
    a.r(236, 60, 72, 8, b)  # portão de Brandemburgo
    a.r(234, 57, 76, 3, sh(b, 0.25))
    a.r(250, 49, 44, 8, b)
    a.r(248, 47, 48, 2, sh(b, 0.25))
    for x in range(237, 306, 13):
        a.block(x, 68, 6, b)
    a.r(236, 68, 72, 2, sh(b, -0.3))
    g = "5f9a86"
    a.r(262, 42, 20, 4, g)
    for x in (258, 263):
        a.l([(x, 46), (x + 1, 39), (x - 2, 36)], g, 2)
    a.r(273, 33, 3, 10, g)
    a.l([(274, 34), (268, 31)], g)
    a.r(271, 28, 7, 1, g)


def scandinavia(a):
    """Casas coloridas do porto, barco viking e neve."""
    x = 2
    for c, w, y in (("d0483c", 18, 54), ("e8b23c", 17, 46), ("4a86b8", 19, 58), ("e6ddc8", 17, 50), ("c86a3c", 20, 56)):
        a.block(x, y, w, c, side=0.12)
        a.p([(x - 1, y), (x + w // 2, y - 14), (x + w, y)], "4a4048")
        a.p([(x + 1, y - 2), (x + w // 2, y - 14), (x + w - 2, y - 2), (x + w // 2, y - 9)], "eef4fa")
        a.windows(x + 4, y + 6, w - 5, G - y - 14, "f6f2e2", 6, 11, lit="ffe29a")
        a.r(x + w // 2 - 2, G - 9, 5, 10, "3a2c2c")
        x += w + 1
    w = "8a5a34"
    a.l([(270, 82), (270, 22)], "5a3d26", 3)  # barco viking
    a.p([(250, 28), (292, 28), (296, 58), (248, 58)], "f2ead8")
    for k in range(4):
        x0 = 251 + k * 11
        a.p([(x0, 28), (x0 + 5, 28), (x0 + 5, 58), (x0 - 1, 58)], "c8382e")
    a.r(248, 26, 46, 2, "5a3d26")
    a.p([(222, 58), (228, 78), (240, 90), (300, 90), (312, 78), (318, 58), (319, 80), (308, 98), (236, 98), (220, 80)], w)
    a.p([(228, 78), (240, 90), (300, 90), (312, 78), (308, 84), (300, 94), (240, 94)], sh(w, -0.25))
    a.e(216, 50, 225, 60, w)
    a.r(214, 54, 4, 2, "ffd23c")
    for i, x in enumerate(range(240, 300, 10)):
        a.e(x, 78, x + 8, 87, ("ffd23c", "3a6ea8", "d0402f")[i % 3])
        a.r(x + 3, 82, 2, 2, "eef4fa")
    a.r(210, 98, 110, 6, "3f7fae")
    for x in range(212, 318, 12):
        a.r(x, 99 + x % 3, 6, 1, "bfe0ee")


def greece(a):
    """Partenon na acrópole e a igreja de cúpula azul de Santorini."""
    a.p([(0, G), (0, 84), (12, 76), (98, 76), (112, 90), (116, G)], "b09468")
    a.p([(98, 76), (112, 90), (116, G), (90, G)], "8a7250")
    for _ in range(30):
        a.r(a.rng.randint(4, 100), a.rng.randint(80, 100), 4, 1, a.rng.choice(["c8ac7e", "8a7250"]))
    s = "f0e4c8"
    a.r(8, 72, 90, 4, sh(s, -0.12))
    a.r(12, 69, 82, 3, s)
    for x in range(14, 92, 11):
        a.r(x, 44, 5, 25, s)
        a.r(x + 3, 44, 2, 25, sh(s, -0.25))
        a.r(x - 1, 42, 7, 2, sh(s, 0.2))
    a.r(12, 35, 82, 7, s)
    a.r(12, 40, 82, 1, sh(s, -0.25))
    for x in range(15, 92, 6):
        a.r(x, 36, 2, 4, sh(s, -0.2))
    a.p([(10, 35), (53, 18), (96, 35)], s)
    a.p([(22, 33), (53, 21), (84, 33)], sh(s, -0.2))
    w, b = "f6f6f2", "2f6fc0"
    a.block(222, 82, 98, w, side=0.05)
    a.block(236, 62, 44, w, 22)
    a.e(240, 40, 276, 78, b)
    a.e(244, 43, 258, 62, sh(b, 0.25))
    a.r(236, 62, 44, 4, w)
    a.r(257, 34, 2, 7, w)
    a.r(255, 36, 6, 2, w)
    a.arch(246, 70, 5, 12, b)
    a.arch(264, 70, 5, 12, b)
    a.block(290, 52, 20, w)
    a.arch(296, 57, 8, 14, "8ab4d8")
    a.r(299, 60, 3, 5, "c89a3c")
    a.p([(289, 52), (300, 44), (311, 52)], w)
    for x in (228, 252, 276, 298):
        a.arch(x, 90, 7, 14, b)


def egypt(a):
    """Pirâmides e a Esfinge."""
    def pyr(cx, top, half, c):
        a.p([(cx, top), (cx - half, G), (cx + half, G)], c)
        a.p([(cx, top), (cx + half // 4, G), (cx + half, G)], sh(c, -0.3))
        for y in range(top + 6, G, 4):
            k = (y - top) / (G - top)
            a.l([(cx - half * k, y), (cx + half * k * 0.25, y)], sh(c, -0.1))
    pyr(84, 52, 38, "d2ac68")
    pyr(44, 14, 56, "e2bd78")
    a.palm(104, 34)
    s = "d8b070"
    a.p([(238, G), (238, 84), (262, 74), (306, 70), (316, 82), (318, G)], s)
    a.r(222, 92, 44, 12, sh(s, 0.08))
    a.r(222, 100, 44, 1, sh(s, -0.3))
    a.p([(236, 40), (241, 32), (258, 32), (263, 40), (268, 78), (230, 78)], "c89a58")
    for y in range(42, 78, 5):
        a.r(231, y, 6, 2, "4a78a8")
        a.r(262, y, 5, 2, "4a78a8")
    a.p([(240, 38), (258, 38), (259, 56), (253, 64), (245, 64), (239, 56)], s)
    a.p([(253, 38), (258, 38), (259, 56), (253, 64)], sh(s, -0.22))
    a.r(242, 46, 4, 2, "3a2c20")
    a.r(252, 46, 4, 2, "3a2c20")
    a.r(248, 48, 2, 6, sh(s, -0.25))
    a.r(245, 57, 8, 1, "7a5630")
    a.r(248, 28, 3, 6, "ffd23c")
    for y in (80, 86, 92):
        a.l([(282, y), (312, y + 2)], sh(s, -0.2))
    a.palm(216, 40)


def india(a):
    """Taj Mahal e um elefante enfeitado."""
    w = "f2ede4"
    a.block(4, 92, 104, sh(w, -0.08), side=0.04)
    for x in (8, 98):  # minaretes
        a.block(x, 40, 6, w, 52)
        a.r(x - 1, 54, 8, 2, sh(w, -0.2))
        a.r(x - 1, 72, 8, 2, sh(w, -0.2))
        a.e(x - 1, 33, x + 6, 41, w)
        a.r(x + 2, 29, 1, 4, "ffd23c")
    a.block(24, 58, 64, w, 34, side=0.1)
    a.e(38, 20, 74, 60, w)
    a.p([(48, 22), (56, 9), (64, 22)], w)
    a.d.pieslice([38, 20, 74, 60], -70, 60, fill=sh(w, -0.14))
    a.r(42, 50, 28, 8, w)
    a.r(56, 3, 1, 7, "ffd23c")
    for x in (28, 74):
        a.e(x, 42, x + 11, 56, w)
        a.r(x, 50, 12, 8, sh(w, -0.08))
        a.r(x + 5, 38, 1, 4, "ffd23c")
    a.r(44, 60, 24, 32, sh(w, 0.4))
    a.arch(48, 64, 16, 28, "8a94ac")
    for x in (29, 77):
        a.arch(x, 63, 8, 12, "8a94ac")
        a.arch(x, 79, 8, 12, "8a94ac")
    g = "8d93a0"
    a.e(248, 54, 300, 94, g)  # elefante
    a.e(234, 50, 262, 80, g)
    for x in (252, 264, 280, 290):
        a.block(x, 82, 9, g)
    a.l([(238, 70), (232, 84), (234, 96), (229, 97)], g, 5)
    a.e(248, 52, 268, 78, sh(g, -0.18))
    a.r(241, 60, 2, 2, INK)
    a.p([(237, 78), (230, 82), (237, 81)], "f6f2e2")
    a.p([(262, 54), (294, 56), (296, 80), (266, 80)], "c8283c")
    a.r(265, 77, 31, 3, "ffd23c")
    for x in range(268, 294, 7):
        a.r(x, 65, 3, 3, "ffd23c")
    a.r(268, 38, 22, 3, "ffd23c")
    a.p([(268, 38), (279, 27), (290, 38)], "c8283c")
    a.r(269, 41, 2, 14, "ffd23c")
    a.r(287, 41, 2, 14, "ffd23c")
    a.p([(238, 52), (246, 47), (254, 53), (246, 60)], "c8283c")
    a.palm(214, 46)
    a.palm(308, 38)


def japan(a):
    """Monte Fuji, portal torii e o pagode."""
    a.peak([(0, G), (0, 78), (26, 48), (44, 26), (50, 24), (60, 24), (66, 27), (86, 52), (124, G)], "5a6a9a",
           [(44, 26), (33, 41), (40, 39), (46, 49), (53, 40), (60, 51), (66, 40), (75, 41), (66, 27), (60, 24), (50, 24)])
    r = "d83a2c"
    a.p([(30, 64), (90, 64), (94, 59), (94, 63), (90, 69), (30, 69), (26, 63), (26, 59)], r)
    a.r(28, 61, 64, 2, "2a2430")
    a.r(36, 76, 48, 4, r)
    a.r(58, 69, 4, 7, r)
    for x in (40, 75):
        a.r(x, 68, 5, 36, r)
        a.r(x + 3, 68, 2, 36, sh(r, -0.3))
        a.r(x - 1, 98, 7, 6, "2a2430")
    body, roof = "b8382c", "33405a"
    y = G
    for lv in range(5):
        half = 21 - lv * 3
        a.block(268 - half + 5, y - 15, (half - 5) * 2, body, 16)
        for x in range(268 - half + 8, 268 + half - 8, 6):
            a.r(x, y - 9, 3, 6, "ffe29a")
        a.p([(268 - half - 4, y - 13), (268 - half + 4, y - 19), (268 + half - 4, y - 19), (268 + half + 4, y - 13),
             (268 + half + 5, y - 15), (268 + half - 2, y - 11), (268 - half + 2, y - 11), (268 - half - 5, y - 15)], roof)
        a.r(268 - half + 4, y - 19, half * 2 - 8, 1, sh(roof, 0.35))
        y -= 17
    a.r(267, y - 8, 2, 9, "ffd23c")
    for x, h in ((224, 34), (308, 38)):  # cerejeiras
        a.r(x - 1, G - h // 2, 3, h // 2 + 1, "4a3430")
        for dx, dy, q in ((-6, 0, 8), (5, 2, 8), (0, -7, 9)):
            a.e(x + dx - q, G - h + dy, x + dx + q, G - h + dy + 15, "f0a0bc")
            a.e(x + dx - q + 2, G - h + dy + 1, x + dx, G - h + dy + 7, "fbd0de")


def australasia(a):
    """Ópera e ponte de Sydney."""
    st = "6f7a8c"
    def arc(x, r0, base):
        u = (x - 262) / 56.0
        return base - r0 * (1 - u * u)
    for x in range(206, 319, 7):
        a.l([(x, arc(x, 58, 76)), (x, 84)], sh(st, -0.1))
        a.l([(x, arc(x, 58, 76)), (min(x + 7, 318), arc(min(x + 7, 318), 44, 76))], sh(st, -0.2))
    for off, r0 in ((0, 58), (0, 44)):
        a.l([(x, arc(x, r0, 76)) for x in range(206, 319, 4)], st, 2)
    a.r(200, 80, 120, 5, sh(st, 0.1))
    a.r(200, 84, 120, 1, sh(st, -0.3))
    for x in (202, 308):
        a.block(x, 58, 12, "cdbd9f")
        a.r(x - 1, 56, 14, 3, "e2d6bd")
    a.r(196, 98, 124, 6, "2f7fb8")
    a.r(0, 98, 124, 6, "2f7fb8")
    for x in range(2, 318, 13):
        if x < 118 or x > 198:
            a.r(x, 99 + x % 3, 6, 1, "bfe0ee")
    a.r(4, 88, 112, 11, "b08a6c")
    a.r(4, 88, 112, 2, "d2ae8e")
    a.r(4, 95, 112, 1, "8a684e")

    def shell(x, y, w, h, flip=False):
        pts, inner = [], []
        for i in range(9):
            t = i / 8.0
            px = w * (1 - (1 - t) ** 2)
            pts.append((x + (px if not flip else -px), y - h * (1 - (1 - t) ** 2) ** 0.9 if t else y))
        tip = pts[-1]
        foot = (x + (w * 0.72 if not flip else -w * 0.72), y)
        a.p(pts + [foot], "f4f1e8")
        inner = [tip, foot, (foot[0] - (w * 0.18 if not flip else -w * 0.18), y)]
        a.p(inner, "b9b4a8")
        a.l(pts, "ffffff")
        a.l([(x + (w * 0.3 if not flip else -w * 0.3), y), pts[5]], "d8d3c6")
    shell(62, 88, 40, 58)
    shell(38, 88, 38, 48)
    shell(16, 88, 32, 34)
    shell(112, 88, 26, 30, True)
    for x in range(100, 112, 4):
        a.r(x, 90, 2, 4, "4a3a30")


# Ordem das regiões em championship.json: (id, desenho, cores das bandeiras).
REGIONS = [
    ("usa", usa, ["b8283c", "f4f4f4", "2c4a94"]),
    ("canada", canada, ["d8282c", "f4f4f4", "d8282c"]),
    ("south_america", south_america, ["2a9a4a", "ffd83c", "2c5ab4"]),
    ("britain", britain, ["c8283c", "f4f4f4", "24408c"]),
    ("ireland", ireland, ["2a9a5a", "f4f4f4", "f08a34"]),
    ("france", france, ["2c4aa4", "f4f4f4", "d8383c"]),
    ("spain", spain, ["c8282c", "ffc83c", "c8282c"]),
    ("italy", italy, ["2a9a4e", "f4f4f4", "d0343c"]),
    ("switzerland", switzerland, ["d8282c", "f4f4f4", "d8282c"]),
    ("germany", germany, ["22222a", "d8282c", "ffc83c"]),
    ("scandinavia", scandinavia, ["2c64a8", "ffd23c", "d0343c"]),
    ("greece", greece, ["2f6fc0", "f4f4f4", "2f6fc0"]),
    ("egypt", egypt, ["c8282c", "f4f4f4", "22222a"]),
    ("india", india, ["f0943c", "f4f4f4", "2a8a44"]),
    ("japan", japan, ["f4f4f4", "d0283c", "f4f4f4"]),
    ("australasia", australasia, ["24408c", "f4f4f4", "d0343c"]),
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
