#!/usr/bin/env python3
"""Gera os carros vistos de lado (pixel art 16-bit) para a oficina.

Usa os mesmos modelos 3D de make_cars.py, girados 90 graus (frente para a
esquerda) com a câmera quase na altura do carro. A carroceria continua com as
cores-marcador, então o jogo pinta cada carro na sua cor (CarSprite).

Saída:
  game/assets/sprites/car_side.png  um quadro de FW x FH por modelo, um
                                    abaixo do outro, na ordem de MODELS

Uso: python3 tools/art/make_car_sides.py [--preview arquivo.png]
"""
import copy
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites/car_side.png"
FW, FH = 300, 92
ANCHOR = (215, 80)  # eixo traseiro no chão; a frente vai para a esquerda
PPM = 50.0  # pixels por metro
YAW = -90.0


def _split(mesh, keep):
    part = copy.copy(mesh)
    part.tris = [t for t in mesh.tris if keep(t)]
    return part


def render_side(mesh):
    """Carro de lado; as caixas de roda já vêm recortadas em lower_body."""
    return mc.render(mesh, YAW)


def main():
    mc.FW, mc.FH = FW, FH
    mc.ANCHOR = ANCHOR
    mc.BASE_WIDTH = PPM * 2.0
    mc.PITCH = np.radians(5)
    mc.CAM_DIST = 14.0
    sheet = np.zeros((FH * len(mc.MODELS), FW, 4), np.uint8)
    for i, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh = build(0.0)[0]
        mc.lower_body(mesh)
        sheet[i * FH : (i + 1) * FH] = render_side(mesh)
        print(f"{name}: lateral {FW}x{FH}")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(sheet, "RGBA").save(OUT, optimize=True)
    if "--preview" in sys.argv:
        img = Image.fromarray(sheet, "RGBA")
        bg = Image.new("RGBA", img.size, (40, 40, 48, 255))
        bg.alpha_composite(img)
        bg.resize((img.width * 2, img.height * 2), Image.NEAREST).save(
            sys.argv[sys.argv.index("--preview") + 1]
        )


if __name__ == "__main__":
    main()
