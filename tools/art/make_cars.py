#!/usr/bin/env python3
"""Gera os sprites originais dos carros vistos de trás (pixel art 16-bit).

Cada modelo é um sólido simples (seções arredondadas da carroceria, cabine,
rodas, aerofólio e peças da traseira) renderizado aqui mesmo, sem engine 3D:
a câmera fica atrás e um pouco acima, com leve perspectiva, e o carro gira em
torno do eixo traseiro. Assim as curvas mostram a lateral e as rodas em
perspectiva, em vez de só entortar o desenho.

Animação:
  - 33 ângulos (de 1,25 em 1,25 grau, até 20) para as curvas e trocas de faixa;
  - 8 fases de roda por ângulo: a banda de rodagem dos pneus e os raios das
    rodas giram, então o carro parece rodar de verdade na pista.

O resultado é reduzido de 4x para 1x escolhendo a cor mais comum de cada
bloco, ganha contorno escuro de 1 px e usa cores-marcador na carroceria e nas
lanternas, que o jogo troca em tempo de execução (CarSprite).

As folhas têm um canal só: cada pixel é o número de uma cor da paleta do JSON
(vezes "index_step"; 0 = transparente), que o shader dos carros consulta. Isso
gasta um quarto da memória de vídeo de uma folha RGBA.

Saídas, uma de cada por modelo:
  game/assets/sprites/car_rear_<modelo>.png       grade de quadros: todos os
                                                  ângulos da 1ª fase de roda,
                                                  depois os da 2ª...
  game/assets/sprites/car_rear_<modelo>_hd.png    a mesma folha em dobro
                                                  (definição alta)
  game/assets/sprites/car_rear_<modelo>_mips.png  mipmaps prontos (voto da cor
                                                  mais comum), empilhados
  game/data/car_sprites.json                      quadro, âncora, modelos, fases,
                                                  paleta, lanternas e
                                                  escapamentos por ângulo

Uso: python3 tools/art/make_cars.py [--preview arquivo.png]
"""
import json
import math
import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
OUT = "assets/sprites/car_rear_%s%s.png"  # modelo e "", "_hd" ou "_mips"
META = ROOT / "data/car_sprites.json"

FW, FH = 176, 72  # quadro em 1x (folga para os ângulos de curva)
ANCHOR = (88, 62)  # centro da base (pneus traseiros) dentro do quadro
BASE_WIDTH = 80.0  # largura da traseira, em pixels, na escala 1
SS = 4  # superamostragem
HD = 2  # ampliação da arte da definição alta (car_*_hd.png)
YAWS = [round(-20 + 1.25 * i, 2) for i in range(33)]  # + = frente p/ a direita
WHEEL_PHASES = 8
COLUMNS = 14  # quadros por linha: a folha em dobro cabe em 4096 pixels
CROP = 8  # o recorte dos quadros é múltiplo disto (mipmaps alinhados)
TREAD_GROOVES = 12  # sulcos da banda de rodagem por volta
BODY_DROP = 0.12  # metros: carroceria rebaixada em relação às rodas
# Visual achatado: a carroceria (tudo menos as rodas) é comprimida na altura
# em torno de FLAT_PIVOT (altura dos eixos) e alargada um pouco, deixando o
# carro mais baixo e largo sem mudar o tamanho das rodas.
FLATTEN = 0.82
FLAT_PIVOT = 0.3
FLAT_WIDEN = 1.04
WHEEL_MATS = {"tire", "groove", "tire_side", "rim", "rim_hi", "rim_lo", "rim_dark", "caliper"}
# Caixas de roda: a lataria desce até perto do chão e é recortada em volta de
# cada roda, que fica recuada lá dentro. O arco é um pouco mais baixo que a
# roda: o para-lama cobre o topo do pneu e sobra só um vão fino nos lados.
WELL_GAP = 0.02  # metros entre o pneu e a lataria, nos lados
WELL_DROP = 0.05  # metros que o centro do arco fica abaixo do eixo
WELL_SIDES = 14  # lados do arco
PITCH = math.radians(10)  # câmera acima do carro
CAM_DIST = 9.0  # metros atrás da traseira (perspectiva leve)
LIGHT = np.array([-0.35, 0.8, 0.5])  # (direita, cima, para a câmera)
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# Cores: marcadores (trocados no jogo) e fixas.
B = [(250, 0, 250), (200, 0, 200), (150, 0, 150), (100, 0, 100), (60, 0, 60)]
L1, L2, L3 = (0, 250, 0), (0, 180, 0), (0, 110, 0)
LAMPS = (L1, L2, L3)
INK = (16, 16, 22)
FIXED = {
    "glass_hi": (110, 140, 176),
    "glass": (40, 54, 80),
    "glass_lo": (20, 28, 44),
    "tire": (62, 62, 70),
    "tire_hi": (92, 92, 104),
    "tire_lo": (48, 48, 56),
    "groove": (28, 28, 34),
    "tire_side": (30, 30, 36),
    "rim": (132, 136, 148),
    "rim_hi": (184, 188, 198),
    "rim_lo": (70, 72, 82),
    "rim_dark": (44, 46, 54),
    "caliper": (210, 168, 40),
    "black": (24, 24, 30),
    "carbon": (40, 42, 50),
    "carbon_hi": (64, 66, 78),
    "fin": (54, 54, 64),
    "chrome": (214, 218, 226),
    "chrome_lo": (124, 128, 140),
    "plate": (236, 236, 226),
    "plate_ink": (60, 60, 70),
    "pipe": (8, 8, 12),
    "reflector": (150, 30, 26),
    "l1": L1,
    "l2": L2,
    "l3": L3,
    "frame": (26, 26, 32),
}
# Parte de baixo (só aparece na capotagem): (claro, médio, escuro).
UNDER = {
    "under": ((72, 74, 82), (52, 54, 62), (36, 37, 44)),
    "steel": ((170, 172, 178), (122, 124, 132), (78, 80, 88)),
    "exhaust": ((156, 146, 136), (112, 102, 94), (74, 68, 64)),
    "engine": ((98, 100, 110), (72, 74, 82), (50, 52, 58)),
    "tank": ((92, 98, 90), (64, 68, 62), (44, 48, 44)),
}


class Mesh:
    def __init__(self):
        self.tris = []  # (p0, p1, p2, material)
        self.wheels = []  # (z do eixo, raio, x da face interna, x da externa)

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

    def loft(self, sections, mat, mats=None, cap_back=None, cap_front=None, closed=True):
        """Liga seções (z, [(x, y), ...]) da traseira para a frente. Cada
        seção tem o mesmo número de pontos. mats[span][face] troca o material
        de cada face; closed=False deixa o contorno aberto (cabine)."""
        for k, ((z0, s0), (z1, s1)) in enumerate(zip(sections, sections[1:])):
            n = len(s0)
            for i in range(n if closed else n - 1):
                j = (i + 1) % n
                m = mats[k][i] if mats else mat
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

    def disc_z(self, cx, cy, z, r, mat, sides=10, ry=None):
        """Disco (ou elipse) no plano da traseira."""
        ry = r if ry is None else ry
        pts = [
            (cx + r * math.cos(2 * math.pi * k / sides), cy + ry * math.sin(2 * math.pi * k / sides), z)
            for k in range(sides)
        ]
        self.poly(pts, mat)

    def rear_poly(self, pts, z, mat, mirror_x=False):
        if mirror_x:
            pts = [(-x, y) for x, y in reversed(pts)]
        self.poly([(x, y, z) for x, y in pts], mat)

    def rear_pair(self, pts, z, mat):
        """Mesmo polígono (lado direito) espelhado para a esquerda."""
        self.rear_poly(pts, z, mat)
        self.rear_poly(pts, z, mat, mirror_x=True)


