"""Elementos típicos do Paraná, Santa Catarina e Rio Grande do Sul."""
import math

from typical_north import tree_tunnel

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "pr": {
        "border_obelisk": (620, 1700, 6), "red_phone_box": (420, 980, 5), "iron_bridge": (8000, 3600, 14),
        "tube_station": (1700, 860, 7), "red_bus": (2600, 860, 7),
    },
    "sc": {
        "pirate_ship": (2000, 1900, 9), "stone_tower": (900, 1700, 7), "apple_crates": (900, 560, 5),
        "royal_palm": (1000, 3000, 9), "timber_gate": (6000, 3100, 11), "papaya_ox": (760, 780, 5),
    },
    "rs": {
        "balloon_filling": (2000, 1150, 8), "sweets_window": (1300, 1050, 6), "swan_boats": (1500, 720, 6),
        "stone_gate": (6000, 3100, 11), "green_tunnel": (6400, 3000, 11),
    },
}


def border_obelisk(p):
    """Marco da fronteira pintado de verde e amarelo."""
    p.block(0.0, 0.93, 1.0, 1.0, "b8b4a8")
    p.block(0.12, 0.86, 0.88, 0.93, "d8d4c8")
    p.poly([(0.24, 0.86), (0.4, 0.08), (0.5, 0.0), (0.6, 0.08), (0.76, 0.86)], "f6d13c")
    for y0, y1 in ((0.0, 0.3), (0.58, 0.86)):
        def half(y):
            return 0.1 * y / 0.08 if y < 0.08 else 0.1 + 0.16 * (y - 0.08) / 0.78
        p.poly([(0.5 - half(y0), y0), (0.5 - half(max(y0, 0.08)), max(y0, 0.08)), (0.5 - half(y1), y1),
                (0.5 + half(y1), y1), (0.5 + half(max(y0, 0.08)), max(y0, 0.08)), (0.5 + half(y0), y0)], "2a9a4a")
    for py in range(int(p.h * 0.86)):  # face na sombra
        for px in range(p.w // 2, p.w):
            col = p.c.get(px, py)
            if col is not None:
                p.c.set(px, py, tuple(int(v * 0.78) for v in col))


def red_phone_box(p):
    """Cabine telefônica vermelha, à inglesa."""
    p.block(0.06, 0.94, 0.94, 1.0, "2c2e36", 0.0)
    p.block(0.1, 0.1, 0.9, 0.95, "d0231c", 0.12)
    p.poly([(0.06, 0.12), (0.12, 0.05), (0.5, 0.0), (0.88, 0.05), (0.94, 0.12)], "d0231c")
    p.box(0.06, 0.1, 0.94, 0.125, "8c1410")
    p.box(0.2, 0.135, 0.8, 0.175, "f8f2dc")
    p.box(0.19, 0.2, 0.75, 0.88, "3a4a50")
    for r in range(8):
        for k in range(3):
            w = (0.1, 0.24, 0.1)[k]
            x = (0.21, 0.35, 0.63)[k]
            p.box(x, 0.21 + r * 0.083, x + w, 0.28 + r * 0.083, "a9cad2" if (r + k) % 3 else "d8ecf0")


def iron_bridge(p):
    """Ponte de ferro da serra, com o trem passando por cima."""
    iron, light, dark = "8a5a44", "b07a5c", "5a3628"
    for x0 in (0.02, 0.86):  # pilares treliçados
        x1 = x0 + 0.12
        for x in (x0, x1 - 0.022):
            p.block(x, 0.38, x + 0.022, 1.0, iron, 0.35)
        for k in range(5):
            y = 0.4 + k * 0.12
            p.line(x0 + 0.02, y, x1 - 0.02, y + 0.12, light, 4)
            p.line(x1 - 0.02, y, x0 + 0.02, y + 0.12, dark, 4)
            p.box(x0, y - 0.008, x1, y + 0.008, iron)
        p.block(x0 - 0.02, 0.96, x1 + 0.02, 1.0, "a8a294", 0.0)
    p.block(0.0, 0.22, 1.0, 0.25, light, 0.0)
    p.block(0.0, 0.36, 1.0, 0.4, iron, 0.0)
    for k in range(20):
        x = k * 0.05
        p.line(x, 0.25, x + 0.025, 0.36, light, 4)
        p.line(x + 0.025, 0.36, x + 0.05, 0.25, dark, 4)
        p.box(x, 0.24, x + 0.006, 0.37, iron)
    # Trem de passageiros.
    p.box(0.0, 0.205, 1.0, 0.22, "3a3d44")
    for k in range(4):
        x0 = 0.02 + k * 0.245
        loco = k == 3
        p.block(x0, 0.065 if loco else 0.05, x0 + 0.235, 0.19, "2f7a5a" if loco else "a8302a", 0.03)
        p.box(x0, 0.04, x0 + 0.235, 0.062, "c8c4b8")
        p.box(x0, 0.15, x0 + 0.235, 0.158, "f2c84a")
        if loco:
            p.box(x0 + 0.17, 0.08, x0 + 0.22, 0.12, "8fb3c4")
            for i in range(6):
                p.box(x0 + 0.02 + i * 0.022, 0.09, x0 + 0.032 + i * 0.022, 0.135, "1f5a40")
        else:
            for i in range(8):
                p.box(x0 + 0.012 + i * 0.028, 0.08, x0 + 0.032 + i * 0.028, 0.125, "ffe9a0" if (i + k) % 3 else "8fb3c4")
        for i in (0.03, 0.06, 0.17, 0.2):
            p.ball(x0 + i, 0.197, 0.008, "24262c")


def tube_station(p):
    """Estação-tubo: cilindro de vidro com as portas elevadas."""
    for x in (0.12, 0.5, 0.86):
        p.block(x, 0.76, x + 0.03, 1.0, "8a8f96")
    p.block(0.04, 0.72, 0.96, 0.8, "b4bac2", 0.0)
    for y in range(int(p.h * 0.12), int(p.h * 0.73)):
        t = (y / p.h - 0.12) / 0.61
        inset = 0.05 * (1 - math.sin(math.pi * min(1.0, 0.12 + t * 0.85)))
        col = (216, 240, 246) if t < 0.16 else (168, 208, 220) if t < 0.5 else (130, 176, 194)
        p.c.rect(p.w * (0.05 + inset), y, p.w * (0.95 - inset), y, col)
    for k, (shirt, skin) in enumerate((("e8413a", "e0a884"), ("f6d13c", "6e4530"), ("2f86d8", "a06c48"), ("f4f2ea", "8a5a3c"))):
        p.person(0.2 + k * 0.17, 0.72, 0.42, shirt, "3c4a66", skin)
    for k in range(9):  # anéis do tubo
        x = 0.06 + k * 0.108
        p.box(x, 0.12, x + 0.012, 0.73, "5a6068")
        p.box(x, 0.12, x + 0.004, 0.73, "e4ecf0")
    p.box(0.08, 0.1, 0.92, 0.14, "5a6068")
    for x in (0.27, 0.6):
        p.block(x, 0.2, x + 0.13, 0.72, "c8dce4")
        p.box(x + 0.06, 0.2, x + 0.068, 0.72, "5a6068")
    for k in range(5):  # escada na ponta
        p.box(0.0 + k * 0.012, 0.96 - k * 0.05, 0.08, 1.0 - k * 0.05, "9aa2aa")


def red_bus(p):
    """Ônibus vermelho biarticulado."""
    for k, (x0, x1) in enumerate(((0.0, 0.32), (0.345, 0.655), (0.68, 1.0))):
        p.block(x0, 0.08, x1, 0.86, "d8262c", 0.02)
        p.box(x0, 0.08, x1, 0.13, "f0605c")
        p.box(x0 + 0.01, 0.24, x1 - 0.01, 0.54, "2c3a44")
        for i in range(5):
            p.box(x0 + 0.014 + i * 0.06, 0.26, x0 + 0.066 + i * 0.06, 0.52, "8fb3c4" if (i + k) % 2 else "a9cad2")
        p.box(x0, 0.68, x1, 0.71, "f4f2ea")
        for i in (0.09, 0.2):
            p.box(x0 + i, 0.24, x0 + i + 0.05, 0.84, "a81c20")
            p.box(x0 + i + 0.005, 0.27, x0 + i + 0.045, 0.72, "8fb3c4")
            p.box(x0 + i + 0.023, 0.24, x0 + i + 0.027, 0.84, "2c2e36")
    for x in (0.32, 0.655):  # sanfonas
        for i in range(3):
            p.box(x + i * 0.0085, 0.12, x + 0.0045 + i * 0.0085, 0.82, "24262c")
            p.box(x + 0.0045 + i * 0.0085, 0.12, x + 0.0085 + i * 0.0085, 0.82, "4a4e58")
    p.box(0.955, 0.2, 1.0, 0.56, "a9cad2")
    p.ball(0.99, 0.74, 0.01, "ffe9a0")
    for x in (0.05, 0.27, 0.42, 0.6, 0.73, 0.94):
        p.wheel(x, 0.88, 0.036)


def pirate_ship(p):
    """Barco pirata de passeio, com velas e a caveira."""
    p.water(0.5, 0.95, 0.5, 0.045, "2f8fa8", "d8f4f4")
    for x, top in ((0.28, 0.08), (0.54, 0.0), (0.76, 0.12)):
        p.box(x - 0.008, top, x + 0.01, 0.74, "6a4224")
    for x, y0, y1, half in ((0.28, 0.16, 0.36, 0.12), (0.28, 0.39, 0.62, 0.14), (0.54, 0.1, 0.32, 0.12), (0.54, 0.35, 0.62, 0.15), (0.76, 0.2, 0.42, 0.1), (0.76, 0.45, 0.63, 0.11)):
        p.poly([(x - half * 0.85, y0), (x + half * 0.85, y0), (x + half, (y0 + y1) / 2), (x + half * 0.92, y1), (x, y1 - 0.025), (x - half * 0.92, y1), (x - half * 0.9, (y0 + y1) / 2)], "24262e")
        p.box(x - half, y0 - 0.012, x + half, y0, "8a5a34")
        p.line(x + half * 0.5, y0, x + half * 0.6, y1 - 0.02, "3c404c", 2)
    p.oval(0.54, 0.46, 0.05, 0.05, "f4f2ea")
    p.box(0.515, 0.5, 0.565, 0.535, "f4f2ea")
    for s in (-1, 1):
        p.ball(0.54 + s * 0.02, 0.465, 0.013, "24262e")
        p.line(0.54 - s * 0.07, 0.535, 0.54 + s * 0.07, 0.575, "f4f2ea", 3)
    p.poly([(0.54, 0.0), (0.66, 0.025), (0.54, 0.06)], "d8342c")
    p.poly([(0.06, 0.62), (0.2, 0.62), (0.22, 0.72), (0.8, 0.72), (0.95, 0.63), (0.9, 0.78), (0.82, 0.94), (0.16, 0.94), (0.08, 0.8)], "8a5430")
    p.poly([(0.08, 0.8), (0.9, 0.78), (0.82, 0.94), (0.16, 0.94)], "6a3e22")
    p.box(0.07, 0.62, 0.21, 0.64, "e0b030")
    p.line(0.22, 0.725, 0.8, 0.725, "e0b030", 3)
    p.line(0.93, 0.65, 1.0, 0.56, "6a4224", 4)
    for k in range(7):
        p.block(0.25 + k * 0.078, 0.77, 0.285 + k * 0.078, 0.81, "e0b030", 0.0)
        p.box(0.257 + k * 0.078, 0.777, 0.279 + k * 0.078, 0.803, "18141a")
    for k in range(3):
        p.box(0.09 + k * 0.04, 0.67, 0.115 + k * 0.04, 0.71, "ffe9a0")


def stone_tower(p):
    """Torre de pedra da entrada da cidade, com telhado em ponta."""
    p.poly([(0.0, 0.28), (0.5, 0.0), (1.0, 0.28)], "6a4a3c")
    p.poly([(0.5, 0.0), (1.0, 0.28), (0.5, 0.28)], "4c342a")
    p.box(0.0, 0.27, 1.0, 0.29, "3a2620")
    p.box(0.12, 0.29, 0.88, 1.0, "7e7a74")
    for r in range(17):
        x = 0.12 - (r % 2) * 0.07
        while x < 0.88:
            wide = p.rng.uniform(0.11, 0.2)
            tone = p.rng.choice(("a49e94", "8e8a84", "b4aea2", "989084"))
            y = 0.295 + r * 0.0415
            p.box(max(0.12, x) + 0.008, y, min(0.88, x + wide), y + 0.034, tone)
            if x > 0.6:
                p.box(max(0.12, x) + 0.008, y, min(0.88, x + wide), y + 0.034, "726e68")
            x += wide + 0.008
    p.oval(0.5, 0.42, 0.13, 0.04, "3a2620", True)
    p.box(0.37, 0.42, 0.63, 0.55, "3a2620")
    p.box(0.4, 0.43, 0.6, 0.54, "ffe9a0")
    p.box(0.49, 0.4, 0.51, 0.55, "3a2620")
    p.oval(0.5, 0.74, 0.17, 0.045, "3a2620", True)
    p.box(0.33, 0.74, 0.67, 1.0, "3a2620")
    p.box(0.37, 0.75, 0.63, 1.0, "6a4224")


def apple_crates(p):
    """Caixas de madeira cheias de maçãs."""
    for x0, y0 in ((0.0, 0.55), (0.5, 0.55), (0.25, 0.1)):
        for k in range(8):
            p.ball(x0 + 0.055 + k * 0.053, y0 + 0.08 - (k % 2) * 0.05, 0.034, ("d8262c", "e8483a", "c81e28")[k % 3])
            p.box(x0 + 0.053 + k * 0.053, y0 - 0.01 - (k % 2) * 0.05, x0 + 0.062 + k * 0.053, y0 + 0.03 - (k % 2) * 0.05, "4a7a34")
        for r in range(3):
            p.block(x0, y0 + 0.11 + r * 0.115, x0 + 0.48, y0 + 0.2 + r * 0.115, "c89a62", 0.0)
        for x in (x0, x0 + 0.44):
            p.block(x, y0 + 0.08, x + 0.04, y0 + 0.445, "a87848", 0.0)


def royal_palm(p):
    """Palmeira-imperial, muito alta e reta."""
    p.poly([(0.44, 0.3), (0.54, 0.3), (0.57, 1.0), (0.42, 1.0)], "b8b0a4")
    p.poly([(0.51, 0.3), (0.54, 0.3), (0.57, 1.0), (0.52, 1.0)], "8a8278")
    for k in range(24):
        p.box(0.43, 0.33 + k * 0.028, 0.56, 0.333 + k * 0.028, "a09888")
    p.poly([(0.44, 0.31), (0.46, 0.19), (0.53, 0.19), (0.545, 0.31)], "5fa04a")
    for k, a in enumerate((-2.95, -0.2, -2.6, -0.55, -2.25, -0.9, -1.95, -1.2, -1.57)):
        p.frond(0.495, 0.2, 0.46, a, ("2f7a38", "3f9444", "57ac50")[k % 3], 0.5)


def _half_timber(p, x0, y0, x1, y1, cols, rows):
    """Parede enxaimel: madeira escura sobre tijolo claro."""
    p.box(x0, y0, x1, y1, "f4ecd8")
    w, h = (x1 - x0) / cols, (y1 - y0) / rows
    for r in range(rows):
        for k in range(cols):
            x, y = x0 + k * w, y0 + r * h
            if (k + r) % 2:
                p.line(x, y, x + w, y + h, "5a3420", 4)
            else:
                p.line(x + w, y, x, y + h, "5a3420", 4)
    for k in range(cols + 1):
        p.box(x0 + k * w - 0.004, y0, x0 + k * w + 0.004, y1, "5a3420")
    for r in range(rows + 1):
        p.box(x0 - 0.004, y0 + r * h - 0.008, x1 + 0.004, y0 + r * h + 0.008, "5a3420")


def timber_gate(p):
    """Pórtico de enxaimel, com telhado íngreme e flores nas janelas."""
    for x0, x1 in ((0.0, 0.13), (0.87, 1.0)):
        _half_timber(p, x0 + 0.01, 0.3, x1 - 0.01, 0.98, 2, 4)
        p.box(x0 + 0.045, 0.53, x0 + 0.085, 0.63, "ffe9a0")
        p.box(x0 + 0.038, 0.63, x0 + 0.092, 0.65, "5a3420")
        for k in range(5):
            p.ball(x0 + 0.043 + k * 0.011, 0.63, 0.008, ("e8413a", "f2508c")[k % 2])
        p.tiles(x0 - 0.0, x1 + 0.0, x0 + 0.06, x1 - 0.06, 0.02, 0.31, "a8402c", 14)
        p.block(x0, 0.95, x1, 1.0, "9a948a", 0.0)
    _half_timber(p, 0.13, 0.3, 0.87, 0.42, 12, 1)
    p.tiles(0.11, 0.89, 0.15, 0.85, 0.17, 0.3, "a8402c", 60)
    for k in range(6):
        x = 0.19 + k * 0.118
        p.box(x, 0.335, x + 0.03, 0.4, "ffe9a0")
        p.box(x - 0.006, 0.4, x + 0.036, 0.414, "5a3420")
        for i in range(4):
            p.ball(x + i * 0.01, 0.4, 0.007, ("e8413a", "f2508c")[i % 2])
    for px in range(int(p.w * 0.13), int(p.w * 0.87)):  # arco de madeira
        u = (px / p.w - 0.5) / 0.37
        y = 0.43 + 0.14 * abs(u) ** 5
        p.box(px / p.w, 0.42, (px + 1) / p.w, y + 0.012, "5a3420")


def papaya_ox(p):
    """Boi de mamão dançando, com a saia de chita."""
    p.poly([(0.08, 0.36), (0.66, 0.34), (0.74, 0.88), (0.02, 0.9)], "24262e")
    p.oval(0.37, 0.36, 0.31, 0.13, "24262e")
    for k in range(26):
        x, y = p.rng.uniform(0.1, 0.62), p.rng.uniform(0.34, 0.66)
        p.ball(x, y, 0.026, ("f2508c", "f6d13c", "e8413a", "f4f2ea", "2f86d8")[k % 5])
    for k in range(10):
        p.poly([(0.03 + k * 0.07, 0.72), (0.1 + k * 0.07, 0.72), (0.1 + k * 0.071, 0.9), (0.02 + k * 0.071, 0.9)], ("d8342c", "f6d13c", "2f86d8", "37a857")[k % 4])
    for x in (0.18, 0.28, 0.5, 0.6):
        p.box(x, 0.89, x + 0.045, 1.0, "8a5a3c")
    p.poly([(0.62, 0.34), (0.74, 0.24), (0.86, 0.3), (0.78, 0.56), (0.68, 0.56)], "24262e")
    p.oval(0.82, 0.36, 0.12, 0.13, "24262e")
    p.oval(0.92, 0.42, 0.07, 0.075, "f0c8a8")
    p.ball(0.94, 0.4, 0.012, "3a1c14")
    p.ball(0.84, 0.32, 0.028, "f4f2ea")
    p.ball(0.845, 0.32, 0.014, "18141a")
    p.poly([(0.79, 0.26), (0.83, 0.2), (0.86, 0.27), (0.825, 0.33)], "f4f2ea")
    for x0, x1, x2 in ((0.74, 0.68, 0.72), (0.86, 0.92, 0.9)):
        p.line(x0, 0.25, x1, 0.14, "f2e4c0", 7)
        p.line(x1, 0.14, x2, 0.04, "f2e4c0", 5)
        p.ball(x2, 0.035, 0.022, "f2508c")
    p.line(0.07, 0.38, 0.0, 0.6, "24262e", 5)


def balloon_filling(p):
    """Balão deitado, enchendo com o maçarico ao lado da pista."""
    cols = ("e8413a", "f6d13c", "2f86d8", "f4f2ea", "37a857")
    cx, cy, rx, ry = 0.4, 0.5, 0.4, 0.5
    for px in range(int(p.w * 0.78)):
        for py in range(p.h):
            x, y = (px + 0.5) / p.w, (py + 0.5) / p.h
            u = (x - cx) / rx
            half = ry * math.sqrt(max(0.0, 1 - u * u)) if u < 0.35 else ry * 0.937 * (1 - (u - 0.35) / 0.72)
            mid = cy + 0.24 * max(0.0, u - 0.1)
            if half <= 0.01 or abs(y - mid) > half:
                continue
            v = (y - mid) / half
            col = cols[int((math.asin(max(-1.0, min(1.0, v))) / math.pi + 0.5) * 9.99) % 5]
            f = 0.2 if v < -0.55 else 0.0 if v < 0.25 else -0.2 if v < 0.7 else -0.38
            base = [int(col[i:i + 2], 16) for i in (0, 2, 4)]
            p.c.set(px, py, tuple(round(c + (255 - c) * f if f > 0 else c * (1 + f)) for c in base))
    p.block(0.88, 0.7, 1.0, 0.96, "a87848")
    for k in range(4):
        p.box(0.88, 0.74 + k * 0.055, 1.0, 0.75 + k * 0.055, "7a5232")
    for y in (0.7, 0.93):
        p.line(0.78, 0.74, 0.88, y, "3a3d44", 2)
    p.poly([(0.89, 0.78), (0.82, 0.73), (0.76, 0.74), (0.82, 0.8)], "f8982a")
    p.poly([(0.89, 0.775), (0.84, 0.75), (0.8, 0.752), (0.84, 0.785)], "ffe27a")
    p.person(0.9, 1.0, 0.36, "e8413a", "3c4a66", "c8906a")


def sweets_window(p):
    """Vitrine de doces com um quindim gigante em cima."""
    p.oval(0.5, 0.165, 0.2, 0.15, "f2b01c")
    p.oval(0.5, 0.105, 0.15, 0.08, "f8cc3c")
    p.oval(0.5, 0.09, 0.05, 0.03, "c8841a", True)
    p.oval(0.44, 0.075, 0.035, 0.015, "fff0a8", True)
    p.oval(0.5, 0.3, 0.27, 0.035, "f4f2ea")
    p.block(0.02, 0.32, 0.98, 1.0, "e87fa8", 0.04)
    p.box(0.02, 0.32, 0.98, 0.37, "f8b0cc")
    p.box(0.08, 0.42, 0.92, 0.82, "fbf4e4")
    for r in range(2):
        y = 0.6 + r * 0.2
        p.box(0.08, y, 0.92, y + 0.02, "c89a62")
        for k in range(9):
            x = 0.125 + k * 0.094
            kind = (k + r * 2) % 4
            if kind == 0:
                p.oval(x, y - 0.03, 0.036, 0.035, "f2b01c")
            elif kind == 1:
                p.block(x - 0.032, y - 0.06, x + 0.032, y, "7a4028")
                p.box(x - 0.032, y - 0.06, x + 0.032, y - 0.045, "f4ecd8")
            elif kind == 2:
                p.ball(x, y - 0.03, 0.03, "5a2c1c")
                p.ball(x, y - 0.052, 0.01, "d8262c")
            else:
                p.oval(x, y - 0.022, 0.038, 0.025, "f4e4c0")
                p.ball(x, y - 0.045, 0.014, "e8413a")
    for x in (0.08, 0.36, 0.64, 0.905):
        p.box(x, 0.42, x + 0.015, 0.82, "b85480")
    p.line(0.14, 0.7, 0.26, 0.46, "ffffff", 2)
    p.line(0.17, 0.72, 0.29, 0.48, "ffffff", 2)
    for k in range(12):
        p.poly([(0.02 + k * 0.08, 0.37), (0.1 + k * 0.08, 0.37), (0.06 + k * 0.08, 0.43)], "f4f2ea" if k % 2 else "d8548c")


def swan_boats(p):
    """Lago com pedalinhos de cisne."""
    p.oval(0.5, 0.78, 0.5, 0.22, "4a8a44", True)
    p.water(0.5, 0.78, 0.47, 0.19, "2c5a64", "a8ccd0")
    for x, y, s in ((0.3, 0.72, 1.0), (0.7, 0.84, 1.15)):
        def at(dx, dy):
            return x + dx * s, y + dy * s
        p.oval(*at(0.0, 0.0), 0.15 * s, 0.1 * s, "f4f4f0")
        p.poly([at(-0.15, -0.04), at(-0.19, -0.16), at(-0.06, -0.08)], "f4f4f0")
        p.poly([at(-0.1, -0.06), at(-0.12, -0.18), at(0.04, -0.06)], "dcdce0")
        for k in range(22):  # pescoço em S
            t = k / 21
            cx, cy = at(0.12 + 0.035 * math.sin(t * 4.2), -0.04 - t * 0.42)
            p.ball(cx, cy, 0.018 * s, "f4f4f0")
        cx, cy = at(0.1, -0.47)
        p.ball(cx + 0.01 * s, cy, 0.028 * s, "f4f4f0")
        p.poly([(cx + 0.03 * s, cy - 0.02 * s), (cx + 0.075 * s, cy + 0.035 * s), (cx + 0.03 * s, cy + 0.04 * s)], "f08a2e")
        p.ball(cx + 0.02 * s, cy - 0.01 * s, 0.006, "18141a")
        for dx, shirt, skin in ((-0.045, "e8413a", "c8906a"), (0.03, "2f86d8", "8a5a3c")):
            hx, hy = at(dx, -0.17)
            p.ball(hx, hy, 0.02 * s, skin)
            p.box(hx - 0.024 * s, hy + 0.04 * s, hx + 0.024 * s, hy + 0.13 * s, shirt)
        for k in range(5):
            px, py = at(-0.14 + k * 0.06, 0.09)
            p.box(px, py, px + 0.035, py + 0.014, "d8ecee")
    p.canopy(0.06, 0.92, 0.07, 0.07, "4a9a44", 26, "b48ae0", 0.3)
    p.canopy(0.94, 0.66, 0.07, 0.07, "4a9a44", 26, "b48ae0", 0.3)


def stone_gate(p):
    """Pórtico de pedra e madeira da serra, com hortênsias."""
    for x0, x1 in ((0.0, 0.125), (0.875, 1.0)):
        p.box(x0 + 0.008, 0.36, x1 - 0.008, 1.0, "6c6a66")
        for r in range(15):
            x = x0 + 0.008 - (r % 2) * 0.012
            while x < x1 - 0.01:
                wide = p.rng.uniform(0.018, 0.034)
                a, b = max(x0 + 0.008, x) + 0.0015, min(x1 - 0.008, x + wide)
                if b > a:
                    p.box(a, 0.365 + r * 0.043, b, 0.4 + r * 0.043, p.rng.choice(("a49e94", "8e8a84", "b4aea2", "989084")))
                x += wide + 0.0015
        p.box(x0 + 0.045, 0.52, x0 + 0.08, 0.66, "5a3420")
        p.box(x0 + 0.049, 0.53, x0 + 0.076, 0.65, "ffe9a0")
        p.poly([(x0 - 0.005, 0.37), ((x0 + x1) / 2, 0.06), (x1 + 0.005, 0.37)], "5a4438")
        p.poly([((x0 + x1) / 2, 0.06), (x1 + 0.005, 0.37), ((x0 + x1) / 2, 0.37)], "3e2e26")
        p.canopy((x0 + x1) / 2, 0.965, 0.07, 0.045, "4a8a4c", 60, "8a7ae0", 0.45)
    p.block(0.115, 0.36, 0.885, 0.4, "7a4c30", 0.0)
    p.block(0.115, 0.46, 0.885, 0.49, "7a4c30", 0.0)
    for k in range(28):
        p.block(0.125 + k * 0.027, 0.4, 0.137 + k * 0.027, 0.46, "a06c44", 0.0)
    p.poly([(0.32, 0.37), (0.5, 0.12), (0.68, 0.37)], "f4ecd8")
    for s in (-1, 1):
        p.line(0.5, 0.11, 0.5 + s * 0.2, 0.385, "5a4438", 14)
        p.line(0.5, 0.16, 0.5 + s * 0.09, 0.36, "7a4c30", 5)
    p.box(0.496, 0.14, 0.504, 0.36, "7a4c30")
    for k in range(6):  # coração de flores no frontão
        a = math.tau * k / 6
        p.ball(0.5 + math.cos(a) * 0.016, 0.29 + math.sin(a) * 0.03, 0.01, "8a7ae0")
    p.ball(0.5, 0.29, 0.009, "f6d13c")


def green_tunnel(p):
    """Túnel verde de tipuanas."""
    tree_tunnel(p, "4a9a3c", "e8d040", 0.05, "5a4a3c")
