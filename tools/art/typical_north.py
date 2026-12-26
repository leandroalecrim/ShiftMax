"""Elementos típicos do Tocantins, Pará e Amazonas."""
import math

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "to": {
        "cowboy": (780, 900, 5), "ranch_gate": (5600, 2300, 10), "divine_mast": (560, 2000, 6),
        "spring_pool": (1700, 1100, 7), "sunflower_fountain": (1000, 1500, 7),
    },
    "pa": {
        "ore_wagon": (1900, 820, 7), "stuck_car": (860, 480, 5), "acai_stall": (900, 860, 6),
        "mango_tunnel": (6400, 3000, 11), "river_dolphins": (1300, 640, 6),
    },
    "am": {
        "tricycle": (820, 700, 5), "ciranda_flags": (1100, 1500, 7), "cave_mouth": (1700, 900, 7),
        "cupuacu": (1000, 1500, 7), "river_boat": (2000, 1250, 8), "boi_gate": (5600, 2700, 10),
    },
}


def _horse(p, coat, mane, y=0.0):
    """Cavalo de lado, andando para a direita."""
    for x, dx in ((0.24, -0.04), (0.33, 0.03), (0.62, -0.03), (0.71, 0.05)):
        p.line(x, 0.68 + y, x + dx * 0.4, 0.84 + y, coat, 8)
        p.line(x + dx * 0.4, 0.84 + y, x + dx, 0.96 + y, coat, 6)
        p.box(x + dx - 0.03, 0.955 + y, x + dx + 0.035, 1.0 + y, "2a2420")
    p.oval(0.48, 0.61 + y, 0.29, 0.115, coat)
    p.oval(0.28, 0.6 + y, 0.13, 0.12, coat)
    p.poly([(0.64, 0.58 + y), (0.76, 0.38 + y), (0.86, 0.4 + y), (0.78, 0.66 + y)], coat)
    p.poly([(0.75, 0.36 + y), (0.86, 0.35 + y), (0.985, 0.47 + y), (0.94, 0.52 + y), (0.8, 0.47 + y)], coat)
    p.poly([(0.77, 0.37 + y), (0.8, 0.3 + y), (0.83, 0.36 + y)], coat)
    p.poly([(0.62, 0.55 + y), (0.72, 0.36 + y), (0.79, 0.36 + y), (0.7, 0.56 + y)], mane)
    p.poly([(0.18, 0.55 + y), (0.09, 0.6 + y), (0.07, 0.82 + y), (0.14, 0.78 + y), (0.19, 0.64 + y)], mane)
    p.box(0.87, 0.405 + y, 0.892, 0.425 + y, "18141a")


def cowboy(p):
    """Vaqueiro da comitiva, a cavalo."""
    _horse(p, "8a5430", "2e1c14")
    p.poly([(0.37, 0.49), (0.6, 0.49), (0.58, 0.61), (0.4, 0.61)], "c84a30")
    p.block(0.4, 0.46, 0.58, 0.53, "4a2c1a")
    p.line(0.5, 0.5, 0.55, 0.72, "3c4a66", 11)
    p.box(0.52, 0.72, 0.62, 0.76, "2a1a10")
    p.block(0.41, 0.24, 0.57, 0.48, "e8dcc0")
    p.line(0.53, 0.29, 0.66, 0.42, "d8caa8", 6)
    p.line(0.66, 0.42, 0.93, 0.47, "3a2418", 1)
    p.ball(0.49, 0.185, 0.058, "8a5a3c")
    p.box(0.46, 0.225, 0.54, 0.25, "d8342c")
    p.box(0.36, 0.135, 0.62, 0.16, "6a4224")
    p.box(0.42, 0.075, 0.56, 0.14, "7e5230")


