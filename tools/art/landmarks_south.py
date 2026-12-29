"""Marcos das cidades do Sudeste e do Sul: um desenho só da cidade, uma vez por
volta."""
import math

from landmarks_northeast import arch, dome
from typical_north import _horse

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "mg": {"canyon_lookout": (2200, 1900, 8), "gold_mine": (1900, 1250, 7)},
    "rj": {"net_canoe": (2200, 950, 7), "horse_cart": (1900, 1050, 7)},
    "sp": {"water_tower": (1400, 2700, 8), "open_tram": (2300, 1150, 7)},
    "pr": {"coffee_cup": (1700, 1500, 7), "book_lighthouse": (1700, 2300, 8)},
    "sc": {"giant_oyster": (1700, 1250, 7)},
    "rs": {"swing_bridge": (2600, 1350, 8), "iron_fountain": (1500, 1850, 7)},
}


def canyon_lookout(p):
    """Capitólio: mirante de madeira na ponta do cânion, com a cachoeira."""
    p.rocks(0.0, 0.66, 0.36, 1.0, "b08a64", 0.05, 9)
    p.rocks(0.7, 1.0, 0.42, 1.0, "a07a58", 0.1, 9)
    p.poly([(0.6, 0.4), (0.74, 0.44), (0.76, 0.94), (0.6, 0.94)], "6a4e3a")
    for k in range(12):  # cachoeira
        p.line(0.645 + k * 0.006, 0.44, 0.63 + k * 0.009, 0.93, ("e4fafc", "9adcec", "c4eef6")[k % 3], 3)
    p.oval(0.67, 0.95, 0.33, 0.05, "1f9a88", True)
    p.oval(0.67, 0.925, 0.1, 0.03, "e4fafc", True)
    for k in range(7):
        p.box(0.42 + k * 0.07, 0.955 + (k % 2) * 0.02, 0.46 + k * 0.07, 0.96 + (k % 2) * 0.02, "8ae4d4")
    p.canopy(0.08, 0.37, 0.12, 0.05, "6a9a40", 30)
    p.canopy(0.9, 0.44, 0.1, 0.035, "6a9a40", 22)
    for x in (0.28, 0.44, 0.58):  # deque
        p.line(x, 0.36, x - 0.06, 0.52, "5a3f28", 5)
    p.block(0.14, 0.32, 0.86, 0.36, "a87848", 0.0)
    for k in range(19):
        p.box(0.15 + k * 0.038, 0.32, 0.154 + k * 0.038, 0.36, "7a5232")
    for k in range(8):
        p.block(0.145 + k * 0.1, 0.18, 0.16 + k * 0.1, 0.32, "8a6038", 0.3)
    for y in (0.18, 0.23, 0.275):
        p.box(0.145, y, 0.86, y + 0.012, "c89a62")
    for x in (0.22, 0.46):  # quiosque
        p.block(x, 0.08, x + 0.015, 0.32, "7a5232")
    p.poly([(0.35, 0.0), (0.54, 0.1), (0.16, 0.1)], "c8a058")
    p.box(0.16, 0.093, 0.54, 0.105, "987434")
    for x, c, sk in ((0.6, "e8413a", "8a5a3c"), (0.7, "2f86d8", "e0a884")):
        p.person(x, 0.325, 0.17, c, skin=sk)


