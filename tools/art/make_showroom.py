#!/usr/bin/env python3
"""Gera a arte da entrega do carro novo (NewCarCutscene): cada carro numa
volta completa sobre o palco giratório da concessionária.

Os carros saem dos mesmos modelos 3D de make_cars.py, bem maiores do que na
pista, e com a dianteira detalhada (faróis, grade e tomadas de ar), que a
folha da pista nunca mostra. As cores-marcador da carroceria e das lanternas
continuam valendo.

Saídas:
  game/assets/sprites/showroom_<modelo>.png  volta de 3 em 3 graus, em grade
                                             (da esquerda para a direita, de
                                             cima para baixo; 0 = de trás)
  game/data/showroom.json                    quadro, âncora, grade e a posição
                                             dos faróis em cada ângulo

Uso: python3 tools/art/make_showroom.py
"""
import json
import math
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_spin as spin  # noqa: E402
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
META = mc.ROOT / "data/showroom.json"
FRAME = (264, 112)
ANCHOR = (132, 76)  # centro do carro no chão
PPM = 50.0  # pixels por metro
STEPS, COLS = 120, 15  # 3 graus por quadro; a folha fica com menos de 4096 pixels de largura

mc.FIXED.update({
    "lamp": (168, 184, 206),
    "lamp_hi": (244, 250, 255),
    "grille": (14, 14, 20),
    "mesh": (58, 60, 72),
})

# Dianteira de cada modelo, em metros: z do bico; farol (x0, x1, y0, y1);
# grade (meia largura, y0, y1); tomada de ar lateral (x0, x1, y0, y1).
FRONTS = {
    "sport": (3.55, (0.36, 0.72, 0.39, 0.49), (0.32, 0.24, 0.42), (0.44, 0.7, 0.23, 0.32)),
    "gt": (3.6, (0.38, 0.74, 0.34, 0.41), (0.34, 0.22, 0.36), (0.46, 0.7, 0.22, 0.29)),
    "muscle": (3.8, (0.56, 0.86, 0.52, 0.7), (0.5, 0.48, 0.72), (0.4, 0.8, 0.27, 0.38)),
    "wedge": (3.35, (0.44, 0.74, 0.23, 0.29), (0.2, 0.16, 0.2), (0.3, 0.7, 0.15, 0.2)),
}


def add_front(mesh, name):
    zf, (x0, x1, y0, y1), (gw, g0, g1), (a0, a1, b0, b1) = FRONTS[name]
    z = zf + 0.012

    def quad(xa, xb, ya, yb, dz, mat):
        mesh.poly([(xa, ya, z + dz), (xb, ya, z + dz), (xb, yb, z + dz), (xa, yb, z + dz)], mat)

    for s in (-1, 1):
        quad(s * (x0 - 0.03), s * (x1 + 0.03), y0 - 0.025, y1 + 0.025, 0, "grille")
        quad(s * x0, s * x1, y0, y1, 0.006, "lamp")
        quad(s * (x0 + 0.04), s * (x1 - 0.04), (y0 + y1) / 2, y1, 0.012, "lamp_hi")
        quad(s * a0, s * a1, b0, b1, 0, "grille")
    quad(-gw, gw, g0, g1, 0, "grille")
    rows = max(1, round((g1 - g0) / 0.07))
    for i in range(rows):
        y = g0 + (i + 0.5) * (g1 - g0) / rows
        quad(-gw + 0.03, gw - 0.03, y - 0.01, y + 0.01, 0.006, "mesh")


def project(p, yaw):
    """Ponto do modelo para pixels a partir da âncora (como em mc.render)."""
    th = math.radians(yaw)
    x, y, z = p
    x2 = x * math.cos(th) + z * math.sin(th)
    z2 = -x * math.sin(th) + z * math.cos(th)
    up = y * math.cos(mc.PITCH) + z2 * math.sin(mc.PITCH)
    d = z2 * math.cos(mc.PITCH) - y * math.sin(mc.PITCH)
    k = mc.CAM_DIST / (mc.CAM_DIST + d)
    return [round(x2 * PPM * k, 1), round(-up * PPM * k, 1)]


def turntable(model):
    """Grava a volta completa de um modelo; devolve os faróis por ângulo."""
    name, build = model
    fw, fh = FRAME
    mc.FW, mc.FH, mc.ANCHOR, mc.BASE_WIDTH = fw, fh, ANCHOR, PPM * 2
    mc.PITCH, mc.CAM_DIST = math.radians(9), 13.0
    mc._bias = mc.SHADE_BIAS.get(name, 0.0)
    mesh = build(0.0)[0]
    add_front(mesh, name)
    mc.lower_body(mesh)
    zc = spin.center_mesh(mesh)
    zf, (x0, x1, y0, y1), _, _ = FRONTS[name]
    lx, ly = mc.body_point((x0 + x1) / 2, (y0 + y1) / 2)
    sheet = np.zeros((fh * (STEPS // COLS), fw * COLS, 4), np.uint8)
    lamps = []
    for i in range(STEPS):
        yaw = 360.0 * i / STEPS
        y, x = i // COLS * fh, i % COLS * fw
        sheet[y : y + fh, x : x + fw] = mc.render(mesh, yaw)
        # Os faróis só aparecem quando a dianteira está virada para nós.
        front = 105 < yaw < 255
        lamps.append([project((s * lx, ly, zf - zc), yaw) for s in (-1, 1)] if front else [])
    Image.fromarray(sheet, "RGBA").save(OUT / f"showroom_{name}.png", optimize=True)
    print(f"showroom_{name}: {sheet.shape[1]}x{sheet.shape[0]}")
    return lamps


def main():
    with Pool() as pool:
        lamps = pool.map(turntable, mc.MODELS)
    meta = {
        "frame": list(FRAME),
        "anchor": list(ANCHOR),
        "frames": STEPS,
        "columns": COLS,
        "lamps": {name: lamps[i] for i, (name, _) in enumerate(mc.MODELS)},
    }
    META.write_text(json.dumps(meta, separators=(",", ":")) + "\n")


if __name__ == "__main__":
    main()
