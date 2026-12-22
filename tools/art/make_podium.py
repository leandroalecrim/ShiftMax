#!/usr/bin/env python3
"""Gera a arte do pódio da região (PodiumCutscene), com as cores-marcador que
o jogo pinta na cor de cada carro.

Saídas:
  game/assets/sprites/podium_cars.png    linha = modelo, coluna = ângulo (0 =
                                         de trás, girando de 15 em 15 graus)
  game/assets/sprites/podium_driver.png  piloto de macacão: uma pose por coluna
                                         (parado, comemora 1 e 2, espumante 1
                                         e 2)
  game/data/podium.json                  quadros, âncoras e faróis por ângulo

Os carros saem dos mesmos modelos 3D de make_cars.py, menores, e com faróis e
grade na dianteira (que a folha da pista nunca mostra).

Uso: python3 tools/art/make_podium.py
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_spin as spin  # noqa: E402
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
META = mc.ROOT / "data/podium.json"
CAR_W, CAR_H, PPM = 160, 64, 30.0
ANCHOR = (80, 44)  # centro do carro no chão
STEPS = 24
DW, DH = 26, 34  # piloto
POSES = 5

mc.FIXED.update({"lamp": (176, 190, 210), "lamp_hi": (240, 246, 252), "grille": (18, 18, 24)})

# Dianteira de cada modelo: bico (z), farol (x0, x1, y0, y1) e grade
# (meia largura, y0, y1).
FRONTS = {
    "sport": (3.55, (0.34, 0.74, 0.37, 0.5), (0.5, 0.22, 0.34)),
    "gt": (3.6, (0.36, 0.76, 0.34, 0.43), (0.46, 0.21, 0.32)),
    "muscle": (3.8, (0.5, 0.86, 0.52, 0.7), (0.44, 0.48, 0.7)),
    "wedge": (3.35, (0.4, 0.74, 0.22, 0.31), (0.34, 0.15, 0.22)),
}


def add_front(mesh, name):
    zf, (x0, x1, y0, y1), (gw, g0, g1) = FRONTS[name]
    z = zf + 0.012
    for side in (-1, 1):
        def quad(a, b, c, d, dz, mat, side=side):
            mesh.poly([(side * a, c, z + dz), (side * b, c, z + dz), (side * b, d, z + dz), (side * a, d, z + dz)], mat)

        quad(x0 - 0.04, x1 + 0.03, y0 - 0.03, y1 + 0.03, 0, "grille")
        quad(x0, x1, y0, y1, 0.006, "lamp")
        quad(x0 + 0.05, x1 - 0.05, (y0 + y1) / 2, y1, 0.012, "lamp_hi")
    mesh.poly([(-gw, g0, z), (gw, g0, z), (gw * 0.9, g1, z), (-gw * 0.9, g1, z)], "grille")


def project(p, yaw):
    """Mesmo caminho de mc.render: ponto do modelo para pixel do quadro."""
    th = math.radians(yaw)
    x, y, z = p
    x2 = x * math.cos(th) + z * math.sin(th)
    z2 = -x * math.sin(th) + z * math.cos(th)
    up = y * math.cos(mc.PITCH) + z2 * math.sin(mc.PITCH)
    d = z2 * math.cos(mc.PITCH) - y * math.sin(mc.PITCH)
    k = mc.CAM_DIST / (mc.CAM_DIST + d)
    return [round(x2 * PPM * k, 1), round(-up * PPM * k, 1)]


def cars():
    mc.FW, mc.FH, mc.ANCHOR, mc.BASE_WIDTH = CAR_W, CAR_H, ANCHOR, PPM * 2
    mc.PITCH, mc.CAM_DIST = math.radians(8), 14.0
    sheet = np.zeros((CAR_H * len(mc.MODELS), CAR_W * STEPS, 4), np.uint8)
    lamps = {}
    for row, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh = build(0.0)[0]
        add_front(mesh, name)
        mc.lower_body(mesh)
        zc = spin.center_mesh(mesh)
        zf, (x0, x1, y0, y1), _ = FRONTS[name]
        xl, y = mc.body_point((x0 + x1) / 2, (y0 + y1) / 2)
        lamps[name] = []
        for col in range(STEPS):
            yaw = 360.0 * col / STEPS
            sheet[row * CAR_H : (row + 1) * CAR_H, col * CAR_W : (col + 1) * CAR_W] = mc.render(mesh, yaw)
            # Faróis só quando a dianteira aparece.
            front = 120 <= yaw <= 240
            lamps[name].append([project((s * xl, y, zf - zc), yaw) for s in (-1, 1)] if front else [])
    return sheet, lamps


def driver(pose):
    """Piloto de frente: macacão na cor do carro, capacete na mão ou no pé."""
    img = Image.new("RGBA", (DW, DH))
    d = ImageDraw.Draw(img)
    b = [c + (255,) for c in mc.B]
    skin, skin_lo, hair = (232, 178, 138, 255), (190, 132, 98, 255), (58, 38, 30, 255)
    white, dark = (240, 240, 236, 255), (30, 30, 40, 255)
    glass, foil = (46, 110, 66, 255), (255, 208, 70, 255)

    def r(x, y, w, h, c):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=c)

    cx = DW // 2
    hop = 1 if pose in (2, 4) else 0
    y = 9 - hop
    # Pernas e botas.
    for x, c in ((cx - 4, b[1]), (cx + 1, b[3])):
        r(x, y + 14, 3, 8 + hop, c)
        r(x - (x < cx), DH - 3, 4, 2, dark)
    # Tronco com faixa branca e gola.
    r(cx - 4, y + 5, 8, 10, b[2])
    r(cx - 4, y + 5, 2, 10, b[1])
    r(cx + 3, y + 5, 1, 10, b[3])
    r(cx - 4, y + 9, 8, 2, white)
    r(cx - 1, y + 5, 2, 4, white)
    r(cx - 4, y + 14, 8, 1, dark)
    # Cabeça e boné.
    r(cx - 3, y - 2, 6, 7, skin)
    r(cx + 2, y - 2, 1, 7, skin_lo)
    r(cx - 3, y - 4, 6, 3, b[2])
    r(cx - 3, y - 4, 3, 1, b[0])
    r(cx - 4, y - 2, 8, 1, b[3])
    r(cx - 2, y, 1, 1, dark)
    r(cx + 1, y, 1, 1, dark)
    r(cx - 1, y + 3, 2, 1, white if pose else skin_lo)
    r(cx - 4, y - 1, 1, 2, hair)
    r(cx + 3, y - 1, 1, 2, hair)

    def arm(x0, y0, x1, y1, c):
        d.line([(x0, y0), (x1, y1)], fill=c, width=2)
        r(x1 - (x1 < x0), y1 - (y1 < y0), 2, 2, skin)

    if pose == 0:
        arm(cx - 5, y + 6, cx - 6, y + 12, b[1])
        arm(cx + 4, y + 6, cx + 5, y + 12, b[3])
    elif pose in (1, 2):
        up = 2 if pose == 1 else 4
        arm(cx - 5, y + 6, cx - 8, y - up, b[1])
        arm(cx + 4, y + 6, cx + 7, y - up, b[3])
    else:
        # Garrafa nas duas mãos, inclinada para cima.
        arm(cx - 5, y + 6, cx - 1, y + 3 - hop, b[1])
        arm(cx + 4, y + 6, cx + 4, y + 2 - hop, b[3])
        d.line([(cx + 1, y + 4 - hop), (cx + 5, y - hop)], fill=glass, width=4)
        d.line([(cx + 5, y - hop), (cx + 8, y - 3 - hop)], fill=foil, width=2)
    a = np.array(img)
    solid = a[..., 3] > 0
    near = np.zeros_like(solid)
    near[1:] |= solid[:-1]
    near[:-1] |= solid[1:]
    near[:, 1:] |= solid[:, :-1]
    near[:, :-1] |= solid[:, 1:]
    a[near & ~solid] = mc.INK + (255,)
    return a


def main():
    sheet, lamps = cars()
    Image.fromarray(sheet, "RGBA").save(OUT / "podium_cars.png", optimize=True)
    drivers = np.concatenate([driver(k) for k in range(POSES)], axis=1)
    Image.fromarray(drivers, "RGBA").save(OUT / "podium_driver.png", optimize=True)
    meta = {
        "car": {"frame": [CAR_W, CAR_H], "anchor": list(ANCHOR), "frames": STEPS},
        "driver": {"frame": [DW, DH], "bottle": [DW // 2 + 9, 5]},
        "lamps": lamps,
    }
    META.write_text(json.dumps(meta) + "\n")
    print(f"podium_cars: {sheet.shape[1]}x{sheet.shape[0]}, podium_driver: {drivers.shape[1]}x{drivers.shape[0]}")


if __name__ == "__main__":
    main()