def gold_mine(p):
    """Ouro Preto: boca de mina de ouro, com o vagonete de minério."""
    p.rocks(0.0, 1.0, 0.04, 1.0, "8a7a6c", 0.28, 9)
    p.canopy(0.28, 0.12, 0.17, 0.07, "4f8f45", 40)
    p.canopy(0.68, 0.1, 0.2, 0.06, "4f8f45", 44)
    p.canopy(0.05, 0.6, 0.06, 0.1, "4f8f45", 18)
    arch(p, 0.27, 0.73, 0.24, 0.95, "16121a", "5a4a40")
    arch(p, 0.36, 0.64, 0.4, 0.9, "241c22")
    for a, b in ((0.25, 0.31), (0.69, 0.75)):
        p.block(a, 0.32, b, 0.96, "a87848", 0.3)
    p.block(0.21, 0.26, 0.79, 0.35, "8a6038", 0.0)
    for k in range(6):
        p.box(0.25 + k * 0.1, 0.29, 0.262 + k * 0.1, 0.31, "3a2a1c")
    p.box(0.495, 0.35, 0.505, 0.42, "3a3d44")  # lampião
    p.box(0.475, 0.42, 0.525, 0.51, "ffe27a")
    p.box(0.47, 0.41, 0.53, 0.425, "3a3d44")
    p.box(0.47, 0.505, 0.53, 0.52, "3a3d44")
    for y in (0.93, 0.97):
        p.box(0.1, y, 1.0, y + 0.018, "9aa2aa")
    for k in range(12):
        p.box(0.1 + k * 0.077, 0.945, 0.135 + k * 0.077, 0.99, "5a3f28")
    p.poly([(0.36, 0.62), (0.78, 0.62), (0.72, 0.86), (0.42, 0.86)], "6a707c")
    p.poly([(0.7, 0.62), (0.78, 0.62), (0.72, 0.86), (0.66, 0.86)], "4a4e58")
    p.box(0.35, 0.61, 0.79, 0.645, "9aa2aa")
    for k in range(5):
        p.ball(0.42 + k * 0.077, 0.67, 0.008, "c4ccd2")
    for _ in range(26):
        x = p.rng.uniform(0.4, 0.74)
        p.ball(x, 0.6 - p.rng.uniform(0, 0.1) * (1 - abs(x - 0.57) * 5), p.rng.uniform(0.018, 0.032), p.rng.choice(("f2c22c", "e8b01c", "8a7a6c", "ffd84a")))
    p.wheel(0.48, 0.89, 0.042)
    p.wheel(0.67, 0.89, 0.042)
    p.line(0.12, 0.95, 0.2, 0.55, "8a6038", 4)  # picareta
    for i in range(20):
        t = i / 19 - 0.5
        p.box(0.2 + t * 0.15, 0.545 + t * t * 0.3, 0.215 + t * 0.15, 0.575 + t * t * 0.3, "9aa2aa")


def net_canoe(p):
    """Arraial do Cabo: canoa de pesca da Praia Grande, com a rede e os peixes."""
    p.oval(0.5, 0.93, 0.5, 0.07, "f4ead0")
    for x in (0.27, 0.7):  # rolos de madeira
        p.oval(x, 0.9, 0.035, 0.07, "a87848")
        p.ball(x, 0.9, 0.012, "7a5232")
    p.poly([(0.0, 0.36), (0.1, 0.5), (0.86, 0.52), (1.0, 0.3), (0.9, 0.8), (0.78, 0.86), (0.18, 0.86), (0.08, 0.76)], "2f86c8")
    p.poly([(0.05, 0.63), (0.94, 0.63), (0.9, 0.8), (0.78, 0.86), (0.18, 0.86), (0.08, 0.76)], "f4f2ea")
    p.poly([(0.06, 0.7), (0.92, 0.7), (0.9, 0.8), (0.78, 0.86), (0.18, 0.86), (0.08, 0.76)], "d8402c")
    p.poly([(0.0, 0.36), (0.1, 0.5), (0.86, 0.52), (1.0, 0.3), (1.0, 0.36), (0.87, 0.57), (0.09, 0.55), (0.0, 0.42)], "f6d13c")
    p.ball(0.9, 0.55, 0.02, "f4f2ea")
    p.ball(0.905, 0.55, 0.01, "18141a")
    p.canopy(0.36, 0.42, 0.2, 0.14, "3f9a8a", 90)  # rede amontoada
    for _ in range(26):
        a, d = p.rng.uniform(0, math.tau), math.sqrt(p.rng.random())
        p.ball(0.36 + math.cos(a) * d * 0.18, 0.42 + math.sin(a) * d * 0.11, 0.013, "f08a2e")
    for x, y0 in ((0.6, 0.06), (0.66, 0.02), (0.72, 0.08)):  # remos
        p.line(x, 0.54, x + 0.05, y0 + 0.16, "a87848", 4)
        p.oval(x + 0.06, y0 + 0.09, 0.017, 0.09, "c89a62")
    p.oval(0.14, 0.92, 0.09, 0.06, "c8a058")  # cesto de peixes
    for k in range(5):
        x = 0.08 + k * 0.03
        p.oval(x, 0.84 - (k % 2) * 0.03, 0.03, 0.028, "b4c4d0")
        p.poly([(x - 0.024, 0.84), (x - 0.045, 0.79), (x - 0.045, 0.89)], "7e90a0")
        p.box(x + 0.016, 0.825 - (k % 2) * 0.03, x + 0.021, 0.84 - (k % 2) * 0.03, "18141a")


