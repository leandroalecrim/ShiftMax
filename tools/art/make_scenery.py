#!/usr/bin/env python3
"""Gera os sprites originais de cenário (pixel art 16-bit).

Saídas:
  game/assets/sprites/scenery.png   atlas com todos os objetos
  game/data/scenery_sprites.json    região de cada tipo no atlas

Cada objeto é desenhado com 1 pixel = UNIT unidades de mundo, na mesma
proporção dos tamanhos de SceneryCatalog.TYPES. Luz vem do alto à esquerda;
todo objeto ganha contorno escuro de 1 pixel.

Uso: python3 tools/art/make_scenery.py
"""
import json
import math
import random
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
UNIT = 12.0
SIZES = {  # mesmos tamanhos de SceneryCatalog.TYPES (largura, altura)
    "tree": (900, 1800), "pine": (700, 2000), "bush": (700, 350), "post": (80, 500),
    "sign_left": (700, 800), "sign_right": (700, 800), "rock": (600, 400),
    "building": (1800, 2800), "palm": (900, 2200), "cactus": (400, 900),
    "snow_pine": (700, 2000), "lamp": (100, 1400), "barn": (1600, 1300),
    "windmill": (900, 2000), "pyramid": (3200, 2000), "pagoda": (1400, 2600),
    "neon": (1200, 1400), "tire_stack": (520, 620), "tire_stack_red": (520, 620),
    "shrub": (1300, 900), "shrub_dry": (800, 440), "post_blue": (80, 500),
    "post_dark": (90, 420), "tire_stack_gray": (520, 620), "lamp_arm": (420, 1500),
    "post_pair": (260, 520), "cone_marker": (320, 440), "snow_rock": (700, 420),
    "snow_post": (110, 560), "power_pole": (1100, 2600),
    "coconut": (1200, 2500), "mandacaru": (760, 1300), "carnauba": (900, 2000),
    "house_blue": (1300, 1250), "house_yellow": (1300, 1250), "house_pink": (1300, 1250),
    "raft": (1500, 1500), "parasol": (800, 760), "dune": (2200, 620),
    "party_flags": (1700, 1300), "red_rock": (900, 700),
}
INK = (18, 20, 26)


def hexc(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(c, f):
    """f > 0 clareia, f < 0 escurece."""
    if f >= 0:
        return tuple(round(v + (255 - v) * f) for v in c)
    return tuple(round(v * (1 + f)) for v in c)


def ramp(base):
    return [shade(base, 0.35), shade(base, 0.15), base, shade(base, -0.25), shade(base, -0.45)]


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[None] * w for _ in range(h)]

    def set(self, x, y, c):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y][x]
        return None

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.set(x, y, c)

    def ball(self, cx, cy, r, colors, rng=None, dither=0.0):
        """Esfera com luz do alto à esquerda, em 5 tons."""
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                dx, dy = (x + 0.5 - cx) / r, (y + 0.5 - cy) / r
                d2 = dx * dx + dy * dy
                if d2 > 1.0:
                    continue
                nz = math.sqrt(1 - d2)
                light = -dx * 0.55 - dy * 0.6 + nz * 0.55
                if rng is not None and dither:
                    light += rng.uniform(-dither, dither)
                idx = 0 if light > 0.75 else 1 if light > 0.45 else 2 if light > 0.1 else 3 if light > -0.3 else 4
                self.set(x, y, colors[idx])

    def poly(self, pts, c):
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            yc = y + 0.5
            xs = []
            for i in range(len(pts)):
                (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % len(pts)]
                if (y0 <= yc < y1) or (y1 <= yc < y0):
                    xs.append(x0 + (yc - y0) * (x1 - x0) / (y1 - y0))
            xs.sort()
            for a, b in zip(xs[::2], xs[1::2]):
                for x in range(int(round(a)), int(round(b))):
                    self.set(x, y, c)

    def line(self, x0, y0, x1, y1, c, width=1):
        n = int(max(abs(x1 - x0), abs(y1 - y0))) + 1
        for i in range(n + 1):
            t = i / n
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for oy in range(width):
                for ox in range(width):
                    self.set(x + ox - width // 2, y + oy - width // 2, c)

    def outline(self):
        out = [row[:] for row in self.px]
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] is None:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        c = self.get(x + dx, y + dy)
                        if c is not None and c != INK:
                            out[y][x] = INK
                            break
        self.px = out


def size_of(kind):
    w, h = SIZES[kind]
    return max(3, round(w / UNIT)), max(3, round(h / UNIT))


