"""O que fica largado na pista e as pombas, para o atlas de make_scenery.py.

Vistos de perto, têm pixels menores que o cenário. As pombas têm quadros extras
em FRAMES: ciscando e quatro da batida de asas.
"""
import math
import random

UNIT = 4.0
SIZES = {
    "tire_scrap": (440, 130), "fallen_branch": (900, 340), "traffic_cone": (230, 330), "market_crate": (360, 250),
    "old_sofa": (760, 400), "landslide": (1500, 520), "pigeon": (190, 160),
}
FRAMES = ("pigeon_peck", "pigeon_fly0", "pigeon_fly1", "pigeon_fly2", "pigeon_fly3")
INK = (18, 20, 26)


def pixel_size(kind):
    w, h = SIZES[kind.split("_")[0] if kind in FRAMES else kind]
    unit = 8.0 if kind == "landslide" else UNIT
    return max(3, round(w / unit)), max(3, round(h / unit))


def draw(c, kind, w, h, hexc, ramp, shade):
    """Desenha [kind] no Canvas; False se não é um destes."""
    if kind not in SIZES and kind not in FRAMES:
        return False
    rng = random.Random(kind)
    if kind.startswith("pigeon"):
        _pigeon(c, w, h, kind.partition("_")[2], hexc, ramp)
    else:
        {
            "tire_scrap": _tire, "fallen_branch": _branch, "traffic_cone": _cone, "market_crate": _crate,
            "old_sofa": _sofa, "landslide": _landslide,
        }[kind](c, w, h, rng, hexc, ramp, shade)
    return True


def _tire(c, w, h, rng, hexc, ramp, shade):
    """Banda de rodagem solta: uma tira curva, com os sulcos e os arames na ponta."""
    rubber = ramp(hexc("3a3a3e"))
    for i in range(int(w * 0.94)):
        t = i / (w * 0.94)
        top = h * (0.62 - 0.55 * math.sin(math.pi * min(t * 1.25, 1.0)) ** 1.5 - 0.3 * max(0.0, t - 0.8))
        thick = h * (0.3 + 0.08 * math.sin(t * 9))
        for y in range(int(top), int(min(top + thick, h - 1)) + 1):
            k = (y - top) / thick
            groove = i % 7 < 2 and k < 0.6
            c.set(w * 0.03 + i, y, rubber[4] if groove or k > 0.8 else rubber[0] if k < 0.2 else rubber[2])
    for k in range(5):
        c.line(w * 0.94, h * (0.45 + k * 0.08), w - 1, h * (0.3 + k * 0.14), hexc("9aa0a8"))
    c.poly([(w * 0.1, h - 1), (w * 0.2, h * 0.74), (w * 0.34, h * 0.8), (w * 0.4, h - 1)], rubber[1])
    c.poly([(w * 0.22, h - 1), (w * 0.27, h * 0.84), (w * 0.35, h * 0.85), (w * 0.4, h - 1)], rubber[4])


def _branch(c, w, h, rng, hexc, ramp, shade):
    """Galho caído atravessado, com a casca partida e as folhas para cima."""
    bark, leaf = ramp(hexc("7a5634")), ramp(hexc("3f8f3a"))
    c.line(w * 0.03, h * 0.82, w * 0.55, h * 0.74, bark[3], 9)
    c.line(w * 0.03, h * 0.79, w * 0.55, h * 0.71, bark[1], 4)
    c.ball(w * 0.03, h * 0.8, h * 0.07, ramp(hexc("d9b27c")))
    for x0, x1, y1 in ((0.3, 0.42, 0.2), (0.42, 0.62, 0.1), (0.5, 0.86, 0.3), (0.52, 0.94, 0.7), (0.24, 0.2, 0.42)):
        c.line(w * x0, h * 0.76, w * x1, h * y1, bark[3], 4)
        c.line(w * x0, h * 0.75, w * x1, h * y1, bark[2], 2)
    spots = [(rng.gauss(0.68, 0.13), rng.uniform(0.18, 0.86)) for _ in range(46)] + [(0.2, 0.38), (0.42, 0.2), (0.38, 0.3)]
    for x, y in sorted(spots, key=lambda p: p[1]):
        c.ball(w * min(max(x, 0.1), 0.95), h * y, rng.uniform(4, 8), leaf, rng, 0.25)
    for _ in range(40):
        x, y = rng.gauss(0.68, 0.14) * w, rng.uniform(0.15, 0.85) * h
        c.line(x, y, x + 4, y - 2, rng.choice(leaf[:2]), 2)


