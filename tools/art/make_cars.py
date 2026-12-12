#!/usr/bin/env python3
"""Gera os sprites originais dos carros vistos de trás (pixel art 16-bit).

Cada modelo é um sólido simples (seções da carroceria, cabine, rodas,
aerofólio e peças da traseira) renderizado aqui mesmo, sem engine 3D: a
câmera fica atrás e um pouco acima, com leve perspectiva, e o carro gira em
torno do eixo traseiro. Assim as curvas mostram a lateral e a roda de trás
em perspectiva, em vez de só entortar o desenho.

O resultado é reduzido de 4x para 1x escolhendo a cor mais comum de cada
bloco, ganha contorno escuro de 1 px e usa cores-marcador na carroceria e nas
lanternas, que o jogo troca em tempo de execução (CarSprite).

Saídas:
  game/assets/sprites/car_rear.png  uma linha por modelo, um quadro por ângulo
  game/data/car_sprites.json        tamanho do quadro, âncora, modelos,
                                    lanternas e escapamentos por quadro

Uso: python3 tools/art/make_cars.py
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
OUT = ROOT / "assets/sprites/car_rear.png"
META = ROOT / "data/car_sprites.json"

FW, FH = 176, 70  # quadro em 1x (folga para os ângulos de curva)
ANCHOR = (88, 60)  # centro da base (pneus traseiros) dentro do quadro
BASE_WIDTH = 80.0  # largura da traseira, em pixels, na escala 1
SS = 4  # superamostragem
YAWS = [-30, -20, -10, 0, 10, 20, 30]  # graus; positivo = frente para a direita
PITCH = math.radians(10)  # câmera acima do carro
CAM_DIST = 9.0  # metros atrás da traseira (perspectiva leve)
LIGHT = np.array([-0.35, 0.8, 0.5])  # (direita, cima, para a câmera)
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# Cores: marcadores (trocados no jogo) e fixas.
B = [(250, 0, 250), (200, 0, 200), (150, 0, 150), (100, 0, 100), (60, 0, 60)]
L1, L2, L3 = (0, 250, 0), (0, 180, 0), (0, 110, 0)
INK = (16, 16, 22)
FIXED = {
    "glass_hi": (96, 126, 164),
    "glass": (34, 48, 72),
    "glass_lo": (18, 26, 42),
    "tire": (34, 34, 40),
    "tire_hi": (64, 64, 74),
    "tire_lo": (22, 22, 26),
    "tire_side": (28, 28, 34),
    "rim": (150, 154, 166),
    "rim_lo": (90, 94, 106),
    "black": (24, 24, 30),
    "fin": (50, 50, 60),
    "chrome": (206, 210, 220),
    "chrome_lo": (120, 124, 136),
    "plate": (232, 232, 220),
    "plate_ink": (60, 60, 70),
    "pipe": (10, 10, 14),
    "l1": L1,
    "l2": L2,
    "l3": L3,
}


class Mesh:
    def __init__(self):
        self.tris = []  # (p0, p1, p2, material)

    def tri(self, a, b, c, mat):
        self.tris.append((np.array(a, float), np.array(b, float), np.array(c, float), mat))

    def quad(self, a, b, c, d, mat):
        self.tri(a, b, c, mat)
        self.tri(a, c, d, mat)

    def poly(self, pts, mat):
        for i in range(1, len(pts) - 1):
            self.tri(pts[0], pts[i], pts[i + 1], mat)

    def box(self, x0, x1, y0, y1, z0, z1, mat, mats=None):
        """Caixa alinhada; mats pode trocar o material por face."""
        m = {"back": mat, "front": mat, "top": mat, "bottom": mat, "left": mat, "right": mat}
        m.update(mats or {})
        self.quad((x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), m["back"])
        self.quad((x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1), m["front"])
        self.quad((x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1), m["top"])
        self.quad((x0, y0, z0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0), m["bottom"])
        self.quad((x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1), m["left"])
        self.quad((x1, y0, z0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0), m["right"])

    def loft(self, sections, mat, mats=None, cap_back=None, cap_front=None):
        """Liga seções (z, [(x, y), ...]) da traseira para a frente. Cada
        seção é o contorno inteiro, no mesmo número de pontos."""
        for (z0, s0), (z1, s1) in zip(sections, sections[1:]):
            n = len(s0)
            for i in range(n):
                j = (i + 1) % n
                m = mats[i] if mats else mat
                self.quad(
                    (s0[i][0], s0[i][1], z0),
                    (s1[i][0], s1[i][1], z1),
                    (s1[j][0], s1[j][1], z1),
                    (s0[j][0], s0[j][1], z0),
                    m,
                )
        if cap_back:
            z, s = sections[0]
            self.poly([(x, y, z) for x, y in s], cap_back)
        if cap_front:
            z, s = sections[-1]
            self.poly([(x, y, z) for x, y in reversed(s)], cap_front)

    def prism_x(self, cx, cy, cz, r, x0, x1, mat, side_mat, sides=10):
        """Cilindro deitado no eixo x (rodas), com tampas."""
        pts = [
            (cy + r * math.cos(2 * math.pi * k / sides), cz + r * math.sin(2 * math.pi * k / sides))
            for k in range(sides)
        ]
        for k in range(sides):
            a, b = pts[k], pts[(k + 1) % sides]
            self.quad((x0, a[0], a[1]), (x0, b[0], b[1]), (x1, b[0], b[1]), (x1, a[0], a[1]), mat)
        self.poly([(x0, y, z) for y, z in pts], side_mat)
        self.poly([(x1, y, z) for y, z in reversed(pts)], side_mat)

    def disc_z(self, cx, cy, z, r, mat, sides=8):
        """Disco no plano da traseira (escapamentos, lanternas redondas)."""
        pts = [
            (cx + r * math.cos(2 * math.pi * k / sides), cy + r * math.sin(2 * math.pi * k / sides), z)
            for k in range(sides)
        ]
        self.poly(pts, mat)

    def rear_poly(self, pts, z, mat):
        self.poly([(x, y, z) for x, y in pts], mat)


def mirror(half):
    """Contorno completo a partir da metade direita (de baixo para cima)."""
    left = [(-x, y) for x, y in reversed(half)]
    return half + left


def section(hw, yb, ybelt, hdeck, ydeck, round_=0.06):
    return mirror(
        [
            (0.0, yb),
            (hw - round_, yb),
            (hw, yb + round_),
            (hw, ybelt - round_),
            (hw - round_ * 0.6, ybelt),
            (hdeck, ydeck),
            (0.0, ydeck),
        ]
    )


def add_wheels(m, track, r, wb, width):
    for z in (0.0, wb):
        for side in (-1, 1):
            x_out = side * track
            x_in = side * (track - width)
            m.prism_x(0, r, z, r, min(x_in, x_out), max(x_in, x_out), "tire", "tire_side")
            # Roda (aro claro e cubo escuro) na face externa: só aparece de lado.
            for rr, mat, off in ((r * 0.6, "rim", 0.006), (r * 0.25, "rim_lo", 0.012)):
                xo = x_out + side * off
                pts = [
                    (r + rr * math.cos(2 * math.pi * k / 8), z + rr * math.sin(2 * math.pi * k / 8))
                    for k in range(8)
                ]
                ordered = pts if side > 0 else list(reversed(pts))
                m.poly([(xo, y, zz) for y, zz in ordered], mat)


def add_cabin(m, hw_bottom, hw_top, y0, y1, zs):
    """Cabine: zs = (base do vidro traseiro, início do teto, fim do teto,
    base do para-brisa)."""
    z0, z1, z2, z3 = zs
    bl, br = (-hw_bottom, y0), (hw_bottom, y0)
    tl, tr = (-hw_top, y1), (hw_top, y1)
    # Vidro traseiro, teto e para-brisa.
    m.quad((bl[0], y0, z0), (br[0], y0, z0), (tr[0], y1, z1), (tl[0], y1, z1), "glass_rear")
    m.quad((tl[0], y1, z1), (tr[0], y1, z1), (tr[0], y1, z2), (tl[0], y1, z2), "body")
    m.quad((tl[0], y1, z2), (tr[0], y1, z2), (br[0], y0, z3), (bl[0], y0, z3), "glass")
    # Reflexos diagonais no vidro traseiro.
    for k, (a, wdt) in enumerate(((-0.45, 0.12), (-0.22, 0.05))):
        def at(u, v):
            # u: 0..1 de baixo para cima no vidro; v: posição lateral (-1..1)
            y = y0 + (y1 - y0) * u
            z = z0 + (z1 - z0) * u
            hw = hw_bottom + (hw_top - hw_bottom) * u
            return (v * hw, y + 0.004, z - 0.004)
        m.poly([at(0.1, a), at(0.1, a + wdt), at(0.9, a + wdt + 0.25), at(0.9, a + 0.25)], "glass_hi")
    # Laterais: vidro com coluna traseira na cor da carroceria.
    for side in (-1, 1):
        xb, xt = side * hw_bottom, side * hw_top
        pillar = z0 + (z1 - z0) * 0.55
        pts_pillar = [(xb, y0, z0), (xt, y1, z1), (xt, y1, pillar + (z1 - z0) * 0.3), (xb, y0, pillar)]
        pts_glass = [(xb, y0, pillar), (xt, y1, pillar + (z1 - z0) * 0.3), (xt, y1, z2), (xb, y0, z3)]
        if side < 0:
            pts_pillar.reverse()
            pts_glass.reverse()
        m.poly(pts_pillar, "body")
        m.poly(pts_glass, "glass")


def model_gt():
    """Vento GT: cupê de linhas suaves, traseira fastback, lanternas duplas
    redondas e defletor discreto."""
    m = Mesh()
    w, zr, zf = 0.96, -0.72, 3.45
    secs = [
        (zr, section(w - 0.06, 0.27, 0.62, w - 0.22, 0.8)),
        (zr + 0.25, section(w, 0.26, 0.66, w - 0.16, 0.86)),
        (1.6, section(w - 0.02, 0.16, 0.64, w - 0.18, 0.84)),
        (2.8, section(w - 0.06, 0.16, 0.56, w - 0.26, 0.72)),
        (zf, section(w - 0.16, 0.2, 0.42, w - 0.36, 0.5)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(m, 0.74, 0.58, 0.84, 1.2, (-0.55, 0.65, 1.35, 2.25))
    # Defletor (ducktail) na borda do porta-malas.
    m.box(-0.78, 0.78, 0.8, 0.86, zr + 0.02, zr + 0.22, "body")
    add_wheels(m, 0.98, 0.34, 2.55, 0.3)
    z = zr - 0.012
    rear = []
    for side in (-1, 1):
        for cx in (0.62, 0.38):
            m.disc_z(side * cx, 0.56, z, 0.1, "l3")
            m.disc_z(side * cx, 0.56, z - 0.003, 0.075, "l2")
            m.disc_z(side * cx, 0.57, z - 0.006, 0.035, "l1")
            rear.append((side * cx, 0.56))
    m.rear_poly([(-0.24, 0.48), (0.24, 0.48), (0.24, 0.64), (-0.24, 0.64)], z, "black")
    plate(m, 0.36, z)
    bumper(m, w, zr, 0.27, 0.38, fins=True)
    exhausts = [(-0.3, 0.2), (0.3, 0.2)]
    for x, y in exhausts:
        pipe(m, x, y, zr)
    return m, rear, exhausts


def model_muscle():
    """Trovão V8: muscle car de traseira alta e reta, faixa de lanterna de
    ponta a ponta, para-choque cromado e escapamento duplo nas pontas."""
    m = Mesh()
    w, zr, zf = 0.99, -0.8, 3.75
    secs = [
        (zr, section(w - 0.02, 0.28, 0.74, w - 0.08, 0.86, 0.03)),
        (zr + 0.3, section(w, 0.27, 0.74, w - 0.06, 0.88, 0.03)),
        (2.2, section(w, 0.18, 0.72, w - 0.08, 0.86, 0.03)),
        (zf, section(w - 0.06, 0.22, 0.62, w - 0.14, 0.78, 0.03)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(m, 0.78, 0.66, 0.88, 1.3, (-0.2, 0.55, 1.45, 2.1))
    # Lábio de spoiler na tampa do porta-malas.
    m.box(-0.9, 0.9, 0.86, 0.95, zr + 0.01, zr + 0.12, "body")
    add_wheels(m, 1.0, 0.36, 2.75, 0.32)
    z = zr - 0.012
    m.rear_poly([(-0.92, 0.54), (0.92, 0.54), (0.92, 0.76), (-0.92, 0.76)], z, "black")
    rear = []
    for i in range(6):
        x0 = -0.88 + i * 0.3
        m.rear_poly([(x0, 0.57), (x0 + 0.26, 0.57), (x0 + 0.26, 0.73), (x0, 0.73)], z - 0.003, "l3")
        m.rear_poly([(x0 + 0.03, 0.6), (x0 + 0.23, 0.6), (x0 + 0.23, 0.7), (x0 + 0.03, 0.7)], z - 0.006, "l2")
        m.rear_poly([(x0 + 0.08, 0.63), (x0 + 0.18, 0.63), (x0 + 0.18, 0.67), (x0 + 0.08, 0.67)], z - 0.009, "l1")
        rear.append((x0 + 0.13, 0.65))
    plate(m, 0.4, z)
    # Para-choque cromado.
    m.box(-0.98, 0.98, 0.3, 0.4, zr - 0.08, zr + 0.1, "chrome", {"top": "chrome", "bottom": "chrome_lo", "back": "chrome"})
    m.box(-0.7, 0.7, 0.14, 0.3, zr + 0.02, zr + 0.3, "black")
    exhausts = [(-0.72, 0.22), (0.72, 0.22)]
    for x, y in exhausts:
        pipe(m, x, y, zr + 0.02, r=0.065)
    return m, rear, exhausts


def model_wedge():
    """Faísca R: esportivo em cunha, muito baixo e largo, grade de motor
    com aletas, lanternas finas e aerofólio alto sobre colunas."""
    m = Mesh()
    w, zr, zf = 1.0, -0.68, 3.3
    secs = [
        (zr, section(w - 0.04, 0.26, 0.6, w - 0.1, 0.72, 0.04)),
        (zr + 0.35, section(w, 0.25, 0.64, w - 0.08, 0.76, 0.04)),
        (1.3, section(w - 0.04, 0.12, 0.6, w - 0.14, 0.72, 0.04)),
        (2.6, section(w - 0.1, 0.12, 0.46, w - 0.26, 0.54, 0.04)),
        (zf, section(w - 0.22, 0.14, 0.3, w - 0.4, 0.34, 0.04)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(m, 0.7, 0.52, 0.74, 1.08, (0.25, 0.95, 1.55, 2.2))
    # Tampa do motor com aletas pretas.
    for i in range(5):
        z0 = zr + 0.25 + i * 0.2
        m.box(-0.5, 0.5, 0.76, 0.77, z0, z0 + 0.09, "black")
    # Aerofólio: lâmina, placas laterais e colunas.
    m.box(-0.98, 0.98, 1.0, 1.07, zr + 0.02, zr + 0.36, "body", {"back": "body", "bottom": "black"})
    for side in (-1, 1):
        m.box(side * 0.98 - 0.03, side * 0.98 + 0.03, 0.88, 1.12, zr, zr + 0.4, "body")
        m.box(side * 0.42 - 0.04, side * 0.42 + 0.04, 0.72, 1.0, zr + 0.1, zr + 0.22, "black")
    add_wheels(m, 1.02, 0.35, 2.45, 0.36)
    z = zr - 0.012
    m.rear_poly([(-0.94, 0.5), (0.94, 0.5), (0.94, 0.66), (-0.94, 0.66)], z, "black")
    rear = []
    for side in (-1, 1):
        pts = [(0.3, 0.53), (0.9, 0.53), (0.9, 0.63), (0.36, 0.63)]
        m.rear_poly([(side * x, y) for x, y in (pts if side > 0 else reversed(pts))], z - 0.003, "l3")
        inner = [(0.34, 0.55), (0.86, 0.55), (0.86, 0.61), (0.39, 0.61)]
        m.rear_poly([(side * x, y) for x, y in (inner if side > 0 else reversed(inner))], z - 0.006, "l2")
        core = [(0.6, 0.565), (0.82, 0.565), (0.82, 0.6), (0.6, 0.6)]
        m.rear_poly([(side * x, y) for x, y in (core if side > 0 else reversed(core))], z - 0.009, "l1")
        rear.append((side * 0.6, 0.58))
    plate(m, 0.36, z)
    bumper(m, w, zr, 0.26, 0.38, fins=True, big=True)
    exhausts = [(-0.1, 0.2), (0.1, 0.2)]
    for x, y in exhausts:
        pipe(m, x, y, zr - 0.02, r=0.07)
    return m, rear, exhausts


def plate(m, y, z):
    m.rear_poly([(-0.2, y - 0.07), (0.2, y - 0.07), (0.2, y + 0.07), (-0.2, y + 0.07)], z - 0.004, "plate_ink")
    m.rear_poly([(-0.17, y - 0.05), (0.17, y - 0.05), (0.17, y + 0.05), (-0.17, y + 0.05)], z - 0.008, "plate")


def bumper(m, w, zr, y0, y1, fins=False, big=False):
    m.box(-w + 0.02, w - 0.02, y0, y1, zr - 0.05, zr + 0.15, "body", {"bottom": "black"})
    dx = 0.62 if big else 0.5
    m.box(-dx, dx, 0.05, y0, zr - 0.02, zr + 0.4, "black")
    if fins:
        for i in (-2, 0, 2):
            x = i * dx / 3.0
            m.box(x - 0.012, x + 0.012, 0.05, y0 - 0.01, zr - 0.03, zr + 0.3, "fin")


def pipe(m, x, y, z, r=0.055):
    m.disc_z(x, y, z - 0.03, r, "chrome")
    m.disc_z(x, y, z - 0.034, r * 0.6, "pipe")


MODELS = [("gt", model_gt), ("muscle", model_muscle), ("wedge", model_wedge)]


def shade(mat, n):
    """Cor final (RGB) de um material com a normal [param n] da câmera."""
    lit = float(np.dot(n, LIGHT))
    if mat in ("body", "rear"):
        if mat == "rear":
            lit = min(lit, 0.55)
        levels = [0.82, 0.6, 0.28, 0.05]
        for i, t in enumerate(levels):
            if lit > t:
                return B[i]
        return B[4]
    if mat in ("glass", "glass_rear"):
        return FIXED["glass"] if lit > 0.45 else FIXED["glass_lo"]
    if mat == "tire":
        return FIXED["tire_hi"] if lit > 0.6 else FIXED["tire"] if lit > 0.15 else FIXED["tire_lo"]
    if mat == "rim":
        return FIXED["rim"] if lit > 0.2 else FIXED["rim_lo"]
    return FIXED[mat]


def render(mesh, yaw_deg):
    """Renderiza o modelo num quadro FW x FH; devolve matriz de cores (ou None)."""
    W, H = FW * SS, FH * SS
    ppm = BASE_WIDTH / 2.0 * SS  # pixels por metro (traseira de ~2 m = 80 px)
    th = math.radians(yaw_deg)
    cy, sy = math.cos(th), math.sin(th)
    cp, sp = math.cos(PITCH), math.sin(PITCH)
    ax, ay = ANCHOR[0] * SS, ANCHOR[1] * SS
    depth = np.full((H, W), np.inf)
    color = np.zeros((H, W, 3), np.uint8)
    filled = np.zeros((H, W), bool)

    def xf(p):
        x, y, z = p
        x2 = x * cy + z * sy
        z2 = -x * sy + z * cy
        up = y * cp + z2 * sp
        d = z2 * cp - y * sp
        k = CAM_DIST / (CAM_DIST + d)
        return np.array([ax + x2 * ppm * k, ay - up * ppm * k, d]), np.array([x2, y, z2])

    for p0, p1, p2, mat in mesh.tris:
        (s0, w0), (s1, w1), (s2, w2) = xf(p0), xf(p1), xf(p2)
        # Normal na câmera (antes da perspectiva).
        n = np.cross(w1 - w0, w2 - w0)
        nn = np.linalg.norm(n)
        if nn == 0:
            continue
        n /= nn
        toward = -(n[2] * cp - n[1] * sp)
        if toward < 0:  # face visível sempre aponta para a câmera
            n, toward = -n, -toward
        ncam = np.array([n[0], n[1] * cp + n[2] * sp, toward])
        rgb = shade(mat, ncam)
        xs = [s0[0], s1[0], s2[0]]
        ys = [s0[1], s1[1], s2[1]]
        x0, x1 = max(int(min(xs)), 0), min(int(max(xs)) + 1, W - 1)
        y0, y1 = max(int(min(ys)), 0), min(int(max(ys)) + 1, H - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        den = (s1[1] - s2[1]) * (s0[0] - s2[0]) + (s2[0] - s1[0]) * (s0[1] - s2[1])
        if abs(den) < 1e-9:
            continue
        a = ((s1[1] - s2[1]) * (gx - s2[0]) + (s2[0] - s1[0]) * (gy - s2[1])) / den
        b = ((s2[1] - s0[1]) * (gx - s2[0]) + (s0[0] - s2[0]) * (gy - s2[1])) / den
        c = 1 - a - b
        inside = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6)
        if not inside.any():
            continue
        dz = a * s0[2] + b * s1[2] + c * s2[2]
        sub = depth[y0 : y1 + 1, x0 : x1 + 1]
        win = inside & (dz < sub - 1e-5)
        sub[win] = dz[win]
        color[y0 : y1 + 1, x0 : x1 + 1][win] = rgb
        filled[y0 : y1 + 1, x0 : x1 + 1][win] = True
    return downsample(color, filled)


def downsample(color, filled):
    out = [[None] * FW for _ in range(FH)]
    for y in range(FH):
        for x in range(FW):
            blk = filled[y * SS : (y + 1) * SS, x * SS : (x + 1) * SS]
            cov = int(blk.sum())
            if cov * 2 < SS * SS:
                continue
            cols = color[y * SS : (y + 1) * SS, x * SS : (x + 1) * SS][blk]
            counts = {}
            for c in map(tuple, cols):
                counts[c] = counts.get(c, 0) + 1
            # Lanternas e detalhes pequenos ganham peso para não sumirem.
            best = max(counts, key=lambda c: counts[c] * (1.6 if c in (L1, L2, L3) else 1.0))
            out[y][x] = best
    # Nada pode encostar na borda: o carro sairia cortado no jogo.
    for y in range(FH):
        for x in range(FW):
            if out[y][x] is not None and (x < 2 or y < 2 or x >= FW - 2 or y >= FH - 2):
                raise SystemExit(f"carro encosta na borda do quadro em ({x}, {y}): aumente FW/FH")
    # Contorno escuro de 1 px por fora.
    res = [row[:] for row in out]
    for y in range(FH):
        for x in range(FW):
            if out[y][x] is None:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < FW and 0 <= ny < FH and out[ny][nx] is not None:
                        res[y][x] = INK
                        break
    return res


def project_point(x, y, z, yaw_deg):
    """Posição em pixels (escala 1), relativa à âncora, de um ponto do carro."""
    th = math.radians(yaw_deg)
    x2 = x * math.cos(th) + z * math.sin(th)
    z2 = -x * math.sin(th) + z * math.cos(th)
    up = y * math.cos(PITCH) + z2 * math.sin(PITCH)
    d = z2 * math.cos(PITCH) - y * math.sin(PITCH)
    k = CAM_DIST / (CAM_DIST + d)
    ppm = BASE_WIDTH / 2.0
    return [round(x2 * ppm * k, 1), round(-up * ppm * k, 1)]


def main():
    sheet = Image.new("RGBA", (FW * len(YAWS), FH * len(MODELS)), (0, 0, 0, 0))
    meta = {
        "frame": [FW, FH],
        "anchor": list(ANCHOR),
        "base_width": BASE_WIDTH,
        "frames": len(YAWS),
        "yaws": YAWS,
        "models": [name for name, _ in MODELS],
        "lights": {},
        "exhausts": {},
    }
    for row, (name, build) in enumerate(MODELS):
        mesh, lights, exhausts = build()
        # z da traseira: ponto mais atrás do modelo.
        zr = min(min(p[2] for p in t[:3]) for t in mesh.tris)
        meta["lights"][name] = []
        meta["exhausts"][name] = []
        for col, yaw in enumerate(YAWS):
            px = render(mesh, yaw)
            for y in range(FH):
                for x in range(FW):
                    if px[y][x] is not None:
                        sheet.putpixel((col * FW + x, row * FH + y), px[y][x] + (255,))
            meta["lights"][name].append([project_point(x, y, zr, yaw) for x, y in lights])
            meta["exhausts"][name].append([project_point(x, y, zr, yaw) for x, y in exhausts])
        print(f"{name}: {len(mesh.tris)} triângulos")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(OUT)
    META.write_text(json.dumps(meta, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(f"{OUT.name}: {len(MODELS)} modelos x {len(YAWS)} quadros de {FW}x{FH}")


if __name__ == "__main__":
    main()