def ranch_gate(p):
    """Porteira de fazenda: mourões, travessa com berrante e chifres."""
    for x in (0.035, 0.915):
        p.block(x, 0.06, x + 0.05, 1.0, "7a5232", 0.3)
        for k in range(8):
            p.line(x + 0.008 + (k % 3) * 0.012, 0.12 + k * 0.1, x + 0.008 + (k % 3) * 0.012, 0.19 + k * 0.1, "573820")
    p.block(0.0, 0.1, 1.0, 0.2, "8a6038", 0.0)
    p.box(0.0, 0.18, 1.0, 0.2, "573820")
    for k in range(14):
        p.box(0.03 + k * 0.07, 0.135 + (k % 3) * 0.014, 0.08 + k * 0.07, 0.141 + (k % 3) * 0.014, "6c4828")
    for x in (0.12, 0.88):  # mãos-francesas
        p.line(x, 0.2, x + (0.035 if x > 0.5 else -0.035), 0.36, "6c4828", 9)
    p.block(0.36, 0.17, 0.64, 0.34, "a87848", 0.03)
    p.box(0.365, 0.18, 0.635, 0.186, "d8a468")
    for s in (-1, 1):  # caveira de boi com os chifres abertos
        p.line(0.5 + s * 0.02, 0.23, 0.5 + s * 0.07, 0.23, "e8dcc0", 6)
        p.line(0.5 + s * 0.07, 0.23, 0.5 + s * 0.09, 0.185, "e8dcc0", 4)
    p.poly([(0.477, 0.2), (0.523, 0.2), (0.51, 0.31), (0.49, 0.31)], "f4ecd8")
    for s in (-1, 1):
        p.ball(0.5 + s * 0.01, 0.235, 0.005, "2a1c14")
        p.ring(0.5 + s * 0.115, 0.255, 0.014, "3a3d44", 2)
    for side in (0.0, 0.965):  # cerca de tábuas nas pontas
        for k in range(4):
            p.block(side, 0.62 + k * 0.09, side + 0.035, 0.655 + k * 0.09, "e8e0cc", 0.0)


def divine_mast(p):
    """Mastro da festa do Divino, com a bandeira vermelha e a pomba."""
    p.block(0.2, 0.03, 0.27, 1.0, "e8e0cc", 0.35)
    for k in range(16):
        p.box(0.2, 0.05 + k * 0.06, 0.27, 0.078 + k * 0.06, "d8342c")
    p.ball(0.235, 0.022, 0.075, "f2c84a")
    p.poly([(0.27, 0.07), (0.98, 0.09), (0.92, 0.2), (0.98, 0.33), (0.27, 0.32)], "d8262c")
    p.poly([(0.27, 0.29), (0.96, 0.3), (0.98, 0.33), (0.27, 0.32)], "9c1a20")
    for k in range(9):  # franja dourada
        p.box(0.28 + k * 0.077, 0.32, 0.33 + k * 0.077, 0.34, "f2c84a")
    p.oval(0.6, 0.2, 0.08, 0.04, "ffffff")
    p.poly([(0.58, 0.2), (0.38, 0.13), (0.47, 0.2)], "f4f4f4")
    p.poly([(0.62, 0.2), (0.84, 0.13), (0.74, 0.2)], "f4f4f4")
    p.poly([(0.56, 0.23), (0.64, 0.23), (0.6, 0.275)], "e4e4e8")
    p.ball(0.6, 0.155, 0.04, "ffffff")
    for k, col in enumerate(("f2c84a", "f4f2ea", "2f86d8", "f2c84a")):
        p.line(0.235, 0.36, 0.05 + k * 0.13, 0.55 + (k % 2) * 0.04, col, 2)
    p.block(0.1, 0.955, 0.38, 1.0, "b8b0a0")


def _banana(p, x, foot, size, flip=1):
    p.line(x, foot, x + 0.01 * flip, foot - size * 0.5, "8a9a50", max(4, int(p.w * 0.025)))
    for k, a in enumerate((-2.75, -0.4, -2.2, -0.95, -1.57)):
        n = size * 0.46 * p.h / p.w
        p.leaf(x + 0.01 * flip, foot - size * 0.48, n, a, ("3f9a44", "4fae50", "358a3c")[k % 3], 0.16)


