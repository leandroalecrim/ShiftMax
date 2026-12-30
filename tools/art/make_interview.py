#!/usr/bin/env python3
"""Gera a arte das entrevistas dos rivais (InterviewCutscene): o piloto da
pescoço à cintura e a mão do repórter com o microfone. As cabeças são os avatares
de make_avatars.py.

O macacão usa as cores-marcador de make_cars.py, que o jogo pinta na cor do carro
de cada piloto.

Saídas:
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
BODY = (116, 88)
MIC = (40, 64)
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
    poses = ("rest", "thumb", "crossed", "point")
    bodies = Image.new("RGBA", (BODY[0] * len(poses), BODY[1]))
    for i, pose in enumerate(poses):
        bodies.paste(body(pose), (i * BODY[0], 0))
    bodies.save(OUT / "interview_bodies.png", optimize=True)
    mic().save(OUT / "interview_mic.png", optimize=True)


if __name__ == "__main__":
    main()