class _Part:
    """Lápis que desenha numa parte do objeto (para reaproveitar o cavalo)."""

    def __init__(self, p, x0, y0, sx, sy):
        self.p, self.x0, self.y0, self.sx, self.sy = p, x0, y0, sx, sy

    def at(self, x, y):
        return self.x0 + x * self.sx, self.y0 + y * self.sy

    def line(self, x0, y0, x1, y1, col, width=1):
        self.p.line(*self.at(x0, y0), *self.at(x1, y1), col, max(1, round(width * 0.8)))

    def box(self, x0, y0, x1, y1, col):
        self.p.box(*self.at(x0, y0), *self.at(x1, y1), col)

    def oval(self, x, y, rx, ry, col, flat=False):
        self.p.oval(*self.at(x, y), rx * self.sx, ry * self.sy, col, flat)

    def poly(self, pts, col):
        self.p.poly([self.at(x, y) for x, y in pts], col)


def horse_cart(p):
    """Paraty: a charrete colorida do centro histórico."""
    p.box(0.0, 0.97, 1.0, 1.0, "8a8478")
    _horse(_Part(p, 0.47, 0.13, 0.53, 0.84), "a8683c", "3a2418")
    p.line(0.28, 0.66, 0.84, 0.6, "7a5232", 4)
    p.line(0.72, 0.58, 0.7, 0.72, "3a2418", 4)
    p.line(0.93, 0.5, 0.42, 0.42, "3a2418", 1)
    for x in (0.05, 0.43):
        p.block(x, 0.18, x + 0.013, 0.56, "f4f2ea")
    p.poly([(0.02, 0.1), (0.46, 0.06), (0.49, 0.2), (0.0, 0.2)], "2f86d8")  # toldo
    p.poly([(0.02, 0.1), (0.46, 0.06), (0.465, 0.09), (0.018, 0.13)], "8ac4f0")
    for k in range(12):
        p.poly([(0.0 + k * 0.041, 0.2), (0.041 + k * 0.041, 0.2), (0.02 + k * 0.041, 0.26)], "f6d13c" if k % 2 else "e8413a")
    p.box(0.07, 0.38, 0.13, 0.56, "c83a4a")
    p.box(0.22, 0.38, 0.27, 0.56, "c83a4a")
    p.person(0.38, 0.72, 0.42, "f4f2ea", skin="8a5a3c", hat="e0b860", legs=False)
    p.poly([(0.02, 0.52), (0.46, 0.52), (0.44, 0.72), (0.06, 0.72)], "f2b82c")
    p.box(0.02, 0.51, 0.47, 0.54, "e8413a")
    for k in range(5):  # flores pintadas
        x = 0.09 + k * 0.077
        for j in range(5):
            a = math.tau * j / 5
            p.ball(x + math.cos(a) * 0.014, 0.63 + math.sin(a) * 0.025, 0.009, ("f2508c", "2f86d8", "e8413a")[k % 3])
        p.ball(x, 0.63, 0.008, "f4f2ea")
    for x, r in ((0.14, 0.115), (0.37, 0.09)):  # rodas de raios
        y = 0.97 - r * p.w / p.h
        for j in range(12):
            a = math.tau * j / 12
            p.line(x, y, x + math.cos(a) * r, y + math.sin(a) * r * p.w / p.h, "c89a62", 2)
        p.ring(x, y, r - 0.006, "7a3a28", 4)
        p.ball(x, y, 0.02, "f6d13c")