def spring_pool(p):
    """Fervedouro: poço azul-esverdeado cercado de bananeiras."""
    for x, size in ((0.12, 0.56), (0.34, 0.68), (0.56, 0.6), (0.78, 0.7), (0.92, 0.52)):
        _banana(p, x, 0.72, size)
    p.canopy(0.5, 0.68, 0.5, 0.1, "4a9a40", 130)
    p.oval(0.5, 0.84, 0.48, 0.15, "e8dcb0", True)
    p.water(0.5, 0.83, 0.43, 0.115, "2fb8b0", "d8fff4")
    p.oval(0.5, 0.83, 0.2, 0.05, "7fe4d8", True)
    for k in range(14):  # areia que borbulha
        p.ball(0.5 + p.rng.uniform(-0.12, 0.12), 0.83 + p.rng.uniform(-0.025, 0.025), 0.008, "f4f8e8")
    for x in (0.3, 0.66):
        p.ball(x, 0.8, 0.022, "8a5a3c")
        p.oval(x, 0.825, 0.035, 0.012, "e8f8f4", True)
    p.canopy(0.1, 0.94, 0.1, 0.05, "4a9a40", 26)
    p.canopy(0.9, 0.94, 0.1, 0.05, "4a9a40", 26)


def sunflower_fountain(p):
    """Fonte em forma de girassol, com jatos-d'água."""
    p.oval(0.5, 0.93, 0.48, 0.065, "c4bcae")
    p.water(0.5, 0.915, 0.43, 0.045, "4fa8d0", "e4f6fc")
    p.block(0.465, 0.42, 0.535, 0.92, "3f8a40", 0.35)
    p.leaf(0.5, 0.72, 0.26, -0.5, "4fa04a", 0.24)
    p.leaf(0.5, 0.65, 0.26, -2.65, "3f8a40", 0.24)
    for r, tone in ((0.43, "e8a01c"), (0.36, "f8cc2c")):
        for k in range(16):
            a = math.tau * (k + (0.5 if r < 0.4 else 0)) / 16
            q = p.w / p.h
            p.poly([(0.5 + math.cos(a - 0.2) * 0.2, 0.3 + math.sin(a - 0.2) * 0.2 * q), (0.5 + math.cos(a) * r, 0.3 + math.sin(a) * r * q),
                    (0.5 + math.cos(a + 0.2) * 0.2, 0.3 + math.sin(a + 0.2) * 0.2 * q)], tone)
    p.ball(0.5, 0.3, 0.2, "7a4a24")
    for k in range(40):
        a, d = k * 2.4, 0.18 * math.sqrt(k / 40)
        p.ball(0.5 + math.cos(a) * d, 0.3 + math.sin(a) * d * p.w / p.h, 0.012, "3e2412")
    for s in (-1, 1):
        for k in range(26):
            t = k / 25
            p.box(0.5 + s * (0.12 + t * 0.26), 0.9 - 0.28 * math.sin(math.pi * (0.15 + 0.85 * t)), 0.5 + s * (0.12 + t * 0.26) + 0.018,
                  0.915 - 0.28 * math.sin(math.pi * (0.15 + 0.85 * t)), "e4f6fc" if k % 3 else "a8dcf0")