def _cone(c, w, h, rng, hexc, ramp, shade):
    orange, white = ramp(hexc("ee6a1e")), ramp(hexc("eceae2"))
    m = w / 2
    c.poly([(1, h - 1), (w * 0.08, h * 0.87), (w * 0.92, h * 0.87), (w - 1, h - 1)], orange[3])
    c.rect(w * 0.1, h * 0.87, w * 0.9, h * 0.9, orange[1])
    for y in range(int(h * 0.03), int(h * 0.9)):
        t = y / h
        half = w * (0.05 + 0.29 * t)
        col = white if 0.3 < t < 0.45 or 0.58 < t < 0.71 else orange
        for x in range(int(m - half), int(m + half) + 1):
            u = (x - m) / half
            c.set(x, y, col[0 if u < -0.55 else 2 if u < 0.35 else 3 if u < 0.75 else 4])
    for x, y in ((0.36, 0.76), (0.55, 0.52), (0.6, 0.8)):  # arranhões
        c.line(w * x, h * y, w * x + 5, h * y + 3, orange[4])


def _crate(c, w, h, rng, hexc, ramp, shade):
    """Caixote de feira de ripas, com tomates."""
    wood = ramp(hexc("cf9f5e"))
    red = ramp(hexc("d8402f"))
    for x in range(6):
        c.ball(w * (0.17 + x * 0.13), h * (0.3 + 0.05 * (x % 2)), h * 0.14, red)
        c.rect(w * (0.17 + x * 0.13), h * 0.17, w * (0.17 + x * 0.13) + 2, h * 0.19, hexc("3f8f3a"))
    c.rect(w * 0.05, h * 0.42, w * 0.95, h * 0.94, hexc("5a3d20"))
    for k in range(3):
        y = 0.38 + k * 0.2
        tone = wood[(1, 2, 1)[k]]
        c.rect(w * 0.03, h * y, w * 0.97, h * (y + 0.14), tone)
        c.rect(w * 0.03, h * y, w * 0.97, h * y, wood[0])
        c.rect(w * 0.03, h * (y + 0.14), w * 0.97, h * (y + 0.14), wood[4])
        for _ in range(4):
            x = rng.uniform(0.1, 0.8) * w
            c.rect(x, h * (y + 0.07), x + rng.uniform(4, 12), h * (y + 0.07), wood[3])
    for x in (0.03, 0.47, 0.89):
        c.rect(w * x, h * 0.34, w * (x + 0.08), h - 1, wood[2])
        c.rect(w * (x + 0.07), h * 0.34, w * (x + 0.08), h - 1, wood[4])
        for y in (0.44, 0.64, 0.84):
            c.rect(w * (x + 0.03), h * y, w * (x + 0.03) + 1, h * y + 1, INK)


def _sofa(c, w, h, rng, hexc, ramp, shade):
    """Sofá velho, rasgado, com a espuma para fora e uma almofada caída."""
    cloth, foam, wood = ramp(hexc("a2553f")), ramp(hexc("ecd9a4")), ramp(hexc("5b3b22"))
    for x in (0.1, 0.86):
        c.rect(w * x, h * 0.9, w * (x + 0.05), h - 1, wood[2])
    c.poly([(w * 0.1, h * 0.12), (w * 0.88, h * 0.06), (w * 0.9, h * 0.62), (w * 0.1, h * 0.62)], cloth[2])
    c.poly([(w * 0.1, h * 0.12), (w * 0.88, h * 0.06), (w * 0.88, h * 0.13), (w * 0.1, h * 0.19)], cloth[0])
    c.rect(w * 0.1, h * 0.74, w * 0.9, h * 0.91, cloth[3])
    for x0, x1, dy in ((0.13, 0.49, 0.0), (0.51, 0.87, 0.03)):
        c.rect(w * x0, h * (0.55 + dy), w * x1, h * 0.77, cloth[1])
        c.rect(w * x0, h * (0.55 + dy), w * x1, h * (0.58 + dy), cloth[0])
        c.rect(w * x0, h * 0.75, w * x1, h * 0.77, cloth[4])
    c.rect(w * 0.49, h * 0.12, w * 0.5, h * 0.76, cloth[4])
    for x0 in (0.02, 0.86):  # braços
        c.rect(w * x0, h * 0.42, w * (x0 + 0.12), h * 0.92, cloth[2])
        c.ball(w * (x0 + 0.06), h * 0.42, w * 0.06, cloth)
        c.rect(w * (x0 + 0.1), h * 0.44, w * (x0 + 0.12), h * 0.92, cloth[4])
    c.poly([(w * 0.24, h * 0.22), (w * 0.33, h * 0.28), (w * 0.38, h * 0.46), (w * 0.27, h * 0.42)], foam[2])
    c.poly([(w * 0.26, h * 0.26), (w * 0.31, h * 0.29), (w * 0.33, h * 0.37), (w * 0.28, h * 0.36)], foam[0])
    c.poly([(w * 0.62, h * 0.62), (w * 0.76, h * 0.6), (w * 0.72, h * 0.7)], foam[1])
    for _ in range(26):
        x, y = rng.uniform(0.14, 0.84), rng.uniform(0.2, 0.52)
        c.rect(w * x, h * y, w * x + 3, h * y + 1, cloth[rng.choice((1, 3, 3))])


