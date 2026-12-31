#!/usr/bin/env python3
"""Gera os carros de lado da abertura (IntroCutscene) e do fim de campanha, a
partir dos mesmos modelos 3D dos carros (make_cars.py) e com as cores-marcador,
que o jogo pinta.

Saída, em game/assets/sprites:
  intro_cars.png   os carros de lado, pequenos: um modelo por linha, uma fase
                   de roda por coluna (CAR_W x CAR_H)

Uso: python3 tools/art/make_intro.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_sides as sides  # noqa: E402
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
CAR_W, CAR_H, CAR_PPM = 180, 58, 30.0
CAR_ANCHOR = (129, 51)  # eixo traseiro no chão


def setup(w, h, anchor, ppm, pitch, dist, model):
    mc.FW, mc.FH = w, h
    mc.ANCHOR = anchor
    mc.BASE_WIDTH = ppm * 2.0
    mc.PITCH = math.radians(pitch)
    mc.CAM_DIST = dist
    mc._bias = mc.SHADE_BIAS.get(model, 0.0)


def small_cars():
    sheet = np.zeros((CAR_H * len(mc.MODELS), CAR_W * mc.WHEEL_PHASES, 4), np.uint8)
    for row, (name, build) in enumerate(mc.MODELS):
        setup(CAR_W, CAR_H, CAR_ANCHOR, CAR_PPM, 5, 14.0, name)
        for ph in range(mc.WHEEL_PHASES):
            mesh = build(ph / mc.WHEEL_PHASES)[0]
            mc.lower_body(mesh)
            y, x = row * CAR_H, ph * CAR_W
            sheet[y : y + CAR_H, x : x + CAR_W] = sides.render_side(mesh)
    return sheet


def main():
    sheet = small_cars()
    Image.fromarray(sheet, "RGBA").save(OUT / "intro_cars.png", optimize=True)
    print(f"intro_cars: {sheet.shape[1]}x{sheet.shape[0]}")


if __name__ == "__main__":
    main()
