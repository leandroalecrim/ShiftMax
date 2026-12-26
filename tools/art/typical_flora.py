"""Plantas de cada bioma e o poste de estrada: valem para vários estados e ficam
no atlas "flora"."""
import math

from scenery_pen import shade

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "flora": {
        "buriti": (1300, 2300, 8), "jeriva": (1200, 2300, 8), "cerrado_tree": (1300, 1250, 8),
        "embauba": (1200, 2200, 8), "samauma": (2300, 3300, 10), "manaca": (1050, 1350, 8),
        "banana_tree": (1100, 1200, 8), "flamboyant": (1800, 1450, 8), "umbu_tree": (1600, 1050, 8),
        "fig_tree": (2000, 1500, 9), "crown_cactus": (420, 420, 6), "rural_pole": (760, 2600, 8),
    },
}


def _trunk(p, x, top, half, col, foot=1.0, lean=0.0, flare=1.4):
    """Tronco com luz da esquerda, que engrossa no pé."""
    p.poly([(x + lean - half, top), (x + lean + half, top), (x + half * flare, foot), (x - half * flare, foot)], col)
    p.poly([(x + lean + half * 0.3, top), (x + lean + half, top), (x + half * flare, foot), (x + half * 0.4, foot)], shade(col, -0.28))
    p.line(x + lean - half * 0.6, top, x - half, foot, shade(col, 0.2), 2)


def buriti(p):
    """Palmeira das veredas: leques redondos no alto, folhas secas e frutos."""
    _trunk(p, 0.5, 0.3, 0.04, "8f8069")
    for k in range(20):
        p.box(0.455, 0.34 + k * 0.033, 0.545, 0.343 + k * 0.033, "6f624f")
    for s in (-1, 1):  # Saia de folhas secas e cachos.
        for k in range(3):
            p.leaf(0.5 + s * 0.02, 0.25, 0.2 + 0.03 * k, math.pi / 2 - s * (0.25 + 0.3 * k), "a98a52", 0.22)
        p.oval(0.5 + s * 0.1, 0.35, 0.045, 0.045, "9a4a24")
    fans = [(-0.36, 0.25), (0.36, 0.25), (-0.3, 0.13), (0.3, 0.13), (-0.12, 0.07), (0.13, 0.07), (0.0, 0.15), (-0.2, 0.22), (0.2, 0.22)]
    for i, (dx, y) in enumerate(fans):
        col = ("2f7a3a", "3c8f42", "358540")[i % 3]
        p.line(0.5, 0.26, 0.5 + dx * 0.8, y, "6d8a3c", 3)
        aim = math.atan2((y - 0.26) * p.h, dx * p.w + 0.01)
        for k in range(11):
            a = aim + (k - 5) * 0.27
            p.leaf(0.5 + dx * 0.7, y + (0.26 - y) * 0.12, 0.165, a, shade(col, 0.12 if k % 2 else -0.12), 0.16)


def jeriva(p):
    """Palmeira jerivá: tronco cinza anelado, copa de plumas e cacho laranja."""
    _trunk(p, 0.5, 0.25, 0.032, "a39d92", flare=1.3)
    for k in range(17):
        p.box(0.46, 0.3 + k * 0.041, 0.54, 0.303 + k * 0.041, "7d776d")
    p.box(0.468, 0.19, 0.532, 0.28, "7f9a4a")
    for a, n, d in ((-3.0, 0.42, 0.75), (-0.14, 0.42, 0.75), (-2.65, 0.44, 0.7), (-0.5, 0.44, 0.7), (-2.25, 0.4, 0.75),
                    (-0.9, 0.4, 0.75), (-1.85, 0.32, 0.6), (-1.3, 0.32, 0.6), (2.75, 0.32, 0.6), (0.4, 0.32, 0.6)):
        p.frond(0.5, 0.19, n, a, "3f8a3c", d)
    for s, y in ((-1, 0.29), (1, 0.31)):
        p.line(0.5, 0.25, 0.5 + s * 0.09, y - 0.02, "b98a3a", 3)
        for k in range(16):
            p.ball(0.5 + s * 0.09 + p.rng.uniform(-0.035, 0.035), y + p.rng.uniform(-0.02, 0.045), 0.016, "ee8f22")