def water_tower(p):
    """Campinas: a torre do castelo d'água, branca, com mirante no alto."""
    wall = "f4f0e2"
    p.oval(0.5, 0.96, 0.5, 0.04, "8ab85a")
    p.block(0.1, 0.9, 0.9, 0.97, "d8d0bc", 0.12)
    def shaft(y0, y1, half, col=wall):
        for px in range(int(p.w * (0.5 - half)), int(p.w * (0.5 + half))):
            u = (px / p.w - 0.5) / half
            f = 1.0 if u < -0.35 else 0.95 if u < 0.2 else 0.84 if u < 0.6 else 0.72
            base = tuple(int(col[i:i + 2], 16) for i in (0, 2, 4))
            for py in range(int(p.h * y0), int(p.h * y1)):
                p.c.set(px, py, tuple(int(c * f) for c in base))
    shaft(0.3, 0.9, 0.27)
    for k, x in enumerate((0.25, 0.36, 0.48, 0.6, 0.71)):  # colunas verticais
        w = (0.035, 0.045, 0.05, 0.045, 0.035)[k]
        p.block(x, 0.33, x + w, 0.88, "fffdf4" if k < 3 else "d8d2c0", 0.35)
    for y in (0.4, 0.52, 0.64, 0.76):
        for x in (0.315, 0.43, 0.555, 0.665):
            p.box(x, y, x + 0.028, y + 0.05, "4a6a80")
    shaft(0.26, 0.32, 0.34)
    shaft(0.14, 0.26, 0.31, "f8f4e8")
    for k in range(6):  # seis janelas do mirante
        x = 0.225 + k * 0.095
        p.box(x, 0.165, x + 0.07, 0.235, "3a5a70")
        p.box(x, 0.165, x + 0.025, 0.2, "9ac4d4")
    shaft(0.115, 0.145, 0.35)
    shaft(0.07, 0.115, 0.2)
    dome(p, 0.5, 0.075, 0.16, 0.035, "c8c4b8", 4)
    p.box(0.49, 0.0, 0.51, 0.045, "5a5e68")
    arch(p, 0.42, 0.58, 0.79, 0.9, "5a3f28", "d8d0bc")
    p.canopy(0.1, 0.94, 0.1, 0.035, "4f8f45", 20)
    p.canopy(0.9, 0.94, 0.1, 0.035, "4f8f45", 20)


def open_tram(p):
    """Santos: o bonde turístico aberto do centro histórico."""
    p.box(0.0, 0.94, 1.0, 0.965, "9aa2aa")
    for k in range(18):
        p.box(k * 0.058, 0.965, 0.035 + k * 0.058, 1.0, "5a3f28")
    p.line(0.5, 0.17, 0.68, 0.0, "3a3d44", 3)  # alavanca do cabo
    p.block(0.02, 0.17, 0.98, 0.25, "f4f0e0", 0.0)
    p.box(0.02, 0.235, 0.98, 0.26, "c89a2c")
    p.block(0.2, 0.12, 0.8, 0.17, "d8d0b8", 0.0)
    p.box(0.05, 0.26, 0.95, 0.62, "4a3626")
    for k in range(9):
        x = 0.05 + k * 0.1
        if k in (1, 2, 4, 5, 7):
            p.person(x + 0.055, 0.76, 0.4, ("e8413a", "2f86d8", "f6d13c", "37a857")[k % 4], skin=("8a5a3c", "e0a884", "6e4530")[k % 3], legs=False)
        if k < 9:
            p.box(x + 0.02, 0.52, x + 0.09, 0.62, "b8844c")
    for k in range(10):
        p.block(0.045 + k * 0.1, 0.26, 0.058 + k * 0.1, 0.74, "f4f0e0", 0.3)
    p.block(0.03, 0.61, 0.97, 0.78, "f2c22c", 0.0)
    p.box(0.03, 0.61, 0.97, 0.635, "f4f0e0")
    p.box(0.03, 0.72, 0.97, 0.735, "2f7a4a")
    for k in range(9):
        p.box(0.07 + k * 0.1, 0.65, 0.13 + k * 0.1, 0.705, "d8a010")
    p.box(0.0, 0.79, 1.0, 0.815, "7a5232")
    p.box(0.2, 0.815, 0.8, 0.86, "2c2e36")
    for x in (0.25, 0.35, 0.65, 0.75):
        p.wheel(x, 0.89, 0.034)
    p.ball(0.975, 0.67, 0.017, "ffe9a0")