def ore_wagon(p):
    """Vagões do trem de minério parados num trilho ao lado da pista."""
    p.box(0.0, 0.93, 1.0, 1.0, "8a7a68")
    for k in range(19):
        p.box(k * 0.054, 0.945, k * 0.054 + 0.028, 0.985, "5a3f28")
    p.box(0.0, 0.915, 1.0, 0.945, "a4a8b0")
    for x0 in (0.01, 0.51):
        x1 = x0 + 0.47
        p.poly([(x0 + 0.03, 0.26), (x0 + 0.13, 0.08), (x0 + 0.22, 0.14), (x0 + 0.32, 0.04), (x1 - 0.03, 0.26)], "8c3f28")
        p.poly([(x0 + 0.03, 0.26), (x0 + 0.13, 0.08), (x0 + 0.17, 0.2), (x0 + 0.1, 0.26)], "b45a3c")
        p.poly([(x0, 0.24), (x1, 0.24), (x1 - 0.03, 0.76), (x0 + 0.03, 0.76)], "3f7a5a")
        p.box(x0, 0.24, x1, 0.29, "68a884")
        for k in range(7):
            p.box(x0 + 0.045 + k * 0.06, 0.3, x0 + 0.057 + k * 0.06, 0.75, "2c5a42")
        p.box(x0 + 0.02, 0.76, x1 - 0.02, 0.82, "2c2e36")
        for x in (x0 + 0.09, x0 + 0.17, x1 - 0.17, x1 - 0.09):
            p.wheel(x, 0.865, 0.034, "7e8690")
    p.box(0.47, 0.72, 0.53, 0.77, "5a5e68")


def stuck_car(p):
    """Carro atolado na areia, com a traseira para cima."""
    p.oval(0.5, 0.94, 0.5, 0.09, "d8c48c", True)
    p.poly([(0.1, 0.36), (0.26, 0.08), (0.62, 0.14), (0.78, 0.46)], "e8eef0")
    p.poly([(0.16, 0.34), (0.28, 0.13), (0.42, 0.15), (0.42, 0.38)], "5a7c90")
    p.poly([(0.46, 0.155), (0.6, 0.18), (0.71, 0.43), (0.46, 0.39)], "5a7c90")
    p.poly([(0.02, 0.36), (0.8, 0.44), (0.99, 0.6), (0.98, 0.84), (0.02, 0.72)], "3f8fd0")
    p.poly([(0.02, 0.36), (0.8, 0.44), (0.99, 0.6), (0.98, 0.65), (0.02, 0.44)], "78b8e8")
    p.box(0.02, 0.44, 0.06, 0.56, "d8342c")
    p.wheel(0.2, 0.76, 0.1)
    p.wheel(0.79, 0.84, 0.1)
    p.oval(0.79, 0.96, 0.2, 0.1, "e4d29c", True)
    p.oval(0.2, 0.97, 0.18, 0.08, "e4d29c", True)
    p.oval(0.46, 0.98, 0.3, 0.07, "cdb87e", True)


def acai_stall(p):
    """Ponto de açaí: a placa vermelha, a batedeira e as cuias cheias."""
    p.block(0.06, 0.24, 0.94, 1.0, "3a7a54")
    p.box(0.12, 0.3, 0.88, 0.66, "2a3430")
    p.tiles(0.0, 1.0, 0.08, 0.92, 0.14, 0.26, "8a5a3a", 18)
    p.block(0.34, 0.0, 0.66, 0.19, "d8262c", 0.0)  # a placa que avisa que tem açaí
    p.box(0.36, 0.025, 0.64, 0.035, "f4f0e4")
    p.box(0.36, 0.155, 0.64, 0.165, "f4f0e4")
    p.oval(0.5, 0.1, 0.07, 0.035, "4a1c4a")
    p.person(0.3, 0.9, 0.56, "f4f2ea", skin="8a5a3c", hat="f4f2ea", legs=False)
    p.block(0.56, 0.38, 0.72, 0.64, "b4bac2")
    p.oval(0.64, 0.38, 0.08, 0.025, "4a1c4a")
    p.block(0.04, 0.64, 0.96, 0.7, "c89a62", 0.0)
    for x in (0.14, 0.42, 0.52, 0.8):
        p.oval(x, 0.615, 0.055, 0.035, "7a4a2c")
        p.oval(x, 0.595, 0.05, 0.016, "4a1c4a", True)
    for k in range(3):
        p.oval(0.2 + k * 0.3, 0.9, 0.12, 0.1, "b08a50")
        p.oval(0.2 + k * 0.3, 0.83, 0.1, 0.035, "2c1838")
        for i in range(8):
            p.ball(0.13 + k * 0.3 + i * 0.02, 0.825 + (i % 2) * 0.014, 0.012, "3c2050")