def draw(kind, rng):
    w, h = size_of(kind)
    c = Canvas(w, h)
    m = w / 2
    if kind == "tree":
        bark = ramp(hexc("6b4a2b"))
        c.rect(m - 4, h * 0.55, m + 3, h - 1, bark[2])
        c.rect(m - 4, h * 0.55, m - 3, h - 1, bark[1])
        c.rect(m + 2, h * 0.55, m + 3, h - 1, bark[3])
        for y in range(int(h * 0.6), h, 5):
            c.set(m - 1 + rng.randint(-1, 1), y, bark[4])
        leaves = ramp(hexc("2f8a3c"))
        for bx, by, r in ((0.30, 0.42, 0.26), (0.70, 0.40, 0.27), (0.5, 0.25, 0.33), (0.5, 0.45, 0.3)):
            c.ball(w * bx, h * by, w * r, leaves, rng, 0.12)
    elif kind in ("pine", "snow_pine"):
        bark = ramp(hexc("5e4127"))
        c.rect(m - 3, h * 0.82, m + 2, h - 1, bark[2])
        c.rect(m + 1, h * 0.82, m + 2, h - 1, bark[3])
        leaves = ramp(hexc("2a6e3a"))
        snow = ramp(hexc("f4f8fb"))
        tiers = [(0.0, 0.42, 0.55), (0.22, 0.65, 0.8), (0.45, 0.86, 1.0)]
        for top, bot, wf in tiers:
            y0, y1 = h * top, h * bot
            for y in range(int(y0), int(y1)):
                t = (y - y0) / (y1 - y0)
                half = max(1.0, w * wf / 2 * t)
                for x in range(int(m - half), int(m + half) + 1):
                    u = (x - (m - half)) / (2 * half)
                    idx = 1 if u < 0.3 else 2 if u < 0.65 else 3
                    if rng.random() < 0.18:
                        idx = min(4, idx + 1)
                    col = leaves[idx]
                    if kind == "snow_pine" and (t < 0.35 or (y - y0) < 3 and rng.random() < 0.8):
                        col = snow[min(4, idx)]
                    c.set(x, y, col)
            for x in range(int(m - w * wf / 2), int(m + w * wf / 2) + 1, 3):
                c.set(x, int(y1) - 1, leaves[4])
    elif kind == "bush":
        leaves = ramp(hexc("3a8f3f"))
        for bx, by, r in ((0.28, 0.6, 0.24), (0.72, 0.6, 0.24), (0.5, 0.45, 0.3)):
            c.ball(w * bx, h * by + 4, min(w * r, h * 0.55), leaves, rng, 0.12)
        c.rect(0, h - 2, w - 1, h - 1, None)
    elif kind == "post":
        white, red = ramp(hexc("f4f4f4")), ramp(hexc("d0402f"))
        c.rect(0, 0, w - 1, h - 1, white[2])
        c.rect(w - 2, 0, w - 1, h - 1, white[3])
        c.rect(0, 0, w - 1, h * 0.15, red[2])
        c.rect(w - 2, 0, w - 1, h * 0.15, red[3])
        c.rect(0, h * 0.2, w - 1, h * 0.24, (40, 40, 48))
    elif kind in ("sign_left", "sign_right"):
        board, post = ramp(hexc("f5c518")), ramp(hexc("cfd2d8"))
        c.rect(m - 2, h * 0.5, m + 2, h - 1, post[2])
        c.rect(m + 1, h * 0.5, m + 2, h - 1, post[3])
        c.rect(0, 0, w - 1, h * 0.56, board[2])
        c.rect(0, 0, w - 1, 1, board[0])
        c.rect(0, h * 0.56 - 1, w - 1, h * 0.56, board[3])
        c.rect(2, 2, w - 3, 3, INK)
        c.rect(2, h * 0.56 - 3, w - 3, h * 0.56 - 2, INK)
        left = kind == "sign_left"
        for i in range(3):
            cx = w * (0.28 + i * 0.22)
            cy = h * 0.28
            s = h * 0.13
            d = -1 if left else 1
            c.poly([(cx - d * s * 0.5, cy - s), (cx - d * s * 0.5 + d * 4, cy - s),
                    (cx + d * s * 0.5 + d * 4, cy), (cx - d * s * 0.5 + d * 4, cy + s),
                    (cx - d * s * 0.5, cy + s), (cx + d * s * 0.5, cy)], INK)
    elif kind == "rock":
        r = ramp(hexc("8a8478"))
        pts = [(0, h), (w * 0.12, h * 0.35), (w * 0.45, 0), (w * 0.85, h * 0.2), (w, h)]
        c.poly(pts, r[2])
        c.poly([(w * 0.12, h * 0.35), (w * 0.45, 0), (w * 0.5, h * 0.5), (w * 0.2, h)], r[1])
        c.poly([(w * 0.85, h * 0.2), (w, h), (w * 0.62, h)], r[3])
        for _ in range(12):
            c.set(rng.randrange(w), rng.randrange(h // 3, h), r[4] if rng.random() < 0.5 else r[0]) if True else None
    elif kind == "building":
        wall, side = ramp(hexc("c2ab8f")), ramp(hexc("8f7a62"))
        sw = int(w * 0.14)
        c.rect(0, 4, w - sw - 1, h - 1, wall[2])
        c.rect(w - sw, 8, w - 1, h - 1, side[3])
        c.poly([(w - sw, 4), (w - 1, 8), (w - sw, 8)], side[2])
        c.rect(0, 2, w - sw, 5, wall[0])
        c.rect(0, 6, w - sw - 1, 6, wall[3])
        glass, lit = ramp(hexc("3d5068")), hexc("ffe08a")
        cols, rows = 4, 9
        for r_ in range(rows):
            for k in range(cols):
                x0 = 6 + k * (w - sw - 10) / cols
                y0 = 12 + r_ * (h - 40) / rows
                ww, hh = (w - sw - 10) / cols - 6, (h - 40) / rows - 6
                col = lit if rng.random() < 0.18 else glass[2]
                c.rect(x0, y0, x0 + ww, y0 + hh, col)
                c.rect(x0, y0, x0 + ww, y0, glass[4] if col != lit else shade(lit, -0.2))
                c.rect(x0 + 1, y0 + 2, x0 + 2, y0 + hh - 2, glass[1] if col != lit else shade(lit, 0.4))
                c.rect(x0, y0 + hh + 1, x0 + ww, y0 + hh + 1, wall[3])
            for k in range(2):
                y0 = 12 + r_ * (h - 40) / rows
                c.rect(w - sw + 3 + k * (sw // 2), y0 + 2, w - sw + 3 + k * (sw // 2) + 2, y0 + (h - 40) / rows - 6, side[4])
        c.rect(m - 14, h - 22, m + 8, h - 1, (50, 44, 40))
        c.rect(m - 12, h - 20, m + 6, h - 1, (110, 140, 160))
    elif kind == "palm":
        trunk = ramp(hexc("8a6a3d"))
        for y in range(int(h * 0.2), h):
            t = (y - h * 0.2) / (h * 0.8)
            x = m + math.sin(t * 2.2) * w * 0.08
            c.rect(x - 3, y, x + 3, y, trunk[2])
            c.set(x - 3, y, trunk[1])
            c.set(x + 3, y, trunk[3])
            if y % 6 == 0:
                c.rect(x - 3, y, x + 3, y, trunk[4])
        leaf = ramp(hexc("2f9e44"))
        top = (m, h * 0.2)
        for i in range(7):
            a = math.pi * (0.95 + i * 0.18)
            for j in range(1, 26):
                t = j / 25
                x = top[0] + math.cos(a) * w * 0.5 * t
                y = top[1] - math.sin(a) * h * 0.1 * t + (t * t) * h * 0.13
                tone = leaf[1 if i < 3 else 3] if t < 0.8 else leaf[2]
                c.rect(x - 1, y - 1, x + 1, y + 1, tone)
                if j % 2 == 0 and j > 4:
                    c.line(x, y + 1, x + (2 if i >= 3 else -2), y + 5, leaf[2 if i < 3 else 4])
        for a in range(3):
            c.ball(m - 4 + a * 4, h * 0.22, 2.5, ramp(hexc("6b4a2b")))
    elif kind == "cactus":
        g = ramp(hexc("3c8d40"))

        def stalk(x0, y0, x1, y1):
            c.rect(x0, y0, x1, y1, g[2])
            c.rect(x0, y0, x0 + 1, y1, g[1])
            c.rect(x1 - 1, y0, x1, y1, g[3])
            for x in range(int(x0) + 3, int(x1), 4):
                c.rect(x, y0 + 2, x, y1, g[3])
        stalk(m - 6, 2, m + 5, h - 1)
        stalk(1, h * 0.35, 9, h * 0.62)
        c.rect(1, h * 0.58, m - 6, h * 0.65, g[2])
        stalk(w - 10, h * 0.22, w - 2, h * 0.48)
        c.rect(m + 5, h * 0.44, w - 2, h * 0.51, g[2])
        for _ in range(25):
            c.set(rng.randrange(w), rng.randrange(h), None) if False else None
    elif kind == "lamp":
        pole = ramp(hexc("4a4a56"))
        c.rect(0, 0, w - 1, h - 1, pole[2])
        c.rect(w - 2, 0, w - 1, h - 1, pole[3])
        c.rect(0, 0, 0, h - 1, pole[1])
    elif kind == "post_pair":
        # Dois marcadores pretos lado a lado, com um brilho cinza na quina.
        dark = ramp(hexc("2a2c30"))
        for x0 in (1, w - 7):
            c.rect(x0, 0, x0 + 5, h - 1, dark[3])
            c.rect(x0, 0, x0 + 1, h - 1, dark[1])
            c.rect(x0, 0, x0 + 5, 1, dark[0])
    elif kind == "cone_marker":
        # Marcador branco baixo com o centro vermelho, sobre uma base larga.
        white = ramp(hexc("e8ecef"))
        red = ramp(hexc("d8332a"))
        top = 2
        for y in range(top, h - 2):
            u = (y - top) / (h - 3 - top)
            half = 1.5 + u * (w / 2 - 2.5)
            for x in range(int(m - half), int(m + half) + 1):
                band = 0.35 < u < 0.7
                col = red if band else white
                k = 1 if x < m - half * 0.4 else 3 if x > m + half * 0.45 else 2
                c.set(x, y, col[k])
        c.rect(1, h - 2, w - 2, h - 1, white[3])
        c.outline()
    elif kind == "snow_rock":
        # Pedra oval baixa coberta de neve: cinza com manchas brancas por cima.
        gray = ramp(hexc("8e949c"))
        snow = ramp(hexc("eef2f6"))
        cx, cy, rx, ry = m, h * 0.58, w / 2 - 1, h * 0.42
        for y in range(h):
            for x in range(w):
                dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
                d2 = dx * dx + dy * dy
                if d2 > 1.0 or y > h - 2:
                    continue
                light = -dx * 0.5 - dy * 0.7 + rng.uniform(-0.25, 0.25)
                if dy < -0.15 + 0.3 * abs(dx) + rng.uniform(-0.15, 0.15):
                    col = snow[1] if light > 0.3 else snow[2] if light > -0.2 else snow[3]
                else:
                    col = gray[1] if light > 0.3 else gray[2] if light > -0.3 else gray[3]
                c.set(x, y, col)
        c.outline()
    elif kind == "snow_post":
        # Marcador vertical claro com duas faixas escuras e a ponta escura.
        light = ramp(hexc("dfe4ea"))
        ink = (40, 42, 50)
        c.rect(0, 0, w - 1, h - 1, light[2])
        c.rect(0, 0, 0, h - 1, light[0])
        c.rect(w - 2, 0, w - 1, h - 1, light[3])
        c.rect(0, 0, w - 1, h * 0.08, ink)
        c.rect(0, h * 0.22, w - 1, h * 0.28, ink)
        c.rect(0, h * 0.4, w - 1, h * 0.46, ink)
    elif kind == "lamp_arm":
        # Poste alto à direita do quadro; o braço curva para a esquerda (para
        # a pista, quando o poste fica à direita) e termina numa luz amarelada.
        pole = ramp(hexc("8c9096"))
        px0 = w - 5
        c.rect(px0, 8, px0 + 2, h - 1, pole[2])
        c.rect(px0, 8, px0, h - 1, pole[1])
        c.rect(px0 + 2, 8, px0 + 2, h - 1, pole[3])
        c.rect(px0 - 1, h - 6, px0 + 3, h - 1, pole[3])  # base
        for i in range(0, px0 - 3):
            u = i / (px0 - 4)  # 0 no poste, 1 na ponta
            y = 2 + 7 * (1 - math.sqrt(max(0.0, 1 - (1 - u) ** 2)))
            x = px0 - i
            c.set(x, y, pole[1])
            c.set(x, y + 1, pole[3])
        lamp = ramp(hexc("e8cf6a"))
        c.rect(1, 2, 8, 3, pole[3])
        c.rect(2, 4, 7, 5, lamp[1])
        c.rect(3, 4, 6, 4, lamp[0])
    elif kind == "power_pole":
        # Poste de energia de concreto: cruzeta com isoladores no alto,
        # transformador e braço de luz para a esquerda (o jogo espelha os do
        # outro lado e acende a luminária).
        pole, wood, metal = ramp(hexc("8d8c88")), ramp(hexc("6a4f38")), ramp(hexc("7d8590"))
        c.rect(m - 3, 4, m + 3, h - 1, pole[2])
        c.rect(m - 3, 4, m - 2, h - 1, pole[1])
        c.rect(m + 2, 4, m + 3, h - 1, pole[3])
        c.rect(m - 5, h - 8, m + 5, h - 1, pole[3])
        c.rect(m - 27, 10, m + 27, 13, wood[2])
        c.rect(m - 27, 10, m + 27, 10, wood[0])
        c.rect(m - 27, 13, m + 27, 13, wood[4])
        for side in (-1, 1):
            c.line(m + side * 16, 14, m + side * 3, 24, metal[3], 2)
            for off in (13, 25):
                c.rect(m + side * off - 1, 4, m + side * off + 1, 9, (214, 222, 226))
                c.rect(m + side * off + 1, 4, m + side * off + 1, 9, (150, 162, 170))
        c.rect(m + 5, 34, m + 17, 56, metal[2])
        c.rect(m + 5, 34, m + 7, 56, metal[1])
        c.rect(m + 15, 34, m + 17, 56, metal[4])
        c.rect(m + 5, 34, m + 17, 35, metal[0])
        c.line(m - 3, 62, m - 26, 50, metal[2], 3)
        c.rect(1, 46, m - 26, 49, metal[2])
        c.rect(1, 46, m - 26, 46, metal[0])
    elif kind == "barn":
        red, trim, roof = ramp(hexc("a8322d")), ramp(hexc("f1e9da")), ramp(hexc("4a3a34"))
        c.rect(4, h * 0.38, w - 5, h - 1, red[2])
        for x in range(6, w - 5, 5):
            c.rect(x, h * 0.4, x, h - 1, red[3])
        c.poly([(-1, h * 0.42), (m, 0), (w + 1, h * 0.42)], roof[2])
        c.poly([(m, 0), (w + 1, h * 0.42), (m, h * 0.42)], roof[3])
        c.poly([(8, h * 0.4), (m, 6), (w - 8, h * 0.4)], red[1])
        c.rect(m - 9, h * 0.18, m + 8, h * 0.3, trim[2])
        c.rect(m - 7, h * 0.2, m + 6, h * 0.28, (40, 30, 30))
        dx0, dx1, dy0 = m - w * 0.17, m + w * 0.17, h * 0.58
        c.rect(dx0, dy0, dx1, h - 1, trim[2])
        c.rect(dx0 + 3, dy0 + 3, dx1 - 3, h - 1, red[3])
        c.line(dx0 + 3, dy0 + 3, dx1 - 3, h - 1, trim[2], 3)
        c.line(dx1 - 3, dy0 + 3, dx0 + 3, h - 1, trim[2], 3)
    elif kind == "windmill":
        wall, roof, sail = ramp(hexc("f2ede3")), ramp(hexc("5a4636")), ramp(hexc("d9cbb0"))
        c.poly([(m - w * 0.16, h * 0.32), (m + w * 0.16, h * 0.32), (m + w * 0.22, h), (m - w * 0.22, h)], wall[2])
        c.poly([(m + w * 0.06, h * 0.32), (m + w * 0.16, h * 0.32), (m + w * 0.22, h), (m + w * 0.1, h)], wall[3])
        c.rect(m - 6, h * 0.8, m + 5, h - 1, roof[3])
        c.rect(m - 4, h * 0.55, m + 3, h * 0.62, (60, 70, 90))
        c.poly([(m - w * 0.2, h * 0.33), (m, h * 0.18), (m + w * 0.2, h * 0.33)], roof[2])
        hub = (m, h * 0.28)
        for i in range(4):
            a = math.pi / 4 + i * math.pi / 2
            tip = (hub[0] + math.cos(a) * w * 0.5, hub[1] + math.sin(a) * w * 0.5)
            c.line(hub[0], hub[1], tip[0], tip[1], roof[3], 2)
            nx, ny = -math.sin(a), math.cos(a)
            for j in range(6, 34, 3):
                t = j / 36
                bx, by = hub[0] + math.cos(a) * w * 0.5 * t, hub[1] + math.sin(a) * w * 0.5 * t
                c.line(bx, by, bx + nx * 7, by + ny * 7, sail[2 if j % 2 else 3])
        c.ball(hub[0], hub[1], 3, ramp(hexc("3a3a40")))
    elif kind == "pyramid":
        s = ramp(hexc("d9b77a"))
        c.poly([(0, h), (m, 0), (m + w * 0.08, h)], s[1])
        c.poly([(m, 0), (w, h), (m + w * 0.08, h)], s[3])
        for y in range(6, h, 6):
            t = y / h
            c.line(m - m * t, y, m + w * 0.08 * t, y, s[2])
            c.line(m + w * 0.08 * t, y, m + m * t, y, s[4])
    elif kind == "pagoda":
        wall, roof = ramp(hexc("b3412f")), ramp(hexc("2f3a3f"))
        for tier in range(3):
            tw = w * (1.0 - tier * 0.22)
            ty = h - h * (0.3 + tier * 0.28)
            c.rect(m - tw * 0.32, ty, m + tw * 0.32, ty + h * 0.28, wall[2])
            c.rect(m + tw * 0.2, ty, m + tw * 0.32, ty + h * 0.28, wall[3])
            for k in range(3):
                x0 = m - tw * 0.25 + k * tw * 0.18
                c.rect(x0, ty + h * 0.1, x0 + tw * 0.08, ty + h * 0.24, (60, 30, 24))
            ry = ty - h * 0.04
            c.poly([(m - tw * 0.55, ry + h * 0.02), (m - tw * 0.4, ry - h * 0.02), (m + tw * 0.4, ry - h * 0.02),
                    (m + tw * 0.55, ry + h * 0.02), (m + tw * 0.45, ry + h * 0.05), (m - tw * 0.45, ry + h * 0.05)], roof[2])
            c.rect(m - tw * 0.4, ry - h * 0.02, m + tw * 0.4, ry - h * 0.02 + 1, roof[0])
        c.rect(m - 2, 0, m + 1, h * 0.12, roof[2])
    elif kind == "neon":
        frame = ramp(hexc("26283a"))
        c.rect(m - 3, h * 0.5, m + 3, h - 1, frame[2])
        c.rect(m + 1, h * 0.5, m + 3, h - 1, frame[3])
        c.rect(0, 0, w - 1, h * 0.5, frame[2])
        c.rect(0, 0, w - 1, 1, frame[0])
        c.rect(2, 2, w - 3, h * 0.5 - 2, frame[3])
    elif kind in ("tire_stack", "tire_stack_red"):
        _tire_stack(c, w, h, random.Random(77 if kind == "tire_stack" else 78), kind == "tire_stack_red")
    elif kind == "tire_stack_gray":
        _tire_stack(c, w, h, random.Random(79), True, ("c4c8cf", "2a2c33"))
    elif kind == "shrub":
        _dome_shrub(c, w, h, random.Random(91))
    elif kind == "shrub_dry":
        _shrub(c, w, h, random.Random(92), "8a6a3a", "5e4626", flowers=False)
    elif kind == "post_dark":
        dark, band = ramp(hexc("4a3626")), ramp(hexc("9a9da2"))
        c.rect(0, 0, w - 1, h - 1, dark[2])
        c.rect(w - 2, 0, w - 1, h - 1, dark[3])
        c.rect(0, 0, 1, h - 1, dark[1])
        c.rect(0, h * 0.14, w - 1, h * 0.22, band[2])
        c.rect(w - 2, h * 0.14, w - 1, h * 0.22, band[3])
        c.rect(0, h * 0.86, w - 1, h - 1, (34, 28, 24))
    elif kind == "post_blue":
        white, blue = ramp(hexc("eef1f4")), ramp(hexc("2f6fd6"))
        c.rect(0, 0, w - 1, h - 1, blue[2])
        c.rect(w - 2, 0, w - 1, h - 1, blue[3])
        c.rect(0, h * 0.12, w - 1, h * 0.24, white[2])
        c.rect(w - 2, h * 0.12, w - 1, h * 0.24, white[3])
        c.rect(0, h * 0.85, w - 1, h - 1, (40, 44, 52))
    else:
        _northeast(c, kind, w, h)
    c.outline()
    return c


def _northeast(c, kind, w, h):
    """Objetos das corridas do Nordeste."""
    rng = random.Random(kind)
    m = w / 2
    if kind == "coconut":
        # Coqueiro inclinado: tronco fino com anéis, copa aberta e cocos.
        trunk, leaf = ramp(hexc("94754c")), ramp(hexc("3a9a48"))
        tx, ty = w * 0.62, h * 0.2
        for y in range(int(ty), h):
            t = max(0.0, (y - ty) / (h - ty))
            x = tx - (w * 0.3) * t ** 1.7
            half = 2 + 1.5 * t
            c.rect(x - half, y, x + half, y, trunk[2 if y % 7 else 4])
            c.set(x - half, y, trunk[1])
            c.set(x + half, y, trunk[3])
        for i, a in enumerate((3.3, 2.85, 2.4, 1.9, 1.35, 0.85, 0.4, -0.1)):
            size = w * (0.42 if i % 2 else 0.36)
            tone = 1 if a > 1.8 else 3
            for j in range(1, 34):
                t = j / 33
                x = tx + math.cos(a) * size * t
                y = ty - math.sin(a) * size * 0.8 * t + size * 0.75 * t * t
                c.rect(x - 1, y - 1, x + 1, y, leaf[tone])
                if j > 5 and j % 2:
                    c.line(x, y + 1, x + (1 if a < 1.6 else -1), y + 6 * (1 - t) + 2, leaf[tone + 1 if tone < 4 else 4])
        for dx, dy in ((-4, 3), (3, 4), (0, 7)):
            c.ball(tx + dx, ty + dy, 3, ramp(hexc("7a8a3a")))
    elif kind == "mandacaru":
        # Cacto candelabro: tronco curto e braços retos que sobem juntos.
        g = ramp(hexc("4f8a50"))
        for x0, y0, y1 in ((m - 3, 2, h - 1), (m - 17, h * 0.2, h * 0.62), (m + 11, h * 0.12, h * 0.55),
                           (m - 28, h * 0.38, h * 0.7), (m + 22, h * 0.32, h * 0.66)):
            c.rect(x0, y0, x0 + 6, y1, g[2])
            c.rect(x0, y0, x0 + 1, y1, g[0])
            c.rect(x0 + 5, y0, x0 + 6, y1, g[4])
            c.rect(x0 + 3, y0 + 2, x0 + 3, y1, g[3])
        for x0, x1, y in ((m - 17, m, h * 0.6), (m, m + 17, h * 0.53), (m - 28, m - 12, h * 0.68), (m + 12, m + 28, h * 0.64)):
            c.rect(x0, y, x1, y + 5, g[2])
            c.rect(x0, y + 5, x1, y + 5, g[4])
        for x, y in ((m, 1), (m + 14, h * 0.12)):
            c.ball(x, y + 1, 2.5, ramp(hexc("d8405a")))
    elif kind == "carnauba":
        # Palmeira de leque: copa redonda e tronco com sobras de folha.
        trunk, leaf = ramp(hexc("86765c")), ramp(hexc("5a9a5c"))
        for y in range(int(h * 0.3), h):
            c.rect(m - 3, y, m + 3, y, trunk[2 if y % 4 else 4])
            c.set(m - 3, y, trunk[1])
            if y > h * 0.62 and y % 5 == 0:
                c.rect(m - 5, y, m + 5, y, trunk[3])
        cy = h * 0.2
        for k in range(22):
            a = k * math.tau / 22 + 0.1
            r = w * 0.42 * (0.86 + 0.14 * (k % 2))
            tone = 1 if -math.cos(a) + math.sin(a) < -0.2 else 2 if math.sin(a) < 0.5 else 3
            c.line(m, cy, m + math.cos(a) * r, cy + math.sin(a) * r, leaf[tone], 2)
            c.line(m + math.cos(a + 0.1) * r * 0.5, cy + math.sin(a + 0.1) * r * 0.5,
                   m + math.cos(a + 0.12) * r * 0.9, cy + math.sin(a + 0.12) * r * 0.9, leaf[min(4, tone + 1)])
    elif kind.startswith("house_"):
        # Casa colonial: porta e janelas em arco, cimalha branca e telha de barro.
        wall = ramp(hexc({"blue": "4f96c8", "yellow": "e9b440", "pink": "dc7c8c"}[kind[6:]]))
        trim, roof, wood = ramp(hexc("f4efe2")), ramp(hexc("b0552f")), ramp(hexc("2f6a58"))
        top = int(h * 0.3)
        c.rect(3, top, w - 4, h - 1, wall[2])
        c.rect(3, top, 6, h - 1, wall[1])
        c.rect(w - 12, top, w - 4, h - 1, wall[3])
        c.poly([(0, top), (w * 0.12, h * 0.08), (w * 0.88, h * 0.08), (w, top)], roof[2])
        for x in range(4, w - 3, 5):
            c.line(w * 0.12 + (x / w) * w * 0.76, h * 0.09, x, top - 1, roof[3])
        c.rect(int(w * 0.12), int(h * 0.08), int(w * 0.88), int(h * 0.08) + 1, roof[0])
        c.rect(1, top, w - 2, top + 3, trim[1])
        c.rect(1, top + 4, w - 2, top + 4, trim[3])
        c.rect(3, h - 7, w - 4, h - 1, trim[3])
        for i, x0 in enumerate((w * 0.12, w * 0.41, w * 0.7)):
            door = i == 1
            y0, y1 = h * 0.5, h - 2 if door else h * 0.8
            c.ball(x0 + 9, y0, 11, [trim[1]] * 5)
            c.rect(x0 - 2, y0, x0 + 20, y1, trim[1])
            c.ball(x0 + 9, y0, 8, [wood[1]] * 5)
            c.rect(x0 + 1, y0, x0 + 17, y1 - 2, wood[2])
            c.rect(x0 + 9, y0 - 7, x0 + 9, y1 - 2, wood[4])
            for y in range(int(y0) + 4, int(y1) - 3, 4):
                c.rect(x0 + 2, y, x0 + 7, y, wood[3])
                c.rect(x0 + 11, y, x0 + 16, y, wood[3])
    elif kind == "raft":
        # Jangada encalhada, com a vela aberta.
        wood, sail = ramp(hexc("9a6a3c")), ramp(hexc("f4ead2"))
        c.line(m + 6, 2, m + 2, h - 14, wood[3], 3)
        for y in range(4, h - 22):
            t = (y - 4) / (h - 26)
            left = m + 4 - (w * 0.52) * t ** 0.8
            right = m + 4 - 3 * t
            for x in range(int(left), int(right)):
                u = (x - left) / max(1, right - left)
                c.set(x, y, sail[1 if u < 0.4 else 2 if u < 0.8 else 3])
            if 0.42 < t < 0.6:
                c.rect(left, y, right - 1, y, hexc("e2703a") if t < 0.51 else hexc("2f86b4"))
        for k in range(4):
            y = h - 13 + k * 3
            c.rect(3 + k * 2, y, w - 4 - k * 2, y + 2, wood[1 + k % 3])
        c.rect(3, h - 13, w - 4, h - 13, wood[0])
        c.rect(w * 0.7, h - 22, w * 0.7 + 14, h - 14, wood[2])
    elif kind == "parasol":
        pole = ramp(hexc("d8d2c4"))
        c.rect(m - 1, h * 0.3, m + 1, h - 1, pole[2])
        for y in range(2, int(h * 0.46)):
            t = min(1.0, (y - 2) / (h * 0.46 - 2))
            half = (w / 2 - 2) * math.sqrt(1 - (1 - t) ** 2)
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / max(1, half)
                stripe = int((u + 1) * 3.99) % 2
                col = ramp(hexc("f2f0e8" if stripe else "e2483c"))
                c.set(x, y, col[1 if u < -0.3 else 2 if u < 0.45 else 3])
        chair = ramp(hexc("3a8ac0"))
        c.line(w * 0.66, h * 0.62, w * 0.76, h * 0.86, chair[2], 3)
        c.line(w * 0.76, h * 0.86, w * 0.96, h * 0.84, chair[1], 3)
        c.rect(w * 0.74, h * 0.86, w * 0.75, h - 1, pole[3])
        c.rect(w * 0.92, h * 0.86, w * 0.93, h - 1, pole[3])
    elif kind == "dune":
        # Duna baixa com crista, lado da sombra e capim de praia.
        sand = ramp(hexc("ecd8a8"))
        for x in range(w):
            u = x / (w - 1)
            # Sobe devagar com o vento, arredonda na crista e cai do outro lado.
            top = math.sin(u / 0.62 * math.pi / 2) ** 1.6 if u < 0.62 else math.cos((u - 0.62) / 0.38 * math.pi / 2) ** 1.2
            crest = h - 1 - top * (h - 5)
            for y in range(int(crest), h):
                shade_side = u > 0.66 - (y - crest) / h * 0.3 + 0.03 * math.sin(y * 0.5)
                i = 3 if shade_side else 1 if y - crest < 9 else 2
                if (x + y * 3) % 17 == 0:
                    i = min(4, i + 1) if shade_side else max(0, i - 1)
                c.set(x, y, sand[i])
        grass = ramp(hexc("6a9a4a"))
        for _ in range(26):
            x = rng.uniform(w * 0.08, w * 0.5)
            c.line(x, h - 2, x + rng.uniform(-3, 3), h - rng.uniform(7, 14), grass[rng.randrange(1, 4)])
    elif kind == "party_flags":
        # Mastros com bandeirinhas de São João e balão.
        wood = ramp(hexc("8a623a"))
        colors = [hexc(k) for k in ("e8483c", "f2c838", "3a8ad0", "4aac58", "e87ab0")]
        for x in (3, w - 7):
            c.rect(x, 4, x + 3, h - 1, wood[2])
            c.rect(x + 3, 4, x + 3, h - 1, wood[4])
        for row, base in enumerate((6, 26)):
            for x in range(6, w - 6):
                u = (x - 6) / (w - 12)
                y = base + 16 * 4 * u * (1 - u)
                c.rect(x, y, x, y + 1, (236, 232, 220))
                k = (x - 6) % 11
                if k < 8:
                    size = 11 if k in (0, 1, 6, 7) else 9 if k in (2, 5) else 7
                    c.rect(x, y + 2, x, y + size, colors[((x - 6) // 11 + row * 2) % 5])
        for y in range(18):
            half = 9 * math.sin((y + 1) / 19 * math.pi)
            c.rect(m - half, 58 + y, m + half, 58 + y, colors[(y // 4 + 1) % 5])
        c.rect(m - 2, 76, m + 2, 79, hexc("ffe08a"))
    elif kind == "red_rock":
        r = ramp(hexc("c8683e"))
        c.poly([(0, h), (w * 0.08, h * 0.4), (w * 0.3, h * 0.06), (w * 0.68, 0), (w * 0.92, h * 0.34), (w, h)], r[2])
        c.poly([(w * 0.08, h * 0.4), (w * 0.3, h * 0.06), (w * 0.42, h * 0.4), (w * 0.24, h), (0, h)], r[1])
        c.poly([(w * 0.68, 0), (w * 0.92, h * 0.34), (w, h), (w * 0.72, h)], r[3])
        for k in range(4):
            y = h * (0.3 + 0.18 * k)
            c.line(w * 0.1, y + 3, w * 0.9, y, r[4 if k % 2 else 0])


def _tire_stack(c, w, h, rng, painted, colors=("eceef2", "d8392b")):
    """Pilha de 4 pneus vista um pouco de cima: cada pneu é um toro com o
    meio estufado; o de cima mostra o furo escuro. Pintada, alterna as duas
    [colors] (de baixo para cima)."""
    rubber = ramp(hexc("383a42"))
    paint = [ramp(hexc(colors[0])), ramp(hexc(colors[1]))]
    m = w / 2
    cap = max(6, int(h * 0.22))  # altura da elipse do topo
    tire_h = (h - cap / 2) / 4
    rx = w / 2 - 1.5
    for i in range(4):  # de baixo para cima
        cols = paint[i % 2] if painted else rubber
        yb = h - 1 - i * tire_h  # base do pneu
        yt = yb - tire_h
        for y in range(int(yt), int(yb) + 1):
            v = (y + 0.5 - yt) / tire_h  # 0 no alto, 1 embaixo
            if not 0.0 <= v <= 1.0:
                continue
            bulge = math.sqrt(max(0.0, 1 - (2 * v - 1) ** 2))  # perfil redondo
            half = rx - 3 + 3 * bulge
            # a curva de baixo da elipse: o centro desce um pouco
            for x in range(int(m - half), int(m + half) + 1):
                u = (x + 0.5 - (m - half)) / (2 * half)
                ellipse = (cap / 2) * math.sqrt(max(0.0, 1 - (2 * u - 1) ** 2))
                vv = v - ellipse / tire_h * 0.45
                lit = -0.9 * (2 * u - 1) * 0.5 - (vv - 0.35) * 1.6
                idx = 0 if lit > 0.55 else 1 if lit > 0.2 else 2 if lit > -0.25 else 3 if lit > -0.7 else 4
                col = cols[idx]
                if not painted and 0.3 < vv < 0.7 and (x + i) % 3 == 0 and 0.12 < u < 0.88:
                    col = rubber[min(4, idx + 1)]
                if vv > 0.92 or vv < 0.0:
                    col = rubber[4] if not painted else cols[4]
                c.set(x, y, col)
    # topo: borda do pneu de cima e o furo
    cols = paint[1] if painted else rubber
    cy = cap / 2
    for y in range(0, int(cap) + 1):
        for x in range(int(m - rx), int(m + rx) + 1):
            dx, dy = (x + 0.5 - m) / rx, (y + 0.5 - cy) / (cap / 2)
            if dx * dx + dy * dy > 1.0:
                continue
            inner = (dx / 0.5) ** 2 + (dy / 0.48) ** 2
            if inner <= 1.0:
                c.set(x, y, (10, 10, 14) if dy > -0.25 else cols[4])
            else:
                c.set(x, y, cols[0] if dy < -0.1 and dx < 0.3 else cols[1] if dy < 0.3 else cols[2])


def _dome_shrub(c, w, h, rng):
    """Arbusto grande em cúpula: folhagem verde em tufos com partes marrons
    (galhos secos) embaixo e nas laterais; contorno preto vem do outline."""
    green = ramp(hexc("3a9a3c"))
    brown = ramp(hexc("8a6234"))
    cx, base = w / 2, h - 1
    rx, ry = w / 2 - 1, h - 2
    for y in range(h):
        for x in range(w):
            dx, dy = (x + 0.5 - cx) / rx, (base - y) / ry
            if dy < 0 or dx * dx + dy * dy > 1.0:
                continue
            # Superfície irregular: tufos ao longo da borda.
            edge = math.sqrt(dx * dx + dy * dy)
            if edge > 0.94 and rng.random() < (edge - 0.94) * 8:
                continue
            nz = math.sqrt(max(0.0, 1 - dx * dx - dy * dy))
            light = -dx * 0.5 + dy * 0.55 + nz * 0.5 + rng.uniform(-0.18, 0.18)
            idx = 0 if light > 0.85 else 1 if light > 0.55 else 2 if light > 0.2 else 3 if light > -0.1 else 4
            col = green[idx]
            # Marrom na base e salpicado nas laterais.
            if dy < 0.1 + rng.uniform(-0.05, 0.05) or (abs(dx) > 0.55 and dy < 0.5 and rng.random() < 0.18):
                col = brown[min(4, idx + 1)]
            c.set(x, y, col)
    # Tufos de folhas: pequenas bolas mais claras sobre a cúpula.
    for _ in range(14):
        a = rng.uniform(0.15, math.pi - 0.15)
        r = rng.uniform(0.45, 0.85)
        bx, by = cx + math.cos(a) * rx * r, base - math.sin(a) * ry * r
        c.ball(bx, by, rng.uniform(w * 0.07, w * 0.11), green, rng, 0.12)
    # Galhos aparentes embaixo.
    for _ in range(4):
        x = rng.uniform(w * 0.25, w * 0.75)
        c.line(x, base, x + rng.uniform(-3, 3), base - h * 0.12, brown[4])


def _shrub(c, w, h, rng, leaf="2f8f3a", shadow="226b30", flowers=True):
    """Arbusto cheio, com folhas em tufos, sombra embaixo e algumas flores."""
    leaves = ramp(hexc(leaf))
    deep = ramp(hexc(shadow))
    blobs = []
    for _ in range(9):
        r = rng.uniform(h * 0.26, h * 0.42)
        bx = rng.uniform(r + 1, w - r - 2)
        by = rng.uniform(h * 0.42, h - r * 0.6)
        blobs.append((bx, by, r))
    blobs.sort(key=lambda b: b[1])
    for bx, by, r in blobs[:3]:
        c.ball(bx, by + 2, r, deep, rng, 0.15)
    for bx, by, r in blobs[3:]:
        c.ball(bx, by, r, leaves, rng, 0.18)
    # textura de folhas: pequenos pontos claros e escuros
    for _ in range(int(w * h * 0.06)):
        x, y = rng.randrange(w), rng.randrange(h)
        p = c.get(x, y)
        if p is not None and p in leaves:
            i = leaves.index(p)
            c.set(x, y, leaves[max(0, i - 1)] if rng.random() < 0.45 else leaves[min(4, i + 1)])
    palette = [hexc("f2f0e6"), hexc("f5d142"), hexc("e8577a")]
    fcol = rng.choice(palette)
    for _ in range(7 if flowers else 0):
        x, y = rng.randrange(2, w - 2), rng.randrange(2, int(h * 0.7))
        if c.get(x, y) in (leaves[0], leaves[1], leaves[2]):
            c.set(x, y, fcol)
    # base apoiada no chão (sombra escura)
    for x in range(w):
        for y in range(h - 3, h):
            if c.get(x, y) is not None:
                c.set(x, y, deep[4])


def main():
    rng = random.Random(1234)
    sprites = {k: draw(k, rng) for k in SIZES}
    # Empacotamento simples em prateleiras.
    sheet_w = 512
    x = y = shelf = 0
    regions = {}
    for k in sorted(sprites, key=lambda k: -sprites[k].h):
        s = sprites[k]
        if x + s.w + 1 > sheet_w:
            x, y, shelf = 0, y + shelf + 2, 0
        regions[k] = [x, y, s.w, s.h]
        x += s.w + 2
        shelf = max(shelf, s.h)
    sheet_h = y + shelf
    img = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
    for k, (rx, ry, rw, rh) in regions.items():
        for yy in range(rh):
            for xx in range(rw):
                p = sprites[k].px[yy][xx]
                if p is not None:
                    img.putpixel((rx + xx, ry + yy), p + (255,))
    out = ROOT / "assets/sprites/scenery.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    (ROOT / "data/scenery_sprites.json").write_text(json.dumps(regions, sort_keys=True) + "\n")
    print(f"{len(regions)} sprites, atlas {sheet_w}x{sheet_h}")


if __name__ == "__main__":
    main()