def body_section(hw, yb, ybelt, hdeck, ydeck, crown=0.03, flare=0.0, r=0.07):
    """Contorno arredondado da carroceria (fechado), de baixo para cima e
    espelhado. flare alarga o meio da lateral (para-lamas)."""
    ym = (yb + ybelt) * 0.5
    half = [
        (0.0, yb),
        (hw * 0.6, yb),
        (hw - r, yb + 0.01),
        (hw - r * 0.3, yb + r * 0.7),
        (hw + flare * 0.6, yb + (ym - yb) * 0.6),
        (hw + flare, ym + 0.02),
        (hw + flare * 0.7, ybelt - 0.06),
        (hw, ybelt),
    ]
    # Ombro: quarto de elipse da linha de cintura até o deck.
    for t in (0.3, 0.6, 0.85):
        a = t * math.pi / 2
        half.append((hdeck + (hw - hdeck) * math.cos(a), ybelt + (ydeck - ybelt) * math.sin(a)))
    half += [(hdeck, ydeck), (hdeck * 0.5, ydeck + crown * 0.8), (0.0, ydeck + crown)]
    left = [(-x, y) for x, y in reversed(half[1:-1])]
    return half + left


def add_cabin(m, secs, roof="body", side="glass", rear_side="body"):
    """Cabine em 4 seções (vidro traseiro, teto, teto, para-brisa).
    Cada seção: (z, meia largura embaixo, meia largura em cima, y base, y teto).
    Faces: lateral, chanfro, topo, chanfro, lateral."""
    built = []
    for z, hwb, hwt, y0, y1 in secs:
        bev = 0.07
        built.append(
            (
                z,
                [
                    (hwb, y0),
                    (hwt, y1 - bev),
                    (hwt - bev * 1.2, y1),
                    (-(hwt - bev * 1.2), y1),
                    (-hwt, y1 - bev),
                    (-hwb, y0),
                ],
            )
        )
    mats = [
        [rear_side, rear_side, "glass_rear", rear_side, rear_side],
        [side, roof, roof, roof, side],
        [side, "body", "glass", "body", side],
    ]
    m.loft(built, "body", mats=mats, closed=False)
    # Reflexos diagonais no vidro traseiro.
    (za, sa), (zb, sb) = built[0], built[1]
    for a, wdt in ((-0.5, 0.16), (-0.22, 0.06)):
        def at(u, v):
            y = sa[2][1] + (sb[2][1] - sa[2][1]) * u
            z = za + (zb - za) * u
            hw = sa[2][0] + (sb[2][0] - sa[2][0]) * u
            return (v * hw, y + 0.006, z - 0.006)

        m.poly([at(0.12, a), at(0.12, a + wdt), at(0.88, a + wdt + 0.3), at(0.88, a + 0.3)], "glass_hi")
    return built


def add_mirrors(m, x, y, z):
    for side in (-1, 1):
        m.box(side * x - 0.09, side * x + 0.09, y, y + 0.09, z, z + 0.12, "body", {"back": "body"})


def add_wheels(m, track, r, wb, width, phase, rim=0.7, spokes=5, caliper=False):
    """Pneus com banda de rodagem sulcada e rodas raiadas. phase (0..1) gira
    os sulcos e os raios uma fração do seu período."""
    sides = TREAD_GROOVES * 2
    tread_off = 2 * math.pi / TREAD_GROOVES * phase
    for z in (0.0, wb):
        m.wheels.append((z, r, track - width, track))
        for side in (-1, 1):
            x_out = side * track
            x_in = side * (track - width)
            xa, xb = min(x_in, x_out), max(x_in, x_out)
            # A banda gira para baixo vista de trás (o carro anda para a frente).
            ang = [2 * math.pi * k / sides - tread_off for k in range(sides)]
            pts = [(r + r * math.sin(a), z - r * math.cos(a)) for a in ang]
            for k in range(sides):
                a, b = pts[k], pts[(k + 1) % sides]
                mat = "groove" if k % 2 == 0 else "tire"
                m.quad((xa, a[0], a[1]), (xa, b[0], b[1]), (xb, b[0], b[1]), (xb, a[0], a[1]), mat)
            m.poly([(xa, y, zz) for y, zz in pts], "tire_side")
            m.poly([(xb, y, zz) for y, zz in reversed(pts)], "tire_side")
            add_rim(m, x_out + side * 0.004, side, r, z, r * rim, phase, spokes, caliper)


def add_rim(m, x, side, cy, cz, rr, phase, spokes, caliper):
    """Roda na face externa: tambor escuro, raios duplos e cubo."""
    def ring(rad, n, off=0.0):
        return [(cy + rad * math.sin(2 * math.pi * k / n + off), cz - rad * math.cos(2 * math.pi * k / n + off)) for k in range(n)]

    def put(pts2, mat, dx):
        xx = x + side * dx
        ordered = pts2 if side > 0 else list(reversed(pts2))
        m.poly([(xx, y, z) for y, z in ordered], mat)

    put(ring(rr, 16), "rim_dark", 0.002)
    if caliper:
        cal = [(cy + rr * 0.85 * math.sin(a), cz - rr * 0.85 * math.cos(a)) for a in np.linspace(0.6, 1.6, 5)]
        cal += [(cy + rr * 0.45 * math.sin(a), cz - rr * 0.45 * math.cos(a)) for a in np.linspace(1.6, 0.6, 5)]
        put(cal, "caliper", 0.004)
    # Aro externo fino.
    outer, inner = ring(rr, 16), ring(rr * 0.86, 16)
    for k in range(16):
        j = (k + 1) % 16
        put([outer[k], outer[j], inner[j], inner[k]], "rim", 0.006)
    # Raios duplos girando.
    off = 2 * math.pi / spokes * phase
    for s in range(spokes):
        for dv in (-0.11, 0.11):
            a = 2 * math.pi * s / spokes + off + dv
            w = 0.06
            p = [
                (cy + rr * 0.2 * math.sin(a - w * 2), cz - rr * 0.2 * math.cos(a - w * 2)),
                (cy + rr * 0.88 * math.sin(a - w * 0.6), cz - rr * 0.88 * math.cos(a - w * 0.6)),
                (cy + rr * 0.88 * math.sin(a + w * 0.6), cz - rr * 0.88 * math.cos(a + w * 0.6)),
                (cy + rr * 0.2 * math.sin(a + w * 2), cz - rr * 0.2 * math.cos(a + w * 2)),
            ]
            put(p, "rim_hi" if dv < 0 else "rim", 0.008)
    put(ring(rr * 0.24, 8, off), "rim", 0.01)
    put(ring(rr * 0.1, 6, off), "rim_lo", 0.012)