def tree_tunnel(p, leaf, spot=None, spots=0.1, trunk="6b5038", hang=0.0):
    """Árvores dos dois lados com as copas juntas por cima da pista."""
    for s in (-1, 1):
        x = 0.5 + s * 0.425
        p.line(x, 1.0, x - s * 0.005, 0.5, trunk, 13)
        p.line(x - 0.006, 1.0, x - s * 0.005 - 0.006, 0.5, tuple(min(255, int(int(trunk[i:i + 2], 16) * 1.3)) for i in (0, 2, 4)), 4)
        for dx, dy in ((0.02, 0.24), (0.14, 0.18), (0.25, 0.14), (-0.05, 0.25)):
            p.line(x, 0.56, x - s * dx, dy, trunk, 7)
    for cx, cy, rx, ry in ((0.12, 0.27, 0.12, 0.2), (0.88, 0.27, 0.12, 0.2), (0.28, 0.17, 0.16, 0.15), (0.72, 0.17, 0.16, 0.15), (0.5, 0.13, 0.18, 0.12)):
        p.canopy(cx, cy, rx, ry, leaf, 330, spot, spots)
    for k in range(int(hang * 60)):  # flores ou frutos pendurados
        x = p.rng.uniform(0.06, 0.94)
        y = 0.2 + 0.19 * (abs(x - 0.5) * 2) ** 2 + p.rng.uniform(-0.02, 0.05)
        p.line(x, y - 0.03, x, y, leaf)
        p.oval(x, y + 0.012, 0.0075, 0.018, spot)


def mango_tunnel(p):
    """Túnel de mangueiras."""
    tree_tunnel(p, "2f7a34", "f2a02c", 0.02, hang=0.8)


def river_dolphins(p):
    """Os botos, o rosa e o cinza, saltando num braço de rio."""
    p.water(0.5, 0.86, 0.5, 0.13, "3f7f8c", "cfe8e8")
    for x, col, y in ((0.3, "e88aa0", 0.05), (0.7, "8a98a8", 0.16)):
        spine = []
        for k in range(17):
            t = k / 16  # 0 na cauda, 1 na cabeça
            a = math.pi * (0.8 - 0.62 * t)
            half = 0.012 + 0.052 * math.sin(math.pi * min(1.0, t ** 1.25 * 0.86)) if t < 0.95 else 0.03
            spine.append((x + math.cos(a) * 0.17, y + 0.56 - math.sin(a) * 0.4, a, half))
        top = [(cx + math.cos(a) * r, cy - math.sin(a) * r * 2) for cx, cy, a, r in spine]
        low = [(cx - math.cos(a) * r, cy + math.sin(a) * r * 2) for cx, cy, a, r in spine]
        p.poly(top + low[::-1], col)
        p.poly(low[4:] + [(u[0] * 0.65 + v[0] * 0.35, u[1] * 0.65 + v[1] * 0.35) for u, v in zip(low[4:], top[4:])][::-1], "f8d4d8" if x < 0.5 else "d0d8e0")
        tx, ty = spine[0][0], spine[0][1]
        p.poly([(tx + 0.015, ty - 0.02), (tx - 0.075, ty - 0.03), (tx - 0.02, ty + 0.04), (tx - 0.03, ty + 0.17), (tx + 0.02, ty + 0.03)], col)
        p.poly([(x - 0.035, y + 0.1), (x + 0.04, y + 0.09), (x - 0.045, y - 0.03)], col)
        hx, hy = spine[-1][0], spine[-1][1]
        p.line(hx, hy + 0.01, hx + 0.055, hy + 0.13, col, 6)  # bico comprido
        p.poly([(hx - 0.09, hy - 0.02), (hx - 0.05, hy), (hx - 0.1, hy + 0.17)], col)
        p.ball(hx + 0.006, hy - 0.035, 0.009, "18141a")
        for s in (-1, 1):
            p.oval(x + s * 0.19, 0.85, 0.07, 0.035, "f4fafa", True)


