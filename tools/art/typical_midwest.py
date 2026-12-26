"""Elementos típicos de Mato Grosso, Mato Grosso do Sul e Goiás."""
import math

from typical_north import _horse, tree_tunnel

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "mt": {
        "grain_truck": (2000, 1050, 7), "jaguar": (900, 520, 5), "pantanal_gate": (5600, 2500, 10),
        "red_cliff": (2600, 2100, 10), "center_obelisk": (640, 2200, 7), "street_thermometer": (420, 1250, 5),
    },
    "ms": {
        "log_truck": (2000, 1050, 7), "log_pile": (1300, 560, 6), "saint_float": (900, 1050, 6),
        "fish_fountain": (1100, 1150, 6), "macaw_palm": (760, 1700, 6), "ipe_tunnel": (6400, 3000, 11),
    },
    "go": {
        "alien_doll": (420, 760, 5), "ufo_gate": (5600, 2900, 10), "steam_pool": (1600, 760, 7),
        "masked_rider": (820, 1000, 5), "snack_trailer": (1300, 900, 6),
    },
}


def _truck_cab(p, col):
    """Cavalo mecânico à direita do desenho."""
    p.block(0.78, 0.2, 0.96, 0.78, col, 0.12)
    p.poly([(0.78, 0.2), (0.93, 0.2), (0.96, 0.32), (0.78, 0.32)], col)
    p.poly([(0.83, 0.3), (0.94, 0.3), (0.965, 0.48), (0.83, 0.48)], "8fb3c4")
    p.box(0.8, 0.52, 0.94, 0.535, "f4f2ea")
    p.block(0.93, 0.56, 0.995, 0.8, col, 0.2)
    p.ball(0.98, 0.7, 0.014, "ffe9a0")
    p.box(0.765, 0.1, 0.78, 0.5, "b4bac2")
    p.box(0.02, 0.76, 0.97, 0.82, "2c2e36")
    for x in (0.08, 0.165, 0.25, 0.7, 0.785, 0.93):
        p.wheel(x, 0.89, 0.052)


def grain_truck(p):
    """Carreta graneleira carregada de soja."""
    p.poly([(0.02, 0.26), (0.12, 0.17), (0.3, 0.13), (0.5, 0.15), (0.66, 0.17), (0.74, 0.26)], "e0b850")
    p.poly([(0.02, 0.26), (0.12, 0.17), (0.3, 0.13), (0.34, 0.2), (0.2, 0.26)], "f0d078")
    p.block(0.01, 0.25, 0.75, 0.75, "2f7a4a", 0.03)
    p.box(0.01, 0.25, 0.75, 0.29, "57a874")
    for k in range(9):
        p.box(0.04 + k * 0.08, 0.29, 0.053 + k * 0.08, 0.75, "1f5a36")
    p.box(0.01, 0.5, 0.75, 0.52, "1f5a36")
    for k in range(12):
        p.box(0.02 + k * 0.061, 0.71, 0.05 + k * 0.061, 0.74, "d8342c" if k % 2 else "f4f2ea")
    _truck_cab(p, "d8342c")


def log_truck(p):
    """Carreta carregada de toras de eucalipto."""
    for r in range(6):
        for y in range(3):
            c = ("c89a62", "b8885a", "d4a870")[(r + y) % 3]
            p.box(0.03, 0.2 + r * 0.085 + y * 0.028, 0.74, 0.228 + r * 0.085 + y * 0.028, c)
        p.box(0.03, 0.28 + r * 0.085, 0.74, 0.288 + r * 0.085, "7a5636")
        p.box(0.37, 0.2 + r * 0.085, 0.384, 0.285 + r * 0.085, "5a3f28")
        for k in range(8):
            p.box(0.06 + k * 0.085 + (r % 2) * 0.03, 0.23 + r * 0.085, 0.09 + k * 0.085 + (r % 2) * 0.03, 0.238 + r * 0.085, "9a7048")
        p.ball(0.03, 0.24 + r * 0.085, 0.022, "e4c08a")
        p.ball(0.74, 0.24 + r * 0.085, 0.022, "e4c08a")
    for x in (0.02, 0.2, 0.54, 0.72):
        p.block(x, 0.12, x + 0.018, 0.78, "5a5e68")
    _truck_cab(p, "2f6ab8")