def cerrado_tree(p):
    """Árvore do cerrado: tronco torto de casca grossa e tufos de folha dura."""
    bark = "6e5a46"
    limbs = [((0.48, 1.0), (0.42, 0.78), 13), ((0.42, 0.78), (0.54, 0.6), 11), ((0.42, 0.78), (0.24, 0.62), 8), ((0.24, 0.62), (0.16, 0.4), 6),
             ((0.54, 0.6), (0.46, 0.4), 8), ((0.46, 0.4), (0.52, 0.2), 6), ((0.54, 0.6), (0.76, 0.5), 7), ((0.76, 0.5), (0.84, 0.32), 5)]
    for (x0, y0), (x1, y1), w in limbs:
        p.line(x0, y0, x1, y1, bark, w)
        p.line(x0 - 0.01, y0, x1 - 0.01, y1, shade(bark, 0.25), 2)
        p.line(x0 + 0.018, y0, x1 + 0.018, y1, shade(bark, -0.35), 2)
    for x, y, rx, ry in ((0.16, 0.36, 0.15, 0.11), (0.33, 0.5, 0.1, 0.06), (0.5, 0.17, 0.2, 0.13), (0.84, 0.29, 0.14, 0.11), (0.66, 0.4, 0.11, 0.07)):
        p.canopy(x, y, rx, ry, "7a9440", int(260 * rx), "e8c83a", 0.07)
    p.canopy(0.48, 0.985, 0.3, 0.02, "b3a04e", 26)


def embauba(p):
    """Embaúba: tronco fino e claro, galhos em candelabro e folhas prateadas."""
    _trunk(p, 0.5, 0.3, 0.026, "c9c4b4", flare=1.3)
    for k in range(17):
        p.box(0.47, 0.34 + k * 0.039, 0.535, 0.343 + k * 0.039, "948f80")
    tips = ((0.2, 0.2), (0.8, 0.19), (0.34, 0.1), (0.66, 0.09), (0.5, 0.05), (0.14, 0.32), (0.86, 0.33), (0.5, 0.2))
    for x, y in tips:
        p.line(0.5, 0.42, 0.5 + (x - 0.5) * 0.8, y + 0.07, "b5b0a0", 5)
        p.line(0.5 + (x - 0.5) * 0.8, y + 0.07, x, y, "b5b0a0", 4)
    for i, (x, y) in enumerate(tips):
        for k in range(9):
            a = k * math.tau / 9 + i
            col = "b9c7b4" if (k + i) % 4 == 0 else ("4d8f4c", "3f7f44", "5d9c55")[k % 3]
            p.leaf(x, y, 0.15, a, col, 0.24)
        p.ball(x, y, 0.02, "a5523a")


def samauma(p):
    """Samaúma: a gigante da várzea, com raízes em tábua e copa aberta."""
    bark = "a59c8a"
    _trunk(p, 0.5, 0.26, 0.06, bark, flare=1.5)
    for s in (-1, 1):
        p.poly([(0.5 + s * 0.05, 0.68), (0.5 + s * 0.12, 0.86), (0.5 + s * 0.27, 1.0), (0.5 + s * 0.03, 1.0)], shade(bark, 0.08 if s < 0 else -0.25))
        p.poly([(0.5 + s * 0.02, 0.74), (0.5 + s * 0.06, 0.9), (0.5 + s * 0.12, 1.0), (0.5, 1.0)], shade(bark, 0.2 if s < 0 else -0.12))
        p.line(0.5 + s * 0.04, 0.34, 0.5 + s * 0.3, 0.2, shade(bark, -0.1), 9)
        p.line(0.5 + s * 0.03, 0.3, 0.5 + s * 0.16, 0.12, shade(bark, -0.1), 8)
    for x, y, rx, ry in ((0.2, 0.2, 0.19, 0.07), (0.8, 0.19, 0.19, 0.07), (0.34, 0.11, 0.21, 0.075), (0.67, 0.1, 0.21, 0.075), (0.5, 0.065, 0.2, 0.06), (0.5, 0.18, 0.2, 0.06)):
        p.canopy(x, y, rx, ry, "3f8540", int(620 * rx))


