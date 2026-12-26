#!/usr/bin/env python3
"""Gera quem faz a festa no pódio de cada estado (PodiumCutscene): músicos,
dançarinos e enfeites típicos, em pixel art 16-bit.

Saídas:
  game/assets/sprites/podium_party.png        três figuras por linha, com
                                              os quadros de cada uma em seguida
  game/assets/sprites/podium_party_small.png  as mesmas figuras, menores, para
                                              os lados do pódio
  game/data/podium_party.json                 quadro e âncora de cada folha e o
                                              número de cada figura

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
COLUMNS = 3  # figuras lado a lado, para a folha não passar de 4096 px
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


def accordion(f, i, hat_kind="", vest="2f5a48", pants="8a7a5c", mustache=True):
    """Gaiteiro ou sanfoneiro: o fole abre e fecha."""
    skin, s = SKINS["light"], wave(i)
    bob = abs(wave(i, 0.25)) * 1.6
    x = 0
    bombacha(f, x, -1, (-9, 25), (-10, 5), pants)
    bombacha(f, x, 1, (9, 25), (10, 5 + max(0, s) * 4), pants)
    y = gaucho_body(f, x, bob, vest)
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
    if mustache:
        gaucho_head(f, x, y, "2c2a30")
    else:
        head(f, x, y + 3, skin)
        hat(f, x, y + 3, hat_kind)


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


# --- Peças para os outros estados ----------------------------------------------


def hat(f, x, y, kind):
    """Chapéu ou enfeite de cabeça; y é a altura do queixo."""
    if kind == "straw":
        wide_hat(f, x, y + 13, "e6c878", "c8463a", 14, 8)
    elif kind == "panama":
        wide_hat(f, x, y + 13, "f4f1ea", "d8343c", 13, 8)
    elif kind == "black":
        wide_hat(f, x, y + 13, "2c2a30", "8a5230", 15, 8)
    elif kind == "leather":  # meia-lua de couro, com estrelas
        f.disc(x, y + 17, 15, 9, "6a4020")
        f.disc(x - 1, y + 17.6, 13.6, 7.8, "9a6434")
        f.box(x - 12, y + 9, 24, 4, "6a4020")
        f.disc(x, y + 11, 7.4, 3.4, "9a6434")
        for dx in (-7, 0, 7):
            f.disc(x + dx, y + 19 - abs(dx) * 0.2, 1.8, 1.8, GOLD)
    elif kind == "alpine":
        f.poly([(x - 8, y + 14), (x - 6, y + 23), (x + 3, y + 25), (x + 8, y + 14)], "3f6a48")
        f.box(x - 8, y + 14, 16, 2.4, GOLD)
        f.disc(x, y + 13.5, 12, 2.2, "2f5238")
        f.line([(x + 6, y + 16), (x + 10, y + 27)], "f4f1ea", 2.4)
    elif kind == "beret":
        f.disc(x, y + 16, 10, 5, sh("d8343c", -0.2))
        f.disc(x - 1, y + 17, 9, 4.2, "d8343c")
    elif kind == "cap":
        f.disc(x, y + 14.5, 8.8, 5.4, "2a2c38")
        f.disc(x - 1, y + 15.5, 7, 4, "4a5068")
        f.box(x - 9, y + 11.6, 14, 2.4, "d8343c")
    elif kind == "scarf":
        f.disc(x, y + 14.5, 9, 6, "e8c04a")
        f.disc(x - 1, y + 15.5, 7.6, 4.6, "ffdc6a")
        f.disc(x + 8, y + 12, 3, 3, "e8c04a")
    elif kind == "wreath":  # coroa de flores com fitas
        for side in (-1, 1):
            for k, c in enumerate(("d8343c", GOLD, "2f8ad0")):
                f.line([(x + side * (7 + k), y + 13), (x + side * (9 + k * 2), y - 12)], c, 1.8)
        for k in range(6):
            a = math.pi * k / 5
            f.disc(x + 9 * math.cos(a), y + 12 + 6 * math.sin(a), 3, 3, ("e8485a", "f4f1ea", GOLD)[k % 3])
    elif kind == "flower":
        for dx, dy in ((0, 2.4), (2.4, 0), (0, -2.4), (-2.4, 0)):
            f.disc(x + 8 + dx, y + 15 + dy, 2.4, 2.4, "e8344a")
        f.disc(x + 8, y + 15, 1.4, 1.4, GOLD)
    elif kind == "flowers":  # chapéu de congado, coberto de flores e fitas
        f.disc(x, y + 15, 12, 3, WHITE)
        for k in range(7):
            f.disc(x - 9 + k * 3, y + 17 + 3 * math.sin(k * math.pi / 6), 2.6, 2.6, ("e8485a", "2f8ad0", GOLD)[k % 3])


def dancer(f, i, top="3f8ec8", tiers=("3f8ec8",) * 4, trim=(WHITE,) * 4, skin="light", hair="4a2e20", hat_kind="flower",
           blouse=None, long_hair=True, prop=None, short=False, turn=0.0, apron=None):
    """Dançarina de saia rodada; prop = o que leva na mão de cima."""
    tone, s = SKINS[skin], wave(i, turn)
    bob, x = abs(s) * 2, s * 2
    hem = 24 if short else 7
    for side in (-1, 1):
        foot = (side * 5 + s * (4 if short else 1), 4 + (max(0, side * s) * 7 if short else 0))
        leg(f, (x + side * 5, hem + 14), (side * 6 + s * 2, 15), foot, tone, "c8343c" if short else "8a5230", 7)
    skirt(f, x, 48 + bob, hem, 30 if short else 41, s, top, list(tiers), list(trim))
    if apron:
        f.poly([(x - 6, 47 + bob), (x + 6, 47 + bob), (x + 11 + s * 4, hem + 9), (x - 11 + s * 4, hem + 9)], apron)
        f.line([(x - 10 + s * 4, hem + 12), (x + 10 + s * 4, hem + 12)], sh(apron, -0.2), 1.4)
    torso(f, x, 48 + bob, top, 18, 22)
    y = 70 + bob
    sleeve = blouse or top
    if blouse:
        f.poly([(x - 9, y - 3), (x - 5, y), (x + 5, y), (x + 9, y - 3), (x + 6, y - 9), (x - 6, y - 9)], blouse)
    if long_hair:
        for side in (-1, 1):
            f.limb([(x + side * 7, y + 15), (x + side * 9 - s, y - 4)], hair, 5)
    up, down = (1, -1) if prop else ((-1, 1) if s >= 0 else (1, -1))
    hand = (x + up * 17, y + 20 + bob)
    arm(f, (x + up * 9, y - 4), (x + up * 18, y + 4), hand, tone, tone, 6)
    if prop == "umbrella":
        hand = (x + up * 24, y + 7 + bob)
    low = (x + down * 29, y - 20 + bob)
    if not short:
        f.poly([(x + down * 14, y - 30), low, (x + down * 32 - s * 6, 20)], tiers[1])
    arm(f, (x + down * 9, y - 4), (x + down * 20, y - 12), low, tone, tone, 6)
    for side in (-1, 1):
        f.disc(x + side * 11, y - 5, 5, 4, sleeve)
    head(f, x, y + 3, tone, hair)
    hat(f, x, y + 3, hat_kind)
    if prop == "umbrella":
        umbrella(f, hand[0], hand[1], i)
    elif prop == "mug":
        mug(f, hand[0], hand[1])


def umbrella(f, x, y, i, r=15):
    """Sombrinha de frevo aberta, girando."""
    f.line([(x, y - 4), (x, y + 14)], "d8dde4", 1.6)
    colors = ("e8382e", "f6c832", "2f8ad0", "3aa850")
    for k in range(6):
        a, b = math.pi * k / 6, math.pi * (k + 1) / 6
        f.poly([(x, y + 13), (x + r * math.cos(a), y + 11 + 12 * math.sin(a)),
                (x + r * math.cos((a + b) / 2), y + 11.6 + 12.4 * math.sin((a + b) / 2)),
                (x + r * math.cos(b), y + 11 + 12 * math.sin(b))], colors[(k + i) % 4])
    for k in range(4):
        f.disc(x - r + r * (k + 0.5) / 2, y + 11, r / 4, 1.8, colors[(k + i + 1) % 4])


def mug(f, x, y):
    f.box(x - 5, y - 3, 9, 11, "e8a830")
    f.box(x - 5, y - 3, 2.4, 11, "ffd070")
    f.disc(x - 0.5, y + 9, 5.6, 3, "fffaf0")
    f.line([(x + 5, y), (x + 8, y + 1), (x + 8, y + 5), (x + 5, y + 6)], "d8dde4", 1.6)


def guitar(f, i, shirt="f4f1ea", pants="3a4660", hat_kind="straw", skin="brown", vest=None, body="c8843c", neck="6e4426"):
    """Violeiro: a mão de baixo corre as cordas."""
    tone, s = SKINS[skin], wave(i)
    bob = abs(wave(i, 0.25)) * 1.6
    leg(f, (-6, 42), (-9, 23), (-10, 4), pants, "4a2e20", 11)
    leg(f, (6, 42), (9, 23), (10, 4 + max(0, s) * 4), pants, "4a2e20", 11)
    torso(f, 0, 41 + bob, shirt, 23, 31)
    y = 72 + bob
    if vest:
        for side in (-1, 1):
            f.poly([(side * 11, y - 3), (side * 4, y), (side * 5, y - 29), (side * 10, y - 29)],
                   vest if side < 0 else sh(vest, -0.25))
    f.box(-10, 41 + bob, 20, 3, "6a4020")
    f.poly([(-8, y), (-4, y), (9, y - 24), (5, y - 24)], "8a5230")
    head(f, 0, y + 3, tone)
    hat(f, 0, y + 3, hat_kind)
    cy = 53 + bob
    f.poly([(6, cy + 1), (8, cy + 6), (37, cy + 19), (38, cy + 15)], neck)
    f.poly([(36, cy + 14), (35, cy + 20), (43, cy + 23), (44, cy + 18)], sh(neck, -0.2))
    for cx, r in ((-9, 13), (4, 9.5)):
        f.disc(cx + 0.8, cy - 2 + (cx > 0) * 4, r, r * 0.92, sh(body, -0.3))
    for cx, r in ((-9, 11.8), (4, 8.4)):
        f.disc(cx, cy - 1.4 + (cx > 0) * 4, r, r * 0.9, body)
    f.disc(-13, cy + 4, 4, 2.6, sh(body, 0.25))
    f.disc(0, cy + 1, 3.6, 3.4, "2a1c18")
    f.line([(-15, cy - 5), (36, cy + 17)], "f4f1ea", 0.8)
    f.box(-17, cy - 7, 3, 6, "3a2418")
    hand = (-6 + s * 3, cy + 1 - s * 5)
    arm(f, (-11, y - 4), (-22, y - 15), hand, shirt, tone, 7)
    arm(f, (11, y - 4), (23, y - 14), (27 + wave(i, 0.4) * 2, cy + 12), shirt, tone, 7)


def drum_player(f, i, shirt="f4f1ea", pants="f4f1ea", hat_kind="straw", skin="brown", bands=("d8343c", WHITE, "d8343c"),
                shoe="8a5230", sash=None):
    """Tocador de caixa ou tambor pendurado na cintura."""
    tone, s = SKINS[skin], wave(i)
    bob, x = abs(wave(i, 0.25)) * 2, s * 1.5
    leg(f, (x - 6, 40), (-8 - s, 22), (-9, 5 + max(0, s) * 4), pants, shoe, 10)
    leg(f, (x + 6, 40), (8 - s, 22), (9, 5 + max(0, -s) * 4), pants, shoe, 10)
    torso(f, x, 40 + bob, shirt, 22, 31)
    y = 71 + bob
    f.poly([(x - 9, y), (x - 5, y), (x + 9, y - 28), (x + 5, y - 28)], sash or bands[0])
    if sash:
        f.poly([(x + 9, y), (x + 5, y), (x - 9, y - 28), (x - 5, y - 28)], bands[0])
    head(f, x, y + 3, tone)
    hat(f, x, y + 3, hat_kind)
    top, low = 50 + bob, 29 + bob
    for k, c in enumerate(bands):
        h = (top - low) / 3
        f.box(x - 17, top - (k + 1) * h, 34, h, c)
        f.box(x + 9, top - (k + 1) * h, 8, h, sh(c, -0.25))
        f.box(x - 15, top - (k + 1) * h, 3, h, sh(c, 0.25))
    for k in range(4):
        f.line([(x - 15 + k * 9, top), (x - 10 + k * 9, low)], "e8dcc0", 1)
        f.line([(x - 10 + k * 9, low), (x - 6 + k * 9, top)], "e8dcc0", 1)
    f.disc(x, low, 17, 2.6, "8a5230")
    f.disc(x, top, 18, 4.6, "8a5230")
    f.disc(x, top + 0.8, 16, 3.6, "fbf6e6")
    for side in (-1, 1):
        lift = max(0.0, side * s)
        hand = (x + side * 18, 58 + bob + lift * 12)
        tip = (x + side * 5, 53 + bob + lift * 24)
        f.line([hand, tip], "8a5a34", 2.4)
        arm(f, (x + side * 11, y - 4), (x + side * 20, y - 14 + lift * 6), hand, shirt, tone, 7)


def stepper(f, i, shirt="f4f1ea", pants="f4f1ea", hat_kind="straw", skin="brown", shoe="4a2e20", prop=None, vest=None,
            scarf=None, shorts=False, jump=1.0):
    """Dançarino que levanta uma perna de cada vez; prop na mão de cima."""
    tone, s = SKINS[skin], wave(i)
    bob, x = abs(s) * 3 * jump, s * 2.5
    lift = (max(0.0, -s) * jump, max(0.0, s) * jump)
    for n, side in enumerate((-1, 1)):
        hip, knee = (x + side * 6, 42), (x + side * (10 + lift[n] * 7), 25 + lift[n] * 9)
        foot = (side * (9 + lift[n] * 5), 5 + lift[n] * 13)
        if shorts:
            f.limb([knee, foot], tone, 7)
            f.limb([(foot[0], foot[1] + 9), foot], WHITE, 7)
            f.limb([hip, knee], pants, 11)
            f.poly([(foot[0] - 5, foot[1] - 4), (foot[0] - 4, foot[1] + 1), (foot[0] + 4, foot[1] + 1),
                    (foot[0] + 6, foot[1] - 4)], shoe)
        else:
            leg(f, hip, knee, foot, pants, shoe, 11)
    torso(f, x, 41 + bob, shirt, 22, 31)
    y = 72 + bob
    if vest:
        for side in (-1, 1):
            f.poly([(x + side * 11, y - 3), (x + side * 4, y), (x + side * 5, y - 29), (x + side * 10, y - 29)],
                   vest if side < 0 else sh(vest, -0.25))
    if shorts:
        for side in (-1, 1):
            f.line([(x + side * 6, y - 1), (x + side * 6, y - 29)], "6a4020", 2.4)
        f.line([(x - 6, y - 12), (x + 6, y - 12)], "6a4020", 2.4)
    f.box(x - 10, 41 + bob, 20, 3, "6a4020")
    hand = (x + 22 + s * 4, y + 17)
    if prop == "horn":
        hand = (x + 17, y + 2)
    elif prop == "umbrella":
        hand = (x + 25 + s * 3, y + 8)
    elif prop == "pandeiro":
        hand = (x + 20, y + 4 + s * 3)
    arm(f, (x - 11, y - 4), (x - 23, y - 12), (x - 13, y - 25) if prop != "clap" else (x + 12, y + 14), shirt, tone, 7)
    arm(f, (x + 11, y - 4), (x + 23, y - 4), hand, shirt, tone, 7)
    head(f, x, y + 3, tone)
    if scarf:
        f.poly([(x - 7, y + 1), (x + 7, y + 1), (x + 2, y - 11), (x - 3, y - 10)], scarf)
    hat(f, x, y + 3, hat_kind)
    if prop == "umbrella":
        umbrella(f, hand[0], hand[1], i)
    elif prop == "mug":
        mug(f, hand[0], hand[1])
    elif prop == "horn":  # berrante
        pts = [(x + 3, y + 5), (x + 14, y + 3), (x + 24, y + 7), (x + 31, y + 16), (x + 34, y + 26)]
        for k in range(4):
            f.line([pts[k], pts[k + 1]], ("d8c4a0", "b08850", "8a5a30", "5a3820")[k], 3 + k * 1.6)
        f.disc(pts[4][0], pts[4][1], 5.4, 3, "2a1c18")
        f.disc(*hand, 3, 3, tone)
    elif prop == "pandeiro":
        f.disc(hand[0] + 4, hand[1] + 4, 9, 9, "b8703a")
        f.disc(hand[0] + 3.4, hand[1] + 4.6, 7.2, 7.2, "fbf6e6")
        for k in range(6):
            a = math.tau * k / 6 + i
            f.disc(hand[0] + 4 + 8.4 * math.cos(a), hand[1] + 4 + 8.4 * math.sin(a), 1.5, 1.5, GOLD)


def ox(f, i, hide="1c1d26", cloth="a8283c", mark="star", fringe=("e8483c", GOLD, "3a8ad0", "4aac58")):
    """Boi de festa: armação coberta de couro bordado; os pés do miolo aparecem."""
    s = wave(i)
    bob, tilt = abs(wave(i, 0.25)) * 4, s * 4
    for side in (-1, 1):
        f.limb([(side * 9, 18), (side * 9 + s * 3, 5 + max(0, side * s) * 4)], SKINS["brown"], 6)
    low, top = 24 + bob, 58 + bob
    f.poly([(-26, low), (-28, top - 8), (-20, top), (30, top - 2), (38, top - 9), (37, low)], hide)
    f.line([(38, top - 9), (46, top - 18), (45 + s * 3, top - 32)], hide, 2.4)
    f.poly([(-20, top + 1), (30, top - 1), (36, low), (-24, low)], cloth)
    f.poly([(22, top - 1), (30, top - 1), (36, low), (27, low)], sh(cloth, -0.25))
    f.box(-24, low, 60, 3, GOLD)
    for k in range(20):
        f.box(-24 + k * 3, low - 13, 2.2, 13, fringe[k % len(fringe)])
    for k in range(9):
        f.disc(-17 + k * 6, top - 4, 1.4, 1.4, GOLD)
    for cx in (-14, 24):
        f.disc(cx, top - 16, 5, 5, fringe[1])
        f.disc(cx, top - 16, 2.4, 2.4, fringe[2])
    if mark == "star":
        pts = [(5 + (10 if k % 2 == 0 else 4.4) * math.sin(k * math.pi / 5), top - 17 + (10 if k % 2 == 0 else 4.4) * math.cos(k * math.pi / 5))
               for k in range(10)]
        f.poly(pts, "fff2b0")
    elif mark == "heart":
        for side in (-1, 1):
            f.disc(5 + side * 4.4, top - 14, 5.4, 5.4, "e8283c")
        f.poly([(-4.6, top - 16), (14.6, top - 16), (5, top - 27)], "e8283c")
    else:
        for k in range(8):
            a = math.tau * k / 8
            f.line([(5, top - 17), (5 + 10 * math.cos(a), top - 17 + 10 * math.sin(a))], "ffe9a0", 2)
        f.disc(5, top - 17, 3.4, 3.4, "2f6fb8")
    # Cabeça baixa, marcando o compasso, com chifres e fitas.
    hx, hy = -32, top - 3 + tilt
    f.poly([(-20, top), (-20, top - 22), (hx, hy - 12), (hx, hy + 6)], hide)
    f.poly([(hx + 6, hy + 8), (hx - 8, hy + 8), (hx - 12, hy - 14), (hx - 6, hy - 19), (hx + 2, hy - 18), (hx + 7, hy - 6)], hide)
    f.poly([(hx - 12, hy - 13), (hx - 6, hy - 19), (hx + 2, hy - 18), (hx - 1, hy - 11)], "d89a8a")
    f.disc(hx - 7, hy - 14, 1.2, 1.2, "3a1c1c")
    f.disc(hx - 4, hy, 2.6, 2.8, "ffffff")
    f.disc(hx - 4.6, hy, 1.4, 1.8, "1c1a22")
    for a, b, c in (((hx - 6, hy + 8), (hx - 14, hy + 13), (hx - 15, hy + 22)), ((hx + 5, hy + 8), (hx + 12, hy + 14), (hx + 11, hy + 23))):
        f.line([a, b, c], "efe6d0", 3.4)
    for k, c in enumerate(fringe):
        f.line([(hx + 1, hy + 9), (hx + 4 + k * 3, hy - 2 - k * 2 + s * 2)], c, 1.8)
    f.disc(hx, hy + 9, 3.4, 3, "e8485a")


def plumes(f, x, y, colors, reach, n=13, spread=1.25, s=0.0):
    """Leque de penas atrás da cabeça ou das costas."""
    for ring, c in enumerate(colors):
        r = reach * (1 - ring * 0.24)
        for k in range(n):
            a = math.pi / 2 + spread * (2 * k / (n - 1) - 1) + s * 0.05
            tip = (x + r * math.cos(a), y + r * math.sin(a))
            f.line([(x, y), tip], sh(c, -0.12 * (k % 2)), 4.4 * (1 - ring * 0.18))
            f.disc(*tip, 3, 3, sh(c, 0.15))


def feathered(f, i, colors=("2f8ad0", "f4f1ea", "e8382e"), skin="brown", bikini="e8382e", crown=GOLD, legs=True):
    """Dançarina ou caboclo com costeiro e cocar de penas."""
    tone, s = SKINS[skin], wave(i)
    bob, x = abs(s) * 2.4, s * 3
    plumes(f, x, 58 + bob, colors[:2], 46, 15, 1.75, s)
    for side in (-1, 1):
        up = max(0, side * s)
        knee = (side * 8 - s * 2, 24 + up * 6)
        foot = (side * 7, 5 + up * 8)
        f.limb([(x * 1.6 + side * 6, 41), knee, foot], tone, 9)
        f.poly([(foot[0] - 4, foot[1] - 4), (foot[0] - 4, foot[1] + 2), (foot[0] + 4, foot[1] + 2), (foot[0] + 6, foot[1] - 4)], crown)
        if legs:
            for k in range(5):
                f.line([(foot[0] - 4 + k * 2, foot[1] + 13), (foot[0] - 7 + k * 3.4, foot[1] + 5)], colors[k % len(colors)], 2.2)
    torso(f, x, 44 + bob, tone, 18, 26)
    y = 70 + bob
    for side in (-1, 1):
        f.disc(x + side * 4.4, y - 8, 4.4, 3.6, bikini)
        f.disc(x + side * 4.4 - 1, y - 7.4, 1.4, 1.2, crown)
    f.poly([(x * 1.3 - 9, 46 + bob), (x * 1.3 + 9, 46 + bob), (x * 1.3 + 3, 38 + bob), (x * 1.3 - 3, 38 + bob)], bikini)
    f.box(x * 1.3 - 9, 45 + bob, 18, 3, crown)
    for k in range(7):  # saiote de penas
        f.line([(x * 1.3 - 8 + k * 2.7, 45 + bob), (x * 1.3 - 12 + k * 4 - s * 3, 32 + bob)], colors[k % len(colors)], 2.4)
    for side in (-1, 1):
        lift = side * s
        elbow, hand = (x + side * 19, y - 5 + lift * 5), (x + side * 29, y + 5 + lift * 10)
        arm(f, (x + side * 9, y - 4), elbow, hand, tone, tone, 6)
        f.disc(*elbow, 4, 3, crown)
    f.line([(x - 6, y - 1), (x, y - 5), (x + 6, y - 1)], crown, 2.4)
    plumes(f, x, y + 13, colors[1:] + colors[:1], 24, 11, 1.35, s)
    for side in (-1, 1):
        f.limb([(x + side * 7, y + 14), (x + side * 9, y - 2)], "1c1418", 4)
    head(f, x, y + 3, tone, "1c1418")
    f.box(x - 9, y + 14, 18, 3.4, crown)
    f.disc(x, y + 16, 2.6, 3, bikini)


def spear_dancer(f, i):
    """Caboclo de lança do maracatu rural: cabeleira de fitas, gola bordada."""
    tone, s = SKINS["brown"], wave(i)
    bob, x = abs(s) * 2.4, s * 2
    for side in (-1, 1):
        leg(f, (x + side * 6, 32), (side * 9 - s, 20), (side * 9, 5 + max(0, side * s) * 7), "2f8ad0", WHITE, 9)
        f.box(side * 9 - 4, 9 + max(0, side * s) * 7, 8, 3, "ffffff")
    colors = ("e8382e", "f6c832", "2f8ad0", "3aa850", "e85aa0")
    # Lança enfeitada de fitas, na diagonal.
    a, b = (x - 36, 34 + s * 5), (x + 40, 84 - s * 5)
    n = 24
    y = 68 + bob
    # Gola larga, em anéis de lantejoula.
    for k, c in enumerate(("e8382e", "f6c832", "2f8ad0", "f4f1ea", "e85aa0", "3aa850")):
        r = 30 - k * 4.4
        f.poly([(x - r * 0.5, y), (x + r * 0.5, y), (x + r, y - 26 + k * 3.2), (x + r * 0.7, y - 38 + k * 5), (x - r * 0.7, y - 38 + k * 5),
                (x - r, y - 26 + k * 3.2)], c)
    for k in range(18):
        ang = math.pi * (0.08 + 0.84 * (k % 9) / 8)
        r = 24 if k < 9 else 15
        f.disc(x + r * math.cos(ang), y - 8 - r * 0.95 * math.sin(ang), 1.1, 1.1, "ffffff")
    for k in range(n):
        t0, t1 = k / n, (k + 1) / n
        f.line([(a[0] + (b[0] - a[0]) * t0, a[1] + (b[1] - a[1]) * t0), (a[0] + (b[0] - a[0]) * t1, a[1] + (b[1] - a[1]) * t1)], colors[k % 5], 5)
    f.poly([(b[0] - 1, b[1] + 3), (b[0] + 9, b[1] + 6), (b[0] + 2, b[1] - 3)], "d8dde4")
    for t in (0.3, 0.68):
        f.disc(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - 1, 4, 4, tone)
    for k in range(15):  # cabeleira
        u = k / 14 * 2 - 1
        f.line([(x + u * 9, y + 23), (x + u * 21 + s * 2, y + 12 - abs(u) * 9), (x + u * 23 - s, y - 4)], colors[k % 5], 3.6)
    f.disc(x, y + 21, 14, 8, "f6c832")
    for k in range(9):
        f.line([(x - 12 + k * 3, y + 15), (x - 9 + k * 2.2, y + 28)], colors[k % 5], 2.4)
    head(f, x, y + 1, tone)
    f.box(x - 8, y + 13, 16, 3, "e8382e")
    f.box(x - 7, y + 7, 6, 3.4, "1c1a22")
    f.box(x + 1, y + 7, 6, 3.4, "1c1a22")
    f.disc(x + 1, y + 1.4, 2, 2, "fff6e0")


def masked(f, i):
    """Mascarado das cavalhadas: cabeça de boi florida e roupa de cetim."""
    s = wave(i)
    bob, x = abs(s) * 4, s * 3
    lift = (max(0.0, -s), max(0.0, s))
    for n, side in enumerate((-1, 1)):
        leg(f, (x + side * 7, 42), (x + side * (11 + lift[n] * 5), 24 + lift[n] * 7), (side * (10 + lift[n] * 4), 5 + lift[n] * 11),
            "e8382e" if side < 0 else "f6c832", "2a2024", 13)
    torso(f, x, 40 + bob, "2f8ad0", 26, 32)
    y = 72 + bob
    f.poly([(x, y), (x + 9, y), (x + 13, y - 3), (x + 11, y - 32), (x, y - 32)], "e85aa0")
    for k in range(3):
        f.disc(x, y - 8 - k * 8, 2.4, 2.4, GOLD)
    for side in (-1, 1):
        arm(f, (x + side * 12, y - 4), (x + side * 24, y - 4 + side * s * 5), (x + side * 27, y + 12 + side * s * 8), "f6c832" if side < 0 else "3aa850", WHITE, 9)
    for k in range(8):
        a = math.tau * k / 8
        f.disc(x + 11 * math.cos(a), y + 1 + 4 * math.sin(a), 4, 3, ("e8382e", WHITE)[k % 2])
    f.poly([(x - 11, y + 22), (x + 11, y + 22), (x + 9, y + 8), (x + 6, y + 1), (x - 6, y + 1), (x - 9, y + 8)], "8a5230")
    f.poly([(x + 5, y + 22), (x + 11, y + 22), (x + 9, y + 8), (x + 6, y + 1), (x + 3, y + 1)], "6a3c22")
    f.disc(x, y + 4, 7, 4, "e8b89a")
    for side in (-1, 1):
        f.disc(x + side * 3, y + 4, 1.2, 1.4, "3a1c1c")
        f.disc(x + side * 5, y + 14, 2.6, 2.8, "ffffff")
        f.disc(x + side * 5, y + 14, 1.3, 1.6, "1c1a22")
        f.line([(x + side * 9, y + 21), (x + side * 19, y + 25), (x + side * 21, y + 36)], "efe6d0", 4)
        f.disc(x + side * 14, y + 17, 4.4, 2, "8a5230")
        for k, c in enumerate(("e8382e", "2f8ad0", "f6c832")):
            f.line([(x + side * 20, y + 33), (x + side * (22 + k * 2) - s * 3, y + 20 - k * 3)], c, 1.6)
    for k in range(7):
        f.disc(x - 11 + k * 3.7, y + 24 + 4 * math.sin(math.pi * k / 6), 3.6, 3.4, ("e8485a", "f6c832", "e85aa0", WHITE)[k % 4])


def skater(f, i):
    """Skatista: agacha, bate e o skate gira no ar."""
    tone = SKINS["brown"]
    air = max(0.0, wave(i)) * 20
    s = wave(i, 0.12)
    tilt = [0, 7, 9, 0, -2, 0][i]
    f.poly([(-19, 6 + air + tilt), (-23, 9 + air + tilt), (19, 9 + air - tilt), (23, 12 + air - tilt), (20, 6 + air - tilt), (-18, 4 + air + tilt)], "e8482e")
    for x0, d in ((-13, 0.6), (13, -0.6)):
        f.disc(x0, 3.5 + air + tilt * d, 3, 3, "f4f1ea")
    b = air * 0.9
    leg(f, (-4, 42 + b), (-17, 30 + b), (-12, 14 + air + tilt * 0.6), "3a4660", "f4f1ea", 11)
    leg(f, (5, 42 + b), (18, 29 + b), (13, 14 + air - tilt * 0.6), "3a4660", "f4f1ea", 11)
    torso(f, 0, 41 + b, "7a4ac0", 23, 28)
    y = 69 + b
    f.poly([(-5, y - 9), (4, y - 7), (1, y - 13), (6, y - 13), (-3, y - 23), (-1, y - 16), (-6, y - 16)], "ffe04a")
    for side in (-1, 1):
        arm(f, (side * 11, y - 4), (side * 24, y - 7 + side * s * 4), (side * 33, y + 4 + side * s * 7), "7a4ac0", tone, 8)
    head(f, 0, y + 3, tone)
    hat(f, 0, y + 3, "cap")


def boombox_dancer(f, i):
    """Dançarina de rua, com a caixa de som ao lado."""
    tone, s = SKINS["dark"], wave(i)
    pulse = abs(wave(i, 0.25))
    f.box(-46, 2, 28, 34, "2a2c38")
    f.box(-46, 2, 28, 34 * 0.06, "14151c")
    f.box(-44, 30, 24, 3, "e8482e")
    for cy, r in ((21, 6), (9.6, 7)):
        f.disc(-32, cy, r + 1, r + 1, "5a6078")
        f.disc(-32, cy, r - 1 + pulse, r - 1 + pulse, "14151c")
        f.disc(-32, cy, 2.4, 2.4, "8a94b0")
    x, b = 10 + s * 4, pulse * 2
    for side in (-1, 1):
        leg(f, (x + side * 6, 41), (10 + side * 13, 24), (10 + side * (14 - s * 2), 5 + max(0, side * s) * 5), "e8c04a", "f4f1ea", 12)
    torso(f, x, 42 + b, "e8485a", 20, 27)
    y = 69 + b
    f.box(x - 7, y - 16, 14, 4, "ffffff")
    arm(f, (x - 10, y - 4), (x - 21, y - 2 + s * 6), (x - 17, y + 15 - s * 5), "e8485a", tone, 7)
    arm(f, (x + 10, y - 4), (x + 22, y - 6 - s * 6), (x + 27, y + 8 + s * 9), "e8485a", tone, 7)
    f.disc(x, y + 15, 15, 13, "1c1418")
    head(f, x, y + 2, tone, "1c1418")
    f.box(x - 10, y + 12, 20, 3, "2fc0c8")


def log_drummer(f, i):
    """Tocador de carimbó, sentado no curimbó."""
    tone, s = SKINS["brown"], wave(i)
    bob = abs(s) * 1.5
    # Tronco escavado, deitado, com o couro virado para a esquerda.
    f.poly([(-30, 32), (36, 29), (36, 9), (-30, 5)], "8a5230")
    f.poly([(-30, 32), (36, 29), (36, 25), (-30, 27)], "b8784a")
    f.poly([(-30, 12), (36, 14), (36, 9), (-30, 5)], "5a3420")
    for k, c in enumerate(("e8382e", GOLD, WHITE)):
        f.line([(-18 + k * 5, 31.4), (-18 + k * 5, 6)], c, 3)
    f.disc(-30, 18.5, 6, 14, "5a3420")
    f.disc(-31, 18.5, 4.6, 12, "fbf0d8")
    for side, dx in ((-1, -4), (1, 13)):
        f.limb([(4, 36), (dx + 2, 30), (dx, 6)], WHITE, 10)
        f.poly([(dx - 5, 1), (dx - 4, 6), (dx + 4, 6), (dx + 6, 1)], tone)
    torso(f, 4, 34 + bob, "e8482e", 22, 30)
    for k in range(9):  # camisa florida
        f.disc(-3 + (k * 7) % 15, 38 + bob + k * 2.7, 1.8, 1.6, ("ffd84a", WHITE, "3aa850")[k % 3])
    y = 64 + bob
    for side in (-1, 1):
        hit = max(0.0, side * s)
        arm(f, (4 + side * 10, y - 4), (-6 + side * 11, y - 18 + hit * 6), (-26 + side * 3, 30 + hit * 15), "e8482e", tone, 7)
    head(f, 4, y + 3, tone)
    hat(f, 4, y + 3, "straw")


def german_accordion(f, i):
    accordion(f, i, "alpine", "3f6a48", "6a4a30", mustache=False)


def leather_accordion(f, i):
    accordion(f, i, "leather", "8a5230", "3a4660", mustache=False)


def fig(draw, **options):
    return lambda f, i: draw(f, i, **options)


FLORAL = ("e8382e", "f6c832", "e8382e", "3aa850")
PARTY.update({
    # Pernambuco
    "frevo_man": fig(stepper, shirt="f6c832", pants="2f8ad0", hat_kind="none", prop="umbrella", shoe=WHITE, jump=1.3),
    "frevo_woman": fig(dancer, top="e8382e", tiers=("f6c832", "2f8ad0", "3aa850", "e8382e"), short=True, prop="umbrella", skin="brown",
                       hair="1c1418"),
    "spear_dancer": spear_dancer,
    # Ceará
    "leather_accordion": leather_accordion,
    "forro_woman": fig(dancer, top="f2883c", tiers=("f2883c", "f6c832", "f2883c", "e8482e"), skin="brown", hair="2a1c18", turn=0.1),
    "forro_man": fig(stepper, shirt="4a90c8", pants="8a5a34", hat_kind="leather", vest="8a5230"),
    # Maranhão
    "ox_ma": fig(ox),
    "feathered_ma": fig(feathered, colors=("e8382e", "f6c832", "3aa850"), bikini="2f6fb8", skin="brown"),
    "drum_ma": fig(drum_player, shirt="d8343c", hat_kind="flowers", bands=("2f6fb8", GOLD, "2f6fb8")),
    # Tocantins
    "guitar_to": fig(guitar, shirt="e8c878", pants="6a4a30", hat_kind="straw", body="d89a3c"),
    "suca_woman": fig(dancer, top="f4f1ea", tiers=("e8b030", "f0c85a", "e8b030", "f0c85a"), trim=("a8641c",) * 4, skin="dark", hair="1c1418",
                      hat_kind="scarf", long_hair=False),
    "drum_to": fig(drum_player, shirt="3a7a5a", hat_kind="straw", skin="dark", bands=("b8783c", "d8a04c", "b8783c")),
    # Pará
    "log_drummer": log_drummer,
    "carimbo_woman": fig(dancer, top=WHITE, tiers=FLORAL, trim=(WHITE, "e8382e", WHITE, GOLD), skin="brown", hair="1c1418"),
    "carimbo_man": fig(stepper, shirt="3aa850", hat_kind="straw", shoe=SKINS["brown"], scarf="e8382e"),
    # Amazonas
    "ox_red": fig(ox, hide="f4f1ea", cloth="f8f4ec", mark="heart", fringe=("e8283c", "ffffff", "e8283c", "f6a0a8")),
    "ox_blue": fig(ox, hide="16171f", cloth="1f4fb0", mark="star", fringe=("2f7ae0", "ffffff", "2f7ae0", "a0c8f6")),
    "feathered_am": fig(feathered, colors=("2f7ae0", "f4f1ea", "e8283c"), bikini="3aa850"),
    # Mato Grosso
    "guitar_mt": fig(guitar, shirt="3f8ac8", pants=WHITE, hat_kind="straw", body="e0b878", neck="a87840"),
    "siriri_woman": fig(dancer, top="e85aa0", tiers=("e85aa0", "f6c832", "3aa850", "e85aa0"), skin="brown", hair="1c1418", turn=0.05),
    "siriri_man": fig(stepper, shirt="e85aa0", hat_kind="straw", scarf="f6c832", prop="clap"),
    # Mato Grosso do Sul
    "horn_blower": fig(stepper, shirt="4a7ab0", pants="6a5a44", hat_kind="straw", prop="horn", scarf="d8343c", jump=0.25),
    "polka_woman": fig(dancer, top=WHITE, tiers=("d8343c", WHITE, "2f6fb8", WHITE), trim=(WHITE, "2f6fb8", WHITE, "d8343c"), skin="light",
                       hair="2a1c18"),
    "guitar_ms": fig(guitar, shirt=WHITE, pants="4a4034", hat_kind="black", skin="light", vest="7a4a2c"),
    # Goiás
    "masked": masked,
    "catira_man": fig(stepper, shirt="d8485a", pants="3a4660", hat_kind="black", skin="light", scarf="f6c832", prop="clap", jump=1.1),
    "guitar_go": fig(guitar, shirt="e8c04a", pants="3a4660", hat_kind="black", skin="light", body="b8682c"),
    # Minas Gerais
    "congado_drum": fig(drum_player, shirt="f4f1ea", hat_kind="flowers", skin="dark", bands=("2f6fb8", WHITE, "2f6fb8"), sash="e85aa0"),
    "congado_woman": fig(dancer, top="6ab0e0", tiers=("6ab0e0", WHITE, "6ab0e0", WHITE), trim=(WHITE, "e85aa0", WHITE, "e85aa0"), skin="dark",
                         hair="1c1418", hat_kind="wreath", long_hair=False),
    "guitar_mg": fig(guitar, shirt="a8483c", pants="4a4034", hat_kind="straw", skin="light", vest="5a4030"),
    # Rio de Janeiro
    "samba_woman": fig(feathered, colors=("2f9ae0", "f4f1ea", "f6c832"), bikini="f6c832", skin="dark", legs=False),
    "malandro": fig(stepper, shirt=WHITE, pants=WHITE, hat_kind="panama", skin="dark", scarf="e8283c", prop="pandeiro", shoe="e8283c"),
    "drum_rj": fig(drum_player, shirt="2f7ad0", hat_kind="panama", skin="brown", bands=("d8dde4", "2f7ad0", "d8dde4"), shoe="2f7ad0"),
    # São Paulo
    "skater": skater,
    "boombox_dancer": boombox_dancer,
    "guitar_sp": fig(guitar, shirt="2a2c38", pants="4a5a80", hat_kind="cap", skin="light", body="d8343c", neck="2a1c18"),
    # Paraná
    "wreath_woman": fig(dancer, top="2a2c38", tiers=("d8343c", "e04a50", "d8343c", "2a2c38"), trim=(WHITE, GOLD, WHITE, "d8343c"), skin="light",
                        hair="c89a4a", hat_kind="wreath", blouse=WHITE, apron=WHITE),
    "kossak": fig(stepper, shirt=WHITE, pants="d8343c", hat_kind="none", skin="light", scarf=None, vest="2a2c38", jump=1.4, shoe="d8343c"),
    "guitar_pr": fig(guitar, shirt="4a8a6a", pants="4a4034", hat_kind="straw", skin="light", body="d8b070"),
    # Santa Catarina
    "german_accordion": german_accordion,
    "german_woman": fig(dancer, top="3a6a48", tiers=("3a6a48", "467a54", "3a6a48", "467a54"), trim=("3a6a48", WHITE, "3a6a48", "d8343c"),
                        skin="light", hair="e0b050", hat_kind="wreath", blouse=WHITE, apron=WHITE, prop="mug", long_hair=False),
    "german_man": fig(stepper, shirt=WHITE, pants="7a5230", hat_kind="alpine", skin="light", prop="mug", shorts=True),
})


def main():
    meta = {"frames": FRAMES, "columns": COLUMNS, "figures": {name: i for i, name in enumerate(PARTY)}, "sheets": {}}
    for sheet_name, scale in SCALES.items():
        probe = Figure(scale)
        rows = math.ceil(len(PARTY) / COLUMNS)
        sheet = Image.new("RGBA", (probe.w * FRAMES * COLUMNS, probe.h * rows))
        for n, draw in enumerate(PARTY.values()):
            left, top = n % COLUMNS * FRAMES * probe.w, n // COLUMNS * probe.h
            for i in range(FRAMES):
                f = Figure(scale)
                draw(f, i)
                sheet.paste(f.outlined(), (left + i * f.w, top))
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
