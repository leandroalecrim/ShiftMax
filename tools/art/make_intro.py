#!/usr/bin/env python3
"""Gera a arte da cena de abertura (IntroCutscene), a partir dos mesmos
modelos 3D dos carros (make_cars.py) e com as cores-marcador, que o jogo pinta.

Saídas, em game/assets/sprites:
  intro_cars.png   os carros de lado, pequenos: um modelo por linha, uma fase
                   de roda por coluna (CAR_W x CAR_H)
  intro_close.png  close da dianteira do carro inicial, com a caixa de roda
                   vazada (a roda vai por baixo); o eixo
                   dianteiro fica em CLOSE_AXLE
  intro_wheel.png  a roda do close em WHEEL_FRAMES fases (um raio até o outro)
  intro_front.png  o carro inicial visto de frente, com os faróis apagados

Uso: python3 tools/art/make_intro.py
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_sides as sides  # noqa: E402
import make_cars as mc  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
CAR_W, CAR_H, CAR_PPM = 180, 58, 30.0
CAR_ANCHOR = (129, 51)  # eixo traseiro no chão
CLOSE_W, CLOSE_H, CLOSE_PPM = 640, 200, 210.0
CLOSE_AXLE = (320, 130)
WHEEL_BASE = 2.6  # model_sport
WHEEL_R = 0.28  # model_sport
WHEEL_SIZE, WHEEL_FRAMES, SPOKES = 128, 8, 5
FRONT_W, FRONT_H, FRONT_PPM = 220, 130, 78.0
FRONT_ANCHOR = (110, 108)
DARK = (24, 24, 30, 255)

# Dianteira do carro inicial (nos outros sprites ela nunca aparece).
mc.FIXED.update(
    {
        "lamp": (122, 136, 158),
        "lamp_hi": (188, 202, 220),
        "grille": (18, 18, 24),
        "grille_hi": (52, 54, 64),
    }
)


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


def close_body():
    # Renderiza o carro inteiro e recorta em volta do eixo dianteiro.
    w, h = 1120, 420
    rear = (840, 340)
    setup(w, h, rear, CLOSE_PPM, 3, 14.0, "sport")
    mesh = mc.model_sport(0.0)[0]
    mc.lower_body(mesh)
    body = mc.render(sides._split(mesh, lambda t: t[3] not in mc.WHEEL_MATS), sides.YAW)
    # A lateral fica ~1 m à frente do centro: a perspectiva aumenta um pouco.
    near = 14.0 / (14.0 - 0.95)
    ax = round(rear[0] - WHEEL_BASE * CLOSE_PPM * near)
    ay = round(rear[1] - WHEEL_R * CLOSE_PPM * near)
    x0, y0 = ax - CLOSE_AXLE[0], ay - CLOSE_AXLE[1]
    out = np.zeros((CLOSE_H, CLOSE_W, 4), np.uint8)
    part = body[max(y0, 0) : y0 + CLOSE_H, max(x0, 0) : x0 + CLOSE_W]
    oy, ox = max(-y0, 0), max(-x0, 0)
    out[oy : oy + part.shape[0], ox : ox + part.shape[1]] = part
    # Abertura do para-lama: transparente, porque a roda é desenhada antes da
    # lataria e aparece por ela, com o topo do pneu coberto.
    yy, xx = np.mgrid[0:CLOSE_H, 0:CLOSE_W]
    dx = xx - CLOSE_AXLE[0]
    dy = yy - (CLOSE_AXLE[1] + mc.WELL_DROP * CLOSE_PPM * near)
    rad = (WHEEL_R + mc.WELL_GAP) * CLOSE_PPM * near
    dist = np.where(dy < 0, np.hypot(dx, dy), np.abs(dx)) - rad
    solid = out[..., 3] > 0
    ink = np.all(out[..., :3] == mc.INK, -1)
    # Borda dobrada do para-lama: pega luz em cima e fica escura nos lados.
    lip = solid & ~ink & (dist >= 0) & (dist < 4)
    top = dy < -0.55 * rad
    out[lip & top] = mc.B[0] + (255,)
    out[lip & ~top] = mc.B[3] + (255,)
    out[solid & (dist < 0)] = 0
    # Sombra do para-lama sobre o pneu, em degraus, sumindo para os lados.
    fade = np.clip(-dy / rad * 1.6, 0, 1)
    for depth, alpha in ((17, 90), (10, 160), (4, 235)):
        out[solid & (dist < 0) & (dist >= -depth * fade) & (dy < 0)] = (8, 8, 12, alpha)
    # Detalhes que só o close mostra: vinco da porta, saída de ar e farol.
    img = Image.fromarray(out, "RGBA")
    d = ImageDraw.Draw(img)
    seam = mc.B[4] + (255,)
    d.line([(446, 82), (438, 120), (446, 168)], fill=seam)
    for k in range(3):
        y = 122 + k * 8
        d.polygon([(398 + k, y), (428 - k * 3, y - 3), (426 - k * 3, y + 1), (400 + k, y + 4)], fill=DARK)
    d.polygon([(140, 128), (186, 113), (190, 119), (146, 136)], fill=mc.FIXED["grille"] + (255,))
    d.polygon([(146, 129), (184, 116), (186, 119), (149, 133)], fill=mc.FIXED["lamp"] + (255,))
    d.line([(150, 129), (183, 118)], fill=mc.FIXED["lamp_hi"] + (255,))
    return np.array(img)


def wheel(phase):
    """Roda em alta definição, com pneu, aro, raios duplos e freio."""
    ss = 4
    n = WHEEL_SIZE * ss
    c = n / 2
    img = Image.new("RGBA", (n, n))
    d = ImageDraw.Draw(img)

    def disc(r, color):
        r *= ss
        d.ellipse([c - r, c - r, c + r - 1, c + r - 1], fill=color + (255,))

    def at(r, a):
        return (c + r * ss * math.cos(a), c + r * ss * math.sin(a))

    fixed = mc.FIXED
    step = 2 * math.pi / SPOKES
    off = -step * phase  # o carro anda para a esquerda
    disc(63, mc.INK)
    disc(62, fixed["tire_side"])
    # Sulcos da banda na borda e filete claro na lateral do pneu.
    for k in range(40):
        a = 2 * math.pi * k / 40 + off
        d.line([at(58.5, a), at(62, a)], fill=fixed["groove"] + (255,), width=2 * ss)
    disc(57, fixed["tire_lo"])
    disc(55.5, fixed["tire_side"])
    disc(47, fixed["rim_lo"])
    disc(46, fixed["rim_hi"])
    disc(44, fixed["rim"])
    disc(41.5, fixed["rim_dark"])
    # Disco de freio e pinça (parados).
    disc(31, fixed["chrome_lo"])
    disc(29.5, (98, 102, 114))
    for k in range(18):
        x, y = at(24, 2 * math.pi * k / 18 + off)
        d.rectangle([x - ss, y - ss, x + ss, y + ss], fill=fixed["rim_dark"] + (255,))
    cal = [at(36, a) for a in np.linspace(-0.55, 0.55, 9)]
    cal += [at(21, a) for a in np.linspace(0.55, -0.55, 9)]
    d.polygon(cal, fill=fixed["caliper"] + (255,))
    for s in range(SPOKES):
        for dv, mat, dark in ((-0.17, "rim_hi", "rim"), (0.17, "rim", "rim_lo")):
            a = s * step + off + dv
            d.polygon([at(8, a - 0.5), at(43, a - 0.07), at(43, a + 0.07), at(8, a + 0.5)], fill=fixed[mat] + (255,))
            d.polygon([at(8, a + 0.2), at(43, a + 0.03), at(43, a + 0.07), at(8, a + 0.5)], fill=fixed[dark] + (255,))
    disc(11, fixed["rim_lo"])
    disc(10, fixed["rim"])
    disc(6, fixed["rim_dark"])
    for k in range(SPOKES):
        x, y = at(8, k * step + off)
        d.rectangle([x - ss / 2, y - ss / 2, x + ss / 2, y + ss / 2], fill=fixed["rim_dark"] + (255,))
    # Uma amostra por pixel: bordas nítidas e paleta fechada.
    return np.array(img)[ss // 2 :: ss, ss // 2 :: ss]


def front():
    setup(FRONT_W, FRONT_H, FRONT_ANCHOR, FRONT_PPM, 4, 14.0, "sport")
    mesh = mc.model_sport(0.0)[0]
    z = 3.55 + 0.012  # bico (model_sport)
    for side in (-1, 1):

        def p(pts, dz, mat, side=side):
            mesh.poly([(side * x, y, z + dz) for x, y in pts], mat)

        p([(0.3, 0.4), (0.72, 0.43), (0.7, 0.53), (0.34, 0.49)], 0, "grille")
        p([(0.35, 0.415), (0.69, 0.44), (0.67, 0.51), (0.38, 0.475)], 0.004, "lamp")
        p([(0.42, 0.465), (0.66, 0.487), (0.66, 0.503), (0.42, 0.478)], 0.008, "lamp_hi")
        p([(0.52, 0.22), (0.72, 0.24), (0.7, 0.35), (0.56, 0.35)], 0, "grille")
    mesh.poly([(-0.46, 0.22, z), (0.46, 0.22, z), (0.4, 0.36, z), (-0.4, 0.36, z)], "grille")
    mesh.poly([(-0.44, 0.285, z + 0.004), (0.44, 0.285, z + 0.004), (0.43, 0.3, z + 0.004), (-0.43, 0.3, z + 0.004)], "grille_hi")
    mesh.box(-0.8, 0.8, 0.17, 0.2, 3.3, 3.64, "black")
    mc.lower_body(mesh)
    return mc.render(mesh, 180.0)


def main():
    parts = {
        "intro_cars": small_cars(),
        "intro_close": close_body(),
        "intro_wheel": np.concatenate([wheel(k / WHEEL_FRAMES) for k in range(WHEEL_FRAMES)], axis=1),
        "intro_front": front(),
    }
    for name, data in parts.items():
        Image.fromarray(data, "RGBA").save(OUT / f"{name}.png", optimize=True)
        print(f"{name}: {data.shape[1]}x{data.shape[0]}")


if __name__ == "__main__":
    main()