def log_pile(p):
    """Pilha de toras vista pela ponta."""
    n = 9
    for r in range(4):
        for k in range(n - r):
            x, y = 0.065 + (k + r * 0.5) * 0.108, 0.87 - r * 0.21
            p.ball(x, y, 0.057, "7a5636")
            p.ball(x, y, 0.046, "dcb47a")
            p.ring(x, y, 0.026, "b08450", 1)
            p.ball(x, y, 0.008, "8a6238")
    for x in (0.0, 0.975):
        p.block(x, 0.3, x + 0.025, 1.0, "5a3f28")


def jaguar(p):
    """Onça-pintada deitada numa laje da margem."""
    p.rocks(0.0, 1.0, 0.66, 1.0, "9a8c74", 0.25, 9)
    fur = "e0a040"
    p.line(0.14, 0.58, 0.05, 0.7, fur, 8)
    p.line(0.05, 0.7, 0.13, 0.82, fur, 7)
    p.oval(0.42, 0.53, 0.3, 0.17, fur)
    p.oval(0.24, 0.56, 0.13, 0.15, fur)
    p.oval(0.6, 0.48, 0.14, 0.17, fur)
    p.line(0.56, 0.68, 0.82, 0.7, fur, 12)
    p.line(0.2, 0.7, 0.4, 0.71, fur, 11)
    for s in (-1, 1):
        p.ball(0.74 + s * 0.075, 0.2, 0.034, fur)
        p.ball(0.74 + s * 0.075, 0.205, 0.017, "2a1c14")
    p.oval(0.74, 0.33, 0.115, 0.16, fur)
    p.oval(0.755, 0.41, 0.06, 0.07, "f8ecd4")
    p.poly([(0.735, 0.365), (0.785, 0.365), (0.76, 0.4)], "a8504a")
    for s in (-1, 1):
        p.oval(0.75 + s * 0.05, 0.305, 0.018, 0.02, "f4e87a")
        p.ball(0.75 + s * 0.05, 0.305, 0.008, "18141a")
    for k in range(46):  # rosetas
        x, y = p.rng.uniform(0.14, 0.68), p.rng.uniform(0.4, 0.68)
        if ((x - 0.42) / 0.3) ** 2 + ((y - 0.53) / 0.16) ** 2 < 0.95:
            p.ball(x, y, 0.014, "3a2414")
            p.ball(x, y, 0.006, "b87830")
    for x, y in ((0.68, 0.24), (0.74, 0.2), (0.8, 0.24), (0.66, 0.36), (0.83, 0.36), (0.6, 0.69), (0.68, 0.69), (0.28, 0.71), (0.35, 0.71), (0.09, 0.64), (0.06, 0.73)):
        p.ball(x, y, 0.009, "3a2414")
    p.canopy(0.06, 0.93, 0.08, 0.08, "6a9a40", 16)
    p.canopy(0.94, 0.92, 0.08, 0.1, "6a9a40", 18)


def pantanal_gate(p):
    """Porteira da Transpantaneira: troncos e telhadinho de duas águas."""
    for x in (0.02, 0.085, 0.89, 0.955):
        p.block(x, 0.2, x + 0.026, 1.0, "8a6038", 0.35)
    for s0 in (0.02, 0.89):
        for y in (0.45, 0.62, 0.8):
            p.block(s0, y, s0 + 0.09, y + 0.025, "6c4828", 0.0)
    p.tiles(0.0, 1.0, 0.05, 0.95, 0.02, 0.17, "a8603c", 60)
    p.block(0.01, 0.17, 0.99, 0.215, "7a5232", 0.0)
    p.block(0.3, 0.235, 0.7, 0.37, "b0804c", 0.0)
    p.box(0.305, 0.35, 0.695, 0.37, "8a6038")
    for x in (0.34, 0.66):
        p.box(x, 0.21, x + 0.006, 0.24, "3a3d44")
    # Tuiuiú e jacaré recortados na madeira.
    p.oval(0.41, 0.3, 0.02, 0.026, "f4f2ea")
    p.line(0.425, 0.285, 0.44, 0.262, "d8342c", 4)
    p.line(0.44, 0.262, 0.462, 0.275, "24262c", 4)
    for x in (0.405, 0.415):
        p.line(x, 0.32, x, 0.345, "24262c", 2)
    p.poly([(0.52, 0.32), (0.55, 0.29), (0.6, 0.285), (0.66, 0.3), (0.66, 0.315), (0.6, 0.325)], "3f7a3c")
    for k in range(5):
        p.box(0.553 + k * 0.012, 0.277, 0.559 + k * 0.012, 0.29, "3f7a3c")
    p.box(0.61, 0.313, 0.66, 0.318, "f4f2ea")