def tricycle(p):
    """Triciclo com cobertura de lona, metade vermelha, metade azul."""
    p.poly([(0.02, 0.16), (0.1, 0.02), (0.44, 0.02), (0.44, 0.16)], "d8262c")
    p.poly([(0.44, 0.02), (0.72, 0.02), (0.8, 0.16), (0.44, 0.16)], "2458b8")
    for k in range(10):
        p.poly([(0.02 + k * 0.078, 0.16), (0.098 + k * 0.078, 0.16), (0.059 + k * 0.078, 0.22)], "f4f2ea" if k % 2 else "f2c84a")
    for x in (0.06, 0.42, 0.74):
        p.box(x, 0.16, x + 0.015, 0.7, "9aa2aa")
    for x, shirt in ((0.17, "f6d13c"), (0.32, "37a857")):
        p.ball(x, 0.34, 0.048, "a06c48")
        p.box(x - 0.055, 0.41, x + 0.055, 0.62, shirt)
    p.block(0.04, 0.58, 0.46, 0.72, "d8262c", 0.05)
    p.box(0.04, 0.62, 0.46, 0.64, "f4f2ea")
    p.person(0.6, 0.86, 0.6, "f4f2ea", "2c3038", "8a5a3c")
    p.line(0.45, 0.72, 0.86, 0.74, "2c2e36", 5)
    p.line(0.86, 0.8, 0.78, 0.46, "9aa2aa", 4)
    p.line(0.78, 0.46, 0.7, 0.47, "2c2e36", 4)
    p.box(0.54, 0.62, 0.68, 0.66, "2c2e36")
    for x in (0.18, 0.86):
        p.ring(x, 0.84, 0.125, "1c1c22", 6)
        for k in range(6):
            a = math.pi * k / 6
            p.line(x - math.cos(a) * 0.11, 0.84 - math.sin(a) * 0.13, x + math.cos(a) * 0.11, 0.84 + math.sin(a) * 0.13, "b4bac2")
        p.ball(x, 0.84, 0.02, "5a5e68")


def ciranda_flags(p):
    """Bandeiras das três cirandas: vermelha e branca, verde e branca, lilás e branca."""
    for k, col in enumerate(("d8342c", "2f9a4a", "9a5fc0")):
        x, top = 0.06 + k * 0.32, 0.02 + (k % 2) * 0.06
        p.block(x, top, x + 0.03, 1.0, "d8dce0", 0.4)
        p.ball(x + 0.015, top, 0.026, "f2c84a")
        p.poly([(x + 0.03, top + 0.02), (x + 0.27, top + 0.045), (x + 0.24, top + 0.22), (x + 0.28, top + 0.4), (x + 0.03, top + 0.38)], col)
        p.poly([(x + 0.03, top + 0.13), (x + 0.255, top + 0.155), (x + 0.245, top + 0.26), (x + 0.03, top + 0.25)], "f4f2ea")
        p.poly([(x + 0.21, top + 0.04), (x + 0.27, top + 0.045), (x + 0.24, top + 0.22), (x + 0.28, top + 0.4), (x + 0.22, top + 0.395)],
               tuple(int(int(col[i:i + 2], 16) * 0.72) for i in (0, 2, 4)))
        p.ball(x + 0.125, top + 0.195, 0.036, col)
    p.canopy(0.5, 0.965, 0.48, 0.04, "3f8f45", 60, "f2508c", 0.2)


