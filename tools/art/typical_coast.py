"""O que ocupa a beira da pista onde antes havia jangadas, canoas e barcos no
seco: um objeto ligado a cada cidade do litoral (e a Capitólio)."""
import math

from scenery_pen import shade

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "ba": {"cocoa_sacks": (1300, 820, 6), "fruit_stand": (1300, 1050, 6)},
    "ce": {"sand_bottles": (1200, 1000, 6), "giant_crab": (1500, 1000, 6), "lagoon_hammock": (1700, 900, 6)},
    "pa": {"carimbo_drums": (1300, 760, 6)},
    "mg": {"rock_cascade": (1700, 1150, 7)},
    "rj": {"salt_windmill": (1700, 2300, 7), "salt_piles": (1500, 620, 6), "cachaca_barrels": (1400, 860, 6)},
    "sc": {"surfboard_rack": (1300, 1100, 6)},
}


def _sack(p, x, y, rx, ry, col="c8a468"):
    p.oval(x, y, rx, ry, col)
    p.poly([(x - rx * 0.3, y - ry * 0.8), (x + rx * 0.3, y - ry * 0.8), (x + rx * 0.45, y - ry * 1.3), (x - rx * 0.45, y - ry * 1.3)], shade(col, 0.12))
    p.box(x - rx * 0.36, y - ry * 0.9, x + rx * 0.36, y - ry * 0.78, "7a5232")
    p.box(x - rx * 0.55, y - ry * 0.05, x + rx * 0.5, y + ry * 0.06, shade(col, -0.25))
    p.box(x - rx * 0.55, y + ry * 0.2, x + rx * 0.5, y + ry * 0.31, shade(col, -0.25))


def cocoa_sacks(p):
    """Ilhéus: sacas de cacau empilhadas, com frutos abertos na frente."""
    for x, y in ((0.36, 0.3), (0.62, 0.3)):
        _sack(p, x, y, 0.15, 0.2)
    for x, y in ((0.2, 0.62), (0.49, 0.62), (0.78, 0.62)):
        _sack(p, x, y, 0.155, 0.25)
    p.poly([(0.3, 0.8), (0.72, 0.8), (0.66, 0.99), (0.36, 0.99)], "a87848")  # cesto
    for k in range(5):
        p.box(0.31, 0.82 + k * 0.035, 0.71, 0.83 + k * 0.035, "7a5232")
    for k, c in enumerate(("e8a020", "d8642c", "e8b83a", "b8402c", "e8a020")):
        x = 0.35 + k * 0.08
        p.oval(x, 0.78, 0.05, 0.085, c)
        p.box(x - 0.004, 0.71, x + 0.004, 0.84, shade(c, -0.3))
    for x in (0.13, 0.86):  # fruto aberto, com a polpa branca
        p.oval(x, 0.93, 0.085, 0.065, "b8642c")
        p.oval(x, 0.92, 0.06, 0.04, "f8f0e0", True)
        for j in range(4):
            p.ball(x - 0.036 + j * 0.024, 0.92, 0.009, "8a5a3c")