def red_cliff(p):
    """Paredão vermelho colado à estrada, com o guarda-corpo na frente."""
    cracks = {p.rng.randrange(p.w): p.rng.uniform(0.0, 0.7) for _ in range(26)}
    for px in range(p.w):
        u = px / p.w
        top = p.h * (0.04 + 0.05 * math.sin(px * 0.05) + 0.03 * math.sin(px * 0.13) + 0.5 * max(0.0, u - 0.82) ** 1.3 * 5 + 0.3 * max(0.0, 0.1 - u) * 5)
        for py in range(int(max(0, top)), p.h):
            band = math.sin(py * 0.12 + math.sin(px * 0.035) * 1.6)
            col = (196, 88, 52) if band > 0.4 else (170, 70, 44) if band > -0.5 else (220, 132, 84)
            if py - top < 4:
                col = (238, 170, 116)
            if px in cracks and cracks[px] < py / p.h < cracks[px] + 0.3:
                col = (112, 44, 30)
            if int(px / 17) % 4 == 3:
                col = tuple(int(v * 0.82) for v in col)
            p.c.set(px, py, col)
    for x in (0.12, 0.3, 0.52, 0.7):
        p.canopy(x, 0.06, 0.07, 0.045, "5f9a3c", 20)
    p.canopy(0.5, 0.95, 0.5, 0.05, "6a9a40", 80)
    for k in range(7):
        p.block(0.03 + k * 0.15, 0.86, 0.055 + k * 0.15, 1.0, "f4f2ea")
    p.block(0.0, 0.87, 1.0, 0.92, "c4ccd2", 0.0)


def center_obelisk(p):
    """Obelisco do centro geodésico: agulha branca num pedestal."""
    for k in range(3):
        p.block(0.02 + k * 0.09, 0.93 - k * 0.035, 0.98 - k * 0.09, 0.968 - k * 0.035 if k else 1.0, "d8d4c8", 0.15)
    p.poly([(0.34, 0.86), (0.43, 0.06), (0.5, 0.0), (0.57, 0.06), (0.66, 0.86)], "f4f2ea")
    p.poly([(0.5, 0.86), (0.5, 0.0), (0.57, 0.06), (0.66, 0.86)], "bcc0c4")
    p.block(0.3, 0.78, 0.7, 0.87, "8a7a68")
    p.ball(0.5, 0.825, 0.07, "d8a83c")
    for k in range(5):
        p.box(0.4, 0.2 + k * 0.11, 0.6, 0.206 + k * 0.11, "b0b4b8")


def street_thermometer(p):
    """Termômetro de rua com a coluna vermelha quase no topo."""
    p.block(0.42, 0.42, 0.58, 1.0, "5a5e68", 0.35)
    p.block(0.06, 0.0, 0.94, 0.5, "24262e", 0.0)
    p.box(0.11, 0.02, 0.89, 0.48, "f08a2e")
    p.box(0.11, 0.02, 0.89, 0.12, "ffc04a")
    p.ball(0.72, 0.13, 0.13, "ffe27a")  # sol
    for k in range(8):
        a = math.tau * k / 8
        p.line(0.72 + math.cos(a) * 0.15, 0.13 + math.sin(a) * 0.05, 0.72 + math.cos(a) * 0.2, 0.13 + math.sin(a) * 0.068, "ffe27a", 2)
    p.box(0.27, 0.06, 0.43, 0.37, "f4f8f8")
    p.ball(0.35, 0.39, 0.13, "f4f8f8")
    p.ball(0.35, 0.39, 0.095, "e02a24")
    p.box(0.31, 0.09, 0.39, 0.37, "e02a24")
    for k in range(7):
        p.box(0.46, 0.08 + k * 0.042, 0.54 if k % 2 else 0.6, 0.088 + k * 0.042, "24262e")