def manaca(p):
    """Manacá-da-serra: flores brancas, rosas e roxas na mesma copa."""
    p.block(0.46, 0.6, 0.54, 1.0, "75604c", 0.35)
    for dx in (-0.2, 0.2):
        p.line(0.5, 0.72, 0.5 + dx, 0.5, "65513f", 5)
    blobs = ((0.27, 0.42, 0.24, 0.17), (0.73, 0.42, 0.24, 0.17), (0.5, 0.26, 0.33, 0.2), (0.5, 0.48, 0.3, 0.14))
    for x, y, rx, ry in blobs:
        p.canopy(x, y, rx, ry, "3d7a3c", int(260 * rx))
    for x, y, rx, ry in blobs:
        for _ in range(int(170 * rx)):
            a, d = p.rng.uniform(0, math.tau), math.sqrt(p.rng.random())
            fx, fy = x + math.cos(a) * d * rx * 0.95, y + math.sin(a) * d * ry * 0.95
            col = p.rng.choice(("a848b8", "a848b8", "d56bc0", "f3e4f2"))
            p.oval(fx, fy, 0.026, 0.02, shade(col, 0.1 if fy < y else -0.12), True)
            p.oval(fx, fy, 0.007, 0.006, "fbe9a0", True)
    p.canopy(0.5, 0.985, 0.3, 0.014, "b45cc0", 24)


def banana_tree(p):
    """Touceira de bananeiras, com um cacho."""
    for x, top, lean in ((0.3, 0.5, -0.05), (0.72, 0.52, 0.05), (0.5, 0.38, 0.0)):
        _trunk(p, x, top, 0.042, "8a9a52", lean=lean, flare=1.25)
        p.line(x + 0.01, top + 0.1, x + 0.02, 0.98, "6c5a34", 3)
    for x, y, n in ((0.25, 0.5, 0.25), (0.77, 0.52, 0.23), (0.5, 0.38, 0.42)):
        for k, a in enumerate((2.85, 0.3, -2.95, -0.2, -2.45, -0.7, -1.95, -1.2)):
            tip = (x + math.cos(a) * n, y + math.sin(a) * n * p.w / p.h)
            p.leaf(x, y, n, a, ("4fa03e", "5fb048", "3f8c38")[k % 3], 0.13)
            for t in (0.4, 0.62):  # Rasgos do vento.
                cx, cy = x + (tip[0] - x) * t, y + (tip[1] - y) * t
                p.line(cx, cy, cx + 0.03 * math.sin(a), cy + 0.045, "347a30", 1)
    p.line(0.53, 0.4, 0.62, 0.5, "6f8a3a", 4)
    for k in range(4):
        p.oval(0.62, 0.52 + k * 0.035, 0.055 - k * 0.007, 0.022, "d8c23a" if k % 2 else "a9b83c")
    p.oval(0.62, 0.68, 0.028, 0.035, "8a2f48")


def flamboyant(p):
    """Flamboyant: copa larga em guarda-sol, coberta de flores vermelhas."""
    _trunk(p, 0.5, 0.55, 0.035, "86705a")
    for dx, y in ((-0.3, 0.36), (0.3, 0.36), (-0.14, 0.3), (0.15, 0.3)):
        p.line(0.5, 0.64, 0.5 + dx, y, "75604c", 7)
    for x, y, rx, ry in ((0.2, 0.36, 0.19, 0.13), (0.8, 0.36, 0.19, 0.13), (0.36, 0.25, 0.23, 0.16), (0.65, 0.25, 0.23, 0.16), (0.5, 0.2, 0.24, 0.15), (0.5, 0.38, 0.24, 0.1)):
        p.canopy(x, y, rx, ry, "4a8a3a", int(520 * rx), "e2401f", 0.62)
    p.canopy(0.5, 0.985, 0.36, 0.013, "d8401f", 40)


def umbu_tree(p):
    """Umbuzeiro: copa baixa e larga, a sombra da caatinga."""
    bark = "8a7c6a"
    p.poly([(0.45, 0.6), (0.55, 0.6), (0.59, 1.0), (0.41, 1.0)], bark)
    p.poly([(0.52, 0.6), (0.55, 0.6), (0.59, 1.0), (0.53, 1.0)], shade(bark, -0.3))
    for dx in (-0.32, -0.16, 0.16, 0.32):
        p.line(0.5, 0.74, 0.5 + dx, 0.44, shade(bark, -0.12), 7)
    for x, y, rx, ry in ((0.18, 0.46, 0.17, 0.17), (0.82, 0.46, 0.17, 0.17), (0.34, 0.32, 0.22, 0.2), (0.66, 0.32, 0.22, 0.2), (0.5, 0.26, 0.24, 0.19), (0.5, 0.46, 0.26, 0.13)):
        p.canopy(x, y, rx, ry, "5f8f42", int(430 * rx), "cfd06a", 0.05)
    p.canopy(0.5, 0.985, 0.34, 0.018, "a8904e", 30)


