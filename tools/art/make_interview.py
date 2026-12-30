#!/usr/bin/env python3
"""Gera a arte das entrevistas dos rivais (InterviewCutscene): o piloto da
cintura para cima, de capacete aberto, e a mão do repórter com o microfone.

O macacão e o capacete usam as cores-marcador de make_cars.py, que o jogo pinta
na cor do carro de cada piloto.

Saídas:
  game/assets/sprites/interview_heads.png   linha = tom de pele; colunas = cada
                                            humor (HUMORES) em quatro quadros:
                                            calado, piscando, fala 1 e fala 2
  game/assets/sprites/interview_bodies.png  braços soltos, polegar para cima,
                                            braços cruzados e dedo em riste
  game/assets/sprites/interview_mic.png     mão com o microfone

Uso: python3 tools/art/make_interview.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
HEAD = (52, 56)
BODY = (116, 88)
MIC = (40, 64)
HUMORES = ("friendly_won", "friendly_lost", "hostile_won", "hostile_lost")
# Pele: luz, base, sombra.
SKINS = [
    ("#f6cda6", "#e8b28a", "#c08560"),
    ("#d69c70", "#b97a52", "#8f5838"),
    ("#ab7048", "#8e5a3c", "#6a3f28"),
    ("#8a5a40", "#6b4230", "#4c2c20"),
]
B = [c + (255,) for c in mc.B]
INK = (10, 11, 14, 255)
WHITE, SHADE = "#f0f0ec", "#b9bcc6"
PAD = "#23252e"
GLOVE, GLOVE_HI, GLOVE_LO = "#343844", "#525868", "#1f222b"


def outlined(img):
    """Contorno de um pixel em volta de tudo, menos na borda de baixo."""
    out = np.array(img)
    alpha = out[:, :, 3] > 0
    grown = alpha.copy()
    grown[1:] |= alpha[:-1]
    grown[:-1] |= alpha[1:]
    grown[:, 1:] |= alpha[:, :-1]
    grown[:, :-1] |= alpha[:, 1:]
    out[grown & ~alpha] = INK
    return Image.fromarray(out, "RGBA")


def canvas(size):
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def head(skin, humor, frame):
    img, d = canvas(HEAD)
    hi, base, lo = skin
    # Casco: elipse em faixas de luz e as laterais que descem até o queixo.
    d.ellipse([4, 2, 47, 46], fill=B[3])
    d.ellipse([4, 2, 44, 43], fill=B[2])
    d.ellipse([7, 3, 37, 30], fill=B[1])
    d.ellipse([12, 5, 25, 13], fill=B[0])
    d.rounded_rectangle([4, 24, 12, 48], 3, fill=B[2])
    d.rounded_rectangle([39, 24, 47, 48], 3, fill=B[3])
    # Listra branca no alto e aba.
    d.rectangle([23, 2, 28, 15], fill=WHITE)
    d.rectangle([28, 3, 28, 15], fill=SHADE)
    # Rosto, com a forração em volta.
    d.rounded_rectangle([10, 18, 41, 52], 8, fill=PAD)
    d.rounded_rectangle([12, 20, 39, 51], 7, fill=base)
    d.rectangle([13, 24, 15, 44], fill=hi)
    d.rectangle([37, 24, 39, 45], fill=lo)
    d.rectangle([17, 50, 34, 51], fill=lo)
    d.rectangle([14, 20, 37, 21], fill=lo)  # Sombra da aba.
    d.rounded_rectangle([7, 15, 44, 19], 2, fill=B[3])
    d.rectangle([9, 15, 42, 16], fill=B[2])
    # Tira do queixo e fivela.
    d.line([(11, 44), (17, 53)], fill=PAD, width=2)
    d.line([(40, 44), (34, 53)], fill=PAD, width=2)
    d.rectangle([17, 52, 34, 54], fill=PAD)
    d.rectangle([31, 51, 34, 54], fill=SHADE)
    hostile = humor.startswith("hostile")
    won = humor.endswith("won")
    # Olhos.
    for x in (16, 29):
        if frame == 1:
            d.rectangle([x, 31, x + 6, 31], fill=INK)
            continue
        top = 30 if hostile else 28
        d.rectangle([x, top, x + 6, 33], fill=WHITE)
        d.rectangle([x, top - 1, x + 6, top - 1], fill=INK)
        d.rectangle([x + 2, top, x + 4, 33], fill="#3a2416")
        d.rectangle([x + 3, top + 1, x + 4, 32], fill=INK)
        d.point((x + 2, top), fill=WHITE)
    # Sobrancelhas: em V para o hostil, erguidas para o amigável.
    brow = "#241812"
    if hostile:
        for k in range(8):
            drop = k // 2
            d.rectangle([15 + k, 25 + drop, 15 + k, 27 + drop], fill=brow)
            d.rectangle([36 - k, 25 + drop, 36 - k, 27 + drop], fill=brow)
        d.rectangle([25, 27, 26, 28], fill=lo)
    else:
        # Quem perdeu ergue só as pontas de dentro.
        for k in range(8):
            rise = min(k, 7 - k, 2) if won else k // 3
            d.rectangle([15 + k, 25 - rise, 15 + k, 26 - rise], fill=brow)
            d.rectangle([36 - k, 25 - rise, 36 - k, 26 - rise], fill=brow)
    # Nariz.
    d.rectangle([25, 32, 26, 37], fill=hi)
    d.rectangle([27, 33, 27, 38], fill=lo)
    d.rectangle([23, 38, 28, 38], fill=lo)
    # Boca.
    mouth, teeth = "#5a1c1c", "#f4f1ea"
    lip = "#7a3a2a" if skin is not SKINS[3] else "#2e1712"
    if frame == 2:
        d.rounded_rectangle([20, 41, 31, 47], 2, fill=mouth)
        d.rectangle([21, 41, 30, 42], fill=teeth)
        if hostile:
            d.rectangle([21, 46, 30, 47], fill=teeth)
        else:
            d.rectangle([23, 46, 28, 47], fill="#b4545a")
    elif frame == 3:
        d.rounded_rectangle([22, 42, 29, 45], 1, fill=mouth)
        d.rectangle([23, 42, 28, 42], fill=teeth)
    elif humor == "friendly_won":
        d.rectangle([19, 42, 32, 43], fill=teeth)
        d.rectangle([21, 44, 30, 45], fill=teeth)
        d.line([(18, 41), (33, 41)], fill=lip)
        d.line([(19, 44), (21, 46), (30, 46), (32, 44)], fill=lip)
    elif humor == "friendly_lost":
        d.line([(19, 42), (22, 44), (29, 44), (32, 42)], fill=lip, width=1)
        d.line([(22, 45), (29, 45)], fill=lo)
    elif humor == "hostile_won":  # Sorriso de lado.
        d.line([(20, 45), (28, 44), (32, 41)], fill=lip, width=1)
        d.line([(29, 45), (32, 42)], fill=teeth)
        d.line([(33, 39), (34, 42)], fill=lo)
    else:
        d.line([(19, 45), (22, 43), (29, 43), (32, 45)], fill=lip, width=1)
        d.line([(22, 46), (29, 46)], fill=lo)
    return outlined(img)


def limb(d, a, b, width, colors):
    """Braço de a até b, com luz de um lado e sombra do outro."""
    a, b = np.array(a, float), np.array(b, float)
    side = np.array([-(b - a)[1], (b - a)[0]])
    side /= np.linalg.norm(side)
    if side[0] + side[1] > 0:
        side = -side
    r = width / 2
    for color, off, w in ((colors[2], 0, r), (colors[1], 1.5, r - 1.5), (colors[0], r - 3.5, 1.6)):
        for t in np.linspace(0, 1, 40):
            x, y = a + (b - a) * t + side * off
            d.ellipse([x - w, y - w, x + w, y + w], fill=color)


def fist(d, x, y):
    d.rounded_rectangle([x - 7, y - 6, x + 7, y + 7], 3, fill=GLOVE)
    d.rectangle([x - 5, y - 6, x + 4, y - 5], fill=GLOVE_HI)
    for k in range(3):
        d.line([(x - 3 + k * 4, y - 2), (x - 3 + k * 4, y + 5)], fill=GLOVE_LO)


SLEEVE = (B[1], B[2], B[3])


def body(pose):
    img, d = canvas(BODY)
    w, h = BODY
    cx = w // 2
    right_out = pose in ("thumb", "point")
    # Braço da esquerda da tela, atrás do tronco.
    if pose != "crossed":
        limb(d, (cx - 32, 24), (cx - 37, 58), 17, SLEEVE)
        limb(d, (cx - 37, 58), (cx - 34, h + 6), 15, SLEEVE)
    if not right_out and pose != "crossed":
        limb(d, (cx + 32, 24), (cx + 37, 58), 17, SLEEVE)
        limb(d, (cx + 37, 58), (cx + 34, h + 6), 15, SLEEVE)
    # Pescoço com balaclava.
    d.rectangle([cx - 9, 0, cx + 9, 14], fill=PAD)
    # Tronco.
    trunk = [(cx - 12, 9), (cx - 34, 16), (cx - 38, 26), (cx - 29, h), (cx + 29, h), (cx + 38, 26), (cx + 34, 16), (cx + 12, 9)]
    d.polygon(trunk, fill=B[2])
    d.polygon([(cx - 12, 9), (cx - 34, 16), (cx - 38, 26), (cx - 29, h), (cx - 23, h), (cx - 28, 24)], fill=B[1])
    d.polygon([(cx + 14, 10), (cx + 34, 16), (cx + 38, 26), (cx + 29, h), (cx + 20, h), (cx + 25, 26)], fill=B[3])
    # Gola, zíper e ombreiras brancas.
    d.polygon([(cx - 13, 8), (cx - 8, 6), (cx, 17), (cx + 8, 6), (cx + 13, 8), (cx + 3, 22), (cx - 3, 22)], fill=B[3])
    d.line([(cx, 20), (cx, h)], fill=B[4])
    d.line([(cx + 1, 20), (cx + 1, h)], fill=SHADE)
    for s in (-1, 1):
        xs = sorted((cx + s * 19, cx + s * 31))
        d.polygon([(xs[0], 13 if s < 0 else 11), (xs[1], 11 if s < 0 else 13), (xs[1], 17), (xs[0], 17)], fill=WHITE if s < 0 else SHADE)
    # Faixa do peito e emblema.
    d.rectangle([cx - 33, 40, cx + 33, 47], fill=WHITE)
    d.rectangle([cx + 20, 40, cx + 33, 47], fill=SHADE)
    d.rectangle([cx - 33, 49, cx + 32, 50], fill=PAD)
    d.rounded_rectangle([cx - 24, 25, cx - 11, 35], 2, fill=PAD)
    d.rectangle([cx - 22, 27, cx - 13, 30], fill="#ffc726")
    d.rectangle([cx - 22, 32, cx - 16, 33], fill=WHITE)
    if pose == "thumb":
        limb(d, (cx + 32, 25), (cx + 38, 56), 17, SLEEVE)
        limb(d, (cx + 38, 58), (cx + 28, 36), 14, SLEEVE)
        d.rounded_rectangle([cx + 20, 27, cx + 34, 31], 1, fill=WHITE)
        d.rounded_rectangle([cx + 19, 5, cx + 25, 20], 3, fill=GLOVE)
        d.rectangle([cx + 21, 6, cx + 22, 17], fill=GLOVE_HI)
        d.rounded_rectangle([cx + 19, 14, cx + 35, 28], 3, fill=GLOVE)
        for k in range(3):
            d.line([(cx + 25, 18 + k * 3), (cx + 34, 18 + k * 3)], fill=GLOVE_LO)
        d.rectangle([cx + 20, 15, cx + 22, 25], fill=GLOVE_HI)
    elif pose == "point":  # Dedo para a câmera, encurtado.
        limb(d, (cx + 32, 25), (cx + 40, 50), 17, SLEEVE)
        limb(d, (cx + 40, 52), (cx + 28, 40), 16, SLEEVE)
        d.ellipse([cx + 15, 27, cx + 33, 45], fill=WHITE)
        d.rounded_rectangle([cx + 13, 26, cx + 30, 43], 5, fill=GLOVE)
        d.rectangle([cx + 16, 27, cx + 26, 28], fill=GLOVE_HI)
        for k in range(3):
            d.line([(cx + 24, 32 + k * 3), (cx + 29, 32 + k * 3)], fill=GLOVE_LO)
        d.ellipse([cx + 12, 28, cx + 22, 38], fill=GLOVE_LO)
        d.ellipse([cx + 13, 29, cx + 21, 37], fill=GLOVE_HI)
        d.ellipse([cx + 15, 31, cx + 19, 35], fill=GLOVE)
    elif pose == "crossed":
        limb(d, (cx - 32, 25), (cx - 38, 54), 17, SLEEVE)
        limb(d, (cx + 32, 25), (cx + 38, 54), 17, SLEEVE)
        edge = Image.new("RGBA", BODY, (0, 0, 0, 0))
        e = ImageDraw.Draw(edge)
        limb(e, (cx + 38, 59), (cx - 20, 66), 15, SLEEVE)
        fist(e, cx - 27, 64)
        img.alpha_composite(outlined(edge))
        edge = Image.new("RGBA", BODY, (0, 0, 0, 0))
        e = ImageDraw.Draw(edge)
        limb(e, (cx - 38, 59), (cx + 20, 56), 15, SLEEVE)
        e.rounded_rectangle([cx + 17, 48, cx + 21, 64], 1, fill=WHITE)
        fist(e, cx + 28, 56)
        img.alpha_composite(outlined(edge))
    return outlined(img)


def mic():
    """Microfone inclinado para a esquerda, com a mão embaixo à direita."""
    img, d = canvas(MIC)
    limb(d, (30, 44), (38, 70), 14, ("#5f6f8a", "#45536c", "#303b50"))
    d.line([(11, 14), (26, 42)], fill="#3c404c", width=5)
    d.line([(10, 15), (24, 41)], fill="#6a7080", width=1)
    # Cubo da emissora, sem marca.
    d.polygon([(8, 17), (17, 13), (22, 22), (13, 27)], fill="#ffc726")
    d.polygon([(8, 17), (17, 13), (18, 15), (9, 19)], fill="#ffe48a")
    d.ellipse([1, 1, 16, 17], fill="#2b2e38")
    d.ellipse([2, 2, 12, 12], fill="#444957")
    d.ellipse([4, 3, 8, 7], fill="#6a7080")
    d.rounded_rectangle([18, 32, 32, 46], 4, fill="#b97a52")
    d.rectangle([19, 33, 22, 44], fill="#d69c70")
    for k in range(3):
        d.line([(19, 36 + k * 3), (28, 36 + k * 3)], fill="#8f5838")
    return outlined(img)


def main():
    heads = Image.new("RGBA", (HEAD[0] * len(HUMORES) * 4, HEAD[1] * len(SKINS)))
    for row, skin in enumerate(SKINS):
        for m, humor in enumerate(HUMORES):
            for f in range(4):
                heads.paste(head(skin, humor, f), ((m * 4 + f) * HEAD[0], row * HEAD[1]))
    heads.save(OUT / "interview_heads.png", optimize=True)
    poses = ("rest", "thumb", "crossed", "point")
    bodies = Image.new("RGBA", (BODY[0] * len(poses), BODY[1]))
    for i, pose in enumerate(poses):
        bodies.paste(body(pose), (i * BODY[0], 0))
    bodies.save(OUT / "interview_bodies.png", optimize=True)
    mic().save(OUT / "interview_mic.png", optimize=True)


if __name__ == "__main__":
    main()