def saint_float(p):
    """Andor enfeitado de flores e fitas, ao lado de uma fogueirinha."""
    for x in (0.16, 0.78):
        p.block(x, 0.62, x + 0.05, 1.0, "8a6038")
    p.block(0.0, 0.6, 1.0, 0.66, "a87848", 0.0)
    for k in range(12):
        p.ball(0.05 + k * 0.082, 0.665, 0.042, ("f2508c", "f6d13c", "f4f2ea", "e8413a")[k % 4])
    for x in (0.18, 0.78):
        p.block(x, 0.2, x + 0.04, 0.6, "f4f2ea")
        for k in range(6):
            p.ball(x + 0.02, 0.23 + k * 0.065, 0.03, ("f2508c", "f6d13c", "2f86d8")[k % 3])
    for k in range(21):
        a = math.pi * k / 20
        p.ball(0.5 - math.cos(a) * 0.32, 0.21 - math.sin(a) * 0.16, 0.035, ("f2508c", "f6d13c", "f4f2ea", "2f86d8")[k % 4])
    p.poly([(0.42, 0.6), (0.45, 0.33), (0.55, 0.33), (0.6, 0.6)], "c84a30")
    p.poly([(0.52, 0.6), (0.53, 0.34), (0.57, 0.36), (0.6, 0.6)], "3f8a4a")
    p.ball(0.5, 0.29, 0.042, "c8906a")
    p.ring(0.5, 0.275, 0.07, "f2c84a", 2)
    for k in range(7):
        x = 0.06 + k * 0.145
        col = ("e8413a", "f6d13c", "2f86d8", "f4f2ea", "37a857")[k % 5]
        p.line(x, 0.68, x + (0.02 if k % 2 else -0.02), 0.88, col, 4)


def fish_fountain(p):
    """Chafariz com três peixes piraputanga saltando."""
    p.oval(0.5, 0.9, 0.49, 0.095, "c4bcae")
    p.water(0.5, 0.88, 0.44, 0.07, "39b0c8", "e4fafc")
    p.oval(0.5, 0.86, 0.17, 0.05, "8a8272")
    for x, top in ((0.33, 0.66), (0.67, 0.66), (0.5, 0.48)):
        p.box(x - 0.012, top, x + 0.012, 0.85, "5a5e68")
    for x, y, a in ((0.24, 0.47, -1.1), (0.76, 0.47, -2.04), (0.5, 0.27, -1.57)):
        for k in range(24):
            t = k / 23
            r = 0.085 * math.sin(math.pi * (0.1 + t * 0.85))
            cx, cy = x + math.cos(a) * (t - 0.5) * 0.4, y + math.sin(a) * (t - 0.5) * 0.4 * p.w / p.h
            p.ball(cx, cy, max(0.014, r), "c8ccc4" if t > 0.12 else "e8502c")
        tx, ty = x - math.cos(a) * 0.22, y - math.sin(a) * 0.22 * p.w / p.h
        for s in (-1, 1):
            p.leaf(tx, ty, 0.12, a + math.pi + s * 0.5, "e8502c", 0.24)
        hx, hy = x + math.cos(a) * 0.14, y + math.sin(a) * 0.14 * p.w / p.h
        p.ball(hx + 0.02, hy, 0.02, "f6d13c")
        p.ball(hx + 0.02, hy, 0.01, "18141a")
        p.leaf(x, y, 0.1, a + 2.2, "e8702c", 0.3)
    for s in (-1, 1):
        for k in range(20):
            t = k / 19
            p.box(0.5 + s * (0.1 + 0.28 * t), 0.84 - 0.2 * math.sin(math.pi * t), 0.52 + s * (0.1 + 0.28 * t), 0.855 - 0.2 * math.sin(math.pi * t), "e4fafc")