def fig_tree(p):
    """Figueira do Sul: tronco largo, galhos deitados e barba-de-pau."""
    bark = "7c7266"
    p.poly([(0.42, 0.52), (0.58, 0.52), (0.66, 1.0), (0.34, 1.0)], bark)
    p.poly([(0.52, 0.52), (0.58, 0.52), (0.66, 1.0), (0.55, 1.0)], shade(bark, -0.3))
    for x in (0.4, 0.45, 0.5, 0.57):
        p.line(0.48 + (x - 0.48) * 0.6, 0.58, x, 1.0, shade(bark, -0.35 if x > 0.44 else 0.2), 3)
    for dx, y in ((-0.38, 0.44), (0.38, 0.42), (-0.22, 0.32), (0.22, 0.32)):
        p.line(0.5, 0.66, 0.5 + dx, y, shade(bark, -0.12), 11)
    for x, y, rx, ry in ((0.16, 0.4, 0.155, 0.17), (0.84, 0.38, 0.155, 0.17), (0.32, 0.26, 0.2, 0.2), (0.68, 0.25, 0.2, 0.2), (0.5, 0.2, 0.22, 0.19), (0.5, 0.42, 0.26, 0.12)):
        p.canopy(x, y, rx, ry, "3f7440", int(620 * rx))
    for k in range(26):
        x = 0.05 + 0.9 * k / 25
        y = 0.5 + 0.03 * math.sin(k * 2.4)
        for j in (-1, 0, 1):
            p.line(x + j * 0.007, y, x + j * 0.004, y + 0.07 + 0.05 * ((k * 7) % 5) / 4, "a9b59a", 1)


def crown_cactus(p):
    """Coroa-de-frade: cacto redondo de gomos com a coroa vermelha."""
    p.oval(0.5, 0.66, 0.44, 0.34, "4d8a48")
    for k in range(-3, 4):
        for j in range(24):  # Gomos em meridianos, com espinhos.
            t = -0.95 + j * 0.08
            x = 0.5 + 0.135 * k * math.sqrt(1 - t * t)
            p.box(x - 0.014, 0.66 + t * 0.33, x + 0.014, 0.69 + t * 0.33, "2f6434")
            if j % 5 == 2:
                p.box(x + 0.03, 0.665 + t * 0.33, x + 0.075, 0.68 + t * 0.33, "e6dcc0")
    p.block(0.34, 0.14, 0.66, 0.38, "c23a34")
    p.oval(0.5, 0.15, 0.17, 0.08, "dd5a4c")
    for k in range(4):
        p.oval(0.38 + k * 0.08, 0.13 + 0.03 * (k % 2), 0.025, 0.022, "f09ac0", True)


def rural_pole(p):
    """Poste de estrada: madeira, cruzeta com isoladores e um para-raios."""
    wood = "7a6248"
    p.box(0.46, 0.015, 0.54, 1.0, wood)
    p.box(0.46, 0.015, 0.48, 1.0, shade(wood, 0.25))
    p.box(0.52, 0.015, 0.54, 1.0, shade(wood, -0.3))
    for y in (0.3, 0.52, 0.74):
        p.line(0.49, y, 0.5, y + 0.09, shade(wood, -0.35), 1)
    p.block(0.04, 0.042, 0.96, 0.054, "6a5238", 0.02)
    for s in (-1, 1):
        p.line(0.5 + s * 0.26, 0.054, 0.5 + s * 0.03, 0.1, "7d8590", 2)
        for dx in (0.4, 0.2):
            p.box(0.5 + s * dx - 0.022, 0.018, 0.5 + s * dx + 0.022, 0.042, "d6dee2")
            p.box(0.5 + s * dx + 0.006, 0.018, 0.5 + s * dx + 0.022, 0.042, "96a2aa")
    p.box(0.44, 0.955, 0.56, 1.0, shade(wood, -0.25))