def add_wing(m, hw, y, z0, chord, mat, posts=(), base_y=0.8, post_mat=None, end_plates=False):
    """Aerofólio: lâmina com borda escura (gurney), colunas e placas laterais."""
    post_mat = post_mat or mat
    m.box(-hw, hw, y, y + 0.07, z0, z0 + chord, mat, {"bottom": "black", "back": mat})
    m.box(-hw + 0.02, hw - 0.02, y + 0.07, y + 0.09, z0, z0 + 0.04, "black")
    for px in posts:
        for side in (-1, 1):
            x = side * px
            m.box(x - 0.035, x + 0.035, base_y, y, z0 + 0.06, z0 + chord - 0.04, post_mat)
    if end_plates:
        for side in (-1, 1):
            x = side * hw
            m.box(x - 0.02, x + 0.02, y - 0.08, y + 0.12, z0 - 0.02, z0 + chord + 0.04, "carbon")


def plate(m, y, z, w=0.2):
    m.rear_poly([(-w, y - 0.07), (w, y - 0.07), (w, y + 0.07), (-w, y + 0.07)], z - 0.004, "plate_ink")
    m.rear_poly([(-w + 0.03, y - 0.05), (w - 0.03, y - 0.05), (w - 0.03, y + 0.05), (-w + 0.03, y + 0.05)], z - 0.008, "plate")


def diffuser(m, w, zr, y_top, fins=4, mat="black"):
    """Difusor: bloco escuro sob o para-choque com aletas verticais."""
    m.box(-w, w, 0.06, y_top, zr - 0.04, zr + 0.5, mat, {"top": mat})
    for i in range(fins):
        x = -w + (i + 0.5) * 2 * w / fins
        m.box(x - 0.014, x + 0.014, 0.06, y_top - 0.015, zr - 0.07, zr + 0.4, "fin")


def rear_valance(m, zr):
    """Difusor escuro na base do para-choque, entre os pneus."""
    m.rear_poly([(-0.6, 0.26), (0.6, 0.26), (0.66, 0.38), (-0.66, 0.38)], zr - 0.014, "black")


def pipe(m, x, y, z, r=0.055, ry=None, sides=10):
    m.disc_z(x, y, z - 0.03, r, "chrome", sides, ry)
    m.disc_z(x, y, z - 0.034, r * 0.78, "chrome_lo", sides, None if ry is None else ry * 0.78)
    m.disc_z(x, y, z - 0.038, r * 0.6, "pipe", sides, None if ry is None else ry * 0.6)