def _macaw(p, x, y, size, flip=1):
    """Arara-canindé: azul por cima e amarela por baixo."""
    q = p.w / p.h
    p.poly([(x - size * 0.2 * flip, y + size * 0.4 * q), (x + size * 0.12 * flip, y + size * 0.4 * q), (x - size * 0.35 * flip, y + size * 1.7 * q)], "1f62b8")
    p.oval(x, y, size * 0.36, size * 0.62 * q, "f2b82c")
    p.poly([(x - size * 0.4 * flip, y - size * 0.4 * q), (x - size * 0.05 * flip, y - size * 0.5 * q), (x - size * 0.02 * flip, y + size * 0.4 * q), (x - size * 0.34 * flip, y + size * 0.7 * q)], "2878d8")
    p.ball(x + size * 0.06 * flip, y - size * 0.7 * q, size * 0.3, "2878d8")
    p.ball(x + size * 0.16 * flip, y - size * 0.66 * q, size * 0.16, "f4f2ea")
    p.ball(x + size * 0.14 * flip, y - size * 0.7 * q, size * 0.06, "18141a")
    p.poly([(x + size * 0.26 * flip, y - size * 0.85 * q), (x + size * 0.52 * flip, y - size * 0.6 * q), (x + size * 0.3 * flip, y - size * 0.4 * q)], "24262c")


def macaw_palm(p):
    """Tronco seco de palmeira com o ninho das araras-canindé."""
    p.poly([(0.36, 0.12), (0.62, 0.1), (0.66, 1.0), (0.34, 1.0)], "9a8468")
    p.poly([(0.55, 0.1), (0.62, 0.1), (0.66, 1.0), (0.57, 1.0)], "6f5c46")
    p.poly([(0.36, 0.14), (0.4, 0.07), (0.46, 0.12), (0.52, 0.05), (0.62, 0.12)], "7f6a50")
    for k in range(15):
        p.box(0.35, 0.18 + k * 0.055, 0.65, 0.184 + k * 0.055, "6f5c46")
    p.oval(0.48, 0.34, 0.1, 0.055, "1c1410", True)
    _macaw(p, 0.5, 0.36, 0.15)
    _macaw(p, 0.22, 0.17, 0.22, -1)
    p.line(0.1, 0.26, 0.4, 0.27, "6f5c46", 5)
    _macaw(p, 0.74, 0.09, 0.2)
    p.canopy(0.5, 0.97, 0.36, 0.03, "5f9a3c", 34)


def ipe_tunnel(p):
    """Túnel de ipês floridos."""
    tree_tunnel(p, "b85cc0", "f0a8ec", 0.3, "6b5a50")


def alien_doll(p):
    """Boneco de ET na porta da pousada."""
    p.oval(0.5, 0.95, 0.42, 0.05, "9a8c74")
    for s in (-1, 1):
        p.line(0.5 + s * 0.09, 0.68, 0.5 + s * 0.12, 0.93, "6fc05a", 9)
        p.line(0.5 + s * 0.16, 0.48, 0.5 + s * 0.33, 0.6 if s < 0 else 0.36, "6fc05a", 7)
        p.ball(0.5 + s * 0.34, 0.61 if s < 0 else 0.34, 0.06, "8ad874")
    p.oval(0.5, 0.57, 0.19, 0.16, "6fc05a")
    p.oval(0.5, 0.25, 0.36, 0.21, "7fd068")
    p.poly([(0.2, 0.34), (0.8, 0.34), (0.5, 0.49)], "74c45e")
    for s in (-1, 1):
        for k in range(20):
            t = k / 19
            p.ball(0.5 + s * (0.1 + t * 0.15), 0.33 - t * 0.09, 0.045 + 0.035 * math.sin(math.pi * t), "18141a")
        p.ball(0.5 + s * 0.2, 0.25, 0.025, "f4f8f8")
        p.line(0.5 + s * 0.12, 0.08, 0.5 + s * 0.2, 0.01, "6fc05a", 3)
        p.ball(0.5 + s * 0.2, 0.015, 0.035, "f2508c")
    p.line(0.44, 0.415, 0.56, 0.415, "2c6a28", 2)