def fruit_stand(p):
    """Porto Seguro: barraca de frutas e coco verde das passarelas da praia."""
    for x in (0.08, 0.89):
        p.block(x, 0.2, x + 0.03, 0.98, "8a6038", 0.3)
    p.box(0.12, 0.3, 0.88, 0.62, "6a4a34")
    for k, c in enumerate(("e8413a", "f4f2ea") * 5):  # toldo listrado
        x = k * 0.1
        p.poly([(0.1 + k * 0.08, 0.03), (0.18 + k * 0.08, 0.03), (x + 0.1, 0.24), (x, 0.24)], c)
        p.oval(x + 0.05, 0.24, 0.05, 0.05, c, True)
    for k in range(4):  # cachos de banana pendurados
        x = 0.22 + k * 0.18
        p.box(x - 0.004, 0.27, x + 0.004, 0.34, "7a5232")
        for j in range(4):
            p.oval(x - 0.036 + j * 0.024, 0.39 + abs(j - 1.5) * 0.008, 0.013, 0.06, "f6d13c")
    p.person(0.5, 0.92, 0.6, "2f9ac8", skin="7a4c34", hat="f0e4c0", legs=False)
    p.block(0.05, 0.62, 0.95, 0.98, "2f9a8a", 0.03)
    for k in range(8):
        p.box(0.05 + k * 0.1125, 0.66, 0.056 + k * 0.1125, 0.98, "1f7468")
    p.box(0.02, 0.61, 0.98, 0.65, "f0d090")
    fruit = ("f08a2e", "e8413a", "f6d13c", "f08a2e")
    for g, c in enumerate(fruit):
        for j in range(6):
            p.ball(0.1 + g * 0.14 + (j % 3) * 0.036 + (0.018 if j > 2 else 0), 0.59 - (j // 3) * 0.05, 0.024, c)
    for j in range(6):  # cocos
        p.ball(0.71 + (j % 3) * 0.075 + (0.037 if j > 2 else 0) * (1 if j < 5 else 0), 0.57 - (j // 3) * 0.08, 0.041, "4f9a3c")


def sand_bottles(p):
    """Canoa Quebrada: garrafas de areia colorida, com desenhos em camadas."""
    p.block(0.04, 0.8, 0.96, 0.87, "a87848", 0.0)
    for x in (0.1, 0.84):
        p.block(x, 0.87, x + 0.06, 1.0, "7a5232", 0.3)
    layers = ("e8703a", "f6e2b0", "b8402c", "f0b04a", "8a4a6a", "f4f0e0", "d8582c", "f6c878")
    for i, (x, half, top) in enumerate(((0.19, 0.125, 0.3), (0.5, 0.155, 0.1), (0.81, 0.125, 0.3))):
        neck = half * 0.36
        p.box(x - neck, top - 0.03, x + neck, top + 0.16, "bcd8d8")
        p.box(x - neck * 0.9, top - 0.09, x + neck * 0.9, top - 0.01, "a87848")
        base = 0.8
        y0 = top + 0.15
        for px in range(int(p.w * (x - half)), int(p.w * (x + half))):
            u = (px / p.w - x) / half
            shoulder = y0 + 0.09 * abs(u) ** 3
            for py in range(int(p.h * shoulder), int(p.h * base)):
                v = (py / p.h - y0) / (base - y0)
                wave = 0.05 * math.sin(u * 5.0 + i * 2.0 + v * 4.0)
                c = layers[int(max(0.0, v + wave) * 8 + i * 3) % len(layers)]
                p.c.set(px, py, shade(c, 0.12 if u < -0.45 else -0.2 if u > 0.65 else 0.0))
        p.box(x - half * 0.72, y0 + 0.1, x - half * 0.6, base - 0.06, "fdf8ee")
    p.oval(0.5, 0.55, 0.075, 0.1, "f4f0e0", True)  # a lua e a estrela da vila
    p.oval(0.53, 0.53, 0.06, 0.08, "b8402c", True)
    p.ball(0.53, 0.53, 0.018, "f4f0e0")


def giant_crab(p):
    """Fortaleza: o caranguejo gigante das barracas de praia."""
    red = "e2502c"
    p.oval(0.5, 0.94, 0.42, 0.06, "e8d4a0", True)
    for s in (-1, 1):
        for k in range(3):  # pernas
            y = 0.62 + k * 0.05
            p.line(0.5 + s * 0.2, y, 0.5 + s * (0.42 - k * 0.05), y - 0.06, shade(red, -0.12), 6)
            p.line(0.5 + s * (0.42 - k * 0.05), y - 0.06, 0.5 + s * (0.46 - k * 0.07), 0.93, shade(red, -0.25), 5)
        p.line(0.5 + s * 0.2, 0.52, 0.5 + s * 0.36, 0.42, red, 9)  # garra
        p.line(0.5 + s * 0.36, 0.42, 0.5 + s * 0.35, 0.28, red, 9)
        p.oval(0.5 + s * 0.355, 0.2, 0.105, 0.16, red)
        p.poly([(0.5 + s * 0.33, 0.0), (0.5 + s * 0.385, 0.0), (0.5 + s * 0.35, 0.2)], "3a2a2c")
        p.line(0.5 + s * 0.09, 0.42, 0.5 + s * 0.1, 0.27, red, 4)
        p.ball(0.5 + s * 0.1, 0.25, 0.034, "f8f4ea")
        p.ball(0.5 + s * 0.095, 0.25, 0.016, "18141a")
    p.oval(0.5, 0.58, 0.29, 0.24, red)
    p.oval(0.5, 0.72, 0.2, 0.09, "f4b48a", True)
    for x, y in ((0.36, 0.5), (0.43, 0.43), (0.57, 0.43), (0.64, 0.5), (0.5, 0.48)):
        p.ball(x, y, 0.016, "f4946a")
    for k in range(9):  # sorriso
        t = k / 8 - 0.5
        p.box(0.49 + t * 0.2, 0.655 - t * t * 0.12, 0.51 + t * 0.2, 0.68 - t * t * 0.12, "7a1c14")


def lagoon_hammock(p):
    """Jericoacoara: rede armada dentro da lagoa de água clara."""
    p.oval(0.5, 0.88, 0.5, 0.12, "f4ead0", True)
    p.water(0.5, 0.88, 0.46, 0.1, "3fc4c8", "d8fafa")
    for x, lean in ((0.12, -0.03), (0.86, 0.03)):
        p.line(x + 0.01, 0.9, x + 0.01 + lean, 0.1, "8a6038", 7)
        p.line(x, 0.9, x + lean, 0.1, "b88a58", 2)
    p.poly([(0.0, 0.1), (0.28, 0.12), (0.12, 0.0)], "c8a058")  # palha nos mourões
    p.poly([(0.72, 0.12), (1.0, 0.1), (0.88, 0.0)], "c8a058")
    stripes = ("e8413a", "f4f2ea", "f6c23c", "2f9ac8", "f4f2ea")
    for px in range(int(p.w * 0.1), int(p.w * 0.89)):
        t = (px / p.w - 0.1) / 0.79
        sag = max(0.0, math.sin(math.pi * t))
        top, deep = 0.24 + 0.3 * sag ** 1.3, 0.02 + 0.2 * sag
        for py in range(int(p.h * top), int(p.h * (top + deep))):
            c = stripes[int(t * 20) % len(stripes)] if 0.14 < t < 0.86 else "f4f2ea"
            v = (py / p.h - top) / deep
            p.c.set(px, py, shade(c, 0.1 if v < 0.2 else -0.22 if v > 0.75 else 0.0))
        if 0.2 < t < 0.8 and px % 4 < 2:  # varanda de renda
            p.c.rect(px, p.h * (top + deep), px, p.h * (top + deep + 0.05 + 0.02 * (px % 12 > 5)), (244, 242, 234))


def carimbo_drums(p):
    """Salinópolis: os curimbós, tambores deitados do carimbó, e as maracas."""
    p.oval(0.5, 0.93, 0.48, 0.07, "d8b888", True)
    for x, y, r, c in ((0.3, 0.6, 0.15, "a85a2c"), (0.66, 0.64, 0.13, "8a4a2c")):
        ry = r * p.w / p.h
        for k in range(24):  # tronco escavado, deitado para o fundo
            t = k / 23
            p.oval(x + 0.16 * (1 - t), y - 0.16 * (1 - t), r * (0.86 + 0.14 * t), ry * (0.86 + 0.14 * t), shade(c, -0.25 + 0.2 * t), True)
        p.oval(x, y, r, ry, c)
        p.oval(x, y, r * 0.86, ry * 0.86, "f0dcb4")  # couro
        p.oval(x, y, r * 0.42, ry * 0.42, "e0c494", True)
        for k in range(10):
            a = math.tau * k / 10
            p.ball(x + math.cos(a) * r * 0.93, y + math.sin(a) * ry * 0.93, 0.012, "f6d13c")
    for x, c in ((0.08, "e8413a"), (0.91, "2f9a5a")):  # maracas fincadas na areia
        p.line(x, 0.62, x, 0.94, "7a5232", 4)
        p.oval(x, 0.5, 0.06, 0.15, c)
        p.box(x - 0.05, 0.48, x + 0.05, 0.52, "f6d13c")
    for k in range(3):  # fitas
        p.line(0.08, 0.66, 0.05 + k * 0.03, 0.84, ("f6d13c", "2f86d8", "f4f2ea")[k], 2)


def rock_cascade(p):
    """Capitólio: paredão de quartzito com uma cascata e o poço verde."""
    p.rocks(0.0, 0.5, 0.16, 0.94, "c09a72", 0.16, 6)
    p.rocks(0.5, 1.0, 0.08, 0.94, "b08a64", 0.14, 6)
    p.poly([(0.42, 0.14), (0.6, 0.14), (0.63, 0.86), (0.39, 0.86)], "6a4e3a")
    for k in range(22):
        t = k / 21
        p.line(0.44 + t * 0.14, 0.15, 0.415 + t * 0.19, 0.86, ("e4fafc", "9adcec", "c4eef6", "f8ffff")[k % 4], 2)
    p.canopy(0.14, 0.22, 0.15, 0.09, "5f9a40", 40)
    p.canopy(0.84, 0.12, 0.14, 0.08, "5f9a40", 38)
    p.canopy(0.03, 0.84, 0.05, 0.08, "4f8a3c", 14)
    p.oval(0.52, 0.92, 0.44, 0.075, "1f9a88", True)
    p.oval(0.51, 0.89, 0.15, 0.04, "e4fafc", True)
    for k in range(7):
        p.box(0.2 + k * 0.1, 0.93 + (k % 2) * 0.02, 0.25 + k * 0.1, 0.94 + (k % 2) * 0.02, "8ae4d4")
    p.rocks(0.06, 0.24, 0.82, 1.0, "a07a58", 0.06, 6)
    p.rocks(0.8, 0.98, 0.84, 1.0, "a07a58", 0.06, 6)


def salt_windmill(p):
    """Arraial do Cabo: o cata-vento das salinas da região, com o sal no pé."""
    for s in (-1, 1):  # torre de madeira
        p.line(0.5 + s * 0.05, 0.3, 0.5 + s * 0.2, 0.95, "8a6038", 6)
        p.line(0.5 + s * 0.02, 0.3, 0.5 + s * 0.08, 0.95, "6a4a30", 4)
    for k in range(4):
        y, a, b = 0.4 + k * 0.15, 0.073 + k * 0.035, 0.073 + (k + 1) * 0.035
        p.box(0.5 - a, y, 0.5 + a, y + 0.012, "b88a58")
        if k < 3:
            p.line(0.5 - a, y, 0.5 + b, y + 0.15, "7a5636", 3)
            p.line(0.5 + a, y, 0.5 - b, y + 0.15, "7a5636", 3)
    ry = p.w / p.h
    for k in range(8):  # pás de pano
        a = math.tau * (k + 0.3) / 8
        b = a + 0.42
        tip = (0.5 + math.cos(a) * 0.44, 0.28 + math.sin(a) * 0.44 * ry * 0.86)
        side = (0.5 + math.cos(b) * 0.4, 0.28 + math.sin(b) * 0.4 * ry * 0.86)
        root = (0.5 + math.cos(a) * 0.1, 0.28 + math.sin(a) * 0.1 * ry)
        p.poly([root, tip, side], ("f8f6ee", "e2ded0")[k % 2])
        p.line(0.5, 0.28, *tip, "7a5232", 3)
    p.ball(0.5, 0.28, 0.045, "9aa2aa")
    p.oval(0.5, 0.96, 0.5, 0.04, "bcdce4", True)
    for x, w, top in ((0.17, 0.16, 0.85), (0.83, 0.17, 0.83), (0.5, 0.13, 0.88)):
        p.poly([(x, top), (x + w, 0.975), (x - w, 0.975)], "fbfbf8")
        p.poly([(x, top), (x + w, 0.975), (x + w * 0.2, 0.975)], "cfdbe2")


def salt_piles(p):
    """Arraial do Cabo: montes de sal das salinas, com o rodo de madeira."""
    p.oval(0.5, 0.9, 0.5, 0.1, "a8d4e0", True)
    for k in range(8):
        p.box(0.08 + k * 0.11, 0.91 + (k % 3) * 0.02, 0.14 + k * 0.11, 0.925 + (k % 3) * 0.02, "e8f6fa")
    for x, w, top in ((0.72, 0.24, 0.2), (0.28, 0.27, 0.06), (0.52, 0.18, 0.44)):
        p.poly([(x, top), (x + w, 0.9), (x - w, 0.9)], "f4f4f0")
        p.poly([(x, top), (x + w, 0.9), (x + w * 0.15, 0.9)], "c8d6de")
        p.oval(x, top + 0.05, w * 0.1, 0.05, "ffffff", True)
        for _ in range(26):
            v = p.rng.uniform(0.2, 0.95)
            u = p.rng.uniform(-0.9, 0.9) * v
            p.box(x + u * w, top + (0.9 - top) * v, x + u * w + 0.012, top + (0.9 - top) * v + 0.02, "ffffff" if u < 0.1 else "aebfca")
    p.line(0.98, 0.96, 0.84, 0.12, "a87848", 4)
    p.poly([(0.76, 0.1), (0.93, 0.04), (0.94, 0.13), (0.77, 0.19)], "7a5232")


def cachaca_barrels(p):
    """Paraty: tonéis de cachaça dos alambiques, com a cana ao lado."""
    for k in range(7):  # cana encostada
        x = 0.8 + k * 0.026
        p.line(x, 0.97, x + 0.03, 0.12 + (k % 3) * 0.06, ("9ab04a", "b8a04a", "7f9a3c")[k % 3], 5)
        for j in range(5):
            p.box(x + 0.004 * j - 0.012, 0.84 - j * 0.14, x + 0.004 * j + 0.018, 0.855 - j * 0.14, "6a7a2c")
        p.leaf(x + 0.03, 0.14 + (k % 3) * 0.06, 0.1, -1.0 - k * 0.3, "5f9a3c", 0.14)
    for x, y in ((0.22, 0.7), (0.58, 0.7), (0.4, 0.27)):
        r = 0.175
        ry = r * p.w / p.h
        p.oval(x, y, r, ry, "8a5230")
        p.ring(x, y, r * 0.95, "5a5e68", 4)
        p.oval(x, y, r * 0.78, ry * 0.78, "b87840", True)
        for j in range(6):
            q = x - r * 0.62 + j * r * 0.25
            h = ry * 0.78 * math.sqrt(max(0.0, 1 - ((q - x) / (r * 0.78)) ** 2))
            p.box(q, y - h, q + 0.006, y + h, "8a5230")
        p.box(x - r * 0.7, y - 0.025, x + r * 0.7, y + 0.025, "9a6434")
        p.box(x - 0.012, y + ry * 0.42, x + 0.018, y + ry * 0.6, "e8c04a")
    p.block(0.02, 0.95, 0.79, 1.0, "6a4a30", 0.0)
    for x in (0.03, 0.4, 0.755):
        p.poly([(x - 0.03, 0.97), (x + 0.03, 0.97), (x, 0.82)], "6a4a30")


def surfboard_rack(p):
    """Florianópolis: pranchas de surfe no cavalete, de pé na areia."""
    p.oval(0.5, 0.96, 0.48, 0.04, "f0e0b8", True)
    boards = (("2fb0c8", "f4f2ea"), ("f4f2ea", "e8413a"), ("f6c23c", "2f5ab0"), ("e85a8a", "f4f2ea"), ("57b06a", "f6e27a"))
    for k, (c, band) in enumerate(boards):
        x, tall = 0.14 + k * 0.18, (0.44, 0.47, 0.42, 0.46, 0.43)[k]
        p.oval(x, 0.95 - tall, 0.075, tall, c)
        p.box(x - 0.004, 0.99 - tall * 2, x + 0.004, 0.92, shade(c, -0.3))
        for y in (0.4, 0.46):
            p.box(x - 0.07, y, x + 0.07, y + 0.035, band)
        p.poly([(x - 0.02, 0.93), (x + 0.03, 0.93), (x + 0.012, 0.84)], "3a3d44")
    for y in (0.3, 0.72):
        p.block(0.0, y, 1.0, y + 0.04, "a87848", 0.0)
    for x in (0.0, 0.97):
        p.block(x, 0.22, x + 0.03, 1.0, "8a6038", 0.3)