def cave_mouth(p):
    """Boca de caverna na mata, com cipós."""
    p.rocks(0.0, 1.0, 0.1, 1.0, "8a8272", 0.5, 12)
    p.oval(0.5, 0.86, 0.27, 0.46, "14161a", True)
    p.oval(0.5, 0.92, 0.2, 0.34, "0a0c10", True)
    for k in range(9):  # estalactites
        x = 0.29 + k * 0.053
        y = 0.86 - 0.44 * math.sqrt(max(0.0, 1 - ((x - 0.5) / 0.27) ** 2))
        p.poly([(x - 0.014, y - 0.02), (x + 0.014, y - 0.02), (x, y + 0.08 + (k % 3) * 0.05)], "9c9484")
    for x, y, r in ((0.14, 0.36, 0.13), (0.34, 0.13, 0.15), (0.62, 0.11, 0.17), (0.87, 0.36, 0.12)):
        p.canopy(x, y, r, r * 0.8, "2f7a38", 110)
    for k in range(11):
        x = 0.27 + k * 0.047
        p.line(x, 0.18, x + 0.004, 0.36 + (k * 5 % 4) * 0.06, "4f8a3c", 1)
        p.leaf(x, 0.34 + (k * 5 % 4) * 0.06, 0.02, 1.3, "5fa04a", 0.4)
    p.canopy(0.08, 0.94, 0.09, 0.07, "3f8f45", 30)
    p.canopy(0.9, 0.94, 0.1, 0.08, "3f8f45", 34)


def cupuacu(p):
    """Pé de cupuaçu, com os frutos grandes e marrons."""
    p.block(0.46, 0.45, 0.54, 1.0, "7a6048", 0.35)
    for dx, y in ((-0.25, 0.3), (0.26, 0.28), (-0.1, 0.2), (0.12, 0.2)):
        p.line(0.5, 0.56, 0.5 + dx, y, "6a5240", 6)
    for cx, cy, rx, ry in ((0.24, 0.32, 0.22, 0.15), (0.76, 0.32, 0.22, 0.15), (0.5, 0.18, 0.32, 0.17), (0.5, 0.36, 0.26, 0.12)):
        p.canopy(cx, cy, rx, ry, "3a8438", 60)
    for k in range(90):
        a, d = p.rng.uniform(0, math.tau), math.sqrt(p.rng.random())
        p.leaf(0.5 + math.cos(a) * d * 0.4, 0.27 + math.sin(a) * d * 0.2, 0.12, p.rng.uniform(0.9, 2.2), ("2f7434", "4a9a44", "3a8438")[k % 3], 0.2)
    for x, y in ((0.2, 0.5), (0.36, 0.54), (0.66, 0.53), (0.82, 0.49), (0.52, 0.5)):
        p.line(x, y - 0.06, x, y, "5a4632", 2)
        p.oval(x, y + 0.05, 0.05, 0.055, "9a6238")
        p.oval(x - 0.012, y + 0.035, 0.014, 0.016, "c08a58", True)