def ufo_gate(p):
    """Portal da cidade com um disco voador pousado em cima."""
    for x in (0.03, 0.9):
        p.poly([(x - 0.01, 1.0), (x + 0.01, 0.34), (x + 0.06, 0.34), (x + 0.08, 1.0)], "d8d4c8")
        p.poly([(x + 0.042, 0.34), (x + 0.06, 0.34), (x + 0.08, 1.0), (x + 0.05, 1.0)], "a8a498")
        for k in range(4):
            p.ball(x + 0.035, 0.46 + k * 0.12, 0.013, ("7a4fb8", "2f86d8", "37a857", "f6d13c")[k])
    p.block(0.02, 0.3, 0.98, 0.39, "7a4fb8", 0.0)
    p.box(0.02, 0.375, 0.98, 0.39, "4f2f86")
    for k in range(24):
        p.ball(0.05 + k * 0.039, 0.345, 0.005 + (k % 3) * 0.002, "f4f2ea" if k % 2 else "f6d13c")
    p.oval(0.5, 0.12, 0.13, 0.115, "9ad8e8")
    p.oval(0.47, 0.085, 0.04, 0.03, "e4fafc", True)
    p.ball(0.5, 0.13, 0.026, "7fd068")
    for s in (-1, 1):
        p.ball(0.5 + s * 0.011, 0.13, 0.008, "18141a")
    p.oval(0.5, 0.21, 0.3, 0.075, "b4bac2")
    p.oval(0.5, 0.235, 0.3, 0.045, "7e8690")
    p.oval(0.5, 0.265, 0.13, 0.03, "5a5e68")
    for k in range(11):
        x = 0.23 + k * 0.054
        p.ball(x, 0.225 + 0.022 * math.sqrt(max(0.0, 1 - ((x - 0.5) / 0.3) ** 2)), 0.011, ("ffe27a", "ff7ab8", "7ae8a0")[k % 3])


def steam_pool(p):
    """Piscina de água quente soltando vapor, com banhistas."""
    p.oval(0.5, 0.82, 0.49, 0.17, "e8e0d0")
    p.oval(0.5, 0.8, 0.44, 0.13, "2f8fb0", True)
    p.water(0.5, 0.8, 0.42, 0.115, "49c0dc", "e4fafc")
    for x, skin, hair in ((0.28, "a06c48", "2a1a14"), (0.44, "e0a884", "8a5a30"), (0.68, "6e4530", "1c1410")):
        p.ball(x, 0.73, 0.027, skin)
        p.box(x - 0.022, 0.67, x + 0.022, 0.705, hair)
        p.oval(x, 0.785, 0.045, 0.022, skin)
        p.oval(x, 0.81, 0.055, 0.012, "e4fafc", True)
    p.canopy(0.04, 0.8, 0.05, 0.11, "3f8f45", 16)
    p.canopy(0.96, 0.8, 0.05, 0.12, "3f8f45", 16)
    for k in range(6):  # vapor subindo em fiapos vazados
        x0 = 0.17 + k * 0.13
        for i in range(34):
            t = i / 33
            if i % 5 == 4:
                continue
            x = x0 + math.sin(t * 6 + k * 1.3) * 0.022
            r = 0.008 + 0.015 * math.sin(math.pi * t)
            p.oval(x, 0.68 - t * (0.5 + (k % 3) * 0.07), r, r * 1.6, "e8f0f2" if i % 2 else "d4e0e4", True)


