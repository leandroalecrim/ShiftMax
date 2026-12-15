#!/usr/bin/env python3
"""Gera os quadros do rodopio dos carros (volta inteira em torno do centro).

Usa os mesmos modelos, cores-marcador e renderizador de make_cars.py, mas o
carro gira em torno do próprio centro (e não do eixo traseiro) e o quadro é
maior, porque de lado o carro fica mais comprido. A âncora gravada no JSON é
o ponto que, no ângulo zero, cai no mesmo lugar da âncora da folha normal
(pneus traseiros), para o desenho não pular quando o rodopio começa.

Saídas:
  game/assets/sprites/car_spin.png       linha = modelo, coluna = ângulo
                                         (0 = de trás, girando para a direita)
  game/assets/sprites/car_spin_mips.png  mipmaps prontos (voto da cor)
  game/data/car_spin.json                quadro, âncora, ângulos, mipmaps

Uso: python3 tools/art/make_car_spin.py [--preview arquivo.png]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites/car_spin.png"
OUT_MIPS = mc.ROOT / "assets/sprites/car_spin_mips.png"
META = mc.ROOT / "data/car_spin.json"

FW, FH = 240, 120
ANCHOR = (120, 78)  # centro do carro no chão
STEPS = 24  # 15 graus por quadro
YAWS = [360.0 * i / STEPS for i in range(STEPS)]


def center_mesh(mesh):
    """Leva o centro do carro (meio do comprimento) para a origem."""
    zs = [p[2] for t in mesh.tris for p in t[:3]]
    zc = (min(zs) + max(zs)) / 2.0
    shift = np.array([0.0, 0.0, zc])
    mesh.tris = [(a - shift, b - shift, c - shift, m) for a, b, c, m in mesh.tris]
    return zc


def rear_anchor(zc):
    """Onde fica, no quadro do rodopio, o eixo traseiro no ângulo zero."""
    # O eixo traseiro está zc metros atrás do centro (z = -zc).
    z2 = -zc
    up = z2 * math.sin(mc.PITCH)
    d = z2 * math.cos(mc.PITCH)
    k = mc.CAM_DIST / (mc.CAM_DIST + d)
    return [ANCHOR[0], round(ANCHOR[1] - up * mc.BASE_WIDTH / 2.0 * k, 1)]


def build_sheet():
    # O renderizador de make_cars lê o tamanho do quadro e a âncora dos globais.
    mc.FW, mc.FH, mc.ANCHOR = FW, FH, ANCHOR
    sheet = np.zeros((FH * len(mc.MODELS), FW * STEPS, 4), np.uint8)
    anchors = {}
    for mi, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh, _, _ = build(0.0)
        mc.lower_body(mesh)
        zc = center_mesh(mesh)
        anchors[name] = rear_anchor(zc)
        for col, yaw in enumerate(YAWS):
            sheet[mi * FH : (mi + 1) * FH, col * FW : (col + 1) * FW] = mc.render(mesh, yaw)
        print(f"{name}: centro a {zc:.2f} m do eixo traseiro")
    meta = {
        "frame": [FW, FH],
        "anchor": list(ANCHOR),
        "rear_anchor": anchors,
        "frames": STEPS,
        "yaws": YAWS,
        "models": [name for name, _ in mc.MODELS],
    }
    return sheet, meta


def main():
    sheet, meta = build_sheet()
    Image.fromarray(sheet, "RGBA").save(OUT, optimize=True)
    levels = mc.majority_mips(sheet)
    meta["mip_levels"] = [[int(lv.shape[1]), int(lv.shape[0])] for lv in levels]
    Image.fromarray(mc.pack_mips(levels), "RGBA").save(OUT_MIPS, optimize=True)
    META.write_text(json.dumps(meta, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"{OUT.name}: {len(mc.MODELS)} modelos x {STEPS} ângulos de {FW}x{FH}")
    if "--preview" in sys.argv:
        mc.WHEEL_PHASES = 1
        mc.FH = FH
        mc.preview(sheet, Path(sys.argv[sys.argv.index("--preview") + 1]))


if __name__ == "__main__":
    main()
