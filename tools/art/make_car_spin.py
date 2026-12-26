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
  game/assets/sprites/car_spin.png       um bloco de linhas por modelo, em
                                         grade de COLUMNS colunas; quadro =
                                         ângulo (0 = de trás, girando para a
                                         direita)
  game/assets/sprites/car_spin_mips.png  mipmaps prontos (voto da cor)
  game/data/car_spin.json                quadro, âncora, ângulos, mipmaps
  game/assets/sprites/car_flip.png       igual; quadro = ângulo da cambalhota
                                         (0 = normal)
  game/assets/sprites/car_flip_mips.png
  game/assets/sprites/car_{spin,flip}_<modelo>_hd.png  os mesmos quadros em
                                         dobro, em grade de HD_COLUMNS colunas
  game/data/car_flip.json                quadro, âncora, lift e sombra por quadro

Os quadros são recortados: sai a sobra transparente comum a todos os modelos.
Nos dois JSON, "shadow" guarda, por quadro, o contorno da sombra no chão
(pixels da escala 1, relativo à âncora).

Uso: python3 tools/art/make_car_spin.py [--preview arquivo.png]
"""
import json
import math
import sys
from multiprocessing import Pool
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
STEPS = 48  # 7,5 graus por quadro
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


def convex_hull(pts):
    """Fecho convexo (cadeia monótona), no sentido anti-horário."""
    pts = sorted(set(pts))
    if len(pts) < 3:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def footprint(points, yaw_deg=0.0):
    """Sombra do carro no chão (sol a pino) vista pela câmera: contorno
    convexo em pixels da escala 1, relativo à âncora (chão sob o centro do
    carro), sem os pontos que quase não mudam a forma."""
    th = math.radians(yaw_deg)
    ppm = mc.BASE_WIDTH / 2.0
    sp, cp = math.sin(mc.PITCH), math.cos(mc.PITCH)
    scr = []
    for x, z in points:
        x2 = x * math.cos(th) + z * math.sin(th)
        z2 = -x * math.sin(th) + z * math.cos(th)
        k = mc.CAM_DIST / (mc.CAM_DIST + z2 * cp)
        scr.append((round(x2 * ppm * k, 1), round(-z2 * sp * ppm * k, 1)))
    hull = convex_hull(scr)
    changed = True
    while changed and len(hull) > 6:
        changed = False
        for i in range(len(hull)):
            a, b, c = hull[i - 1], hull[i], hull[(i + 1) % len(hull)]
            area = abs((b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])) / 2
            if area < 4.0:
                del hull[i]
                changed = True
                break
    return [v for p in hull for v in p]


def ground_points(tris):
    pts = {(round(float(p[0]), 3), round(float(p[2]), 3)) for t in tris for p in t[:3]}
    return list(pts)


# Colunas das grades: em fila, as folhas passariam de 4096 pixels de largura, o
# limite de textura de alguns celulares.
COLUMNS, HD_COLUMNS = 16, 8
GRID = 16  # o recorte dos quadros é múltiplo disto


def frame_globals(w, h, anchor, scale=1):
    """O renderizador de make_cars lê o quadro, a âncora e a escala dos globais."""
    mc.FW, mc.FH, mc.BASE_WIDTH = w * scale, h * scale, 80.0 * scale
    mc.ANCHOR = (anchor[0] * scale, anchor[1] * scale)


def crop_window(frames):
    """Janela (x0, y0, x1, y1) com o desenho de todos os quadros, em múltiplos
    de GRID para os mipmaps continuarem alinhados."""
    used = np.any([f[..., 3] > 0 for f in frames], axis=0)
    h, w = used.shape
    ys, xs = np.where(used)
    # Um pixel de folga: na folha em dobro o contorno muda um pouco.
    x0, y0 = (max(int(v.min()) - 1, 0) // GRID * GRID for v in (xs, ys))
    x1, y1 = (min(-(-(int(v.max()) + 2) // GRID) * GRID, top) for v, top in ((xs, w), (ys, h)))
    return x0, y0, x1, y1


def grid(frames, window, columns, scale=1):
    """Grade com os quadros recortados, da esquerda para a direita."""
    x0, y0, x1, y1 = (v * scale for v in window)
    w, h = x1 - x0, y1 - y0
    out = np.zeros((h * math.ceil(len(frames) / columns), w * columns, 4), np.uint8)
    for i, frame in enumerate(frames):
        edge = frame[..., 3].copy()
        edge[y0:y1, x0:x1] = 0
        if edge.any():
            raise ValueError(f"o quadro {i} passa do recorte")
        y, x = i // columns * h, i % columns * w
        out[y : y + h, x : x + w] = frame[y0:y1, x0:x1]
    return out


def spin_model(model):
    """Quadros do rodopio de um modelo: {"frames", "hd", "anchor", "shadow"}."""
    name, build = model
    mc._bias = mc.SHADE_BIAS.get(name, 0.0)
    mesh, _, _ = build(0.0)
    mc.lower_body(mesh)
    zc = center_mesh(mesh)
    pts = ground_points(mesh.tris)
    frame_globals(FW, FH, ANCHOR)
    out = {"anchor": rear_anchor(zc), "shadow": [footprint(pts, yaw) for yaw in YAWS]}
    out["frames"] = [mc.render(mesh, yaw) for yaw in YAWS]
    frame_globals(FW, FH, ANCHOR, mc.HD)
    out["hd"] = [mc.render(mesh, yaw) for yaw in YAWS]
    print(f"{name}: centro a {zc:.2f} m do eixo traseiro")
    return out


FLIP_OUT = mc.ROOT / "assets/sprites/car_flip.png"
FLIP_OUT_MIPS = mc.ROOT / "assets/sprites/car_flip_mips.png"
FLIP_META = mc.ROOT / "data/car_flip.json"
FLIP_FW, FLIP_FH = 288, 288
FLIP_ANCHOR = (144, 206)  # chão embaixo do centro do carro
FLIP_STEPS = 32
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


def flip_model(model):
    """Quadros da cambalhota de um modelo, com o "lift" de cada um."""
    name, build = model
    frame_globals(FLIP_FW, FLIP_FH, FLIP_ANCHOR)
    t = math.radians(FLIP_TILT)
    axis = (math.cos(t), math.sin(t), 0.0)
    ppm = mc.BASE_WIDTH / 2.0
    mc._bias = mc.SHADE_BIAS.get(name, 0.0)
    mesh, _, exhausts = build(0.0)
    mc.lower_body(mesh)
    # Na capotagem a parte de baixo aparece: assoalho e mecânica.
    mc.add_underbody(mesh, [mc.body_point(x, y) for x, y in exhausts])
    zc = center_mesh(mesh)
    ys = [p[1] for tr in mesh.tris for p in tr[:3]]
    center = np.array([0.0, (min(ys) + max(ys)) / 2.0, 0.0])
    base = list(mesh.tris)
    out = {"anchor": [FLIP_ANCHOR[0], rear_anchor(zc)[1] + FLIP_ANCHOR[1] - ANCHOR[1]]}
    out.update({"lift": [], "shadow": [], "frames": [], "hd": []})
    for i in range(FLIP_STEPS):
        # Positivo = bico para baixo (para a frente) com o eixo inclinado.
        mesh.tris = rotate_tris(base, axis, 2 * math.pi * i / FLIP_STEPS, center)
        low = min(p[1] for tr in mesh.tris for p in tr[:3])
        out["lift"].append(round(max(0.0, -low) * ppm, 1))
        out["shadow"].append(footprint(ground_points(mesh.tris)))
        out["frames"].append(mc.render(mesh, 0.0))
        frame_globals(FLIP_FW, FLIP_FH, FLIP_ANCHOR, mc.HD)
        out["hd"].append(mc.render(mesh, 0.0))
        frame_globals(FLIP_FW, FLIP_FH, FLIP_ANCHOR)
    print(f"{name}: cambalhota, lift máx {max(out['lift'])} px")
    return out


def save(kind, models, anchor, extra, out, out_mips, meta_path):
    """Recorta e grava as folhas (normal, mipmaps e em dobro) e o JSON."""
    names = [name for name, _ in mc.MODELS]
    window = crop_window([f for m in models for f in m["frames"]])
    x0, y0, x1, y1 = window
    sheet = np.concatenate([grid(m["frames"], window, COLUMNS) for m in models])
    for name, m in zip(names, models):
        hd = grid(m["hd"], window, HD_COLUMNS, mc.HD)
        Image.fromarray(hd, "RGBA").save(mc.ROOT / f"assets/sprites/car_{kind}_{name}_hd.png", optimize=True)
    Image.fromarray(sheet, "RGBA").save(out, optimize=True)
    levels = mc.majority_mips(sheet)
    Image.fromarray(mc.pack_mips(levels), "RGBA").save(out_mips, optimize=True)
    meta = {
        "frame": [x1 - x0, y1 - y0],
        "anchor": [anchor[0] - x0, anchor[1] - y0],
        "rear_anchor": {n: [m["anchor"][0] - x0, round(m["anchor"][1] - y0, 1)] for n, m in zip(names, models)},
        "frames": len(models[0]["frames"]),
        "columns": COLUMNS,
        "hd_columns": HD_COLUMNS,
        **extra,
        "shadow": {n: m["shadow"] for n, m in zip(names, models)},
        "models": names,
        "mip_levels": [[int(lv.shape[1]), int(lv.shape[0])] for lv in levels],
    }
    if "lift" in models[0]:
        meta["lift"] = {n: m["lift"] for n, m in zip(names, models)}
    meta_path.write_text(json.dumps(meta, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"{out.name}: {len(names)} modelos x {meta['frames']} quadros de {x1 - x0}x{y1 - y0}")
    return sheet, meta


def main():
    with Pool() as pool:
        if "--flip-only" not in sys.argv:
            spin = pool.map(spin_model, mc.MODELS)
            save("spin", spin, ANCHOR, {"yaws": YAWS}, OUT, OUT_MIPS, META)
        flip = pool.map(flip_model, mc.MODELS)
    sheet, meta = save("flip", flip, FLIP_ANCHOR, {"tilt": FLIP_TILT}, FLIP_OUT, FLIP_OUT_MIPS, FLIP_META)
    if "--preview" in sys.argv:
        mc.WHEEL_PHASES = math.ceil(FLIP_STEPS / COLUMNS)
        mc.FH = meta["frame"][1]
        mc.preview(sheet, Path(sys.argv[sys.argv.index("--preview") + 1]))


if __name__ == "__main__":
    main()