def masked_rider(p):
    """Mascarado das Cavalhadas: máscara de boi e cavalo coberto de flores."""
    _horse(p, "e8e0d4", "f2508c")
    for k in range(34):
        x, y = p.rng.uniform(0.2, 0.74), p.rng.uniform(0.5, 0.7)
        p.ball(x, y, 0.021, ("f2508c", "f6d13c", "e8413a", "2f86d8", "f4f2ea")[k % 5])
    p.poly([(0.36, 0.48), (0.6, 0.48), (0.64, 0.78), (0.34, 0.78)], "f6d13c")
    for k in range(4):
        p.box(0.355, 0.53 + k * 0.065, 0.625, 0.55 + k * 0.065, "e8413a")
    p.block(0.39, 0.29, 0.59, 0.5, "7a3fb0")
    for k in range(3):
        p.ball(0.44 + k * 0.05, 0.36 + (k % 2) * 0.05, 0.02, "f6d13c")
    p.line(0.56, 0.33, 0.7, 0.44, "7a3fb0", 9)
    p.line(0.41, 0.33, 0.29, 0.2, "7a3fb0", 9)
    p.ball(0.28, 0.18, 0.028, "f4f2ea")
    for s in (-1, 1):  # máscara de boi
        p.line(0.5 + s * 0.06, 0.13, 0.5 + s * 0.15, 0.09, "f2e4c0", 7)
        p.line(0.5 + s * 0.15, 0.09, 0.5 + s * 0.14, 0.025, "f2e4c0", 5)
        p.poly([(0.5 + s * 0.06, 0.15), (0.5 + s * 0.15, 0.17), (0.5 + s * 0.07, 0.2)], "8a3a2c")
    p.poly([(0.41, 0.11), (0.59, 0.11), (0.57, 0.27), (0.43, 0.27)], "b8503c")
    p.oval(0.5, 0.265, 0.075, 0.035, "f0c8a8")
    for s in (-1, 1):
        p.ball(0.5 + s * 0.045, 0.175, 0.022, "f4f2ea")
        p.ball(0.5 + s * 0.045, 0.175, 0.011, "18141a")
        p.ball(0.5 + s * 0.025, 0.265, 0.009, "3a1c14")
    for k in range(5):
        p.ball(0.42 + k * 0.04, 0.09, 0.024, ("f2508c", "f6d13c", "f4f2ea")[k % 3])


def snack_trailer(p):
    """Pit-dog: trailer de sanduíche com toldo, balcão e banquetas."""
    p.block(0.02, 0.14, 0.84, 0.82, "f4f0e4", 0.04)
    p.box(0.02, 0.66, 0.84, 0.72, "d8342c")
    p.box(0.02, 0.74, 0.84, 0.77, "f2b82c")
    p.box(0.1, 0.26, 0.7, 0.56, "3a3430")
    p.box(0.12, 0.28, 0.68, 0.33, "ffe9a0")
    p.person(0.24, 0.92, 0.6, "f4f2ea", skin="a06c48", hat="d8342c", legs=False)
    p.block(0.42, 0.42, 0.62, 0.55, "9aa2aa")
    for k in range(3):
        p.oval(0.46 + k * 0.06, 0.42, 0.024, 0.016, "7a4028")
    for k in range(9):
        p.poly([(0.08 + k * 0.071, 0.2), (0.151 + k * 0.071, 0.2), (0.136 + k * 0.075, 0.31), (0.06 + k * 0.075, 0.31)], "f4f2ea" if k % 2 else "d8342c")
    p.block(0.06, 0.55, 0.74, 0.6, "c89a62", 0.0)
    # Sanduíche gigante no teto.
    p.oval(0.4, 0.07, 0.15, 0.065, "d89a4c")
    p.box(0.26, 0.085, 0.54, 0.105, "5fa83c")
    p.box(0.26, 0.105, 0.54, 0.125, "7a4028")
    p.box(0.27, 0.125, 0.53, 0.145, "d89a4c")
    for k in range(6):
        p.ball(0.31 + k * 0.035, 0.04 + (k % 2) * 0.015, 0.005, "fbf4dc")
    p.wheel(0.3, 0.88, 0.07)
    p.box(0.84, 0.76, 0.97, 0.79, "5a5e68")
    p.box(0.7, 0.8, 0.72, 0.98, "5a5e68")
    for x in (0.5, 0.62, 0.9):
        p.oval(x, 0.75, 0.04, 0.02, "d8342c")
        p.box(x - 0.006, 0.76, x + 0.008, 0.98, "9aa2aa")
        p.box(x - 0.03, 0.97, x + 0.035, 1.0, "5a5e68")