def coffee_cup(p):
    """Londrina: a xícara gigante da rota do café, com grãos em volta."""
    p.block(0.02, 0.93, 0.98, 1.0, "a89880", 0.05)
    p.oval(0.47, 0.89, 0.42, 0.06, "d8dce0")
    p.oval(0.47, 0.875, 0.36, 0.042, "fbfaf4")
    k = p.w / p.h
    for r, c in ((0.135, "c8ccd2"), (0.125, "fbfaf4")):
        p.ring(0.79, 0.57, r - 0.01, c, 13)
    for py in range(int(p.h * 0.4), int(p.h * 0.86)):  # corpo da xícara
        t = (py / p.h - 0.4) / 0.46
        t = max(0.0, t)
        half = 0.32 * math.sqrt(max(0.0, 1 - t ** 2.6)) * 0.62 + 0.12
        for px in range(int(p.w * (0.47 - half)), int(p.w * (0.47 + half))):
            u = (px / p.w - 0.47) / half
            c = (251, 250, 244) if u < 0.1 else (226, 226, 222) if u < 0.55 else (190, 194, 200)
            if 0.38 < t < 0.56:
                c = (184, 50, 40) if u < 0.55 else (138, 34, 30)
            p.c.set(px, py, c)
    p.oval(0.47, 0.4, 0.33, 0.06, "e4e4e0", True)
    p.oval(0.47, 0.405, 0.295, 0.047, "4a2814", True)
    p.oval(0.42, 0.4, 0.16, 0.022, "8a5430", True)
    for j in range(3):
        x0 = 0.32 + j * 0.15
        for i in range(30):
            t = i / 29
            if i % 6 == 5:
                continue
            r = 0.01 + 0.014 * math.sin(math.pi * t)
            p.oval(x0 + math.sin(t * 7 + j) * 0.03, 0.34 - t * 0.31, r, r * k, "e8f0f2", True)
    for x, y in ((0.06, 0.93), (0.14, 0.945), (0.1, 0.89), (0.85, 0.94), (0.93, 0.93), (0.89, 0.885)):  # grãos
        p.oval(x, y, 0.045, 0.034, "7a4424")
        p.line(x - 0.032, y + 0.008, x + 0.032, y - 0.008, "3a1c10", 2)
    for x, s in ((0.05, 1), (0.95, -1)):  # ramos com frutos
        p.line(x, 0.88, x + s * 0.03, 0.62, "6a4a2c", 3)
        for i in range(5):
            y = 0.85 - i * 0.05
            p.leaf(x + s * 0.01, y, 0.08, -0.5 if s > 0 else math.pi + 0.5, "2f8a45")
            p.ball(x + s * 0.012, y, 0.015, "d8342c")


def book_lighthouse(p):
    """Curitiba: o farol-biblioteca de bairro, colorido, com a torre no meio."""
    p.box(0.0, 0.965, 1.0, 1.0, "b8b4a8")
    p.block(0.02, 0.62, 0.42, 0.97, "f2c22c", 0.05)
    p.block(0.58, 0.62, 0.98, 0.97, "f2c22c", 0.1)
    p.poly([(0.0, 0.63), (0.02, 0.57), (0.42, 0.52), (0.42, 0.63)], "2f6ab8")
    p.poly([(1.0, 0.63), (0.98, 0.57), (0.58, 0.52), (0.58, 0.63)], "244f8c")
    for x in (0.06, 0.62):  # janelões com estantes de livros
        p.box(x, 0.68, x + 0.32, 0.9, "f4f2ea")
        p.box(x + 0.012, 0.69, x + 0.308, 0.89, "ffe9b0")
        for r in range(2):
            y = 0.785 + r * 0.1
            p.box(x + 0.012, y, x + 0.308, y + 0.008, "7a5232")
            for k in range(15):
                h = 0.05 + (k * 7 % 4) * 0.007
                p.box(x + 0.018 + k * 0.019, y - h, x + 0.032 + k * 0.019, y, ("d8342c", "2f86d8", "37a857", "7a3fb0", "f08a2e")[(k * 3 + r) % 5])
        p.box(x + 0.155, 0.68, x + 0.165, 0.9, "f4f2ea")
    p.block(0.37, 0.24, 0.63, 0.97, "d8342c", 0.28)
    p.box(0.4, 0.26, 0.45, 0.96, "f0685c")
    for k in range(5):
        p.box(0.47, 0.3 + k * 0.095, 0.53, 0.35 + k * 0.095, "ffe9b0")
        p.box(0.497, 0.3 + k * 0.095, 0.503, 0.35 + k * 0.095, "8c1c18")
    p.box(0.43, 0.82, 0.57, 0.97, "2f6ab8")
    p.box(0.445, 0.835, 0.495, 0.92, "9ac4d4")
    p.box(0.505, 0.835, 0.555, 0.92, "9ac4d4")
    p.block(0.31, 0.215, 0.69, 0.245, "f2c22c", 0.2)
    for k in range(10):
        p.box(0.315 + k * 0.04, 0.17, 0.327 + k * 0.04, 0.215, "2f6ab8")
    p.box(0.31, 0.162, 0.69, 0.172, "2f6ab8")
    p.box(0.4, 0.09, 0.6, 0.215, "ffe9a0")
    p.box(0.46, 0.09, 0.53, 0.215, "fffbe0")
    for x in (0.4, 0.455, 0.53, 0.585):
        p.box(x, 0.09, x + 0.014, 0.215, "2f6ab8")
    dome(p, 0.5, 0.095, 0.14, 0.06, "2f6ab8", 4)
    p.box(0.49, 0.0, 0.51, 0.045, "3a3d44")


