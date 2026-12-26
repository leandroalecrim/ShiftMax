#!/usr/bin/env python3
"""Gera quem faz a festa no pódio de cada estado (PodiumCutscene): músicos,
dançarinos e enfeites típicos, em pixel art 16-bit.

Saídas:
  game/assets/sprites/podium_party.png        linha = figura, coluna = quadro
  game/assets/sprites/podium_party_small.png  as mesmas figuras, menores, para
                                              os lados do pódio
  game/data/podium_party.json                 quadro e âncora de cada folha e a
                                              linha de cada figura

As figuras são desenhadas em unidades (x para a direita, y para cima, com os pés
em 0) e cada folha escolhe a sua escala. Luz do alto à esquerda e contorno de
1 px, como nos marcos (make_landmarks.py).

Uso: python3 tools/art/make_podium_party.py [--preview arquivo.png]
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_landmarks import INK, ROOT, sh  # noqa: E402

SPRITES = ROOT / "assets/sprites"
META = ROOT / "data/podium_party.json"
FRAMES = 6
UNITS = (108, 116)  # largura e altura do quadro, em unidades
SCALES = {"podium_party": 1.0, "podium_party_small": 0.6}

WHITE = "f4f1ea"
GOLD = "ffc83c"
SKINS = {"dark": "7a4a32", "brown": "a5683f", "light": "e6b08a"}


class Figure:
    """Quadro com origem no chão, no meio, e y para cima."""

    def __init__(self, scale):
        self.k = scale
        self.w, self.h = (round(v * scale) for v in UNITS)
        self.ox, self.oy = self.w / 2, self.h - 3 * scale
        self.img = Image.new("RGBA", (self.w, self.h))
        self.d = ImageDraw.Draw(self.img)

    def at(self, x, y):
        return (round(self.ox + x * self.k), round(self.oy - y * self.k))

    def poly(self, pts, c):
        self.d.polygon([self.at(*p) for p in pts], fill=sh(c, 0) + (255,))

    def disc(self, x, y, rx, ry, c):
        x0, y0 = self.at(x - rx, y + ry)
        x1, y1 = self.at(x + rx, y - ry)
        self.d.ellipse([x0, y0, max(x0, x1), max(y0, y1)], fill=sh(c, 0) + (255,))

    def box(self, x, y, w, h, c):
        """Retângulo a partir do canto de baixo à esquerda."""
        x0, y0 = self.at(x, y + h)
        x1, y1 = self.at(x + w, y)
        self.d.rectangle([x0, y0, max(x0, x1 - 1), max(y0, y1 - 1)], fill=sh(c, 0) + (255,))

    def line(self, pts, c, w=1.0):
        self.d.line([self.at(*p) for p in pts], fill=sh(c, 0) + (255,), width=max(1, round(w * self.k)))

    def limb(self, pts, c, w):
        """Membro arredondado, com luz à esquerda e sombra à direita."""
        for shift, width, tone in ((0.7, w, -0.28), (-0.5, w - 1.4, 0.0)):
            moved = [(x + shift, y) for x, y in pts]
            self.line(moved, sh(c, tone), width)
            for x, y in moved:
                self.disc(x, y, width / 2 - 0.4, width / 2 - 0.4, sh(c, tone))

    def outlined(self):
        """Contorno escuro de 1 px por fora."""
        a = self.img.load()
        edge = []
        for y in range(self.h):
            for x in range(self.w):
                if a[x, y][3]:
                    continue
                near = ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))
                if any(0 <= i < self.w and 0 <= j < self.h and a[i, j][3] for i, j in near):
                    edge.append((x, y))
        for q in edge:
            a[q] = INK + (255,)
        return self.img


# --- Partes do corpo ----------------------------------------------------------


def head(f, x, y, skin, hair="2a1c18", smile=True):
    """Cabeça de frente, com o queixo em y."""
    f.box(x - 3, y - 4, 6, 6, sh(skin, -0.25))
    f.disc(x, y + 8, 8, 9.5, sh(skin, -0.22))
    f.disc(x - 1, y + 8, 7, 9.5, skin)
    f.disc(x, y + 14, 8, 5, hair)
    f.disc(x - 1, y + 9.5, 6.5, 4.5, skin)
    for side in (-1, 1):
        f.box(x + side * 3.4 - 1.4, y + 7, 2.2, 3, "1c1a22")
        f.box(x + side * 3.4 - 1.6, y + 11, 3, 1, hair)
    f.box(x - 1, y + 4.6, 2, 1.4, sh(skin, -0.25))
    if smile:
        f.box(x - 3, y + 1.6, 6, 1.8, "ffffff")
        f.box(x - 2, y + 0.8, 4, 1, "8a2f2f")


def torso(f, x, y, c, w=20, h=28):
    """Tronco com os ombros em y + h."""
    top = y + h
    f.poly([(x - w / 2, top - 3), (x - w / 2 + 3, top), (x + w / 2 - 3, top), (x + w / 2, top - 3),
            (x + w / 2 - 2, y), (x - w / 2 + 2, y)], c)
    f.poly([(x + w / 2 - 5, top), (x + w / 2 - 3, top), (x + w / 2, top - 3), (x + w / 2 - 2, y), (x + w / 2 - 6, y)],
           sh(c, -0.24))
    f.poly([(x - w / 2, top - 3), (x - w / 2 + 3, top), (x - w / 2 + 5, y), (x - w / 2 + 2, y)], sh(c, 0.18))


def arm(f, shoulder, elbow, hand, sleeve, skin, w=7):
    f.limb([shoulder, elbow], sleeve, w)
    f.limb([elbow, hand], sleeve if sleeve != skin else skin, w - 1)
    f.disc(*hand, 3.4, 3.4, sh(skin, -0.2))
    f.disc(hand[0] - 0.6, hand[1] + 0.4, 2.6, 2.6, skin)


def leg(f, hip, knee, foot, c, shoe, w=9):
    f.limb([hip, knee, foot], c, w)
    f.poly([(foot[0] - 5, foot[1] - 4), (foot[0] - 4, foot[1] + 1), (foot[0] + 4, foot[1] + 1),
            (foot[0] + 6, foot[1] - 4)], shoe)


def skirt(f, x, waist, hem, half, sway, c, tiers, trim):
    """Saia rodada: babados em camadas que balançam com sway (-1 a 1)."""
    n = len(tiers)
    height = waist - hem

    def edge(t, side):
        flare = 7 + (half - 7) * t ** 0.62
        return x + side * flare + sway * 9 * t * t

    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        y0, y1 = waist - height * t0, waist - height * t1
        f.poly([(edge(t0, -1), y0), (edge(t0, 1), y0), (edge(t1, 1), y1), (edge(t1, -1), y1)], tiers[i])
        # Pregas: sombras que correm para o lado do giro.
        for k in range(9):
            u = -0.86 + k * 0.215 + sway * 0.07
            shade = -0.2 if k > 5 else -0.1
            if abs(u) < 0.97:
                mid = (edge(t0, 1) + edge(t0, -1)) / 2, (edge(t1, 1) + edge(t1, -1)) / 2
                r = (edge(t0, 1) - edge(t0, -1)) / 2, (edge(t1, 1) - edge(t1, -1)) / 2
                f.line([(mid[0] + u * r[0], y0), (mid[1] + u * r[1], y1)], sh(tiers[i], shade), 1.6)
        # Barra recortada de cada babado.
        a, b = edge(t1, -1), edge(t1, 1)
        steps = max(4, round((b - a) / 6))
        for k in range(steps):
            cx = a + (k + 0.5) * (b - a) / steps
            f.disc(cx, y1 + math.sin(k * 1.9 + sway * 3) * 0.8, (b - a) / steps / 2 + 0.4, 2.4, trim[i])
    f.box(x - 8, waist - 1, 16, 4, c)


def wide_hat(f, x, y, c, band, brim=17, tall=9):
    """Chapéu de aba larga, com a aba em y."""
    f.poly([(x - 8, y), (x - 7, y + tall), (x - 3, y + tall + 1.5), (x + 4, y + tall + 1), (x + 8, y)], c)
    f.poly([(x + 3, y), (x + 3, y + tall + 1), (x + 6, y + tall), (x + 8, y)], sh(c, -0.25))
    f.box(x - 8, y + 1, 16, 2.4, band)
    f.disc(x, y, brim, 2.6, sh(c, -0.35))
    f.disc(x - 1, y + 1, brim - 1, 1.8, c)


def wave(i, shift=0.0):
    return math.sin(math.tau * (i / FRAMES + shift))


# --- Bahia --------------------------------------------------------------------


def baiana(f, i):
    """Baiana de saia rodada branca, turbante, pano da costa e colares."""
    skin, s = SKINS["dark"], wave(i)
    bob = abs(s) * 2
    x = s * 2
    leg(f, (-5, 20), (-5, 12), (-6 + s, 4), skin, "d8b078")
    leg(f, (5, 20), (5, 12), (6 + s, 4), skin, "d8b078")
    lace = [WHITE, sh(WHITE, -0.05), WHITE, sh(WHITE, -0.06)]
    skirt(f, x, 48 + bob, 7, 41, s, WHITE, lace, ["9cc4e4", "ffffff", "9cc4e4", "ffffff"])
    torso(f, x, 48 + bob, WHITE, 19, 22)
    y = 70 + bob
    f.poly([(x - 10, y - 2), (x - 3, y), (x + 9, y - 21), (x + 1, y - 21)], "e0483c")
    for k in range(4):
        f.box(x - 6 + k * 3.4, y - 6 - k * 5, 4, 1.6, GOLD)
    # Um braço no alto e o outro segurando a barra da saia, trocando no giro.
    up, down = (-1, 1) if s >= 0 else (1, -1)
    arm(f, (x + up * 9, y - 4), (x + up * 18, y + 4), (x + up * 16, y + 20 + bob), WHITE, skin, 7)
    arm(f, (x + down * 9, y - 4), (x + down * 20, y - 12), (x + down * 30, y - 20 + bob), WHITE, skin, 7)
    head(f, x, y + 3, skin)
    for k, c in enumerate(("e0483c", GOLD, "2f7ad0")):
        f.line([(x - 6 + k, y - 1), (x - 3, y - 7 - k * 2), (x + 3, y - 7 - k * 2), (x + 6 - k, y - 1)], c, 1.4)
    for side in (-1, 1):
        f.disc(x + side * 8.4, y + 7, 1.6, 2.4, GOLD)
    f.disc(x, y + 20, 10, 6, sh(WHITE, -0.16))
    f.disc(x - 1, y + 21, 9, 5.4, WHITE)
    f.line([(x - 9, y + 18), (x + 2, y + 24)], "9cc4e4", 1.4)
    f.line([(x - 4, y + 16), (x + 8, y + 22)], sh(WHITE, -0.2), 1.4)
    f.disc(x + 7, y + 25, 4, 3.4, WHITE)


def drummer(f, i):
    """Percussionista de samba-reggae, com o tambor na cintura."""
    skin, s = SKINS["brown"], wave(i)
    bob = abs(wave(i, 0.25)) * 2
    x = s * 1.5
    leg(f, (x - 6, 40), (-8 - s, 22), (-9, 5 + max(0, s) * 4), WHITE, "e0483c", 11)
    leg(f, (x + 6, 40), (8 - s, 22), (9, 5 + max(0, -s) * 4), WHITE, "e0483c", 11)
    torso(f, x, 40 + bob, "2f7ad0", 23, 31)
    y = 71 + bob
    f.poly([(x - 9, y), (x - 5, y), (x + 9, y - 28), (x + 5, y - 28)], WHITE)
    head(f, x, y + 3, skin)
    # Tranças com boina.
    for side in (-1, 1):
        for k in range(3):
            f.limb([(x + side * (7 + k), y + 14), (x + side * (9 + k * 1.6) + s, y + 1 - k)], "2a1c18", 2.6)
    f.disc(x, y + 18.5, 11, 4.6, "e0483c")
    f.disc(x - 1, y + 20.5, 9, 3.4, GOLD)
    f.disc(x - 1, y + 22, 6, 2.2, "2f7ad0")
    # Tambor: três faixas, aro e pele.
    top, low = 51 + bob, 24 + bob
    for k, c in enumerate(("e0483c", WHITE, "2f7ad0")):
        a, b = top - k * 9, top - (k + 1) * 9
        f.poly([(x - 20 + k * 0.7, a), (x + 20 - k * 0.7, a), (x + 19.3 - k * 0.7, b), (x - 19.3 + k * 0.7, b)], c)
        f.poly([(x + 10, a), (x + 20 - k * 0.7, a), (x + 19.3 - k * 0.7, b), (x + 9.6, b)], sh(c, -0.25))
        f.box(x - 18, b, 4, 9, sh(c, 0.25))
    f.disc(x, low, 18, 4, "2f7ad0")
    for k in range(-2, 3):
        f.line([(x + k * 8.6, top), (x + k * 7.6, low + 1)], "c8ccd4", 1.2)
    f.disc(x, top, 21, 5.4, "a8aeb8")
    f.disc(x, top + 0.8, 18.6, 4.2, "fbf6e6")
    # Baquetas alternadas.
    for side in (-1, 1):
        lift = max(0.0, side * s)
        hand = (x + side * 19, 60 + bob + lift * 14)
        tip = (x + side * 6, 54 + bob + lift * 32)
        f.line([hand, tip], "c89a5a", 2)
        arm(f, (x + side * 11, y - 4), (x + side * 21, y - 13 + lift * 6), hand, "2f7ad0" if side else skin, skin, 7)
        f.disc(*tip, 4, 3.6, "f6efe0")


def berimbau(f, i):
    """Tocador de berimbau, de calça branca de capoeira."""
    skin, s = SKINS["dark"], wave(i)
    bob = abs(s) * 1.4
    x = -4 + s * 2
    leg(f, (x - 6, 42), (-14 - s, 23), (-15, 4), WHITE, skin, 12)
    leg(f, (x + 6, 42), (8 - s, 23), (9, 4), WHITE, skin, 12)
    f.line([(-8, 40), (-10, 26 + s * 2)], GOLD, 2.4)  # cordão
    torso(f, x, 41 + bob, skin, 22, 31)
    f.box(x - 9, 41 + bob, 18, 3, GOLD)
    y = 72 + bob
    f.line([(x - 5, y - 11), (x + 5, y - 11)], sh(skin, -0.25), 1.2)
    f.line([(x, y - 11), (x, y - 27)], sh(skin, -0.2), 1.2)
    head(f, x, y + 3, skin)
    f.disc(x, y + 17, 9, 4.4, "1c1418")
    f.line([(x - 5, y), (x, y - 7), (x + 5, y)], "e0483c", 1.4)
    # Berimbau: verga, arame, cabaça e a baqueta com o caxixi.
    bx = x + 24
    bow = [(bx + 9 * math.sin(math.pi * t) - 3, 30 + 80 * t + bob) for t in [k / 10 for k in range(11)]]
    f.line([bow[0], bow[-1]], "d8dce4", 1)
    f.line(bow, "6e4426", 3)
    f.line([(px - 0.6, py) for px, py in bow], "a5703c", 1)
    for k in (1, 8):
        f.disc(*bow[k], 2, 1.6, ("e0483c", GOLD)[k > 4])
    f.disc(bx - 4, 46 + bob, 7.6, 7, sh("c8843c", -0.25))
    f.disc(bx - 5, 47 + bob, 6.4, 6, "d89a4c")
    f.disc(bx - 7, 49 + bob, 2, 2, "f0c480")
    arm(f, (x + 10, y - 4), (x + 21, y - 14), (bx + 2, 55 + bob), skin, skin, 7)
    hit = max(0.0, s) * 9
    hand = (x + 1 - hit, 57 + bob)
    f.line([hand, (bx - 1 - hit, 66 + bob)], "e8c890", 1.6)
    arm(f, (x - 10, y - 4), (x - 16, y - 16), hand, skin, skin, 7)
    f.disc(hand[0], hand[1] - 5, 3.4, 4, "e8b84c")


# --- Rio Grande do Sul --------------------------------------------------------


def bombacha(f, x, side, knee, foot, c="3a4660"):
    """Perna de bombacha larga, com favos do lado e bota preta."""
    hip = (x + side * 6, 42)
    boot = (foot[0], foot[1] + 13)
    f.limb([hip, knee], c, 14)
    f.limb([knee, boot], c, 12)
    mid = ((hip[0] + knee[0]) / 2 + side * 3, (hip[1] + knee[1]) / 2)
    for k in range(3):
        f.disc(mid[0], mid[1] + 6 - k * 6, 1.4, 1.8, sh(c, 0.35))
    f.limb([boot, foot], "2a2024", 8)
    f.poly([(foot[0] - 5, foot[1] - 4), (foot[0] - 4, foot[1] + 2), (foot[0] + 4, foot[1] + 2),
            (foot[0] + 5 + side * 2, foot[1] - 4)], "2a2024")
    f.line([(boot[0] - 2, boot[1] - 2), (foot[0] - 2, foot[1] + 2)], "5e4a4c", 1.2)
    f.disc(foot[0] - side * 6, foot[1], 1.8, 1.8, "d8dce4")  # espora


def gaucho_body(f, x, bob, vest):
    torso(f, x, 42 + bob, WHITE, 23, 30)
    y = 72 + bob
    for side in (-1, 1):
        f.poly([(x + side * 11, y - 3), (x + side * 4, y), (x + side * 5, y - 28), (x + side * 10, y - 28)],
               vest if side < 0 else sh(vest, -0.25))
    f.box(x - 11, 41 + bob, 22, 5, "8a5230")  # guaiaca
    f.box(x - 11, 45 + bob, 22, 1, "b8784a")
    f.box(x - 3, 41 + bob, 6, 5, GOLD)
    return y


def gaucho_head(f, x, y, hat="4a3428"):
    skin = SKINS["light"]
    head(f, x, y + 3, skin, "4a2e20")
    f.box(x - 4, y + 6.4, 8, 1.8, "4a2e20")  # bigode
    f.poly([(x - 8, y + 1), (x + 8, y + 1), (x + 3, y - 5), (x - 3, y - 5)], "d8343c")  # lenço
    f.poly([(x - 3, y - 4), (x + 1, y - 4), (x - 2, y - 14), (x - 6, y - 12)], "d8343c")
    f.poly([(x, y - 4), (x + 3, y - 4), (x + 5, y - 13), (x + 1, y - 14)], sh("d8343c", -0.25))
    wide_hat(f, x, y + 16, hat, "1c1418")


def gaucho(f, i):
    """Dançarino de chula: sapateia e abana o chapéu."""
    skin, s = SKINS["light"], wave(i)
    bob = abs(s) * 3
    x = s * 2.5
    lift = (max(0.0, -s), max(0.0, s))
    for n, side in enumerate((-1, 1)):
        bombacha(f, x, side, (x + side * (11 + lift[n] * 6), 28 + lift[n] * 7),
                 (side * (9 + lift[n] * 7), 5 + lift[n] * 11))
    y = gaucho_body(f, x, bob, "7a3a2c")
    arm(f, (x - 11, y - 4), (x - 23, y - 13), (x - 12, y - 27), WHITE, skin, 8)
    arm(f, (x + 11, y - 4), (x + 22, y + 2), (x + 24 + s * 4, y + 20), WHITE, skin, 8)
    gaucho_head(f, x, y)
    # Lenço branco girando na mão de cima.
    hx, hy = x + 24 + s * 4, y + 22
    f.poly([(hx, hy), (hx + 6 - s * 14, hy + 9), (hx - 4 - s * 16, hy + 12), (hx - 5 - s * 6, hy + 3)], "fbf6ee")


def accordion(f, i):
    """Gaiteiro: a gaita abre e fecha."""
    skin, s = SKINS["light"], wave(i)
    bob = abs(wave(i, 0.25)) * 1.6
    x = 0
    bombacha(f, x, -1, (-9, 25), (-10, 5), "8a7a5c")
    bombacha(f, x, 1, (9, 25), (10, 5 + max(0, s) * 4), "8a7a5c")
    y = gaucho_body(f, x, bob, "2f5a48")
    open_ = 11 + 8 * (s * 0.5 + 0.5)
    top, low = 67 + bob, 42 + bob
    red = "c8303a"
    for side in (-1, 1):
        arm(f, (x + side * 11, y - 4), (x + side * (open_ + 15), y - 16), (x + side * (open_ + 9), 55 + bob), WHITE, skin, 8)
    n = 7
    for k in range(n):  # fole
        a = x - open_ + k * 2 * open_ / n
        b = a + 2 * open_ / n
        arc = 3 * math.sin(math.pi * (k + 0.5) / n) * (s * 0.5 + 0.5)
        f.poly([(a, top - 2 + arc), (b, top - 2 + arc), (b, low + 2 + arc), (a, low + 2 + arc)], WHITE if k % 2 else "b8303a")
        f.line([(b, top - 2 + arc), (b, low + 2 + arc)], "5a1c24", 1)
    f.poly([(x - open_, top), (x - open_ - 11, top - 2), (x - open_ - 11, low + 2), (x - open_, low)], red)
    f.poly([(x + open_, top), (x + open_ + 11, top - 2), (x + open_ + 11, low + 2), (x + open_, low)], sh(red, -0.15))
    f.line([(x - open_ - 10, top - 2), (x - open_, top)], sh(red, 0.45), 1.4)
    for k in range(6):  # teclas de um lado, botões do outro
        f.box(x - open_ - 10, low + 4 + k * 3.2, 6, 2.2, "fbf6ee")
        for j in range(2):
            f.disc(x + open_ + 4 + j * 4, low + 5 + k * 3.2, 1.2, 1.2, "fbe6a0")
    for side in (-1, 1):
        f.disc(x + side * (open_ + 11), 53 + bob, 3.2, 3.6, skin)
    gaucho_head(f, x, y, "2c2a30")


def prenda(f, i):
    """Prenda de vestido rodado com babados e flor no cabelo."""
    skin, s = SKINS["light"], wave(i, 0.12)
    bob = abs(s) * 2
    x, c = s * 2, "3f8ec8"
    leg(f, (-4, 14), (-4, 10), (-5 + s, 4), "f4f1ea", "f4f1ea", 6)
    leg(f, (4, 14), (4, 10), (5 + s, 4), "f4f1ea", "f4f1ea", 6)
    skirt(f, x, 49 + bob, 6, 40, -s, "2a5f94", [c, sh(c, 0.12), c, sh(c, 0.12)], [WHITE] * 4)
    torso(f, x, 49 + bob, c, 18, 22)
    y = 71 + bob
    f.poly([(x - 9, y - 3), (x - 4, y), (x + 4, y), (x + 9, y - 3), (x, y - 11)], WHITE)
    f.disc(x, y - 5, 1.8, 1.8, "e85a7a")
    for side in (-1, 1):  # as duas mãos abrem a saia
        lift = side * s * 6
        hand = (x + side * 29, y - 24 + lift)
        f.poly([(x + side * 14, y - 30), (hand[0] + side * 2, hand[1]), (x + side * 34 - s * 6, 20)], c)
        arm(f, (x + side * 9, y - 4), (x + side * 20, y - 11 + lift / 2), hand, c, skin, 7)
        f.disc(x + side * 25, y - 18 + lift * 0.8, 3.4, 3.4, WHITE)
    for side in (-1, 1):  # cabelo comprido
        f.limb([(x + side * 7, y + 15), (x + side * 9 - s, y - 4)], "6a3a22", 5)
    head(f, x, y + 3, skin, "6a3a22")
    for dx, dy in ((0, 2), (2, 0), (0, -2), (-2, 0)):
        f.disc(x + 7 + dx, y + 18 + dy, 2, 2, "e85a7a")
    f.disc(x + 7, y + 18, 1.2, 1.2, GOLD)


def ground_fire(f, i):
    """Fogo de chão: costelas em espetos ao redor da lenha acesa."""
    for side in (-1, 1):
        f.line([(side * 30, 2), (side * 23, 66)], "8a5a34", 3)
        cx, cy = side * 26, 40
        f.line([(cx - 11, cy + 14), (cx + 11, cy + 14)], "8a5a34", 2.4)
        f.poly([(cx - 10, cy + 16), (cx + 10, cy + 16), (cx + 9, cy - 16), (cx - 9, cy - 16)], "a8502c")
        f.poly([(cx + 4, cy + 16), (cx + 10, cy + 16), (cx + 9, cy - 16), (cx + 4, cy - 16)], "7a341e")
        for k in range(5):
            f.box(cx - 8, cy - 13 + k * 6, 15, 1.8, "f0d0a0")
    for a, b in (((-18, 3), (12, 9)), ((-12, 9), (18, 3)), ((-14, 3), (14, 3))):
        f.limb([a, b], "5a3a26", 6)
    for size, c in ((1.0, "e8481c"), (0.72, "ff9a24"), (0.42, "ffe68a")):
        pts = [(-15 * size, 5)]
        for k in range(5):
            u = -1 + k * 0.5
            tall = (34 - abs(u) * 15 + 7 * math.sin(i * 2.1 + k * 2.4)) * size
            pts.append((u * 13 * size + 2 * math.sin(i + k), 6 + tall))
            if k < 4:
                pts.append(((u + 0.25) * 13 * size, 6 + tall * 0.55))
        f.poly(pts + [(15 * size, 5)], c)
    for k in range(7):
        t = (i / FRAMES + k * 0.37) % 1
        f.box(-12 + k * 4 + 3 * math.sin(t * 6 + k), 36 + t * 46, 1.6, 1.6, "ffc04a" if k % 2 else "ff7a2c")


PARTY = {
    "baiana": baiana,
    "drummer": drummer,
    "berimbau": berimbau,
    "gaucho": gaucho,
    "accordion": accordion,
    "prenda": prenda,
    "ground_fire": ground_fire,
}


def main():
    meta = {"frames": FRAMES, "rows": {name: i for i, name in enumerate(PARTY)}, "sheets": {}}
    for sheet_name, scale in SCALES.items():
        probe = Figure(scale)
        sheet = Image.new("RGBA", (probe.w * FRAMES, probe.h * len(PARTY)))
        for row, draw in enumerate(PARTY.values()):
            for i in range(FRAMES):
                f = Figure(scale)
                draw(f, i)
                sheet.paste(f.outlined(), (i * f.w, row * f.h))
        sheet.save(SPRITES / f"{sheet_name}.png", optimize=True)
        meta["sheets"][sheet_name] = {"frame": [probe.w, probe.h], "anchor": [probe.w // 2, round(probe.oy)]}
        print(f"{sheet_name}: {sheet.width}x{sheet.height}")
        if "--preview" in sys.argv and scale == 1.0:
            bg = Image.new("RGBA", sheet.size, (134, 178, 214, 255))
            bg.alpha_composite(sheet)
            bg.save(sys.argv[sys.argv.index("--preview") + 1])
    META.write_text(json.dumps(meta) + "\n")


if __name__ == "__main__":
    main()
