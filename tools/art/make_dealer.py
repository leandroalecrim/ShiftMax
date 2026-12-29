#!/usr/bin/env python3
"""Gera a arte do salão da concessionária (Showroom): os carros estacionados
junto à vitrine e o vendedor.

Os carros saem dos mesmos modelos 3D de make_cars.py, com a dianteira de
make_showroom.py, já no tamanho em que aparecem (sem reduzir na tela).

Saídas:
  game/assets/sprites/dealer_cars.png    uma linha por modelo; duas colunas:
                                         de frente para a direita e para a
                                         esquerda
  game/assets/sprites/dealer_seller.png  vendedor: calado, falando e falando
                                         com o braço estendido para o carro

Uso: python3 tools/art/make_dealer.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_spin as spin  # noqa: E402
import make_cars as mc  # noqa: E402
import make_showroom as show  # noqa: E402

FRAME = (100, 44)
ANCHOR = (50, 31)  # centro do carro no chão
PPM = 18.0  # pixels por metro
YAWS = (138, 222)

SELLER = (34, 50)
INK = "#0a0b0e"
SKIN, SKIN_LO = "#b9794f", "#925a38"
HAIR = "#241712"
SUIT, SUIT_HI, SUIT_LO = "#2b4a8c", "#3d63b0", "#1d3365"
SHIRT, TIE = "#eef3f7", "#ffc726"
SHOE = "#16181e"


def cars():
    fw, fh = FRAME
    mc.FW, mc.FH, mc.ANCHOR, mc.BASE_WIDTH = fw, fh, ANCHOR, PPM * 2
    mc.PITCH, mc.CAM_DIST = math.radians(9), 13.0
    sheet = np.zeros((fh * len(mc.MODELS), fw * len(YAWS), 4), np.uint8)
    for row, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh = build(0.0)[0]
        show.add_front(mesh, name)
        mc.lower_body(mesh)
        spin.center_mesh(mesh)
        for col, yaw in enumerate(YAWS):
            sheet[row * fh : (row + 1) * fh, col * fw : (col + 1) * fw] = mc.render(mesh, yaw)
    return Image.fromarray(sheet, "RGBA")


def seller(talking, pointing):
    """De frente, virado para o carro, que fica à esquerda."""
    img = Image.new("RGBA", SELLER, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def r(x, y, w, h, color):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=color)

    # Pernas e sapatos.
    r(14, 32, 5, 14, SUIT_LO)
    r(20, 32, 5, 14, SUIT_LO)
    r(14, 32, 2, 14, SUIT)
    r(20, 32, 2, 14, SUIT)
    r(12, 46, 7, 2, SHOE)
    r(20, 46, 7, 2, SHOE)
    # Paletó, camisa e gravata.
    r(12, 16, 15, 17, SUIT)
    r(12, 16, 2, 17, SUIT_HI)
    r(25, 17, 2, 16, SUIT_LO)
    r(17, 15, 5, 7, SHIRT)
    r(18, 22, 3, 2, SHIRT)
    r(19, 16, 1, 7, TIE)
    r(19, 26, 1, 1, SUIT_LO)
    r(19, 29, 1, 1, SUIT_LO)
    # Prancheta debaixo do braço direito da tela.
    r(26, 18, 4, 10, SUIT)
    r(29, 19, 1, 9, SUIT_LO)
    r(24, 23, 7, 8, "#d9c39a")
    r(25, 25, 5, 1, "#8a7a58")
    r(25, 27, 4, 1, "#8a7a58")
    r(26, 28, 3, 2, SKIN)
    if pointing:
        r(5, 18, 8, 4, SUIT)
        r(5, 18, 8, 1, SUIT_HI)
        r(4, 18, 1, 4, SHIRT)
        r(1, 18, 3, 3, SKIN)
        r(1, 17, 1, 1, SKIN)
    else:
        r(9, 17, 4, 12, SUIT)
        r(9, 17, 1, 12, SUIT_HI)
        r(9, 29, 4, 1, SHIRT)
        r(9, 30, 3, 3, SKIN)
    # Pescoço, cabeça e cabelo.
    r(17, 13, 5, 3, SKIN_LO)
    r(14, 4, 11, 10, SKIN)
    r(24, 5, 1, 8, SKIN_LO)
    r(15, 13, 9, 1, SKIN_LO)
    r(14, 2, 11, 3, HAIR)
    r(23, 3, 3, 5, HAIR)
    r(15, 1, 8, 1, HAIR)
    r(16, 7, 1, 2, INK)
    r(20, 7, 1, 2, INK)
    r(17, 9, 1, 1, SKIN_LO)
    if talking:
        r(16, 11, 5, 2, "#5a1c1c")
        r(16, 11, 5, 1, SHIRT)
    else:
        r(16, 11, 5, 1, "#7a3a2a")
    # Contorno de um pixel em volta de tudo.
    alpha = np.array(img)[:, :, 3] > 0
    grown = alpha.copy()
    grown[1:] |= alpha[:-1]
    grown[:-1] |= alpha[1:]
    grown[:, 1:] |= alpha[:, :-1]
    grown[:, :-1] |= alpha[:, 1:]
    out = np.array(img)
    out[grown & ~alpha] = (10, 11, 14, 255)
    return Image.fromarray(out, "RGBA")


def main():
    cars().save(show.OUT / "dealer_cars.png", optimize=True)
    poses = [seller(False, False), seller(True, False), seller(True, True)]
    sheet = Image.new("RGBA", (SELLER[0] * len(poses), SELLER[1]))
    for i, pose in enumerate(poses):
        sheet.paste(pose, (i * SELLER[0], 0))
    sheet.save(show.OUT / "dealer_seller.png", optimize=True)


if __name__ == "__main__":
    main()