def river_boat(p):
    """Barco regional de três andares, com redes nos conveses."""
    p.water(0.5, 0.94, 0.5, 0.06, "4a5a50", "a8b8a8")
    p.poly([(0.0, 0.66), (0.92, 0.66), (1.0, 0.6), (0.92, 0.93), (0.05, 0.93)], "f4f2ea")
    p.poly([(0.02, 0.8), (0.96, 0.8), (0.92, 0.93), (0.05, 0.93)], "2f62a8")
    p.box(0.01, 0.78, 0.96, 0.8, "d8342c")
    for y0, y1, x0, x1 in ((0.44, 0.66, 0.03, 0.86), (0.22, 0.44, 0.06, 0.8), (0.06, 0.22, 0.12, 0.52)):
        p.box(x0, y0, x1, y1, "38444c")
        p.box(x0 - 0.02, y0 - 0.025, x1 + 0.03, y0 + 0.015, "f4f2ea")
        p.box(x0 - 0.02, y0 + 0.008, x1 + 0.03, y0 + 0.015, "a8b0b4")
        n = int((x1 - x0) / 0.075)
        for k in range(n):  # redes coloridas
            x = x0 + 0.015 + k * 0.075
            col = ("e8413a", "f6d13c", "2f86d8", "37a857", "f08a2e", "e667a8")[(k + int(y0 * 50)) % 6]
            p.poly([(x, y0 + 0.05), (x + 0.018, y0 + 0.105), (x + 0.042, y0 + 0.105), (x + 0.06, y0 + 0.05), (x + 0.042, y0 + 0.14), (x + 0.018, y0 + 0.14)], col)
        for k in range(n + 2):
            x = x0 + k * (x1 - x0) / (n + 1)
            p.box(x - 0.003, y0, x + 0.004, y1, "f4f2ea")
        p.box(x0, y1 - 0.045, x1, y1 - 0.035, "f4f2ea")
        p.box(x0, y1 - 0.02, x1, y1 - 0.012, "f4f2ea")
    p.block(0.56, 0.05, 0.74, 0.2, "f4f2ea")
    p.box(0.58, 0.08, 0.7, 0.13, "8fb3c4")
    p.block(0.3, 0.0, 0.35, 0.05, "d8342c")


def boi_gate(p):
    """Portal metade vermelho, metade azul, com os dois bois."""
    for x0, col, trim in ((0.02, "d8262c", "f4f2ea"), (0.9, "2458b8", "f4f2ea")):
        p.block(x0, 0.2, x0 + 0.08, 1.0, col, 0.25)
        for k in range(6):
            p.poly([(x0 + 0.01, 0.32 + k * 0.11), (x0 + 0.04, 0.28 + k * 0.11), (x0 + 0.07, 0.32 + k * 0.11), (x0 + 0.04, 0.36 + k * 0.11)], trim)
    steps = 60
    for k in range(steps):
        x0, x1 = k / steps, (k + 1) / steps
        top = 0.2 - 0.12 * math.sin(math.pi * (k + 0.5) / steps)
        col = "d8262c" if k < steps / 2 else "2458b8"
        p.box(x0, top, x1, top + 0.16, col)
        p.box(x0, top, x1, top + 0.014, "f2c84a")
        p.box(x0, top + 0.146, x1, top + 0.16, "f2c84a")
        if k % 3 == 1 and not 12 < k < 47:
            p.ball((x0 + x1) / 2, top + 0.08, 0.008, "f4f2ea")
    for s, star in ((-1, "d8262c"), (1, "2458b8")):  # cabeças dos bois, de frente
        x, y, hide = 0.5 + s * 0.13, 0.17, "f4f2ea" if s < 0 else "24262e"
        for e in (-1, 1):
            p.line(x + e * 0.03, y - 0.07, x + e * 0.062, y - 0.115, "f2e4c0", 6)
            p.line(x + e * 0.062, y - 0.115, x + e * 0.055, y - 0.155, "f2e4c0", 4)
            p.poly([(x + e * 0.03, y - 0.05), (x + e * 0.075, y - 0.035), (x + e * 0.035, y - 0.005)], hide)
        p.poly([(x - 0.043, y - 0.085), (x + 0.043, y - 0.085), (x + 0.03, y + 0.075), (x - 0.03, y + 0.075)], hide)
        p.oval(x, y + 0.075, 0.034, 0.035, "e8a8a0" if s < 0 else "5a5e68")
        for e in (-1, 1):
            p.ball(x + e * 0.022, y - 0.02, 0.0065, "18141a" if s < 0 else "f4f2ea")
            p.ball(x + e * 0.012, y + 0.075, 0.004, "18141a")
        p.poly([(x, y - 0.075), (x + 0.012, y - 0.05), (x, y - 0.02), (x - 0.012, y - 0.05)], star)