def giant_oyster(p):
    """Florianópolis: a ostra gigante com a pérola, sobre as caixas do cultivo."""
    for r in range(2):  # caixas e boias
        for k in range(5 - r):
            x = 0.02 + r * 0.1 + k * 0.196
            y = 0.84 - r * 0.16
            p.block(x, y, x + 0.176, y + 0.155, ("2f86d8", "f08a2e", "37a857")[(k + r) % 3], 0.1)
            for j in range(5):
                p.box(x + 0.018 + j * 0.028, y + 0.04, x + 0.032 + j * 0.028, y + 0.12, "20303c")
    k = p.w / p.h
    def shell(cy, ry, up, tones, scale=1.0):
        for i in range(90):
            for j in range(40):
                a, d = math.pi * i / 89, (j + 1) / 40 * scale
                wave = 1 + 0.05 * math.sin(a * 17) * d
                x = 0.5 - math.cos(a) * 0.37 * d * wave
                y = cy + (-1 if up else 1) * math.sin(a) * ry * d * wave
                p.box(x, y, x + 0.018, y + 0.022, tones[min(len(tones) - 1, int(d * len(tones) * 0.999))])
    shell(0.52, 0.48, True, ("6a7480", "8a949c", "6a7480", "a4acb0", "78828c", "b8bcbc"))
    shell(0.5, 0.4, True, ("f8f0f4", "f0e4ec", "e0d4e4", "f4ecf0", "d4d8e4"), 0.92)
    shell(0.53, 0.18, False, ("8a949c", "6a7480", "a4acb0", "78828c", "5a6470"))
    p.oval(0.5, 0.535, 0.35, 0.05, "d8c8c0", True)
    p.oval(0.5, 0.53, 0.3, 0.035, "f0e4dc", True)
    p.ball(0.5, 0.44, 0.085, "f4f2f4")
    p.ball(0.475, 0.405, 0.02, "ffffff")
    for x in (0.08, 0.9):
        p.ball(x, 0.62 + 0.03, 0.05, "f6d13c")