def _landslide(c, w, h, rng, hexc, ramp, shade):
    """Queda de barreira: terra que desceu do barranco, com raízes e mato."""
    earth, leaf = ramp(hexc("a0683e")), ramp(hexc("4c8f3f"))
    for x in range(w):
        u = 1 - x / w  # desce para o lado da pista
        top = h * (1 - 0.86 * math.sin(math.pi * min(u * 0.62 + 0.38, 1.0)) ** 0.8 * min(1.0, (1 - u) * 6 + 0.02))
        top += 2.2 * math.sin(x * 0.31) + 1.6 * math.sin(x * 0.83)
        for y in range(max(int(top), 0), h):
            k = (y - top) / max(h - top, 1)
            c.set(x, y, earth[0] if k < 0.06 else earth[1] if k < 0.3 else earth[2] if k < 0.75 else earth[3])
    for _ in range(80):
        x, y = rng.uniform(0.05, 0.92) * w, rng.uniform(0.35, 0.95) * h
        if c.get(int(x), int(y) - 4) is not None:
            c.ball(x, y, rng.uniform(1.5, 4.5), earth)
    for _ in range(9):
        x, y = rng.uniform(0.15, 0.8) * w, rng.uniform(0.3, 0.7) * h
        if c.get(int(x), int(y)) is not None:
            c.line(x, y, x + rng.uniform(-12, 12), y - rng.uniform(3, 9), hexc("5b3b22"), 2)
            for _ in range(5):
                c.ball(x + rng.uniform(-7, 7), y - rng.uniform(4, 10), rng.uniform(2, 4), leaf)


def _pigeon(c, w, h, pose, hexc, ramp):
    """Pomba-comum virada para a direita: cinza, pescoço verde e duas barras na asa."""
    grey, dark, neck = ramp(hexc("98a3b4")), ramp(hexc("4d5564")), ramp(hexc("3f8f86"))
    foot, purple = hexc("d9604f"), hexc("8d6aa6")
    if pose.startswith("fly"):
        k = int(pose[3:])
        c.poly([(w * 0.06, h * 0.62), (w * 0.3, h * 0.5), (w * 0.3, h * 0.66)], dark[2])
        c.ball(w * 0.45, h * 0.58, h * 0.15, grey)
        c.ball(w * 0.58, h * 0.54, h * 0.13, grey)
        c.ball(w * 0.7, h * 0.46, h * 0.1, neck)
        c.rect(w * 0.79, h * 0.45, w * 0.86, h * 0.48, dark[4])
        c.rect(w * 0.72, h * 0.42, w * 0.74, h * 0.44, hexc("f08a2e"))
        tip = (0.03, 0.3, 0.97, 0.36)[k]
        reach = (0.3, 0.12, 0.34, 0.1)[k]
        c.poly([(w * 0.4, h * 0.54), (w * 0.62, h * 0.52), (w * reach + w * 0.12, h * tip), (w * reach, h * (tip + 0.06 if tip < 0.5 else tip - 0.06))], grey[1])
        c.poly([(w * 0.4, h * 0.54), (w * 0.47, h * 0.54), (w * reach + w * 0.04, h * tip), (w * reach, h * (tip + 0.06 if tip < 0.5 else tip - 0.06))], dark[2])
        return
    c.line(w * 0.44, h * 0.8, w * 0.44, h - 2, foot, 2)
    c.line(w * 0.54, h * 0.8, w * 0.55, h - 2, foot, 2)
    c.rect(w * 0.43, h - 2, w * 0.5, h - 1, foot)
    c.rect(w * 0.54, h - 2, w * 0.61, h - 1, foot)
    c.poly([(w * 0.08, h * 0.78), (w * 0.34, h * 0.52), (w * 0.38, h * 0.74)], dark[2])
    c.ball(w * 0.42, h * 0.64, h * 0.2, grey)
    c.ball(w * 0.54, h * 0.62, h * 0.2, grey)
    c.poly([(w * 0.22, h * 0.7), (w * 0.36, h * 0.5), (w * 0.56, h * 0.54), (w * 0.48, h * 0.74)], grey[1])
    for x in (0.32, 0.4):
        c.line(w * x, h * 0.72, w * (x + 0.05), h * 0.56, dark[3], 2)
    if pose == "peck":
        c.ball(w * 0.66, h * 0.7, h * 0.12, neck)
        c.ball(w * 0.72, h * 0.82, h * 0.1, dark[1:] + dark[-1:])
        c.poly([(w * 0.74, h * 0.86), (w * 0.8, h * 0.84), (w * 0.78, h - 1)], hexc("2c2f38"))
        return
    c.ball(w * 0.65, h * 0.48, h * 0.13, neck)
    c.rect(w * 0.6, h * 0.54, w * 0.7, h * 0.57, purple)
    c.ball(w * 0.69, h * 0.31, h * 0.12, dark[1:] + dark[-1:])
    c.rect(w * 0.78, h * 0.31, w * 0.86, h * 0.35, hexc("2c2f38"))
    c.rect(w * 0.7, h * 0.27, w * 0.72, h * 0.3, hexc("f08a2e"))
