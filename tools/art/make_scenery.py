#!/usr/bin/env python3
"""Gera os sprites originais de cenário (pixel art 16-bit).

Saídas:
  game/assets/sprites/scenery.png   atlas com todos os objetos e os passos dos
                                    bichos ("<bicho>_walk0", "_walk1"...)
  game/assets/sprites/typical/      um atlas por estado, com o que é típico das
                                    cidades dele (só os da corrida são carregados)
  game/data/scenery_sprites.json    região de cada tipo no atlas

Cada objeto é desenhado com 1 pixel = UNIT unidades de mundo, na mesma
proporção dos tamanhos de SceneryCatalog.TYPES (as ruas das cidades ficam em
scenery_city.py, os pedestres em scenery_people.py e os elementos típicos de cada
cidade em scenery_typical.py, com mais definição). Luz vem do alto à esquerda;
quase todo objeto ganha contorno escuro de 1 pixel.

Uso: python3 tools/art/make_scenery.py
"""
import json
import math
import random
from pathlib import Path

from PIL import Image

import scenery_city
import scenery_people
import scenery_typical

ROOT = Path(__file__).resolve().parents[2] / "game"
UNIT = 12.0
SIZES = {  # tamanhos de SceneryCatalog.TYPES (largura, altura); os bichos têm só a mesma proporção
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
    "donkey": (860, 760), "sign_animal": (460, 860), "sign_rocks": (460, 860), "fallen_rock": (520, 380),
    "anteater": (1200, 620),
    "brazil_nut": (1300, 3000), "acai": (1000, 1900), "zebu": (1000, 760), "golden_grass": (760, 520),
    "stilt_house": (1700, 1500), "straw_hut": (1300, 1150), "lily_pads": (1700, 260),
    "boi_red": (1000, 1300), "boi_blue": (1000, 1300),
    "silo": (1200, 2000), "soy": (1300, 300), "harvester": (1900, 1200), "termite_mound": (560, 760),
    "jabiru": (640, 1150), "caiman": (1500, 300), "capybara": (900, 600), "ipe_yellow": (1300, 1900),
    "ipe_purple": (1300, 1900), "eucalyptus": (640, 2700), "water_slide": (1900, 1700),
    "house_white": (1300, 1250), "maned_wolf": (900, 950),
    "araucaria": (1500, 2400), "chalet": (1600, 1600), "hydrangea": (1000, 560), "coffee_bush": (760, 680),
    "container_red": (1700, 760), "container_blue": (1700, 760), "harbor_crane": (2000, 2900),
    "fishing_boat": (1600, 1200), "kiosk": (1400, 1100), "lantern": (300, 1200), "granite_rock": (1100, 760),
    "coati": (800, 760), "apple_tree": (1200, 1400), "araucaria_snow": (1500, 2400), "balloon": (1700, 2600),
    "tall_mill": (2000, 2500), "hereford": (1300, 900), "basalt_rock": (1300, 1000), "topiary": (900, 1000),
    "christmas_tree": (1100, 1900), "flower_bed": (1300, 420), "snow_mound": (1100, 460),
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
        self.phase = None  # Passo do bicho, de 0 a 1 (None = parado).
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
    if kind in scenery_city.SIZES:
        return scenery_city.pixel_size(kind)
    if kind in scenery_people.SIZES:
        return scenery_people.pixel_size(kind)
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
    elif not (_road_hazard(c, kind, w, h) or _northeast(c, kind, w, h) or _north(c, kind, w, h) or _midwest(c, kind, w, h)
              or _southeast(c, kind, w, h) or _south(c, kind, w, h)
              or _city(c, kind, w, h) or _people(c, kind, w, h)):
        raise ValueError(f"sem desenho para {kind}")
    c.outline()
    return c


DUNE_STAGES = 3


def _dune(c, w, h, rng, stage):
    """Duna baixa com crista, lado da sombra e capim de praia. [stage] de 1 a
    DUNE_STAGES: atropelada, abre um sulco, se espalha e fica baixa."""
    sand = ramp(hexc("ecd8a8"))
    height = (1.0, 0.8, 0.5, 0.3)[stage]
    gap = (0.0, 0.75, 0.85, 0.75)[stage]  # fundura do sulco do carro
    lumps = [(rng.uniform(0.05, 0.95), rng.uniform(0.03, 0.08), rng.uniform(-0.12, 0.14)) for _ in range(12)]
    for x in range(w):
        u = x / (w - 1)
        # Sobe devagar com o vento, arredonda na crista e cai do outro lado.
        top = math.sin(u / 0.62 * math.pi / 2) ** 1.6 if u < 0.62 else math.cos((u - 0.62) / 0.38 * math.pi / 2) ** 1.2
        if stage:
            top *= height * (1 - gap * math.exp(-(((u - 0.52) / 0.17) ** 2)))
            top += sum(a * height * math.exp(-(((u - m) / r) ** 2)) for m, r, a in lumps) * min(1, top * 4)
            top = min(1.0, max(0.0, top))
        crest = h - 1 - top * (h - 5)
        for y in range(int(crest), h):
            edge = 0.66 - (y - crest) / h * 0.3 + 0.03 * math.sin(y * 0.5)
            shade_side = u > edge or (stage and 0.36 < u < 0.47 and y - crest > 3)
            i = 3 if shade_side else 1 if y - crest < 9 else 2
            if (x + y * 3) % 17 == 0:
                i = min(4, i + 1) if shade_side else max(0, i - 1)
            c.set(x, y, sand[i])
    grass = ramp(hexc("6a9a4a"))
    for _ in range(26 if not stage else 9):
        x = rng.uniform(w * 0.08, w * (0.5 if not stage else 0.3))
        c.line(x, h - 2, x + rng.uniform(-3, 3), h - rng.uniform(7, 14), grass[rng.randrange(1, 4)])


def dune_frame(stage):
    w, h = size_of("dune")
    c = Canvas(w, h)
    rng = random.Random(70 + stage)
    _dune(c, w, h, rng, stage)
    c.outline()
    sand = ramp(hexc("ecd8a8"))
    for _ in range((0, 260, 150, 0)[stage]):  # areia no ar, sem contorno
        u = rng.gauss(0.52, 0.17)
        y = h * (1 - abs(rng.gauss(0.0, 0.42 if stage == 1 else 0.3)))
        r = rng.choice((0, 0, 1, 1, 2))
        c.rect(w * u, y, w * u + r, y + r, sand[rng.choice((0, 1, 2, 2, 3))])
    return c


GAIT_FRAMES = 8
GAIT = {  # quadris (x), altura do quadril, largura da perna, passo, altura do casco (ou meia)
    "donkey": ((0.2, 0.3, 0.58, 0.68), 0.6, 4, 0.13, 4),
    "anteater": ((0.4, 0.48, 0.64, 0.7), 0.6, 5, 0.08, 4),
    "zebu": ((0.18, 0.3, 0.62, 0.74), 0.6, 5, 0.11, 4),
    "hereford": ((0.14, 0.26, 0.56, 0.67), 0.6, 7, 0.09, 6),
    "capybara": ((0.2, 0.32, 0.6, 0.7), 0.7, 4, 0.09, 0),
    "maned_wolf": ((0.2, 0.3, 0.58, 0.67), 0.54, 3, 0.15, 0),
    "coati": ((0.22, 0.32, 0.56, 0.66), 0.66, 3, 0.1, 0),
    "caiman": ((0.3, 0.38, 0.56, 0.64), 0.62, 6, 0.04, 0),
    "stray_dog": ((0.2, 0.29, 0.58, 0.67), 0.58, 4, 0.16, 0),
}


class Bob:
    """Tela deslocada na vertical: o corpo sobe e desce sobre as pernas."""

    def __init__(self, c, dy):
        self.c, self.dy, self.phase = c, dy, c.phase

    def set(self, x, y, col):
        self.c.set(x, y + self.dy, col)

    def rect(self, x0, y0, x1, y1, col):
        self.c.rect(x0, y0 + self.dy, x1, y1 + self.dy, col)

    def ball(self, cx, cy, *args):
        self.c.ball(cx, cy + self.dy, *args)

    def poly(self, pts, col):
        self.c.poly([(x, y + self.dy) for x, y in pts], col)

    def line(self, x0, y0, x1, y1, col, width=1):
        self.c.line(x0, y0 + self.dy, x1, y1 + self.dy, col, width)


def _walk(c, kind, w, h, near, far, hoof=None):
    """Desenha as pernas no passo c.phase, em trote: as diagonais andam juntas.
    Devolve a tela onde desenhar o corpo, que balança um pixel."""
    hips, top, width, stride, hoof_h = GAIT[kind]
    for i in (1, 3, 0, 2):  # As de longe primeiro.
        x0, y0, ground = w * hips[i], h * top, h - 1
        a = 2 * math.pi * (c.phase + (0.0 if i in (0, 3) else 0.5))
        foot = x0 + math.cos(a) * w * stride
        up = max(0.0, -math.sin(a))  # No ar enquanto volta para a frente.
        y1 = ground - up * h * (1 - top) * 0.32
        # Joelho: dobra para a frente na dianteira; o jarrete, para trás.
        bend = (1 if i >= 2 else -1) * stride * w * (0.11 + 0.44 * up)
        kx, ky = (x0 + foot) / 2 + bend, (y0 + y1) / 2 - up * h * 0.03
        tone = near if i in (0, 2) else far
        c.poly([(x0 - 1, y0 - 2), (x0 + width + 1, y0 - 2), (kx + width, ky + 1), (kx, ky + 1)], tone)
        c.poly([(kx, ky), (kx + width, ky), (foot + width, y1 + 1), (foot, y1 + 1)], tone)
        if hoof_h:
            c.rect(foot, y1 - hoof_h + 1, foot + width - 1, y1, hoof)
    return Bob(c, 1 if math.cos(4 * math.pi * c.phase) > 0.0 else 0)


def _people(c, kind, w, h):
    return scenery_people.draw(c, kind, w, h, hexc, ramp, shade)


def _city(c, kind, w, h):
    return scenery_city.draw(c, kind, w, h, hexc, ramp, shade, _walk)


def walk_frame(kind, k):
    """Quadro [param k] do passo de um bicho."""
    w, h = size_of(kind)
    c = Canvas(w, h)
    c.phase = k / GAIT_FRAMES
    if not any(f(c, kind, w, h) for f in (_road_hazard, _north, _midwest, _south, _city, _people)):
        raise ValueError(f"sem passo para {kind}")
    c.outline()
    return c


def _road_hazard(c, kind, w, h):
    """Bichos, pedras e placas dos obstáculos da pista; False se não é um deles."""
    if kind == "donkey":
        # Jegue cinza, de lado, com a cruz escura no lombo e o focinho claro.
        fur, dark, pale = ramp(hexc("9a8c80")), ramp(hexc("4c423c")), ramp(hexc("e4dcd0"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, fur[3], fur[4], dark[3])
        else:
            for x in (0.2, 0.3, 0.58, 0.68):
                back = x in (0.3, 0.68)
                c.rect(w * x, h * 0.6, w * x + 4, h - 1, fur[4 if back else 3])
                c.rect(w * x, h - 4, w * x + 4, h - 1, dark[3])
        c.poly([(w * 0.12, h * 0.42), (w * 0.2, h * 0.34), (w * 0.62, h * 0.35), (w * 0.76, h * 0.42),
                (w * 0.74, h * 0.62), (w * 0.58, h * 0.7), (w * 0.24, h * 0.69), (w * 0.14, h * 0.6)], fur[2])
        c.poly([(w * 0.2, h * 0.34), (w * 0.62, h * 0.35), (w * 0.62, h * 0.42), (w * 0.18, h * 0.42)], fur[1])
        c.poly([(w * 0.2, h * 0.62), (w * 0.66, h * 0.6), (w * 0.58, h * 0.7), (w * 0.24, h * 0.69)], pale[3])
        c.poly([(w * 0.58, h * 0.38), (w * 0.7, h * 0.16), (w * 0.8, h * 0.2), (w * 0.76, h * 0.54)], fur[2])
        c.line(w * 0.58, h * 0.36, w * 0.7, h * 0.15, dark[2], 2)
        c.rect(w * 0.54, h * 0.35, w * 0.56, h * 0.56, dark[2])
        c.poly([(w * 0.68, h * 0.15), (w * 0.82, h * 0.13), (w * 0.98, h * 0.34), (w * 0.95, h * 0.43),
                (w * 0.86, h * 0.42), (w * 0.72, h * 0.3)], fur[1])
        c.poly([(w * 0.88, h * 0.27), (w * 0.98, h * 0.34), (w * 0.95, h * 0.43), (w * 0.86, h * 0.42)], pale[2])
        c.rect(w * 0.81, h * 0.2, w * 0.83, h * 0.24, INK)
        for x0, x1 in ((0.7, 0.64), (0.77, 0.79)):
            c.poly([(w * x0, h * 0.17), (w * x1 - 2, h * 0.01), (w * x1 + 3, h * 0.01), (w * x0 + 5, h * 0.17)], fur[3])
        c.line(w * 0.13, h * 0.42, w * 0.09, h * 0.62, fur[3], 2)
        c.rect(w * 0.07, h * 0.6, w * 0.1, h * 0.7, dark[2])
    elif kind == "anteater":
        # Tamanduá-bandeira: focinho comprido, faixa preta de borda branca e o rabo em bandeira.
        fur, dark, pale = ramp(hexc("7d6a58")), ramp(hexc("33291f")), ramp(hexc("ece2cf"))
        c.poly([(0, h * 0.5), (w * 0.05, h * 0.18), (w * 0.2, h * 0.1), (w * 0.4, h * 0.34), (w * 0.38, h * 0.6),
                (w * 0.24, h * 0.82), (w * 0.06, h * 0.92)], dark[1])
        for k in range(9):
            c.line(w * (0.03 + k * 0.035), h * (0.24 + (k % 3) * 0.05), w * (0.06 + k * 0.03), h * 0.84, fur[k % 2 * 2])
        if c.phase is not None:
            c = _walk(c, kind, w, h, fur[2], dark[2], dark[3])
        else:
            for x in (0.4, 0.48, 0.64, 0.7):
                near = x in (0.4, 0.64)
                c.rect(w * x, h * 0.6, w * x + 5, h - 1, (pale if x == 0.64 else fur if near else dark)[2])
                c.rect(w * x, h - 4, w * x + 6, h - 1, dark[3])
        c.poly([(w * 0.34, h * 0.36), (w * 0.48, h * 0.2), (w * 0.66, h * 0.22), (w * 0.76, h * 0.34),
                (w * 0.74, h * 0.64), (w * 0.58, h * 0.74), (w * 0.38, h * 0.7)], fur[2])
        c.poly([(w * 0.36, h * 0.36), (w * 0.48, h * 0.2), (w * 0.66, h * 0.22), (w * 0.6, h * 0.32)], fur[1])
        c.poly([(w * 0.52, h * 0.32), (w * 0.76, h * 0.4), (w * 0.72, h * 0.72), (w * 0.64, h * 0.66)], pale[1])
        c.poly([(w * 0.56, h * 0.36), (w * 0.76, h * 0.44), (w * 0.71, h * 0.68), (w * 0.66, h * 0.62)], dark[2])
        c.poly([(w * 0.7, h * 0.3), (w * 0.8, h * 0.3), (w * 0.99, h * 0.66), (w * 0.97, h * 0.71), (w * 0.74, h * 0.52)], fur[1])
        c.poly([(w * 0.73, h * 0.46), (w * 0.97, h * 0.67), (w * 0.97, h * 0.71), (w * 0.74, h * 0.53)], fur[3])
        c.rect(w * 0.71, h * 0.24, w * 0.75, h * 0.32, dark[2])
        c.rect(w * 0.81, h * 0.4, w * 0.82, h * 0.44, INK)
    elif kind == "fallen_rock":
        stone = ramp(hexc("8a7c6e"))
        c.poly([(1, h - 1), (w * 0.08, h * 0.45), (w * 0.3, h * 0.08), (w * 0.62, h * 0.04), (w * 0.74, h * 0.4), (w * 0.72, h - 1)], stone[2])
        c.poly([(w * 0.08, h * 0.45), (w * 0.3, h * 0.08), (w * 0.62, h * 0.04), (w * 0.42, h * 0.4)], stone[0])
        c.poly([(w * 0.42, h * 0.4), (w * 0.62, h * 0.04), (w * 0.74, h * 0.4), (w * 0.72, h - 1), (w * 0.5, h - 1)], stone[3])
        c.poly([(w * 0.6, h - 1), (w * 0.66, h * 0.62), (w * 0.84, h * 0.52), (w * 0.98, h - 1)], stone[1])
        c.poly([(w * 0.8, h - 1), (w * 0.84, h * 0.52), (w * 0.98, h - 1)], stone[4])
    elif kind in ("sign_animal", "sign_rocks"):
        # Placa de advertência: losango amarelo num poste.
        post, yellow = ramp(hexc("8a8f98")), ramp(hexc("f5c21c"))
        m, r = w / 2, w / 2 - 1
        c.rect(m - 1, r * 1.8, m + 1, h - 1, post[2])
        c.rect(m + 1, r * 1.8, m + 1, h - 1, post[4])
        c.poly([(m, 0), (w - 1, r + 1), (m, 2 * r + 1), (0, r + 1)], INK)
        c.poly([(m, 3), (w - 4, r + 1), (m, 2 * r - 2), (3, r + 1)], yellow[2])
        if kind == "sign_animal":
            c.rect(m - 7, r - 3, m + 4, r + 2, INK)
            for x in (-7, -4, 1, 4):
                c.rect(m + x, r + 2, m + x, r + 8, INK)
            c.poly([(m + 3, r - 3), (m + 6, r - 8), (m + 10, r - 4), (m + 10, r - 2), (m + 5, r + 1)], INK)
            c.line(m + 6, r - 8, m + 6, r - 11, INK)
        else:
            c.poly([(m - 9, r + 6), (m - 9, r - 6), (m - 2, r + 6)], INK)
            for x, y in ((-3, -7), (2, -3), (6, 2)):
                c.rect(m + x, r + y, m + x + 3, r + y + 3, INK)
    else:
        return False
    return True


def _northeast(c, kind, w, h):
    """Objetos das corridas do Nordeste; False se [kind] não é um deles."""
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
        wall = ramp(hexc({"blue": "4f96c8", "yellow": "e9b440", "pink": "dc7c8c", "white": "f4f0e4"}[kind[6:]]))
        trim, roof, wood = ramp(hexc("f4efe2")), ramp(hexc("b0552f")), ramp(hexc("2f6ab0" if kind == "house_white" else "2f6a58"))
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
        _dune(c, w, h, rng, 0)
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
    else:
        return False
    return True


def _north(c, kind, w, h):
    """Objetos das corridas do Norte; False se [kind] não é um deles."""
    rng = random.Random(kind)
    m = w / 2
    if kind == "brazil_nut":
        # Castanheira: tronco comprido e reto, com a copa só no alto.
        bark, leaf = ramp(hexc("a08a72")), ramp(hexc("2f7a42"))
        for y in range(int(h * 0.16), h):
            half = 4 + 4 * max(0.0, (y / h - 0.86) / 0.14) ** 2
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / half
                c.set(x, y, bark[1 if u < -0.4 else 2 if u < 0.35 else 3])
            if y % 6 == 0:
                c.line(m - half + 1, y, m - half + 1, y + 3, bark[4])
        for side, y0 in ((-1, 0.27), (1, 0.24), (-1, 0.19), (1, 0.17)):
            c.line(m, h * y0, m + side * w * 0.3, h * (y0 - 0.08), bark[3], 3)
        for bx, by, r in ((0.2, 0.17, 0.19), (0.8, 0.15, 0.19), (0.36, 0.1, 0.22), (0.66, 0.09, 0.22), (0.5, 0.14, 0.2)):
            c.ball(w * bx, h * by, w * r, leaf, rng, 0.14)
    elif kind == "acai":
        # Touceira de açaí: três troncos finos, folhas caídas e cachos.
        trunk, leaf = ramp(hexc("a49a84")), ramp(hexc("368e46"))
        for lean, top in ((-0.24, 0.3), (0.26, 0.24), (0.02, 0.14)):
            tx, ty = m + lean * w, h * top
            for y in range(int(ty), h):
                t = (h - y) / (h - ty)
                x = m + lean * w * t * t
                c.rect(x - 1, y, x + 1, y, trunk[2 if y % 6 else 4])
                c.set(x - 1, y, trunk[1])
            for i, a in enumerate((3.2, 2.7, 2.1, 1.5, 0.95, 0.4, -0.05)):
                for j in range(1, 24):
                    t = j / 23
                    x = tx + math.cos(a) * w * 0.25 * t
                    y = ty - math.sin(a) * w * 0.22 * t + w * 0.22 * t * t
                    c.rect(x - 1, y - 1, x, y, leaf[1 if a > 1.7 else 3])
                    if j > 4 and j % 2:
                        c.line(x, y, x, y + 5 * (1 - t) + 2, leaf[3 if a > 1.7 else 4])
            for k in range(8):
                c.set(tx - 3 + k % 3, ty + 3 + k, hexc("4a2a5a"))
                c.set(tx + 2 - k % 2, ty + 4 + k, hexc("33203f"))
    elif kind == "zebu":
        # Boi branco de cupim, de lado.
        hide, dark = ramp(hexc("ece6d8")), ramp(hexc("7a7264"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, hide[2], hide[3], dark[3])
        else:
            for x in (0.18, 0.3, 0.62, 0.74):
                c.rect(w * x, h * 0.6, w * x + 5, h - 1, hide[2 if x in (0.18, 0.62) else 3])
                c.rect(w * x, h - 4, w * x + 5, h - 1, dark[3])
        c.poly([(w * 0.12, h * 0.36), (w * 0.2, h * 0.28), (w * 0.56, h * 0.3), (w * 0.62, h * 0.12), (w * 0.7, h * 0.14),
                (w * 0.76, h * 0.3), (w * 0.8, h * 0.62), (w * 0.6, h * 0.72), (w * 0.2, h * 0.7)], hide[1])
        c.poly([(w * 0.13, h * 0.54), (w * 0.8, h * 0.56), (w * 0.78, h * 0.64), (w * 0.6, h * 0.73), (w * 0.2, h * 0.71)], hide[3])
        c.poly([(w * 0.74, h * 0.28), (w * 0.86, h * 0.2), (w * 0.99, h * 0.44), (w * 0.93, h * 0.5), (w * 0.82, h * 0.44), (w * 0.78, h * 0.6)], hide[2])
        c.rect(w * 0.93, h * 0.42, w * 0.98, h * 0.48, dark[2])
        c.set(w * 0.89, h * 0.3, INK)
        c.poly([(w * 0.76, h * 0.26), (w * 0.84, h * 0.28), (w * 0.8, h * 0.42)], hide[4])
        c.line(w * 0.85, h * 0.2, w * 0.81, h * 0.04, dark[1], 2)
        c.line(w * 0.88, h * 0.21, w * 0.9, h * 0.05, dark[2], 2)
        c.line(w * 0.12, h * 0.36, w * 0.09, h * 0.7, hide[3], 2)
        c.rect(w * 0.07, h * 0.7, w * 0.1, h * 0.8, dark[3])
    elif kind == "golden_grass":
        gold = ramp(hexc("d8a43c"))
        for k in range(90):
            a = rng.uniform(-1.1, 1.1)
            size = rng.uniform(0.55, 0.98) * h
            tone = gold[rng.randrange(0, 5)]
            x1, y1 = m + math.sin(a) * size * 0.8, h - 1 - math.cos(a) * size
            c.line(m + a * 6, h - 1, x1, y1, tone)
            c.rect(x1 - 1, y1, x1, y1 + 2, gold[0])
    elif kind == "stilt_house":
        # Palafita ribeirinha: casa de tábuas pintadas sobre estacas.
        wood, wall, roof = ramp(hexc("7a5234")), ramp(hexc("4f9ab8")), ramp(hexc("a8acb0"))
        floor = int(h * 0.68)
        for x in range(8, w - 6, 21):
            c.rect(x, floor, x + 3, h - 1, wood[3])
            c.rect(x, floor, x, h - 1, wood[1])
        c.line(8, h - 6, w * 0.5, floor + 4, wood[3], 2)
        c.line(w * 0.5, h - 6, w - 10, floor + 4, wood[3], 2)
        c.rect(1, floor, w - 2, floor + 4, wood[1])
        c.rect(1, floor + 4, w - 2, floor + 5, wood[4])
        c.rect(w * 0.12, h * 0.3, w * 0.8, floor - 1, wall[2])
        for y in range(int(h * 0.3), floor, 5):
            c.rect(w * 0.12, y, w * 0.8, y, wall[3])
        c.rect(w * 0.12, h * 0.3, w * 0.14, floor - 1, wall[0])
        c.poly([(w * 0.02, h * 0.31), (w * 0.2, h * 0.06), (w * 0.8, h * 0.06), (w * 0.97, h * 0.31)], roof[2])
        for x in range(int(w * 0.06), int(w * 0.95), 6):
            c.line(w * 0.2 + (x / w - 0.04) * w * 0.66, h * 0.07, x, h * 0.3, roof[3])
        c.rect(w * 0.2, h * 0.06, w * 0.8, h * 0.07 + 1, roof[0])
        white = ramp(hexc("f2ede0"))
        c.rect(w * 0.4, h * 0.38, w * 0.53, floor - 1, wood[2])
        c.rect(w * 0.4, h * 0.38, w * 0.41, floor - 1, white[1])
        for x in (0.2, 0.62):
            c.rect(w * x - 1, h * 0.39, w * (x + 0.12) + 1, h * 0.54, white[1])
            c.rect(w * x + 1, h * 0.4, w * (x + 0.12) - 1, h * 0.53, wood[4])
        for x in range(int(w * 0.82), w - 2, 6):
            c.rect(x, h * 0.52, x + 1, floor, wood[2])
        c.rect(w * 0.82, h * 0.52, w - 3, h * 0.53, wood[1])
        for k in range(7):
            c.rect(w * 0.42 - k, floor + 6 + k * 6, w * 0.54 - k, floor + 7 + k * 6, wood[1])
    elif kind == "straw_hut":
        # Cabana de palha aberta, com mesa e rede.
        wood, straw = ramp(hexc("7a5234")), ramp(hexc("c8a45c"))
        for x in (0.14, 0.82):
            c.rect(w * x, h * 0.4, w * x + 4, h - 1, wood[2])
            c.rect(w * x + 4, h * 0.4, w * x + 4, h - 1, wood[4])
        c.rect(m - 2, h * 0.4, m + 1, h - 1, wood[3])
        for y in range(2, int(h * 0.52)):
            t = (y - 2) / (h * 0.52 - 2)
            half = 4 + (w / 2 - 5) * t
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / half
                i = 1 if u < -0.35 else 2 if u < 0.4 else 3
                if (x * 7 + y * 3) % 11 < 3 or y % 11 == 0:
                    i = min(4, i + 1)
                c.set(x, y, straw[i])
        for x in range(2, w - 2, 3):
            c.rect(x, h * 0.52, x, h * 0.52 + rng.randrange(2, 6), straw[rng.randrange(1, 4)])
        for x in range(int(w * 0.17), int(m)):
            u = (x - w * 0.17) / (m - w * 0.17)
            y = h * 0.66 + 4 * u * (1 - u) * h * 0.14
            c.rect(x, y - 2, x, y + 2, hexc("d8443c") if x % 8 < 4 else hexc("f0e4c8"))
        c.rect(w * 0.58, h * 0.76, w * 0.78, h * 0.78, wood[1])
        c.rect(w * 0.67, h * 0.78, w * 0.69, h - 1, wood[3])
    elif kind == "lily_pads":
        # Poça de várzea com vitórias-régias e flores.
        water, pad = ramp(hexc("3a5a5a")), ramp(hexc("5aa84a"))
        for y in range(h):
            half = (w / 2 - 1) * math.sqrt(max(0.0, 1 - ((y + 0.5 - h / 2) / (h / 2)) ** 2))
            for x in range(int(m - half), int(m + half) + 1):
                c.set(x, y, water[2 if (x + y * 5) % 13 else 1])
        for cx, cy, r in ((0.2, 0.5, 13), (0.42, 0.3, 11), (0.5, 0.7, 16), (0.74, 0.42, 14), (0.86, 0.64, 9)):
            for y in range(-r // 3, r // 3 + 1):
                half = r * math.sqrt(max(0.0, 1 - (y / (r / 3)) ** 2))
                for x in range(int(-half), int(half) + 1):
                    rim = half - abs(x) < 2 or abs(y) == r // 3
                    c.set(w * cx + x, h * cy + y, pad[0] if rim and y < 1 else pad[4] if rim else pad[2 if (x + y) % 5 else 3])
        for fx, fy in ((0.33, 0.6), (0.64, 0.24)):
            c.ball(w * fx, h * fy, 3, ramp(hexc("f4c8dc")))
    elif kind in ("boi_red", "boi_blue"):
        # Alegoria do festival: cabeça do boi com o emblema na testa.
        team = ramp(hexc("d8323a" if kind == "boi_red" else "2f62c8"))
        fur = ramp(hexc("f0ece2" if kind == "boi_red" else "2a2c36"))
        horn, gold = ramp(hexc("d8c8a0")), ramp(hexc("f0c040"))
        c.rect(m - 3, h * 0.6, m + 3, h - 1, ramp(hexc("8a8f96"))[2])
        c.rect(m + 2, h * 0.6, m + 3, h - 1, ramp(hexc("8a8f96"))[4])
        c.rect(w * 0.3, h * 0.93, w * 0.7, h - 1, team[3])
        for side in (-1, 1):
            for k in range(26):
                t = k / 25
                x = m + side * (w * 0.2 + w * 0.24 * math.sin(t * 2.0))
                y = h * (0.26 - 0.22 * t * t - 0.02 * t)
                r = 4.5 * (1 - t) + 1
                c.rect(x - r, y - r / 2, x + r, y + r / 2, horn[1 if side < 0 else 2])
            c.poly([(m + side * w * 0.2, h * 0.28), (m + side * w * 0.46, h * 0.3), (m + side * w * 0.24, h * 0.4)], fur[3])
        c.poly([(w * 0.26, h * 0.22), (w * 0.74, h * 0.22), (w * 0.72, h * 0.44), (w * 0.62, h * 0.62), (w * 0.38, h * 0.62), (w * 0.28, h * 0.44)], fur[2])
        c.poly([(w * 0.26, h * 0.22), (w * 0.36, h * 0.22), (w * 0.44, h * 0.62), (w * 0.38, h * 0.62), (w * 0.28, h * 0.44)], fur[1])
        c.poly([(w * 0.38, h * 0.54), (w * 0.62, h * 0.54), (w * 0.62, h * 0.66), (w * 0.38, h * 0.66)], ramp(hexc("c89a8a"))[2])
        for side in (-1, 1):
            c.rect(m + side * 6 - 1, h * 0.59, m + side * 6 + 1, h * 0.61, INK)
            c.ball(m + side * w * 0.14, h * 0.42, 3.4, [(255, 255, 255)] * 5)
            c.ball(m + side * w * 0.14, h * 0.42, 1.6, [INK] * 5)
        for y in range(-9, 10):
            for x in range(-9, 10):
                if kind == "boi_red":
                    u, v = x / 7.2, -(y - 1) / 6.8
                    inside = (u * u + v * v - 1) ** 3 - u * u * v ** 3 < 0
                else:
                    a = (math.atan2(y, x) + math.pi / 2) % (math.tau / 5)
                    inside = math.hypot(x, y) < 3 + 6 * (abs(a - math.tau / 10) / (math.tau / 10)) ** 2
                if inside:
                    c.set(m + x, h * 0.31 + y, team[1 if x < 0 else 2])
        # Saia de fitas no pescoço.
        for x in range(int(w * 0.26), int(w * 0.75)):
            tone = (team[1], gold[1], team[3], hexc("f4f4f0"))[x // 4 % 4]
            c.rect(x, h * 0.68, x, h * 0.84 + 3 * math.sin(x * 0.5), tone)
        c.rect(w * 0.26, h * 0.66, w * 0.75, h * 0.69, gold[2])
    else:
        return False
    return True


def _midwest(c, kind, w, h):
    """Objetos das corridas do Centro-Oeste; False se [kind] não é um deles."""
    rng = random.Random(kind)
    m = w / 2
    if kind == "silo":
        metal = ramp(hexc("b8c0c6"))
        top = h * 0.24
        for x in range(2, w - 2):
            u = (x - 2) / (w - 5)
            i = 1 if u < 0.16 else 0 if u < 0.32 else 2 if u < 0.62 else 3 if u < 0.86 else 4
            cone = top * (1 - (1 - abs(u - 0.5) * 2) * 0.86)
            c.rect(x, cone, x, top, metal[min(4, i + 1)])
            for y in range(int(top), h):
                c.set(x, y, metal[min(4, i + (1 if y % 6 == 0 else 0))])
        c.rect(1, top, w - 2, top + 2, metal[3])
        c.rect(m - 5, 1, m + 5, h * 0.05, metal[2])
        for y in range(int(top) + 2, h, 5):  # escada
            c.rect(w * 0.72, y, w * 0.72 + 6, y, metal[4])
        c.rect(w * 0.72, top, w * 0.72, h - 1, metal[4])
        c.rect(w * 0.72 + 6, top, w * 0.72 + 6, h - 1, metal[4])
        c.rect(w * 0.2, h * 0.84, w * 0.42, h - 1, ramp(hexc("5a6a74"))[2])
    elif kind == "soy":
        leaf = ramp(hexc("5aa03c"))
        for k in range(9):
            cx = (k + 0.5) * w / 9
            for _ in range(20):
                x, y = cx + rng.uniform(-6, 6), h * rng.uniform(0.25, 0.9)
                c.ball(x, y, rng.uniform(2, 3.6), leaf, rng, 0.2)
            c.rect(cx - 1, h * 0.7, cx, h - 1, leaf[4])
    elif kind == "harvester":
        # Colheitadeira vista de lado, com a plataforma à frente.
        red, dark, gold = ramp(hexc("d8442e")), ramp(hexc("33363e")), ramp(hexc("e8b838"))
        c.rect(w * 0.1, h * 0.3, w * 0.62, h * 0.72, red[2])
        c.rect(w * 0.1, h * 0.3, w * 0.62, h * 0.34, red[0])
        c.rect(w * 0.1, h * 0.62, w * 0.62, h * 0.72, red[3])
        c.poly([(w * 0.1, h * 0.3), (w * 0.02, h * 0.46), (w * 0.02, h * 0.66), (w * 0.1, h * 0.72)], red[3])
        c.rect(w * 0.14, h * 0.16, w * 0.44, h * 0.3, red[1])
        c.line(w * 0.2, h * 0.2, w * 0.02, h * 0.06, dark[1], 4)
        glass = ramp(hexc("8ac0d8"))
        c.poly([(w * 0.5, h * 0.06), (w * 0.68, h * 0.06), (w * 0.72, h * 0.42), (w * 0.5, h * 0.42)], glass[2])
        c.poly([(w * 0.52, h * 0.09), (w * 0.58, h * 0.09), (w * 0.54, h * 0.38), (w * 0.52, h * 0.38)], glass[0])
        c.rect(w * 0.48, h * 0.03, w * 0.7, h * 0.07, dark[1])
        c.rect(w * 0.5, h * 0.06, w * 0.51, h * 0.42, dark[2])
        c.rect(w * 0.14, h * 0.46, w * 0.46, h * 0.5, gold[1])
        c.poly([(w * 0.62, h * 0.56), (w * 0.8, h * 0.76), (w * 0.8, h * 0.86), (w * 0.6, h * 0.7)], red[3])
        c.rect(w * 0.78, h * 0.84, w * 0.99, h * 0.92, gold[2])
        for k in range(8):  # molinete
            a = k * math.tau / 8
            c.line(w * 0.89, h * 0.7, w * 0.89 + math.cos(a) * w * 0.09, h * 0.7 + math.sin(a) * h * 0.17, gold[1 if k < 4 else 3], 2)
        c.ball(w * 0.55, h * 0.78, h * 0.21, dark)
        c.ball(w * 0.55, h * 0.78, h * 0.09, gold)
        c.ball(w * 0.18, h * 0.85, h * 0.14, dark)
        c.ball(w * 0.18, h * 0.85, h * 0.06, gold)
    elif kind == "termite_mound":
        clay = ramp(hexc("b8623c"))
        for y in range(h):
            t = y / h
            half = w * 0.46 * (0.32 + 0.68 * t ** 0.8) * (1 if t > 0.12 else (t / 0.12) ** 0.5) + 1.6 * math.sin(y * 0.5)
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / max(1, half)
                i = 0 if u < -0.6 else 1 if u < -0.15 else 2 if u < 0.4 else 3
                if (x * 5 + y * 7) % 23 < 3:
                    i = min(4, i + 1)
                c.set(x, y, clay[i])
    elif kind == "jabiru":
        # Tuiuiú: corpo branco, cabeça e bico pretos, colar vermelho.
        white, black, red = ramp(hexc("eeece4")), ramp(hexc("2c2e38")), ramp(hexc("d8323a"))
        for x in (0.4, 0.54):
            c.rect(w * x, h * 0.58, w * x + 1, h - 1, black[1])
            c.rect(w * x, h - 2, w * x + 5, h - 1, black[2])
        for y in range(int(h * 0.36), int(h * 0.64)):
            t = (y - h * 0.36) / (h * 0.28)
            left, right = w * (0.36 - 0.3 * t), w * (0.68 - 0.14 * t * t)
            for x in range(int(left), int(right)):
                u = (x - left) / max(1, right - left)
                c.set(x, y, white[3 if t > 0.75 else 1 if u > 0.4 else 2])
        c.poly([(w * 0.56, h * 0.42), (w * 0.52, h * 0.3), (w * 0.6, h * 0.2), (w * 0.72, h * 0.2), (w * 0.68, h * 0.32), (w * 0.7, h * 0.44)], red[2])
        c.poly([(w * 0.55, h * 0.31), (w * 0.57, h * 0.12), (w * 0.72, h * 0.12), (w * 0.7, h * 0.29)], black[2])
        c.ball(w * 0.64, h * 0.1, w * 0.12, black)
        c.poly([(w * 0.7, h * 0.05), (w * 0.99, h * 0.16), (w * 0.99, h * 0.19), (w * 0.7, h * 0.15)], black[1])
        c.set(w * 0.67, h * 0.08, (244, 244, 240))
    elif kind == "caiman":
        # Jacaré: deitado quando para, erguido nas pernas quando anda.
        g = ramp(hexc("5a6a3c"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, g[3], g[4])
            c.dy -= 5  # Anda erguido do chão.
        for x in range(1, w - 1):
            u = x / w
            tall = 0.12 + 0.55 * math.sin(min(1, u / 0.62) * math.pi / 2) ** 2 if u < 0.62 else 0.67 - 0.42 * ((u - 0.62) / 0.38)
            if 0.74 < u < 0.8:
                tall += 0.12
            sway = 0.0
            if c.phase is not None and u < 0.4:
                sway = h * 0.12 * (1 - u / 0.4) * (math.sin(2 * math.pi * c.phase + u * 12) - 1)
            y0, y1 = h * (0.92 - tall) + sway, h * 0.93 + sway
            for y in range(int(y0), int(y1)):
                v = (y - y0) / max(1, y1 - y0)
                c.set(x, y, g[0 if v < 0.12 else 1 if v < 0.35 else 2 if v < 0.65 else 4])
            if u < 0.72 and x % 5 < 2:
                c.rect(x, y0 - 2, x, y0, g[3])
        c.rect(w * 0.8, h * 0.72, w - 3, h * 0.73, (240, 236, 214))
        c.set(w * 0.77, h * 0.26, (244, 208, 64))
        for x in (0.36, 0.64) if c.phase is None else ():
            c.rect(w * x, h * 0.78, w * x + 8, h - 1, g[3])
    elif kind == "capybara":
        fur = ramp(hexc("9a6a40"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, fur[3], fur[4])
        else:
            for x in (0.2, 0.32, 0.6, 0.7):
                c.rect(w * x, h * 0.7, w * x + 4, h - 1, fur[3 if x in (0.2, 0.6) else 4])
        c.poly([(w * 0.06, h * 0.62), (w * 0.08, h * 0.34), (w * 0.24, h * 0.16), (w * 0.54, h * 0.16), (w * 0.7, h * 0.3), (w * 0.72, h * 0.78), (w * 0.2, h * 0.84)], fur[2])
        c.poly([(w * 0.1, h * 0.36), (w * 0.24, h * 0.17), (w * 0.54, h * 0.17), (w * 0.66, h * 0.28), (w * 0.4, h * 0.34)], fur[1])
        c.poly([(w * 0.08, h * 0.64), (w * 0.72, h * 0.62), (w * 0.72, h * 0.78), (w * 0.2, h * 0.84)], fur[3])
        c.poly([(w * 0.6, h * 0.24), (w * 0.72, h * 0.06), (w * 0.9, h * 0.1), (w * 0.98, h * 0.2), (w * 0.97, h * 0.42), (w * 0.76, h * 0.5), (w * 0.62, h * 0.5)], fur[2])
        c.poly([(w * 0.88, h * 0.12), (w * 0.98, h * 0.2), (w * 0.97, h * 0.42), (w * 0.86, h * 0.44)], fur[4])
        c.rect(w * 0.7, h * 0.02, w * 0.75, h * 0.12, fur[4])
        c.rect(w * 0.82, h * 0.16, w * 0.84, h * 0.2, INK)
    elif kind in ("ipe_yellow", "ipe_purple"):
        bark = ramp(hexc("6a5444"))
        flower = ramp(hexc("f0c42e" if kind == "ipe_yellow" else "b45ac0"))
        for y in range(int(h * 0.4), h):
            t = (y / h - 0.4) / 0.6
            x = m + 3 * math.sin(t * 5)
            c.rect(x - 3 - 2 * t * t, y, x + 2 + 2 * t * t, y, bark[2])
            c.rect(x - 3 - 2 * t * t, y, x - 2 - 2 * t * t, y, bark[1])
            c.rect(x + 1 + 2 * t * t, y, x + 2 + 2 * t * t, y, bark[4])
        for x1, y1 in ((0.2, 0.34), (0.8, 0.32), (0.36, 0.2), (0.66, 0.18)):
            c.line(m, h * 0.52, w * x1, h * y1, bark[3], 3)
        for bx, by, r in ((0.2, 0.34, 0.17), (0.8, 0.33, 0.17), (0.34, 0.19, 0.2), (0.68, 0.18, 0.2), (0.5, 0.3, 0.2), (0.5, 0.12, 0.16)):
            c.ball(w * bx, h * by, w * r, flower, rng, 0.3)
        for _ in range(60):
            x, y = rng.randrange(w), rng.randrange(int(h * 0.44))
            if c.get(x, y) and c.get(x + 1, y + 1):
                c.rect(x, y, x + 1, y + 1, flower[0])
        for _ in range(34):  # pétalas no chão
            x = rng.uniform(w * 0.1, w * 0.9)
            c.rect(x, h - 2, x + 2, h - 1, flower[rng.randrange(1, 4)])
    elif kind == "eucalyptus":
        bark, leaf = ramp(hexc("cfc6b4")), ramp(hexc("5a8a68"))
        for y in range(int(h * 0.1), h):
            half = 1.5 + 2 * y / h
            c.rect(m - half, y, m + half, y, bark[1])
            c.rect(m + half - 1, y, m + half, y, bark[3])
            if y % 13 < 4:
                c.rect(m - 1, y, m + 1, y, ramp(hexc("a07a58"))[2])
        for k in range(17):
            t = k / 16
            y = h * (0.05 + 0.5 * t)
            size = w * (0.1 + 0.16 * math.sin(math.pi * min(1, t * 0.8 + 0.2)))
            side = -1 if k % 2 else 1
            c.line(m, y + 8, m + side * w * 0.2, y, bark[3], 1)
            c.ball(m + side * w * (0.1 + 0.16 * math.sin(math.pi * t)), y, size, leaf, rng, 0.35)
    elif kind == "water_slide":
        # Torre com dois toboáguas em curva e a piscina embaixo.
        steel, water = ramp(hexc("b0b8c0")), ramp(hexc("2fb0d0"))
        for x in (0.08, 0.26):
            c.rect(w * x, h * 0.18, w * x + 3, h - 1, steel[2])
            c.rect(w * x + 3, h * 0.18, w * x + 3, h - 1, steel[4])
        for y in range(int(h * 0.3), h - 4, 16):
            c.line(w * 0.08, y, w * 0.28, y + 12, steel[3], 2)
        c.rect(w * 0.03, h * 0.2, w * 0.34, h * 0.23, steel[1])
        c.poly([(w * 0.02, h * 0.1), (w * 0.18, 0), (w * 0.34, h * 0.1)], ramp(hexc("e8483c"))[2])
        c.rect(w * 0.05, h * 0.1, w * 0.06, h * 0.2, steel[3])
        c.rect(w * 0.31, h * 0.1, w * 0.32, h * 0.2, steel[3])
        c.rect(w * 0.3, h * 0.9, w - 2, h - 1, ramp(hexc("e8dcc4"))[2])
        c.rect(w * 0.34, h * 0.92, w - 6, h - 3, water[2])
        for k in range(12):
            x = rng.uniform(w * 0.36, w * 0.9)
            y = int(h * rng.uniform(0.92, 0.97))
            c.rect(x, y, x + 7, y, water[0])
        for x in (0.52, 0.76):
            c.rect(w * x, h * 0.5, w * x + 2, h * 0.92, steel[3])
        for base, tone in ((0.0, "f2c838"), (0.13, "e8483c")):
            col = ramp(hexc(tone))
            for k in range(130):
                t = k / 129
                x = w * (0.3 + 0.62 * t)
                y = h * (0.22 + base + (0.66 - base) * (t * 0.8 + 0.2 * t ** 3) + 0.05 * math.sin(t * math.tau * 1.5 + base * 20))
                c.rect(x - 1, y, x + 1, y + 2, water[0])
                c.rect(x - 1, y + 3, x + 1, y + 6, col[2])
                c.rect(x - 1, y + 7, x + 1, y + 8, col[4])
    elif kind == "maned_wolf":
        # Lobo-guará: pernas compridas e pretas, pelo alaranjado.
        fur, dark = ramp(hexc("cf7a38")), ramp(hexc("33282a"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, dark[1], dark[3])
        else:
            for x in (0.2, 0.3, 0.58, 0.67):
                c.rect(w * x, h * 0.54, w * x + 3, h - 1, dark[1 if x in (0.2, 0.58) else 3])
        c.poly([(w * 0.14, h * 0.4), (w * 0.24, h * 0.32), (w * 0.62, h * 0.32), (w * 0.72, h * 0.4), (w * 0.7, h * 0.58), (w * 0.24, h * 0.6)], fur[2])
        c.poly([(w * 0.18, h * 0.36), (w * 0.24, h * 0.32), (w * 0.62, h * 0.32), (w * 0.68, h * 0.38)], fur[0])
        c.poly([(w * 0.2, h * 0.52), (w * 0.7, h * 0.5), (w * 0.7, h * 0.58), (w * 0.24, h * 0.6)], fur[3])
        c.poly([(w * 0.5, h * 0.33), (w * 0.62, h * 0.2), (w * 0.74, h * 0.24), (w * 0.72, h * 0.42)], fur[1])
        c.line(w * 0.52, h * 0.31, w * 0.66, h * 0.16, dark[1], 3)
        c.poly([(w * 0.62, h * 0.14), (w * 0.8, h * 0.12), (w * 0.98, h * 0.25), (w * 0.94, h * 0.29), (w * 0.76, h * 0.29), (w * 0.64, h * 0.26)], fur[2])
        c.rect(w * 0.93, h * 0.23, w * 0.98, h * 0.27, INK)
        for x in (0.62, 0.72):
            c.poly([(w * x, h * 0.16), (w * (x + 0.03), 1), (w * (x + 0.1), h * 0.14)], fur[1])
            c.poly([(w * (x + 0.03), h * 0.13), (w * (x + 0.045), h * 0.05), (w * (x + 0.075), h * 0.13)], dark[2])
        c.rect(w * 0.8, h * 0.17, w * 0.82, h * 0.19, INK)
        c.poly([(w * 0.14, h * 0.4), (w * 0.2, h * 0.42), (w * 0.12, h * 0.72), (w * 0.05, h * 0.68)], fur[1])
        c.rect(w * 0.05, h * 0.66, w * 0.11, h * 0.74, (240, 234, 220))
    else:
        return False
    return True


def _southeast(c, kind, w, h):
    """Objetos das corridas do Sudeste; False se [kind] não é um deles."""
    rng = random.Random(kind)
    m = w / 2
    if kind in ("araucaria", "araucaria_snow"):
        # Pinheiro-do-paraná: copa em taça, com as pontas em tufos.
        bark, leaf = ramp(hexc("6a4e3a")), ramp(hexc("2f6e4a"))
        for y in range(int(h * 0.06), h):
            half = 2.5 + 3 * y / h
            c.rect(m - half, y, m + half, y, bark[2 if y % 5 else 4])
            c.rect(m - half, y, m - half + 1, y, bark[1])
            c.rect(m + half - 1, y, m + half, y, bark[4])
        for y0, reach in ((0.44, 0.45), (0.36, 0.42), (0.28, 0.35), (0.21, 0.26), (0.15, 0.15)):
            for side in (-1, 1):
                for k in range(30):
                    t = k / 29
                    x = m + side * w * reach * t
                    y = h * y0 - h * 0.07 * t * t
                    c.rect(x - 1, y, x + 1, y + 1, bark[3])
                    if k > 8 and k % 3 == 0:
                        c.ball(x, y - 1, 3 + 3 * t, leaf, rng, 0.2)
                c.ball(m + side * w * reach, h * (y0 - 0.075), 9, leaf, rng, 0.2)
            c.ball(m, h * y0 - 2, 6, leaf, rng, 0.2)
        if kind == "araucaria_snow":
            _snow_cap(c, w, int(h * 0.5))
    elif kind == "chalet":
        # Enxaimel: vigas escuras, telhado inclinado e floreiras.
        wall, beam, roof = ramp(hexc("f2e8d2")), ramp(hexc("5a3a28")), ramp(hexc("a8482f"))
        for y in range(int(h * 0.05), int(h * 0.56)):
            t = (y - h * 0.05) / (h * 0.51)
            c.rect(m - w * 0.45 * t, y, m + w * 0.45 * t, y, wall[2])
        c.rect(w * 0.12, h * 0.54, w * 0.88, h - 1, wall[2])
        c.rect(w * 0.8, h * 0.54, w * 0.88, h - 1, wall[3])
        for x in (0.12, 0.35, 0.62, 0.85):
            c.rect(w * x, h * 0.56, w * x + 3, h - 1, beam[2])
        for y in (0.36, 0.55, 0.97):
            half = 0.38 if y > 0.5 else 0.29
            c.rect(m - w * half, h * y, m + w * half, h * y + 3, beam[2])
        for x0, x1 in ((0.13, 0.34), (0.86, 0.65)):
            c.line(w * x0, h * 0.96, w * x1, h * 0.58, beam[2], 3)
        c.line(m - w * 0.2, h * 0.54, m - w * 0.06, h * 0.38, beam[2], 3)
        c.line(m + w * 0.2, h * 0.54, m + w * 0.06, h * 0.38, beam[2], 3)
        for side in (-1, 1):
            for k in range(9):
                c.line(m, h * 0.01 + k, m + side * w * 0.5, h * 0.55 + k, roof[(1 if side < 0 else 3) + (1 if k > 6 else 0)], 2)
        glass = ramp(hexc("6a90a8"))
        for x, y in ((0.18, 0.66), (0.67, 0.66), (0.44, 0.4)):
            c.rect(w * x, h * y, w * x + 17, h * y + 15, beam[1])
            c.rect(w * x + 2, h * y + 2, w * x + 15, h * y + 13, glass[2])
            c.rect(w * x + 8, h * y + 2, w * x + 9, h * y + 13, beam[1])
            for k in range(9):
                c.ball(w * x + k * 2, h * y + 17, 2, ramp(hexc("e2485a" if k % 2 else "4a9a4a")))
        c.rect(w * 0.41, h * 0.64, w * 0.58, h - 2, beam[1])
        c.rect(w * 0.43, h * 0.67, w * 0.56, h - 2, ramp(hexc("3a6a50"))[2])
        c.set(w * 0.54, h * 0.82, hexc("f0c040"))
    elif kind == "hydrangea":
        leaf = ramp(hexc("3a8a44"))
        for bx, by, r in ((0.16, 0.66, 0.15), (0.38, 0.52, 0.19), (0.63, 0.52, 0.19), (0.85, 0.66, 0.15), (0.5, 0.7, 0.2)):
            c.ball(w * bx, h * by, w * r, leaf, rng, 0.2)
        for k in range(17):
            x, y = w * (0.08 + 0.84 * (k % 9) / 8) + rng.uniform(-3, 3), h * (0.3 if k < 9 else 0.62) + rng.uniform(-5, 5)
            c.ball(x, y, rng.uniform(4.5, 6), ramp(hexc(("6a86e0", "8a72d8", "c078c8")[k % 3])), rng, 0.35)
        c.rect(0, h - 1, w - 1, h - 1, None)
    elif kind == "coffee_bush":
        leaf, berry = ramp(hexc("2f7a3c")), ramp(hexc("d03a34"))
        c.rect(m - 2, h * 0.8, m + 2, h - 1, ramp(hexc("5a4030"))[2])
        for bx, by, r in ((0.28, 0.62, 0.26), (0.72, 0.62, 0.26), (0.5, 0.34, 0.3), (0.5, 0.66, 0.3)):
            c.ball(w * bx, h * by, w * r, leaf, rng, 0.25)
        for _ in range(34):
            x, y = rng.randrange(w), rng.randrange(int(h * 0.1), int(h * 0.86))
            if c.get(x, y) and c.get(x + 2, y + 2):
                c.rect(x, y, x + 1, y + 1, berry[rng.randrange(1, 3)])
    elif kind in ("container_red", "container_blue"):
        p = ramp(hexc("c8443c" if kind == "container_red" else "2f6ab0"))
        c.rect(0, 2, w - 1, h - 1, p[2])
        for x in range(0, w, 6):
            c.rect(x, 6, x + 2, h - 5, p[3])
            c.rect(x + 3, 6, x + 3, h - 5, p[1])
        c.rect(0, 0, w - 1, 4, p[1])
        c.rect(0, h - 5, w - 1, h - 1, p[4])
        c.rect(w - 27, 6, w - 4, h - 6, p[2])
        for x in (w - 27, w - 16, w - 5):
            c.rect(x, 6, x + 1, h - 6, p[4])
        c.rect(w * 0.12, h * 0.34, w * 0.5, h * 0.52, (238, 238, 232))
        c.rect(w * 0.12, h * 0.6, w * 0.36, h * 0.66, (238, 238, 232))
    elif kind == "harbor_crane":
        p, dark = ramp(hexc("e8a030")), ramp(hexc("4a4e58"))
        for x in (0.12, 0.5):
            c.rect(w * x, h * 0.34, w * x + 7, h - 6, p[2])
            c.rect(w * x, h * 0.34, w * x + 1, h - 6, p[0])
            c.rect(w * x + 6, h * 0.34, w * x + 7, h - 6, p[4])
            c.rect(w * x - 5, h - 9, w * x + 12, h - 1, dark[2])
        c.rect(w * 0.12, h * 0.64, w * 0.54, h * 0.66, p[3])
        c.line(w * 0.15, h * 0.63, w * 0.5, h * 0.37, p[3], 3)
        c.line(w * 0.15, h * 0.37, w * 0.5, h * 0.63, p[3], 3)
        c.rect(0, h * 0.31, w - 1, h * 0.35, p[1])
        c.rect(0, h * 0.34, w - 1, h * 0.35, p[4])
        for x in range(4, w - 4, 11):
            c.line(x, h * 0.35, x + 5, h * 0.38, p[3], 1)
        c.rect(w * 0.3, h * 0.04, w * 0.34, h * 0.31, p[2])
        c.rect(w * 0.33, h * 0.04, w * 0.34, h * 0.31, p[4])
        c.line(w * 0.32, h * 0.05, w * 0.94, h * 0.31, dark[1], 2)
        c.line(w * 0.32, h * 0.05, w * 0.03, h * 0.31, dark[1], 2)
        c.rect(w * 0.4, h * 0.26, w * 0.54, h * 0.32, (232, 236, 238))
        c.rect(w * 0.42, h * 0.27, w * 0.52, h * 0.3, hexc("5a8aa8"))
        for x in (0.72, 0.84):
            c.rect(w * x, h * 0.35, w * x, h * 0.52, dark[2])
        c.rect(w * 0.66, h * 0.52, w * 0.9, h * 0.6, hexc("2f6ab0"))
        c.rect(w * 0.66, h * 0.52, w * 0.9, h * 0.53, hexc("6a9ad0"))
    elif kind == "fishing_boat":
        # Barco de madeira pintada, no seco, apoiado em calços.
        hull, white = ramp(hexc("2f8ac8")), ramp(hexc("f4f0e6"))
        c.poly([(0, h * 0.5), (w, h * 0.44), (w * 0.88, h * 0.9), (w * 0.12, h * 0.9)], hull[2])
        c.poly([(w * 0.1, h * 0.76), (w * 0.93, h * 0.74), (w * 0.88, h * 0.9), (w * 0.12, h * 0.9)], hull[3])
        c.poly([(0, h * 0.5), (w, h * 0.44), (w * 0.98, h * 0.53), (w * 0.03, h * 0.59)], ramp(hexc("e2483c"))[2])
        c.line(0, h * 0.5, w - 1, h * 0.44, white[0], 2)
        c.rect(w * 0.24, h * 0.2, w * 0.58, h * 0.48, white[2])
        c.rect(w * 0.54, h * 0.2, w * 0.58, h * 0.48, white[3])
        c.rect(w * 0.2, h * 0.15, w * 0.62, h * 0.2, ramp(hexc("f0c040"))[2])
        for x in (0.28, 0.42):
            c.rect(w * x, h * 0.26, w * x + 12, h * 0.38, hexc("3a5a70"))
            c.rect(w * x, h * 0.26, w * x + 4, h * 0.3, hexc("8ab4c8"))
        c.rect(w * 0.72, 2, w * 0.73, h * 0.46, ramp(hexc("8a623a"))[2])
        c.line(w * 0.73, h * 0.04, w * 0.98, h * 0.44, white[4], 1)
        c.line(w * 0.72, h * 0.04, w * 0.4, h * 0.16, white[4], 1)
        for x in (0.24, 0.7):
            c.rect(w * x, h * 0.88, w * x + 10, h - 1, ramp(hexc("7a5234"))[2])
    elif kind == "kiosk":
        # Quiosque de calçadão: toldo listrado, balcão e cocos.
        wood = ramp(hexc("c88a4a"))
        c.rect(w * 0.1, h * 0.34, w * 0.9, h - 1, ramp(hexc("5a4030"))[3])
        c.rect(w * 0.06, h * 0.64, w * 0.94, h - 1, wood[2])
        for y in range(int(h * 0.7), h, 6):
            c.rect(w * 0.06, y, w * 0.94, y, wood[3])
        c.rect(w * 0.03, h * 0.61, w * 0.97, h * 0.66, wood[0])
        for x in (0.1, 0.87):
            c.rect(w * x, h * 0.3, w * x + 3, h * 0.62, wood[1])
        c.rect(w * 0.2, h * 0.04, w * 0.8, h * 0.18, ramp(hexc("2f8a5a"))[2])
        c.rect(w * 0.28, h * 0.08, w * 0.72, h * 0.14, (244, 240, 226))
        for x in range(w):
            y1 = h * 0.4 + (3 if x // 9 % 2 else 0)
            u = abs(x - m) / m
            c.rect(x, h * 0.18 + u * h * 0.08, x, y1, ramp(hexc("f4f0e4" if x // 9 % 2 else "e2703a"))[1 if x < m else 2])
        for k in range(4):
            c.ball(w * 0.24 + k * 11, h * 0.57, 5, ramp(hexc("5aa04a")))
        for k in range(3):
            c.rect(w * 0.66 + k * 8, h * 0.5, w * 0.66 + k * 8 + 4, h * 0.6, ramp(hexc(("f0c040", "e2483c", "3aa0c0")[k]))[2])
    elif kind == "lantern":
        # Lampião de rua, de ferro.
        iron = ramp(hexc("2f3a3c"))
        c.rect(m - 1, h * 0.24, m + 1, h - 1, iron[2])
        c.rect(m - 1, h * 0.24, m - 1, h - 1, iron[0])
        c.rect(m - 4, h * 0.9, m + 4, h - 1, iron[2])
        c.rect(m - 3, h * 0.5, m + 3, h * 0.52, iron[1])
        c.poly([(m - 9, h * 0.08), (m + 9, h * 0.08), (m + 5, h * 0.24), (m - 5, h * 0.24)], hexc("ffe29a"))
        c.poly([(m - 9, h * 0.08), (m - 5, h * 0.08), (m - 3, h * 0.24), (m - 5, h * 0.24)], hexc("fff4cc"))
        c.poly([(m - 11, h * 0.08), (m, 1), (m + 11, h * 0.08)], iron[2])
        for x0, x1 in ((-9, -5), (0, 0), (8, 5)):
            c.line(m + x0, h * 0.08, m + x1, h * 0.24, iron[3], 1)
        c.rect(m - 6, h * 0.24, m + 6, h * 0.25, iron[1])
    elif kind == "granite_rock":
        r = ramp(hexc("8f8880"))
        for y in range(h):
            t = 1 - y / h
            half = (w / 2 - 1) * (1 - t ** 2.6) ** 0.55
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / max(1, half)
                i = 0 if u + t * 0.5 < -0.45 else 1 if u < -0.1 else 2 if u < 0.45 else 3
                if (x + int(3 * math.sin(y * 0.24))) % 15 == 0 or rng.random() < 0.05:
                    i = min(4, i + 1)
                c.set(x, y, r[i])
        moss = ramp(hexc("5a8a48"))
        for _ in range(26):
            x = rng.uniform(w * 0.04, w * 0.96)
            c.ball(x, h - rng.uniform(1, 5), rng.uniform(3, 5), moss, rng, 0.2)
    else:
        return False
    return True


def _snow_cap(c, w, bottom):
    """Neve no alto de tudo que está desenhado acima da linha [bottom]."""
    snow = ramp(hexc("eef4fa"))
    tops = [(x, y) for x in range(w) for y in range(1, bottom)
            if c.get(x, y) and not c.get(x, y - 1)]
    for x, y in tops:
        for k in range(3 + (x * 7 + y * 3) % 3):
            if c.get(x, y + k):
                c.set(x, y + k, snow[0 if k < 2 else 2])


def _south(c, kind, w, h):
    """Objetos das corridas do Sul; False se [kind] não é um deles."""
    rng = random.Random(kind)
    m = w / 2
    if kind == "coati":
        # Quati das Cataratas: focinho comprido e rabo anelado em pé.
        fur, dark, pale = ramp(hexc("9a6238")), ramp(hexc("4a3024")), ramp(hexc("e8d4b4"))
        for k in range(34):
            t = k / 33
            c.ball(w * (0.16 - 0.06 * math.sin(t * 3)), h * (0.6 - 0.56 * t), 4.5 - 1.5 * t,
                   dark if k // 4 % 2 else fur)
        if c.phase is not None:
            c = _walk(c, kind, w, h, dark[2], dark[4])
        else:
            for x in (0.22, 0.32, 0.56, 0.66):
                c.rect(w * x, h * 0.66, w * x + 3, h - 1, dark[2])
        c.ball(w * 0.28, h * 0.62, w * 0.15, fur, rng, 0.2)
        c.ball(w * 0.45, h * 0.6, w * 0.15, fur, rng, 0.2)
        c.ball(w * 0.6, h * 0.6, w * 0.13, fur, rng, 0.2)
        c.ball(w * 0.74, h * 0.46, w * 0.12, fur, rng, 0.2)
        c.poly([(w * 0.76, h * 0.4), (w * 0.99, h * 0.52), (w * 0.98, h * 0.58), (w * 0.74, h * 0.6)], pale[2])
        c.rect(w * 0.95, h * 0.5, w * 0.99, h * 0.57, dark[3])
        c.rect(w * 0.68, h * 0.31, w * 0.72, h * 0.38, dark[2])
        c.rect(w * 0.78, h * 0.31, w * 0.82, h * 0.38, dark[2])
        c.rect(w * 0.77, h * 0.42, w * 0.8, h * 0.46, (24, 20, 20))
        c.set(w * 0.78, h * 0.42, (250, 250, 250))
    elif kind == "apple_tree":
        # Macieira carregada, com maçãs no chão.
        bark, leaf, red = ramp(hexc("6e5644")), ramp(hexc("4a8a44")), ramp(hexc("d8322e"))
        c.rect(m - 4, h * 0.55, m + 4, h - 4, bark[2])
        c.rect(m + 2, h * 0.55, m + 4, h - 4, bark[4])
        c.line(m, h * 0.7, w * 0.26, h * 0.5, bark[2], 3)
        c.line(m, h * 0.7, w * 0.76, h * 0.5, bark[3], 3)
        for bx, by, r in ((0.27, 0.42, 0.25), (0.73, 0.42, 0.25), (0.5, 0.24, 0.27), (0.5, 0.46, 0.27)):
            c.ball(w * bx, h * by, w * r, leaf, rng, 0.25)
        for ax, ay in ((0.2, 0.34), (0.36, 0.5), (0.45, 0.2), (0.6, 0.34), (0.8, 0.46), (0.68, 0.18),
                       (0.3, 0.24), (0.52, 0.52), (0.84, 0.32), (0.14, 0.5), (0.68, 0.56), (0.42, 0.36)):
            c.ball(w * ax, h * ay, 4, red)
        for ax in (0.2, 0.34, 0.7, 0.84):
            c.ball(w * ax, h - 4, 3, red)
    elif kind == "balloon":
        # Balão do festival, amarrado perto do chão.
        paints = [ramp(hexc(p)) for p in ("e2483c", "f4d040", "3a70c8", "f4f0e6")]
        r = w * 0.48
        cy = h * 0.36
        for y in range(int(cy - r) + 1, int(h * 0.8)):
            half = math.sqrt(max(0, r * r - (y - cy) ** 2)) if y < cy + r * 0.45 else 7 + (r * 0.89 - 7) * (1 - (y - cy - r * 0.45) / (h * 0.8 - cy - r * 0.45)) ** 0.9
            for x in range(int(m - half), int(m + half) + 1):
                u = max(-1, min(1, (x - m) / max(1, half)))
                gore = int((math.asin(u) / math.pi + 0.5) * 7.99)
                shade = 1 if u < -0.35 else 2 if u < 0.4 else 3
                p = paints[gore % 2 * 1]
                if abs(y - cy) < h * 0.05:
                    p = paints[2 + (gore % 2)]
                c.set(x, y, p[shade])
        for x in (-7, 7):
            c.line(m + x, h * 0.8, m + x * 1.3, h * 0.9, hexc("4a4038"), 1)
        wick = ramp(hexc("a8743c"))
        c.rect(m - 11, h * 0.89, m + 11, h - 2, wick[2])
        for y in range(int(h * 0.89), h - 2, 4):
            c.rect(m - 11, y, m + 11, y, wick[3])
        c.rect(m - 12, h * 0.885, m + 12, h * 0.9, wick[4])
    elif kind == "tall_mill":
        # Moinho de enxaimel: torre afunilada, telhado e quatro pás.
        wall, beam, roof = ramp(hexc("f2e8d2")), ramp(hexc("5a3a28")), ramp(hexc("a8482f"))
        top = int(h * 0.36)
        for y in range(top, h):
            t = (y - top) / (h - top)
            half = w * (0.15 + 0.12 * t)
            c.rect(m - half, y, m + half, y, wall[2])
            c.rect(m + half * 0.5, y, m + half, y, wall[3])
            for u in (-1, -0.34, 0.34, 1):
                c.rect(m + half * u - 1, y, m + half * u + 1, y, beam[2])
        for t in (0.0, 0.34, 0.67, 0.97):
            half = w * (0.15 + 0.12 * t)
            c.rect(m - half, top + (h - top) * t, m + half, top + (h - top) * t + 3, beam[2])
        for k in range(26):
            half = w * 0.18 * (1 - k / 26)
            c.rect(m - half, top - k, m + half, top - k, roof[2])
            c.rect(m + half * 0.3, top - k, m + half, top - k, roof[3])
        c.rect(m - 8, h * 0.84, m + 8, h - 1, beam[3])
        c.rect(m - 6, h * 0.62, m + 6, h * 0.7, hexc("6a90a8"))
        hub = (m, h * 0.34)
        for k in range(4):
            a = math.pi / 2 * k + 0.55
            dx, dy = math.cos(a), math.sin(a)
            reach = w * 0.45
            for i in range(int(reach * 0.5), int(reach * 2)):  # meio pixel, sem furos
                for j in range(4, 25):
                    x, y = hub[0] + (dx * i - dy * j) / 2, hub[1] + (dy * i + dx * j) / 2
                    c.set(int(x), int(y), beam[2] if i % 18 < 2 or j == 24 else wall[1])
            c.line(hub[0], hub[1], hub[0] + dx * reach, hub[1] + dy * reach, beam[1], 3)
        c.ball(hub[0], hub[1], 5, beam)
    elif kind == "hereford":
        # Gado do pampa: pelo vermelho, cara e barriga brancas.
        hide, white = ramp(hexc("8a3e24")), ramp(hexc("f4efe4"))
        if c.phase is not None:
            c = _walk(c, kind, w, h, hide[3], hide[4], white[2])
        else:
            for x in (0.14, 0.26, 0.56, 0.67):
                c.rect(w * x, h * 0.6, w * x + 7, h - 1, hide[3])
                c.rect(w * x, h * 0.84, w * x + 7, h - 3, white[2])
        for bx, r in ((0.24, 0.2), (0.4, 0.2), (0.58, 0.2)):
            c.ball(w * bx, h * 0.42, w * r, hide, rng, 0.15)
        c.rect(w * 0.16, h * 0.68, w * 0.66, h * 0.72, white[3])
        c.line(w * 0.05, h * 0.28, w * 0.03, h * 0.7, hide[3], 2)
        c.ball(w * 0.03, h * 0.72, 3, white)
        c.ball(w * 0.74, h * 0.34, w * 0.12, white)
        c.ball(w * 0.86, h * 0.36, w * 0.1, white)
        c.poly([(w * 0.8, h * 0.3), (w * 0.95, h * 0.3), (w * 0.97, h * 0.6), (w * 0.86, h * 0.62)], white[2])
        c.rect(w * 0.87, h * 0.55, w * 0.97, h * 0.62, hexc("e0a090"))
        c.rect(w * 0.74, h * 0.24, w * 0.8, h * 0.31, hide[2])
        c.rect(w * 0.94, h * 0.24, w * 0.99, h * 0.3, hide[2])
        c.rect(w * 0.88, h * 0.38, w * 0.9, h * 0.42, (30, 24, 24))
    elif kind == "basalt_rock":
        # Colunas de basalto quebradas em alturas diferentes.
        rock = ramp(hexc("6e6058"))
        x, k = 0, 0
        while x < w - 4:
            cw = min(rng.randrange(9, 15), w - 1 - x)
            u = abs(x + cw / 2 - m) / m
            top = int(h * (0.04 + 0.62 * u ** 1.6) + rng.randrange(0, 9))
            c.rect(x, top, x + cw, h - 1, rock[2])
            c.rect(x, top, x + 2, h - 1, rock[1])
            c.rect(x + cw - 2, top, x + cw, h - 1, rock[4])
            c.rect(x, top, x + cw, top + 3, ramp(hexc("7aa050"))[1 + k % 2])
            for y in range(top + rng.randrange(12, 22), h, 19):
                c.rect(x, y, x + cw, y, rock[4])
            x += cw + 1
            k += 1
    elif kind == "topiary":
        # Cipreste podado em espiral, num vaso de barro.
        leaf, clay = ramp(hexc("2f7a3e")), ramp(hexc("b8683e"))
        for y in range(2, int(h * 0.78)):
            t = y / (h * 0.78)
            half = w * 0.36 * t + 2
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / half
                band = (y + u * 6) % 15
                c.set(x, y, leaf[4 if band < 3 else (0 if u < -0.4 else 1 if u < 0 else 2 if u < 0.5 else 3)])
        c.poly([(m - w * 0.26, h * 0.78), (m + w * 0.26, h * 0.78), (m + w * 0.18, h - 1), (m - w * 0.18, h - 1)], clay[2])
        c.rect(m - w * 0.29, h * 0.77, m + w * 0.29, h * 0.83, clay[1])
        c.rect(m + w * 0.1, h * 0.84, m + w * 0.18, h - 2, clay[3])
    elif kind == "christmas_tree":
        # Pinheiro do Natal Luz, com bolas, luzes e estrela.
        leaf = ramp(hexc("1f6a40"))
        c.rect(m - 5, h * 0.88, m + 5, h - 1, ramp(hexc("6a4a34"))[2])
        for y0, y1, r in ((0.56, 0.91, 0.48), (0.34, 0.66, 0.37), (0.1, 0.42, 0.25)):
            for y in range(int(h * y0), int(h * y1)):
                t = (y - h * y0) / (h * (y1 - y0))
                half = w * r * t + 1
                for x in range(int(m - half), int(m + half) + 1):
                    u = (x - m) / half
                    i = 1 if u < -0.3 else 2 if u < 0.35 else 3
                    c.set(x, y, leaf[min(4, i + (1 if (x + y) % 5 == 0 or t > 0.93 else 0))])
        lights = ("f8d048", "e8403c", "4a90f0", "f4f4f0")
        k = 0
        for y0, y1, r in ((0.56, 0.91, 0.48), (0.34, 0.66, 0.37), (0.1, 0.42, 0.25)):
            for t in (0.45, 0.8):
                y = h * (y0 + (y1 - y0) * t)
                half = w * r * t - 4
                n = max(2, int(half / 6))
                for j in range(n + 1):
                    u = j / n * 2 - 1
                    c.ball(m + half * u, y + 6 * (1 - u * u), 2.6, ramp(hexc(lights[k % 4])))
                    k += 1
        star = hexc("ffe060")
        c.poly([(m, 0), (m + 4, h * 0.07), (m, h * 0.13), (m - 4, h * 0.07)], star)
        c.poly([(m - 11, h * 0.055), (m, h * 0.035), (m + 11, h * 0.055), (m, h * 0.09)], star)
    elif kind == "flower_bed":
        # Canteiro de jardim francês: sebe baixa e fileiras de flores.
        hedge = ramp(hexc("2f7a3c"))
        c.rect(2, h * 0.45, w - 3, h - 1, hedge[2])
        c.rect(2, h * 0.45, w - 3, h * 0.52, hedge[0])
        c.rect(2, h * 0.88, w - 3, h - 1, hedge[4])
        for x in range(7, w - 6, 7):
            p = ramp(hexc(("e2485a", "f4d048", "f4f0f0", "b05ac8")[x // 7 % 4]))
            c.ball(x, h * 0.32 + (x % 3), 5, p)
            c.set(x, int(h * 0.32), hexc("f8e060"))
        for _ in range(60):
            c.set(rng.randrange(3, w - 3), rng.randrange(int(h * 0.55), h - 3), hedge[rng.choice((1, 3))])
    elif kind == "snow_mound":
        # Pedra baixa coberta de neve.
        rock, snow = ramp(hexc("7a7e84")), ramp(hexc("eef4fa"))
        for y in range(h):
            t = 1 - y / h
            half = (w / 2 - 1) * (1 - t ** 2.2) ** 0.55
            for x in range(int(m - half), int(m + half) + 1):
                u = (x - m) / max(1, half)
                if y < h * 0.62 + 4 * math.sin(x * 0.35):
                    c.set(x, y, snow[0 if u < 0 else 1 if u < 0.5 else 2])
                else:
                    c.set(x, y, rock[1 if u < -0.3 else 2 if u < 0.4 else 3])
    else:
        return False
    return True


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


def pack(sprites, out, atlas=None):
    """Empacota em prateleiras, grava o PNG e devolve a região de cada desenho
    (com o nome do atlas do estado no fim, se não for o atlas comum)."""
    sheet_w = 1024  # Mais alto que 4096 não cabe na textura de celulares antigos.
    x = y = shelf = 0
    regions = {}
    for k in sorted(sprites, key=lambda k: -sprites[k].h):
        s = sprites[k]
        if x + s.w + 1 > sheet_w:
            x, y, shelf = 0, y + shelf + 2, 0
        regions[k] = [x, y, s.w, s.h]
        x += s.w + 2
        shelf = max(shelf, s.h)
    img = Image.new("RGBA", (sheet_w, y + shelf), (0, 0, 0, 0))
    for k, (rx, ry, rw, rh) in regions.items():
        for yy in range(rh):
            for xx in range(rw):
                p = sprites[k].px[yy][xx]
                if p is not None:
                    img.putpixel((rx + xx, ry + yy), tuple(p) + (255,))
    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(f"{out.name}: {len(regions)} sprites, {img.width}x{img.height}")
    return {k: r + [atlas] if atlas else r for k, r in regions.items()}


def draw_typical(state, kind):
    """Elemento típico de um estado (cada um com o próprio sorteio)."""
    c = Canvas(*scenery_typical.pixel_size(state, kind))
    scenery_typical.draw(c, state, kind)
    if kind not in scenery_typical.NO_OUTLINE:
        c.outline()
    return c


def main():
    rng = random.Random(1234)
    kinds = [*SIZES, *scenery_city.SIZES, *scenery_people.SIZES]
    sprites = {k: draw(k, rng) for k in kinds}
    for k in [*GAIT, *scenery_people.SIZES]:
        for i in range(GAIT_FRAMES):
            sprites[f"{k}_walk{i}"] = walk_frame(k, i)
    for stage in range(1, DUNE_STAGES + 1):
        sprites[f"dune_break{stage}"] = dune_frame(stage)
    regions = pack(sprites, ROOT / "assets/sprites/scenery.png")
    for state, kinds in scenery_typical.STATES.items():
        typical = {k: draw_typical(state, k) for k in kinds}
        regions.update(pack(typical, ROOT / f"assets/sprites/typical/{state}.png", state))
    (ROOT / "data/scenery_sprites.json").write_text(json.dumps(regions, sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
