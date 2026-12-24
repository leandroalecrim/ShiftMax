#!/usr/bin/env python3
"""Gera os quadros do rodopio e da capotagem dos carros.

Rodopio: volta inteira em torno do centro, no chão.
Capotagem: cambalhota para a frente (bico para baixo, traseira por cima) em
torno de um eixo que fica no plano da tela inclinado 45 graus (sobe para a
direita), girando em torno do centro do carro. O jogo espelha os quadros
para a cambalhota inclinada para o outro lado e sobe o carro pelo "lift" de
cada quadro, para nada atravessar o chão.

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
  game/assets/sprites/car_flip.png       linha = modelo, coluna = ângulo da
                                         cambalhota (0 = normal)
  game/assets/sprites/car_flip_mips.png
  game/data/car_flip.json                quadro, âncora, lift por quadro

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


FLIP_OUT = mc.ROOT / "assets/sprites/car_flip.png"
FLIP_OUT_MIPS = mc.ROOT / "assets/sprites/car_flip_mips.png"
FLIP_META = mc.ROOT / "data/car_flip.json"
FLIP_FW, FLIP_FH = 288, 288
FLIP_ANCHOR = (144, 206)  # chão embaixo do centro do carro
FLIP_STEPS = 16
FLIP_TILT = 45.0  # graus: eixo da cambalhota sobe para a direita


def rotate_tris(tris, axis, angle, center):
    """Gira todos os triângulos [param angle] radianos em torno de [param axis]
    (unitário) passando por [param center] (Rodrigues)."""
    k = np.asarray(axis, float)
    k = k / np.linalg.norm(k)
    c, s_ = math.cos(angle), math.sin(angle)
    kx = np.array([[0, -k[2], k[1]], [k[2], 0, -k[0]], [-k[1], k[0], 0]])
    rot = np.eye(3) * c + s_ * kx + (1 - c) * np.outer(k, k)
    out = []
    for a, b, cc, m in tris:
        out.append(tuple(rot @ (np.asarray(p) - center) + center for p in (a, b, cc)) + (m,))
    return out


def build_flip_sheet():
    mc.FW, mc.FH, mc.ANCHOR = FLIP_FW, FLIP_FH, FLIP_ANCHOR
    sheet = np.zeros((FLIP_FH * len(mc.MODELS), FLIP_FW * FLIP_STEPS, 4), np.uint8)
    t = math.radians(FLIP_TILT)
    axis = (math.cos(t), math.sin(t), 0.0)
    ppm = mc.BASE_WIDTH / 2.0
    lifts, anchors = {}, {}
    for mi, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh, _, exhausts = build(0.0)
        mc.lower_body(mesh)
        # Na capotagem a parte de baixo aparece: assoalho e mecânica.
        mc.add_underbody(mesh, [mc.body_point(x, y) for x, y in exhausts])
        zc = center_mesh(mesh)
        anchors[name] = [FLIP_ANCHOR[0], rear_anchor(zc)[1] + FLIP_ANCHOR[1] - ANCHOR[1]]
        ys = [p[1] for tr in mesh.tris for p in tr[:3]]
        center = np.array([0.0, (min(ys) + max(ys)) / 2.0, 0.0])
        base = list(mesh.tris)
        row = []
        for i in range(FLIP_STEPS):
            # Positivo = bico para baixo (para a frente) com o eixo inclinado.
            ang = 2 * math.pi * i / FLIP_STEPS
            mesh.tris = rotate_tris(base, axis, ang, center)
            low = min(p[1] for tr in mesh.tris for p in tr[:3])
            row.append(round(max(0.0, -low) * ppm, 1))
            sheet[mi * FLIP_FH : (mi + 1) * FLIP_FH, i * FLIP_FW : (i + 1) * FLIP_FW] = mc.render(mesh, 0.0)
        mesh.tris = base
        lifts[name] = row
        print(f"{name}: cambalhota, lift máx {max(row)} px")
    meta = {
        "frame": [FLIP_FW, FLIP_FH],
        "anchor": list(FLIP_ANCHOR),
        "rear_anchor": anchors,
        "frames": FLIP_STEPS,
        "tilt": FLIP_TILT,
        "lift": lifts,
        "models": [name for name, _ in mc.MODELS],
    }
    return sheet, meta


def save(sheet, meta, out, out_mips, meta_path):
    Image.fromarray(sheet, "RGBA").save(out, optimize=True)
    levels = mc.majority_mips(sheet)
    meta["mip_levels"] = [[int(lv.shape[1]), int(lv.shape[0])] for lv in levels]
    Image.fromarray(mc.pack_mips(levels), "RGBA").save(out_mips, optimize=True)
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, separators=(",", ":")) + "\n")


def main():
    if "--flip-only" not in sys.argv:
        spin, spin_meta = build_sheet()
        save(spin, spin_meta, OUT, OUT_MIPS, META)
        print(f"{OUT.name}: {len(mc.MODELS)} modelos x {STEPS} ângulos de {FW}x{FH}")
    flip, flip_meta = build_flip_sheet()
    save(flip, flip_meta, FLIP_OUT, FLIP_OUT_MIPS, FLIP_META)
    print(f"{FLIP_OUT.name}: {len(mc.MODELS)} modelos x {FLIP_STEPS} quadros de {FLIP_FW}x{FLIP_FH}")
    if "--preview" in sys.argv:
        mc.WHEEL_PHASES = 1
        mc.FH = FLIP_FH
        mc.preview(flip, Path(sys.argv[sys.argv.index("--preview") + 1]))


if __name__ == "__main__":
    main()