def swing_bridge(p):
    """Torres: a ponte pênsil de pedestres sobre o rio."""
    p.box(0.0, 0.88, 1.0, 1.0, "3f8aa0")
    for _ in range(46):
        x, y = p.rng.random(), p.rng.uniform(0.89, 0.99)
        p.box(x, y, x + p.rng.uniform(0.01, 0.04), y + 0.008, p.rng.choice(("9ad4e0", "2f7088")))
    for x in (0.0, 0.88):
        p.rocks(x, x + 0.12, 0.76, 1.0, "9a8c74", 0.08, 8)
    def sag(x):
        return 0.12 + 0.42 * (1 - ((x - 0.5) / 0.36) ** 2)
    for n in range(2):  # torres
        x = (0.11, 0.85)[n]
        p.block(x, 0.06, x + 0.012, 0.86, "d8342c", 0.4)
        p.block(x + 0.032, 0.06, x + 0.044, 0.86, "d8342c", 0.4)
        for y in (0.06, 0.24, 0.42):
            p.box(x, y, x + 0.044, y + 0.025, "f4f2ea")
        p.line(x + 0.02, 0.09, (0.0, 1.0)[n], 0.76, "3a3d44", 2)
    prev = None
    for i in range(61):
        x = 0.13 + 0.74 * i / 60
        y = min(0.62, sag(x))
        if prev:
            p.line(prev[0], prev[1], x, y, "3a3d44", 3)
        deck = 0.72 + 0.035 * math.sin(math.pi * i / 60)
        if i % 3 == 0:
            p.line(x, y, x, deck, "7e8690", 1)
        prev = (x, y)
    for i in range(80):
        x = 0.08 + 0.84 * i / 80
        deck = 0.72 + 0.035 * math.sin(math.pi * max(0.0, min(1.0, (x - 0.13) / 0.74)))
        p.box(x, deck - 0.08, x + 0.012, deck - 0.068, "c89a62")
        p.box(x, deck, x + 0.0095, deck + 0.04, "a87848" if i % 2 else "8a6038")
    for x, c, sk in ((0.33, "f6d13c", "8a5a3c"), (0.5, "2f86d8", "e0a884"), (0.65, "e8413a", "6e4530")):
        deck = 0.725 + 0.035 * math.sin(math.pi * (x - 0.13) / 0.74)
        p.person(x, deck, 0.25, c, skin=sk)


def iron_fountain(p):
    """Pelotas: o chafariz francês de ferro, em três bacias."""
    iron = "3f6a5c"
    p.oval(0.5, 0.92, 0.5, 0.08, "c4bcae")
    p.water(0.5, 0.905, 0.45, 0.055, "39a0c0", "e4fafc")
    p.block(0.42, 0.7, 0.58, 0.9, iron, 0.3)
    for s in (-1, 1):  # golfinhos na base
        for i in range(20):
            t = i / 19
            p.ball(0.5 + s * (0.1 + 0.13 * t), 0.87 - 0.13 * math.sin(math.pi * (0.15 + t * 0.6)), 0.032 * (1.1 - t * 0.7), "4f8070")
        p.poly([(0.5 + s * 0.22, 0.79), (0.5 + s * 0.3, 0.73), (0.5 + s * 0.27, 0.82)], "4f8070")
    for cy, r, top in ((0.69, 0.35, 0.47), (0.45, 0.23, 0.27), (0.25, 0.13, 0.12)):  # bacias e colunas
        p.block(0.465, top, 0.535, cy, iron, 0.35)
        p.oval(0.5, (top + cy) / 2, 0.055, 0.035, iron)
        for py in range(int(p.h * cy), int(p.h * (cy + r * 0.2))):
            t = (py / p.h - cy) / (r * 0.2)
            half = r * math.sqrt(max(0.0, 1 - t * t))
            p.box(0.5 - half, py / p.h, 0.5 + half * 0.4, (py + 1) / p.h, "578a78")
            p.box(0.5 + half * 0.4, py / p.h, 0.5 + half, (py + 1) / p.h, "2c4c42")
        p.oval(0.5, cy, r, r * 0.09, "8ac0b0", True)
        p.oval(0.5, cy, r * 0.93, r * 0.065, "9adcec", True)
        n = max(5, int(r * 34))
        for k in range(n):  # água caindo da borda
            x = 0.5 - r + 2 * r * k / (n - 1)
            drop = r * 0.5 + (k % 3) * 0.012
            p.box(x - 0.004, cy + 0.01, x + 0.005, cy + drop, "e4fafc" if k % 2 else "9adcec")
    p.oval(0.5, 0.105, 0.045, 0.04, iron)
    for s in (-1, 1):
        for i in range(22):
            t = i / 21
            x, y = 0.5 + s * t * 0.11, 0.07 - math.sin(math.pi * (0.1 + t * 0.75)) * 0.06 + t * 0.15
            p.box(x - 0.006, y, x + 0.006, y + 0.012, "e4fafc")
    p.box(0.492, 0.02, 0.508, 0.09, "e4fafc")