def model_sport(phase):
    """Brasa RS (carro inicial): cupê esportivo moderno vermelho-alaranjado,
    de sombreado mais escuro (mais volume). Traseira larga, aileron
    sobre a tampa e o vidro escuro, lanternas retangulares com contorno
    escuro ladeando a placa branca lisa, um escapamento de cada lado e rodas
    escuras com aros cinza."""
    m = Mesh()
    w, zr, zf = 0.94, -0.74, 3.55
    secs = [
        (zr, body_section(w - 0.07, 0.27, 0.6, w - 0.24, 0.8, 0.03)),
        (zr + 0.14, body_section(w - 0.02, 0.25, 0.68, w - 0.2, 0.85, 0.02)),
        (-0.34, body_section(w, 0.23, 0.78, w - 0.15, 0.89, -0.03, flare=0.02)),
        (0.34, body_section(w, 0.22, 0.78, w - 0.15, 0.89, -0.03, flare=0.02)),
        (0.95, body_section(w - 0.05, 0.2, 0.68, w - 0.21, 0.85, 0.02, flare=0.02)),
        (1.7, body_section(w - 0.05, 0.2, 0.67, w - 0.21, 0.84, 0.02, flare=0.02)),
        (2.26, body_section(w - 0.01, 0.2, 0.77, w - 0.16, 0.89, -0.05, flare=0.01)),
        (2.86, body_section(w - 0.02, 0.2, 0.75, w - 0.17, 0.86, -0.08, flare=0.01)),
        (3.2, body_section(w - 0.07, 0.2, 0.6, w - 0.26, 0.71, -0.02)),
        (zf, body_section(w - 0.16, 0.2, 0.44, w - 0.36, 0.54, 0.02)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(
        m,
        [
            (-0.38, 0.7, 0.52, 0.84, 1.22),
            (0.55, 0.7, 0.58, 0.84, 1.3),
            (1.4, 0.72, 0.58, 0.84, 1.3),
            (2.2, 0.74, 0.6, 0.82, 0.86),
        ],
    )
    add_mirrors(m, 0.86, 0.9, 2.0)
    # Aileron na cor do carro, logo acima da tampa e abaixo do teto.
    add_wing(m, 0.86, 1.03, zr - 0.02, 0.3, "body", posts=(0.5,), base_y=0.8, post_mat="black", end_plates=True)
    add_wheels(m, 0.93, 0.28, 2.6, 0.25, phase, rim=0.74, spokes=5)
    z = zr - 0.012
    rear = []
    # Lanternas retangulares com contorno escuro (l3 borda, l2 corpo, l1 filete).
    m.rear_pair([(0.38, 0.57), (0.88, 0.57), (0.88, 0.75), (0.38, 0.75)], z, "black")
    m.rear_pair([(0.41, 0.59), (0.85, 0.59), (0.85, 0.73), (0.41, 0.73)], z - 0.002, "l3")
    m.rear_pair([(0.45, 0.615), (0.81, 0.615), (0.81, 0.705), (0.45, 0.705)], z - 0.004, "l2")
    m.rear_pair([(0.47, 0.675), (0.79, 0.675), (0.79, 0.695), (0.47, 0.695)], z - 0.006, "l1")
    for side in (-1, 1):
        rear.append((side * 0.63, 0.66))
    # Seção central escura entre as lanternas, com a placa branca lisa.
    m.rear_poly([(-0.38, 0.57), (0.38, 0.57), (0.38, 0.75), (-0.38, 0.75)], z, "black")
    m.rear_poly([(-0.22, 0.6), (0.22, 0.6), (0.22, 0.72), (-0.22, 0.72)], z - 0.004, "plate_ink")
    m.rear_poly([(-0.19, 0.615), (0.19, 0.615), (0.19, 0.705), (-0.19, 0.705)], z - 0.008, "plate")
    # Para-choque e difusor escuro.
    m.box(-0.66, 0.66, 0.38, 0.48, zr - 0.06, zr + 0.18, "body", {"bottom": "black"})
    rear_valance(m, zr)
    # Uma ponteira de escapamento de cada lado.
    exhausts = [(-0.54, 0.31), (0.54, 0.31)]
    for x, y in exhausts:
        pipe(m, x, y, zr - 0.04, r=0.075)
    return m, rear, exhausts


def model_gt(phase):
    """Vento GT: gran turismo de linhas longas e baixas, traseira fastback,
    faixa de LED de ponta a ponta e dois escapamentos ovais."""
    m = Mesh()
    w, zr, zf = 0.97, -0.72, 3.6
    secs = [
        (zr, body_section(w - 0.08, 0.27, 0.58, w - 0.28, 0.74, 0.04)),
        (zr + 0.16, body_section(w - 0.02, 0.25, 0.66, w - 0.2, 0.8, 0.03)),
        (-0.34, body_section(w, 0.23, 0.76, w - 0.16, 0.87, -0.05, flare=0.02)),
        (0.34, body_section(w, 0.22, 0.76, w - 0.16, 0.87, -0.05, flare=0.02)),
        (1.0, body_section(w - 0.05, 0.19, 0.65, w - 0.22, 0.8, 0.02, flare=0.02)),
        (1.8, body_section(w - 0.05, 0.19, 0.64, w - 0.22, 0.79, 0.02, flare=0.02)),
        (2.36, body_section(w - 0.02, 0.19, 0.75, w - 0.17, 0.85, -0.08, flare=0.01)),
        (2.96, body_section(w - 0.03, 0.19, 0.73, w - 0.18, 0.82, -0.11, flare=0.01)),
        (3.28, body_section(w - 0.09, 0.2, 0.56, w - 0.29, 0.65, -0.02)),
        (zf, body_section(w - 0.18, 0.2, 0.4, w - 0.4, 0.46, 0.02)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(
        m,
        [
            (-0.5, 0.66, 0.5, 0.78, 1.08),
            (0.75, 0.7, 0.56, 0.78, 1.18),
            (1.45, 0.72, 0.56, 0.78, 1.18),
            (2.35, 0.74, 0.6, 0.76, 0.8),
        ],
    )
    add_mirrors(m, 0.9, 0.84, 2.15)
    # Lâmina de spoiler integrada.
    m.box(-0.82, 0.82, 0.74, 0.79, zr + 0.01, zr + 0.18, "body", {"back": "black"})
    # Aerofólio baixo na cor do carro, sobre colunas pretas.
    add_wing(m, 0.8, 0.86, zr + 0.03, 0.24, "body", posts=(0.5,), base_y=0.76, post_mat="black")
    add_wheels(m, 0.945, 0.275, 2.7, 0.25, phase, rim=0.74, spokes=6)
    z = zr - 0.012
    # Faixa de LED de ponta a ponta.
    m.rear_poly([(-0.9, 0.56), (0.9, 0.56), (0.9, 0.66), (-0.9, 0.66)], z, "black")
    m.rear_poly([(-0.88, 0.585), (0.88, 0.585), (0.88, 0.635), (-0.88, 0.635)], z - 0.002, "l3")
    m.rear_pair([(0.5, 0.59), (0.86, 0.59), (0.86, 0.63), (0.5, 0.63)], z - 0.004, "l2")
    m.rear_poly([(-0.86, 0.602), (0.86, 0.602), (0.86, 0.618), (-0.86, 0.618)], z - 0.006, "l1")
    rear = [(-0.68, 0.61), (-0.2, 0.61), (0.2, 0.61), (0.68, 0.61)]
    plate(m, 0.49, z)
    m.box(-0.68, 0.68, 0.38, 0.45, zr - 0.05, zr + 0.16, "body", {"bottom": "black"})
    rear_valance(m, zr)
    exhausts = [(-0.42, 0.31), (0.42, 0.31)]
    for x, y in exhausts:
        pipe(m, x, y, zr - 0.04, r=0.1, ry=0.05, sides=12)
    return m, rear, exhausts


def model_muscle(phase):
    """Trovão V8: muscle car moderno de traseira alta e reta, três barras
    verticais de LED por lado num painel preto, ducktail e escapamentos
    grossos nas pontas."""
    m = Mesh()
    w, zr, zf = 0.99, -0.8, 3.8
    secs = [
        (zr, body_section(w - 0.03, 0.28, 0.76, w - 0.1, 0.88, 0.02, r=0.04)),
        (zr + 0.25, body_section(w, 0.26, 0.78, w - 0.07, 0.9, 0.02, r=0.04)),
        (-0.36, body_section(w, 0.24, 0.82, w - 0.09, 0.92, 0.0, flare=0.02, r=0.04)),
        (0.36, body_section(w, 0.23, 0.82, w - 0.09, 0.92, 0.0, flare=0.02, r=0.04)),
        (1.0, body_section(w - 0.04, 0.2, 0.74, w - 0.11, 0.88, 0.02, flare=0.02, r=0.04)),
        (1.9, body_section(w - 0.04, 0.2, 0.74, w - 0.11, 0.88, 0.02, flare=0.02, r=0.04)),
        (2.44, body_section(w, 0.2, 0.81, w - 0.1, 0.91, -0.02, flare=0.01, r=0.04)),
        (3.16, body_section(w - 0.01, 0.2, 0.79, w - 0.1, 0.89, -0.03, flare=0.01, r=0.04)),
        (zf, body_section(w - 0.06, 0.22, 0.64, w - 0.14, 0.8, 0.02, r=0.04)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(
        m,
        [
            (-0.15, 0.76, 0.62, 0.9, 1.3),
            (0.6, 0.78, 0.66, 0.9, 1.36),
            (1.45, 0.78, 0.66, 0.9, 1.36),
            (2.15, 0.8, 0.68, 0.88, 0.9),
        ],
    )
    add_mirrors(m, 0.92, 0.96, 1.95)
    # Ducktail.
    m.box(-0.92, 0.92, 0.88, 0.97, zr - 0.02, zr + 0.14, "body", {"back": "body"})
    # Asa traseira rente ao ducktail, na cor do carro, com placas laterais.
    add_wing(m, 0.9, 1.015, zr + 0.0, 0.24, "body", posts=(0.62,), base_y=0.94, end_plates=True)
    add_wheels(m, 0.98, 0.295, 2.8, 0.26, phase, rim=0.7, spokes=5)
    z = zr - 0.012
    m.rear_poly([(-0.94, 0.52), (0.94, 0.52), (0.94, 0.8), (-0.94, 0.8)], z, "black")
    rear = []
    for side in (-1, 1):
        for i in range(3):
            x0 = 0.42 + i * 0.16
            m.rear_poly([(x0, 0.56), (x0 + 0.11, 0.56), (x0 + 0.11, 0.76), (x0, 0.76)], z - 0.003, "l3", side < 0)
            m.rear_poly([(x0 + 0.02, 0.58), (x0 + 0.09, 0.58), (x0 + 0.09, 0.74), (x0 + 0.02, 0.74)], z - 0.006, "l2", side < 0)
            m.rear_poly([(x0 + 0.04, 0.6), (x0 + 0.07, 0.6), (x0 + 0.07, 0.72), (x0 + 0.04, 0.72)], z - 0.009, "l1", side < 0)
            rear.append((side * (x0 + 0.055), 0.66))
    # Emblema central cromado.
    m.rear_poly([(-0.14, 0.64), (0.14, 0.64), (0.14, 0.68), (-0.14, 0.68)], z - 0.004, "chrome")
    plate(m, 0.46, z)
    m.box(-0.66, 0.66, 0.38, 0.48, zr - 0.06, zr + 0.12, "body", {"bottom": "black"})
    rear_valance(m, zr)
    exhausts = [(-0.5, 0.33), (0.5, 0.33)]
    for x, y in exhausts:
        pipe(m, x, y, zr - 0.03, r=0.075)
    return m, rear, exhausts


def model_wedge(phase):
    """Faísca R: superesportivo de motor central, muito baixo e largo,
    tampa do motor com aletas, lanternas finas em C, aerofólio largo e
    escapamentos centrais sobre um difusor enorme."""
    m = Mesh()
    w, zr, zf = 1.0, -0.68, 3.35
    secs = [
        (zr, body_section(w - 0.05, 0.27, 0.58, w - 0.12, 0.7, 0.02, r=0.05)),
        (zr + 0.16, body_section(w - 0.01, 0.25, 0.66, w - 0.12, 0.77, -0.01, r=0.05)),
        (-0.33, body_section(w, 0.23, 0.75, w - 0.12, 0.85, -0.12, flare=0.02, r=0.05)),
        (0.33, body_section(w, 0.22, 0.75, w - 0.12, 0.85, -0.12, flare=0.02, r=0.05)),
        (0.95, body_section(w - 0.05, 0.19, 0.64, w - 0.16, 0.75, 0.0, flare=0.02, r=0.05)),
        (1.65, body_section(w - 0.05, 0.18, 0.62, w - 0.17, 0.74, 0.0, flare=0.02, r=0.05)),
        (2.18, body_section(w - 0.02, 0.18, 0.74, w - 0.15, 0.84, -0.09, flare=0.01, r=0.05)),
        (2.74, body_section(w - 0.04, 0.17, 0.7, w - 0.17, 0.8, -0.1, flare=0.01, r=0.05)),
        (3.05, body_section(w - 0.12, 0.15, 0.47, w - 0.3, 0.55, -0.06, r=0.05)),
        (zf, body_section(w - 0.22, 0.14, 0.3, w - 0.4, 0.34, 0.01, r=0.05)),
    ]
    m.loft(secs, "body", cap_back="rear", cap_front="body")
    add_cabin(
        m,
        [
            (0.3, 0.66, 0.5, 0.74, 1.02),
            (1.0, 0.68, 0.52, 0.74, 1.08),
            (1.55, 0.7, 0.52, 0.74, 1.08),
            (2.25, 0.72, 0.56, 0.72, 0.76),
        ],
        rear_side="body",
    )
    add_mirrors(m, 0.86, 0.82, 2.0)
    # Tampa do motor com aletas pretas.
    for i in range(6):
        z0 = zr + 0.2 + i * 0.16
        m.box(-0.46, 0.46, 0.72, 0.785, z0, z0 + 0.07, "black")
    # Aerofólio: lâmina, placas laterais e colunas.
    m.box(-0.98, 0.98, 0.94, 1.0, zr + 0.0, zr + 0.34, "body", {"back": "body", "bottom": "black"})
    m.box(-0.96, 0.96, 1.0, 1.015, zr + 0.0, zr + 0.06, "carbon")
    for side in (-1, 1):
        m.box(side * 0.98 - 0.03, side * 0.98 + 0.03, 0.82, 1.05, zr - 0.02, zr + 0.4, "carbon")
        m.box(side * 0.36 - 0.03, side * 0.36 + 0.03, 0.7, 0.94, zr + 0.1, zr + 0.22, "black")
    add_wheels(m, 0.97, 0.27, 2.5, 0.27, phase, rim=0.76, spokes=10)
    z = zr - 0.012
    # Grade de ventilação preta de ponta a ponta.
    m.rear_poly([(-0.96, 0.44), (0.96, 0.44), (0.96, 0.66), (-0.96, 0.66)], z, "black")
    for i in range(9):
        x = -0.4 + i * 0.1
        m.rear_poly([(x - 0.012, 0.46), (x + 0.012, 0.46), (x + 0.012, 0.56), (x - 0.012, 0.56)], z - 0.003, "fin")
    rear = []
    # Lanternas em C (contorno fino de LED).
    c_out = [(0.56, 0.52), (0.92, 0.52), (0.92, 0.65), (0.56, 0.65)]
    m.rear_pair(c_out, z - 0.003, "l3")
    m.rear_pair([(0.6, 0.535), (0.9, 0.535), (0.9, 0.555), (0.6, 0.555)], z - 0.006, "l1")
    m.rear_pair([(0.6, 0.615), (0.9, 0.615), (0.9, 0.635), (0.6, 0.635)], z - 0.006, "l1")
    m.rear_pair([(0.58, 0.535), (0.61, 0.535), (0.61, 0.635), (0.58, 0.635)], z - 0.006, "l1")
    m.rear_pair([(0.64, 0.565), (0.88, 0.565), (0.88, 0.605), (0.64, 0.605)], z - 0.006, "l2")
    for side in (-1, 1):
        rear.append((side * 0.74, 0.585))
    plate(m, 0.39, z, 0.18)
    m.box(-0.68, 0.68, 0.38, 0.44, zr - 0.05, zr + 0.15, "body", {"bottom": "black"})
    rear_valance(m, zr)
    exhausts = [(-0.1, 0.39), (0.1, 0.39)]
    for x, y in exhausts:
        pipe(m, x, y, zr - 0.07, r=0.075)
    return m, rear, exhausts


MODELS = [("sport", model_sport), ("gt", model_gt), ("muscle", model_muscle), ("wedge", model_wedge)]


SHADE_BIAS = {"sport": 0.1}  # modelos com sombreado mais escuro (mais volume)
_bias = 0.0


def shade(mat, n):
    """Cor final (RGB) de um material com a normal [param n] da câmera."""
    lit = float(np.dot(n, LIGHT))
    if mat in ("body", "rear"):
        lit -= _bias
    if mat in ("body", "rear"):
        if mat == "rear":
            lit = min(lit, 0.62)
        levels = [0.84, 0.62, 0.34, 0.08]
        for i, t in enumerate(levels):
            if lit > t:
                return B[i]
        return B[4]
    if mat in ("glass", "glass_rear"):
        return FIXED["glass"] if lit > 0.45 else FIXED["glass_lo"]
    if mat == "tire":
        return FIXED["tire_hi"] if lit > 0.7 else FIXED["tire"] if lit > 0.3 else FIXED["tire_lo"]
    if mat == "carbon":
        return FIXED["carbon_hi"] if lit > 0.7 else FIXED["carbon"]
    if mat in UNDER:
        hi, mid, lo = UNDER[mat]
        return hi if lit > 0.6 else mid if lit > 0.2 else lo
    return FIXED[mat]


def render(mesh, yaw_deg):
    """Renderiza o modelo num quadro FW x FH; devolve matriz RGBA (FH, FW, 4)."""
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


def _keys(rgb):
    return (rgb[..., 0].astype(np.int64) << 16) | (rgb[..., 1].astype(np.int64) << 8) | rgb[..., 2]


LAMP_KEYS = [(c[0] << 16) | (c[1] << 8) | c[2] for c in LAMPS]


def downsample(color, filled):
    """Reduz SSxSS para 1 px pela cor mais comum (lanternas pesam mais)."""
    blocks = _keys(color).reshape(FH, SS, FW, SS).transpose(0, 2, 1, 3).reshape(FH, FW, SS * SS)
    fb = filled.reshape(FH, SS, FW, SS).transpose(0, 2, 1, 3).reshape(FH, FW, SS * SS)
    blocks = np.where(fb, blocks, -1)
    counts = (blocks[..., :, None] == blocks[..., None, :]).sum(-1).astype(float)
    weight = np.where(np.isin(blocks, LAMP_KEYS), 1.6, 1.0)
    counts = np.where(blocks < 0, -1.0, counts * weight)
    best = np.take_along_axis(blocks, counts.argmax(-1)[..., None], -1)[..., 0]
    cover = fb.sum(-1) * 2 >= SS * SS
    out = np.zeros((FH, FW, 4), np.uint8)
    out[..., 0] = (best >> 16) & 255
    out[..., 1] = (best >> 8) & 255
    out[..., 2] = best & 255
    out[..., 3] = np.where(cover, 255, 0)
    solid = out[..., 3] > 0
    # Nada pode encostar na borda: o carro sairia cortado no jogo.
    border = solid.copy()
    border[2:-2, 2:-2] = False
    if border.any():
        y, x = np.argwhere(border)[0]
        raise SystemExit(f"carro encosta na borda do quadro em ({x}, {y}): aumente FW/FH")
    # Contorno escuro de 1 px por fora.
    near = np.zeros_like(solid)
    near[1:, :] |= solid[:-1, :]
    near[:-1, :] |= solid[1:, :]
    near[:, 1:] |= solid[:, :-1]
    near[:, :-1] |= solid[:, 1:]
    ring = near & ~solid
    out[ring] = INK + (255,)
    return out


def majority_mips(img):
    """Mipmaps por voto (cor mais comum de cada bloco 2x2, como no jogo
    antes): as cores-marcador continuam exatas nos carros distantes."""
    levels = []
    cur = img
    while cur.shape[0] > 1 or cur.shape[1] > 1:
        h, w = cur.shape[:2]
        dh, dw = max(1, h >> 1), max(1, w >> 1)
        keys = cur.view(np.uint32)[..., 0] if cur.flags["C_CONTIGUOUS"] else np.ascontiguousarray(cur).view(np.uint32)[..., 0]
        samples = []
        for k in range(4):
            ys = np.minimum(np.arange(dh) * 2 + (k >> 1), h - 1)
            xs = np.minimum(np.arange(dw) * 2 + (k & 1), w - 1)
            samples.append(keys[ys][:, xs])
        s = np.stack(samples, -1)  # (dh, dw, 4)
        alpha = (s >> 24) & 255
        opaque = alpha > 0
        s_masked = np.where(opaque, s, 0)
        cnt = (s_masked[..., :, None] == s_masked[..., None, :]).sum(-1)
        cnt = np.where(opaque, cnt, -1)
        # Empate: o primeiro a atingir a maior contagem (como o laço antigo).
        best = np.take_along_axis(s, cnt.argmax(-1)[..., None], -1)[..., 0]
        best = np.where(opaque.sum(-1) >= 2, best, 0).astype(np.uint32)
        cur = best.view(np.uint8).reshape(dh, dw, 4)
        levels.append(cur)
    return levels


def body_point(x, y):
    """Posição (x, y) de um ponto da carroceria depois de rebaixar e achatar."""
    return x * FLAT_WIDEN, FLAT_PIVOT + (y - BODY_DROP - FLAT_PIVOT) * FLATTEN


def lower_body(mesh):
    """Rebaixa e achata tudo menos as rodas (suspensão mais baixa, perfil
    mais baixo e largo) e abre as caixas de roda na lataria."""
    for i, (a, b, c, mat) in enumerate(mesh.tris):
        if mat not in WHEEL_MATS:
            pts = []
            for p in (a, b, c):
                x, y = body_point(p[0], p[1])
                pts.append(np.array([x, y, p[2]], float))
            mesh.tris[i] = (pts[0], pts[1], pts[2], mat)
    cut_wheel_wells(mesh)


def split_poly(poly, axis, offset):
    """Corta um polígono 3D pelo plano dot(p, axis) = offset; devolve as
    partes (dentro, fora), sendo dentro o lado menor ou igual a offset."""
    inside, outside = [], []
    d = [float(np.dot(p, axis)) - offset for p in poly]
    for i, p in enumerate(poly):
        j = (i + 1) % len(poly)
        if d[i] <= 0:
            inside.append(p)
        if d[i] >= 0:
            outside.append(p)
        if d[i] * d[j] < 0:
            cut = p + (poly[j] - p) * (d[i] / (d[i] - d[j]))
            inside.append(cut)
            outside.append(cut)
    return inside, outside


def body_half_width(tris, y, z):
    """Meia largura da lataria na altura y e profundidade z (None se fora)."""
    best = None
    for a, b, c, _ in tris:
        den = (b[1] - c[1]) * (a[2] - c[2]) + (c[2] - b[2]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (z - c[2]) + (c[2] - b[2]) * (y - c[1])) / den
        v = ((c[1] - a[1]) * (z - c[2]) + (a[2] - c[2]) * (y - c[1])) / den
        if min(u, v, 1 - u - v) >= -1e-6:
            x = u * a[0] + v * b[0] + (1 - u - v) * c[0]
            best = x if best is None else max(best, x)
    return best


def cut_wheel_wells(mesh):
    """Recorta a lataria em volta de cada roda (meia-lua em cima, reta até o
    chão) e forra o vão por dentro com preto."""
    for zc, r, x_in, _ in mesh.wheels:
        x_in -= 0.04
        rad, yc = r + WELL_GAP, r - WELL_DROP
        body = [t for t in mesh.tris if t[3] == "body"]
        wheel = [t for t in mesh.tris if t[3] in WHEEL_MATS]
        rest = [t for t in mesh.tris if t[3] not in WHEEL_MATS]
        arc = [math.pi * k / WELL_SIDES for k in range(WELL_SIDES + 1)]
        rim = [(yc + rad * math.sin(a), zc + rad * math.cos(a)) for a in arc]
        for side in (-1, 1):
            # Planos que delimitam o vão: (normal para fora, distância).
            planes = [
                (np.array([-side, 0.0, 0.0]), -x_in),
                (np.array([0.0, 0.0, 1.0]), zc + rad),
                (np.array([0.0, 0.0, -1.0]), rad - zc),
            ]
            for a0, a1 in zip(arc, arc[1:]):
                am = (a0 + a1) / 2
                n = np.array([0.0, math.sin(am), math.cos(am)])
                planes.append((n, float(np.dot(n, (0, yc, zc))) + rad * math.cos((a1 - a0) / 2)))
            kept = []
            for tri in rest:
                pts = np.array(tri[:3])
                if any((pts @ n - d).min() >= 0 for n, d in planes):
                    kept.append(tri)
                    continue
                poly = list(tri[:3])
                for n, d in planes:
                    poly, out = split_poly(poly, n, d)
                    kept += [(out[0], out[i], out[i + 1], tri[3]) for i in range(1, len(out) - 1)]
                    if len(poly) < 3:
                        break
            rest = kept
        # Forro: do fundo do vão até a lataria, sem passar da borda de baixo.
        low = min(p[1] for t in body for p in t[:3] if abs(p[2] - zc) < rad + 0.2)
        path = [(low, zc + rad)] + rim + [(low, zc - rad)]
        edge = [body_half_width(body, max(y, low + 0.03), z) or x_in for y, z in path]
        lining = Mesh()
        for side in (-1, 1):
            lining.poly([(side * x_in, y, z) for y, z in path], "black")
            for (y0, z0), (y1, z1), e0, e1 in zip(path, path[1:], edge, edge[1:]):
                lining.quad(
                    (side * x_in, y0, z0), (side * e0, y0, z0), (side * e1, y1, z1), (side * x_in, y1, z1), "black"
                )
        mesh.tris = rest + lining.tris + wheel


def body_floor(tris, x, z):
    """Altura da parte de baixo da lataria em (x, z) (None se fora)."""
    best = None
    for a, b, c, _ in tris:
        den = (b[2] - c[2]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[2] - c[2])
        if abs(den) < 1e-9:
            continue
        u = ((b[2] - c[2]) * (x - c[0]) + (c[0] - b[0]) * (z - c[2])) / den
        v = ((c[2] - a[2]) * (x - c[0]) + (a[0] - c[0]) * (z - c[2])) / den
        if min(u, v, 1 - u - v) >= -1e-6:
            y = u * a[1] + v * b[1] + (1 - u - v) * c[1]
            best = y if best is None else min(best, y)
    return best


def rod(m, p0, p1, r, mat, sides=6):
    """Barra cilíndrica (prisma) de p0 a p1."""
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = p1 - p0
    d /= np.linalg.norm(d)
    u = np.cross(d, [0.0, 1.0, 0.0] if abs(d[1]) < 0.9 else [1.0, 0.0, 0.0])
    u /= np.linalg.norm(u)
    v = np.cross(d, u)
    ring = [u * math.cos(2 * math.pi * k / sides) + v * math.sin(2 * math.pi * k / sides) for k in range(sides)]
    for k in range(sides):
        a, b = ring[k] * r, ring[(k + 1) % sides] * r
        m.quad(p0 + a, p1 + a, p1 + b, p0 + b, mat)
    m.poly([p0 + q * r for q in reversed(ring)], mat)
    m.poly([p1 + q * r for q in ring], mat)


def add_underbody(mesh, exhausts):
    """Detalha a parte de baixo para a capotagem: assoalho escuro, longarinas,
    travessas, motor e câmbio, cardã, diferencial, semieixos, braços de
    suspensão, tanque e escapamento com catalisador e abafador. Usa a
    malha já rebaixada (lower_body) e os escapamentos já em body_point."""
    body = [t for t in mesh.tris if t[3] == "body"]
    zs = [p[2] for t in body for p in t[:3]]
    zr, zf = min(zs), max(zs)
    (zb, r, x_in, _), (zfa, _, _, _) = sorted(mesh.wheels)[0], sorted(mesh.wheels)[-1]
    # Faces da lataria deitadas e rentes ao chão viram assoalho escuro (o
    # sentido dos triângulos varia, então vale a altura e não a normal).
    for i, (a, b, c, mat) in enumerate(mesh.tris):
        if mat == "body" and max(a[1], b[1], c[1]) < 0.3:
            n = np.cross(b - a, c - a)
            nn = np.linalg.norm(n)
            if nn > 0 and abs(n[1]) / nn > 0.75:
                mesh.tris[i] = (a, b, c, "under")

    def floor(x, z):
        y = body_floor(body, x, z)
        return 0.15 if y is None else y

    def slab(x0, x1, z0, z1, drop, mat):
        """Peça presa no assoalho, descendo [param drop] metros."""
        y = min(floor(x, z) for x in (x0, x1, (x0 + x1) / 2) for z in (z0, z1, (z0 + z1) / 2))
        y0 = max(0.025, y - drop)
        mesh.box(x0, x1, y0, y + 0.05, z0, z1, mat)
        return y0

    m = mesh
    # Longarinas e travessas.
    for side in (-1, 1):
        x = side * 0.5
        slab(x - 0.045, x + 0.045, zr + 0.2, zf - 0.35, 0.03, "frame")
    for z in (zb + 0.4, (zb + zfa) / 2, zfa - 0.45):
        slab(-0.52, 0.52, z - 0.04, z + 0.04, 0.025, "frame")
    # Motor (cárter) e câmbio na frente; cardã até o diferencial atrás.
    slab(-0.3, 0.3, zfa - 0.2, zfa + 0.5, 0.07, "engine")
    y_gear = slab(-0.17, 0.17, zfa - 0.75, zfa - 0.2, 0.06, "engine")
    y_diff = slab(-0.17, 0.17, zb - 0.16, zb + 0.16, 0.07, "steel")
    rod(m, (0, y_gear + 0.03, zfa - 0.75), (0, y_diff + 0.03, zb + 0.16), 0.035, "steel")
    # Semieixos e braços de suspensão até os cubos das rodas.
    for side in (-1, 1):
        for z, y0 in ((zb, y_diff + 0.03), (zfa, floor(0, zfa) - 0.03)):
            rod(m, (side * 0.17, y0, z), (side * (x_in - 0.02), r * 0.85, z), 0.028, "steel")
            for dz in (-0.28, 0.28):
                rod(m, (side * 0.42, floor(side * 0.42, z + dz) - 0.02, z + dz), (side * (x_in - 0.04), r * 0.6, z), 0.022, "frame")
    # Tanque à frente do eixo traseiro.
    slab(-0.42, 0.42, zb + 0.28, zb + 0.85, 0.045, "tank")
    # Escapamento: das ponteiras ao abafador, catalisador e motor.
    muffler_z0, muffler_z1 = zr + 0.12, zr + 0.6
    y_m = slab(-0.32, 0.32, muffler_z0, muffler_z1, 0.07, "exhaust")
    for x, y in exhausts:
        rod(m, (x, y, zr - 0.02), (x * 0.7, y_m + 0.04, muffler_z0 + 0.05), 0.04, "exhaust")
    xp = 0.25
    y_cat = slab(xp - 0.1, xp + 0.1, (zb + zfa) / 2 - 0.2, (zb + zfa) / 2 + 0.2, 0.065, "exhaust")
    rod(m, (xp, y_m + 0.035, muffler_z1), (xp, y_cat + 0.03, (zb + zfa) / 2 - 0.2), 0.035, "exhaust")
    rod(m, (xp, y_cat + 0.03, (zb + zfa) / 2 + 0.2), (0.18, floor(0.18, zfa - 0.2) - 0.03, zfa - 0.2), 0.035, "exhaust")


def render_phase(job):
    """Todos os ângulos de um modelo numa fase de roda, em 1x e em dobro."""
    mi, ph = job
    global _bias
    name, build = MODELS[mi]
    _bias = SHADE_BIAS.get(name, 0.0)
    mesh, lights, exhausts = build(ph / WHEEL_PHASES)
    lower_body(mesh)
    out = {}
    if ph == 0:
        zr = min(min(p[2] for p in t[:3]) for t in mesh.tris)
        for kind, pts in (("lights", lights), ("exhausts", exhausts)):
            pts = [body_point(x, y) for x, y in pts]
            out[kind] = [[project_point(x, y, zr, yaw) for x, y in pts] for yaw in YAWS]
        print(f"{name}: {len(mesh.tris)} triângulos")
    out["frames"] = [render(mesh, yaw) for yaw in YAWS]
    set_scale(HD)
    out["hd"] = [render(mesh, yaw) for yaw in YAWS]
    set_scale(1)
    return out


def crop_window(frames, grid=CROP):
    """Janela (x0, y0, x1, y1) com o desenho de todos os quadros."""
    used = np.any([f[..., 3] > 0 for f in frames], axis=0)
    ys, xs = np.where(used)
    # Um pixel de folga: na folha em dobro o contorno muda um pouco.
    x0, y0 = (max(int(v.min()) - 1, 0) // grid * grid for v in (xs, ys))
    x1, y1 = (min(-(-(int(v.max()) + 2) // grid) * grid, top) for v, top in ((xs, FW), (ys, FH)))
    return x0, y0, x1, y1


def grid_sheet(frames, window, scale=1):
    """Grade com os quadros recortados, da esquerda para a direita."""
    x0, y0, x1, y1 = (v * scale for v in window)
    w, h = x1 - x0, y1 - y0
    out = np.zeros((h * math.ceil(len(frames) / COLUMNS), w * COLUMNS, 4), np.uint8)
    for i, frame in enumerate(frames):
        edge = frame[..., 3].copy()
        edge[y0:y1, x0:x1] = 0
        if edge.any():
            raise SystemExit(f"o quadro {i} passa do recorte")
        y, x = i // COLUMNS * h, i % COLUMNS * w
        out[y : y + h, x : x + w] = frame[y0:y1, x0:x1]
    return out


def colors_of(img):
    """Cores opacas da imagem, como números 0xRRGGBB."""
    return {int(k) for k in np.unique(_keys(img[img[..., 3] > 0]))}


def indexed(img, palette, step):
    """A imagem num canal só, com o número de cada cor na [param palette]."""
    order = np.array(palette)
    number = np.searchsorted(order, _keys(img)) + 1
    return np.where(img[..., 3] > 0, number * step, 0).astype(np.uint8)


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


def pack_mips(levels):
    """Empilha os níveis 1..n numa imagem só (cada um em x = 0)."""
    w = levels[0].shape[1]
    h = sum(lv.shape[0] for lv in levels)
    out = np.zeros((h, w, 4), np.uint8)
    y = 0
    for lv in levels:
        out[y : y + lv.shape[0], : lv.shape[1]] = lv
        y += lv.shape[0]
    return out


def set_scale(k):
    """Tamanho dos quadros: 1 = o de sempre; 2 = arte em dobro."""
    global FW, FH, ANCHOR, BASE_WIDTH
    FW, FH, ANCHOR, BASE_WIDTH = 176 * k, 72 * k, (88 * k, 62 * k), 80.0 * k


def main():
    jobs = [(mi, ph) for mi in range(len(MODELS)) for ph in range(WHEEL_PHASES)]
    with Pool() as pool:
        parts = pool.map(render_phase, jobs, chunksize=1)
    names = [name for name, _ in MODELS]
    window = crop_window([f for part in parts for f in part["frames"]])
    x0, y0, x1, y1 = window
    sheets = {}
    for mi, name in enumerate(names):
        mine = parts[mi * WHEEL_PHASES : (mi + 1) * WHEEL_PHASES]
        sheet = grid_sheet([f for part in mine for f in part["frames"]], window)
        hd = grid_sheet([f for part in mine for f in part["hd"]], window, HD)
        sheets[name] = {"": sheet, "_hd": hd, "_mips": majority_mips(sheet)}
    palette = sorted(set().union(*(colors_of(s[k]) for s in sheets.values() for k in ("", "_hd"))))
    step = 255 // len(palette)
    levels = sheets[names[0]]["_mips"]
    meta = {
        "frame": [x1 - x0, y1 - y0],
        "anchor": [ANCHOR[0] - x0, ANCHOR[1] - y0],
        "base_width": BASE_WIDTH,
        "frames": len(YAWS),
        "columns": COLUMNS,
        "yaws": YAWS,
        "wheel_frames": WHEEL_PHASES,
        "models": names,
        "palette": [f"{c:06x}" for c in palette],
        "index_step": step,
        "mip_levels": [[int(lv.shape[1]), int(lv.shape[0])] for lv in levels],
    }
    for kind in ("lights", "exhausts"):
        meta[kind] = {name: parts[mi * WHEEL_PHASES][kind] for mi, name in enumerate(names)}
    for name, kinds in sheets.items():
        kinds["_mips"] = pack_mips(kinds["_mips"])
        for suffix, img in kinds.items():
            Image.fromarray(indexed(img, palette, step)).save(ROOT / (OUT % (name, suffix)), optimize=True)
    META.write_text(json.dumps(meta, ensure_ascii=False, separators=(",", ":")) + "\n")
    print(
        f"{len(names)} modelos x {WHEEL_PHASES} fases de roda x {len(YAWS)} ângulos "
        f"de {x1 - x0}x{y1 - y0}; {len(palette)} cores, {len(levels)} mipmaps"
    )
    if "--preview" in sys.argv:
        preview(np.concatenate([s[""] for s in sheets.values()]), Path(sys.argv[sys.argv.index("--preview") + 1]))


def preview(sheet, path):
    """Folha recolorida (vermelho, azul...), para conferir o desenho. Os modelos
    vêm um embaixo do outro, com a mesma altura."""
    colors = ["ff4a1c", "1e9bd7", "2f3a46", "f4c430"]
    img = sheet.copy()
    rgb = img[..., :3].astype(int)
    for mi in range(len(MODELS)):
        base = np.array([int(colors[mi % 4][i : i + 2], 16) for i in (0, 2, 4)])
        rows = len(img) // len(MODELS)
        r0, r1 = mi * rows, (mi + 1) * rows
        part = rgb[r0:r1]
        for k, mark in enumerate(B):
            sel = np.all(part == mark, -1)
            f = [1.35, 1.12, 0.9, 0.66, 0.45][k]
            part[sel] = np.clip(base * f + (40 if k == 0 else 0), 0, 255)
        for mark, col in zip(LAMPS, [(255, 120, 90), (220, 30, 30), (120, 16, 16)]):
            part[np.all(part == mark, -1)] = col
        rgb[r0:r1] = part
    img[..., :3] = rgb
    bg = np.zeros_like(img)
    bg[..., :3] = (90, 96, 104)
    bg[..., 3] = 255
    a = img[..., 3:4] / 255.0
    bg[..., :3] = (img[..., :3] * a + bg[..., :3] * (1 - a)).astype(np.uint8)
    Image.fromarray(bg).save(path)


if __name__ == "__main__":
    main()
