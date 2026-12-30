"""Marcos das cidades do Norte e do Centro-Oeste: um desenho só da cidade, uma
vez por volta."""
import math

from landmarks_northeast import arch, dome

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "to": {"filigree_workshop": (1700, 1500, 7), "golden_grass_shop": (1700, 1300, 7)},
    "pa": {"nut_monument": (1500, 1350, 7), "iron_lighthouse": (1100, 2700, 8), "jade_frog": (1400, 1450, 7)},
    "am": {"fiber_racks": (2300, 1150, 7), "orange_bird": (1300, 1650, 7), "iron_market": (2500, 1550, 8)},
    "mt": {"crop_duster": (2300, 1000, 7), "mushroom_rock": (1900, 1750, 8)},
    "ms": {"deco_clock": (900, 1900, 7), "river_fort": (2300, 1050, 7)},
    "go": {"giant_bucket": (1500, 2100, 8), "deco_cinema": (1500, 1550, 7), "deco_clock_tower": (1000, 2600, 8)},
}


def clock(p, x, y, r, hour=(0.0, -0.55), minute=(0.5, 0.45), rim="3a3d44"):
    """Mostrador; os ponteiros vêm em frações do raio."""
    k = p.w / p.h
    p.ball(x, y, r * 1.14, rim)
    p.oval(x, y, r, r * k, "fbf8ec", True)
    for i in range(12):
        a = math.tau * i / 12
        p.box(x + math.cos(a) * r * 0.8 - 0.004, y + (math.sin(a) * r * 0.8 - 0.004) * k,
              x + math.cos(a) * r * 0.8 + 0.008, y + (math.sin(a) * r * 0.8 + 0.008) * k, "2a2624")
    for dx, dy in (hour, minute):
        p.line(x, y, x + dx * r, y + dy * r * k, "18141a", 2)


def filigree_workshop(p):
    """Natividade: casa colonial da ourivesaria, com um coração de filigrana."""
    p.tiles(0.0, 1.0, 0.1, 0.9, 0.12, 0.34, count=36)
    p.block(0.04, 0.34, 0.96, 0.96, "f6f0e0", 0.05)
    p.box(0.04, 0.86, 0.96, 0.96, "2f6ab8")
    p.box(0.0, 0.955, 1.0, 1.0, "a89880")
    for x in (0.1, 0.78):
        arch(p, x, x + 0.12, 0.46, 0.94, "2f6ab8", "f2c84a")
        p.box(x + 0.057, 0.5, x + 0.063, 0.94, "1f4a88")
    p.box(0.28, 0.44, 0.72, 0.84, "8a6038")  # vitrine
    p.box(0.3, 0.46, 0.7, 0.82, "2a1c30")
    gold, hot = "e8b02c", "ffe88a"
    for i in range(170):  # coração
        a = math.tau * i / 170
        x = 0.5 + 0.0088 * 16 * math.sin(a) ** 3
        y = 0.61 - 0.0095 * (13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a))
        p.ball(x, y, 0.013, gold)
        if i % 5 == 0:
            p.ball(x, y, 0.008, hot)
    for cx, cy, r in ((0.445, 0.555, 0.034), (0.555, 0.555, 0.034), (0.5, 0.62, 0.034), (0.47, 0.67, 0.02), (0.53, 0.67, 0.02), (0.5, 0.715, 0.017)):
        for i in range(34):  # caracóis de fio
            t = i / 33
            a = t * 9
            p.box(cx + math.cos(a) * r * t, cy + math.sin(a) * r * t * p.w / p.h, cx + math.cos(a) * r * t + 0.007, cy + math.sin(a) * r * t * p.w / p.h + 0.007, hot if i % 3 else gold)
    p.ball(0.5, 0.485, 0.012, "e8413a")
    for x in (0.335, 0.665):  # brincos
        for y, r in ((0.52, 0.012), (0.58, 0.018), (0.65, 0.013)):
            p.ring(x, y, r, gold, 2)
        p.ball(x, 0.7, 0.012, gold)
    p.box(0.26, 0.82, 0.74, 0.85, "a87848")


def golden_grass_shop(p):
    """Mateiros: tenda de capim dourado, com mandalas, vasos e bolsas."""
    for x in (0.04, 0.92):
        p.block(x, 0.2, x + 0.04, 1.0, "8a6038", 0.3)
    p.poly([(0.1, 0.02), (0.9, 0.02), (1.0, 0.24), (0.0, 0.24)], "c89a48")
    for k in range(44):
        p.line(0.11 + k * 0.018, 0.03, 0.01 + k * 0.0228, 0.24, ("e0b860", "a87c34")[k % 2], 2)
    p.box(0.08, 0.24, 0.92, 0.7, "5a3c2c")
    gold = ("d89a20", "f6cc4a", "b87a14", "ffe48a")
    for cx, cy, r in ((0.23, 0.44, 0.12), (0.5, 0.45, 0.14), (0.77, 0.44, 0.12)):  # mandalas
        k = p.w / p.h
        for n in range(6):
            q = r * (1 - n / 6)
            p.oval(cx, cy, q, q * k, gold[n % 4], True)
        for i in range(20):
            a = math.tau * i / 20
            p.line(cx + math.cos(a) * r * 0.2, cy + math.sin(a) * r * 0.2 * k, cx + math.cos(a) * r * 0.98, cy + math.sin(a) * r * 0.98 * k, "a86c10", 1)
        for i in range(20):
            a = math.tau * (i + 0.5) / 20
            p.ball(cx + math.cos(a) * r * 0.8, cy + math.sin(a) * r * 0.8 * k, 0.007, "fff4b8")
        p.ball(cx, cy, r * 0.18, "f6cc4a")
    p.block(0.0, 0.7, 1.0, 0.75, "a87848", 0.0)
    p.block(0.05, 0.75, 0.95, 1.0, "7a5232", 0.03)
    for k in range(7):  # vasos
        x, r = 0.1 + k * 0.133, (0.042, 0.03, 0.05)[k % 3]
        p.oval(x, 0.655, r, 0.05, "e0a828")
        p.box(x - r, 0.65, x + r, 0.657, "a86c10")
        p.box(x - r * 0.5, 0.595, x + r * 0.5, 0.61, "f6cc4a")
    for k in range(11):  # moitas do capim em volta do balcão
        x = 0.06 + k * 0.088
        for j in range(5):
            p.line(x, 1.0, x + (j - 2) * 0.017, 0.82 + abs(j - 2) * 0.02, gold[j % 4], 2)


def nut_monument(p):
    """Marabá: ouriço de castanha gigante, aberto, com as castanhas dentro."""
    p.block(0.04, 0.9, 0.96, 1.0, "a89880", 0.06)
    p.block(0.14, 0.82, 0.86, 0.9, "d0c4a8", 0.06)
    p.ball(0.5, 0.46, 0.4, "7a4c2c", 0.25)
    for _ in range(150):  # casca rugosa
        a, d = p.rng.uniform(0, math.tau), math.sqrt(p.rng.random()) * 0.37
        p.box(0.5 + math.cos(a) * d, 0.46 + math.sin(a) * d * p.w / p.h, 0.52 + math.cos(a) * d, 0.468 + math.sin(a) * d * p.w / p.h, p.rng.choice(("5a3620", "94623c", "6a4024")))
    p.oval(0.52, 0.48, 0.29, 0.29, "c89a64", True)
    p.oval(0.52, 0.485, 0.255, 0.255, "2e1a12", True)
    for k in range(8):  # castanhas em gomos
        a = math.tau * k / 8 + 0.2
        for i in range(16):
            t = i / 15 - 0.5
            x = 0.52 + math.cos(a) * 0.15 - math.sin(a) * t * 0.1
            y = 0.485 + (math.sin(a) * 0.15 + math.cos(a) * t * 0.1) * p.w / p.h
            p.ball(x, y, 0.045 * math.cos(t * 2.4), "a86c40" if k % 2 else "8f5834")
        p.line(0.52 + math.cos(a) * 0.09, 0.485 + math.sin(a) * 0.1, 0.52 + math.cos(a) * 0.2, 0.485 + math.sin(a) * 0.22, "e0b080", 2)
    p.ball(0.52, 0.485, 0.05, "b87a48")
    for x in (0.1, 0.9):
        p.oval(x, 0.865, 0.07, 0.04, "8f5834")
        p.line(x - 0.05, 0.86, x + 0.05, 0.85, "e0b080", 2)


def iron_lighthouse(p):
    """Salinópolis: farol de treliça de ferro, listrado de vermelho e branco."""
    p.block(0.08, 0.95, 0.92, 1.0, "b8b0a0", 0.08)
    def half(y):
        return 0.12 + 0.24 * (y - 0.2) / 0.76
    for n in range(8):
        y0, y1 = 0.2 + n * 0.095, 0.2 + (n + 1) * 0.095
        c = "d8342c" if n % 2 == 0 else "f4f2ea"
        for s in (-1, 1):
            p.line(0.5 + s * half(y0), y0, 0.5 + s * half(y1), y1, c, 7)
            p.line(0.5 + s * half(y0) * 0.4, y0, 0.5 + s * half(y1) * 0.4, y1, c, 4)
            p.line(0.5 + s * half(y0), y0, 0.5 - s * half(y1), y1, c, 3)
        p.box(0.5 - half(y1), y1 - 0.007, 0.5 + half(y1), y1 + 0.005, c)
    p.block(0.44, 0.2, 0.56, 0.95, "f4f2ea", 0.35)  # tubo da escada
    for n in range(4):
        p.block(0.44, 0.2 + n * 0.19, 0.56, 0.295 + n * 0.19, "d8342c", 0.35)
    p.block(0.26, 0.18, 0.74, 0.205, "3a3d44", 0.1)
    for k in range(9):
        p.box(0.27 + k * 0.056, 0.14, 0.285 + k * 0.056, 0.18, "3a3d44")
    p.box(0.26, 0.135, 0.74, 0.143, "3a3d44")
    p.box(0.37, 0.07, 0.63, 0.18, "ffe9a0")
    p.box(0.45, 0.07, 0.55, 0.18, "fffbe0")
    for x in (0.37, 0.46, 0.53, 0.61):
        p.box(x, 0.07, x + 0.02, 0.18, "d8342c")
    dome(p, 0.5, 0.075, 0.18, 0.05, "d8342c", 5)
    p.box(0.485, 0.0, 0.515, 0.03, "3a3d44")


def jade_frog(p):
    """Santarém: muiraquitã gigante, o amuleto verde em forma de sapo."""
    p.block(0.02, 0.9, 0.98, 1.0, "8a7a68", 0.06)
    p.block(0.12, 0.8, 0.88, 0.9, "c4b69c", 0.06)
    for k in range(8):  # grega tapajônica
        x = 0.15 + k * 0.083
        p.box(x, 0.83, x + 0.05, 0.84, "8a3a2c")
        p.box(x, 0.83, x + 0.01, 0.875, "8a3a2c")
        p.box(x, 0.865, x + 0.032, 0.875, "8a3a2c")
    jade = "2f9a68"
    for s in (-1, 1):
        for a, b, w in (((0.27, 0.6), (0.4, 0.7), 24), ((0.4, 0.7), (0.3, 0.77), 17), ((0.2, 0.36), (0.36, 0.5), 17), ((0.36, 0.5), (0.27, 0.56), 12)):
            p.line(0.5 + s * a[0], a[1], 0.5 + s * b[0], b[1], "237a52" if s > 0 else jade, w)
        p.oval(0.5 + s * 0.27, 0.65, 0.12, 0.12, jade)
        p.oval(0.5 + s * 0.28, 0.77, 0.11, 0.035, jade)
        p.oval(0.5 + s * 0.27, 0.42, 0.09, 0.075, jade)
    p.oval(0.5, 0.54, 0.27, 0.26, jade)
    p.oval(0.5, 0.23, 0.24, 0.17, jade)
    for s in (-1, 1):
        p.ball(0.5 + s * 0.16, 0.13, 0.07, "3fb47c")
        p.ball(0.5 + s * 0.16, 0.13, 0.036, "123a2a")
        p.ball(0.5 + s * 0.16 - 0.012, 0.118, 0.011, "d8f8e4")
    p.box(0.33, 0.275, 0.67, 0.287, "123a2a")
    for y, half in ((0.42, 0.13), (0.5, 0.18), (0.58, 0.2), (0.66, 0.16)):  # sulcos
        p.box(0.5 - half, y, 0.5 + half, y + 0.012, "1a5a3e")
    p.oval(0.42, 0.44, 0.05, 0.05, "8ae4b8", True)
    p.oval(0.4, 0.16, 0.04, 0.02, "8ae4b8", True)


def fiber_racks(p):
    """Manacapuru: varais de juta secando na várzea e os fardos prontos."""
    for r, y in ((0, 0.06), (1, 0.2)):
        for x in ((0.03, 0.34, 0.64, 0.94), (0.0, 0.32, 0.66, 0.97))[r]:
            p.block(x, y, x + 0.018, 0.86, "7a5232", 0.3)
        p.box(0.0, y + 0.02, 1.0, y + 0.045, "8a6038")
        for k in range(74):
            x = 0.012 + k * 0.0132
            c = p.rng.choice(("e8cc88", "d4b468", "f4e0a8", "c0a054"))
            p.poly([(x, y + 0.01), (x + 0.013, y + 0.01), (x + 0.015, y + 0.42 + p.rng.uniform(0, 0.1)), (x - 0.002, y + 0.4)], c)
        for k in range(12):
            x = 0.06 + k * 0.082
            p.box(x, y + 0.02, x + 0.004, y + 0.4, "987a38")
    p.oval(0.5, 0.94, 0.5, 0.06, "8a7a4a", True)
    for y, xs in ((0.86, (0.14, 0.32, 0.5, 0.68, 0.86)), (0.7, (0.23, 0.41, 0.59, 0.77)), (0.54, (0.41, 0.59))):
        for x in xs:  # fardos amarrados
            p.block(x - 0.085, y - 0.07, x + 0.085, y + 0.09, "dcb86c", 0.14)
            for k in range(6):
                p.box(x - 0.075 + k * 0.024, y - 0.05, x - 0.071 + k * 0.024, y + 0.08, "b8944c")
            for t in (-0.045, 0.035):
                p.box(x + t, y - 0.07, x + t + 0.012, y + 0.09, "7a5232")


def orange_bird(p):
    """Presidente Figueiredo: o galo-da-serra laranja, em cima da pedra."""
    p.rocks(0.04, 0.96, 0.7, 1.0, "8a8c84", 0.16, 8)
    p.canopy(0.12, 0.94, 0.12, 0.06, "3f8f45", 30)
    p.canopy(0.88, 0.95, 0.12, 0.05, "3f8f45", 30)
    fire = "f4761c"
    for s in (0.0, 0.09):
        p.box(0.44 + s, 0.62, 0.465 + s, 0.73, "e0a030")
        p.box(0.41 + s, 0.715, 0.5 + s, 0.735, "e0a030")
    p.poly([(0.26, 0.52), (0.4, 0.62), (0.24, 0.79), (0.13, 0.76)], "2e2a2c")  # cauda
    p.poly([(0.13, 0.76), (0.24, 0.79), (0.255, 0.765), (0.145, 0.735)], fire)
    p.oval(0.47, 0.48, 0.25, 0.175, fire)
    p.poly([(0.52, 0.42), (0.58, 0.2), (0.8, 0.24), (0.71, 0.5)], fire)
    p.poly([(0.27, 0.4), (0.5, 0.36), (0.52, 0.52), (0.3, 0.6), (0.2, 0.56)], "2e2a2c")  # asa
    p.poly([(0.3, 0.46), (0.46, 0.42), (0.47, 0.48), (0.32, 0.52)], "f4f2ea")
    for k in range(5):
        p.line(0.24 + k * 0.05, 0.42, 0.18 + k * 0.05, 0.57, "ff9a3c", 4)
    k = p.w / p.h
    p.oval(0.68, 0.19, 0.19, 0.19 * k, fire)  # crista em leque
    p.ring(0.68, 0.19, 0.155, "a83c10", 2)
    p.oval(0.66, 0.22, 0.12, 0.12 * k, "ff8c2c")
    p.poly([(0.83, 0.225), (0.94, 0.27), (0.83, 0.285)], "f2c040")
    p.ball(0.75, 0.215, 0.028, "ffe27a")
    p.ball(0.754, 0.215, 0.015, "18141a")


def iron_market(p):
    """Manaus: pavilhão do mercado de ferro do porto, com vitrais e arcos."""
    p.poly([(0.0, 0.44), (0.5, 0.06), (1.0, 0.44)], "4a5a64")
    p.poly([(0.035, 0.44), (0.5, 0.095), (0.965, 0.44)], "f2d488")
    p.block(0.03, 0.44, 0.97, 0.95, "f2d488", 0.02)
    p.box(0.0, 0.43, 1.0, 0.46, "2f6a4a")
    k = p.w / p.h
    for r, c in ((0.27, "2f6a4a"), (0.255, "e8413a"), (0.225, "f6d13c"), (0.18, "2f86d8"), (0.13, "37a857"), (0.08, "f4f2ea")):  # vitral em leque
        for py in range(int(p.h * (0.43 - r * k)), int(p.h * 0.43)):
            half = math.sqrt(max(0.0, 1 - ((0.43 - py / p.h) / (r * k)) ** 2)) * r
            p.box(0.5 - half, py / p.h, 0.5 + half, (py + 1) / p.h, c)
    for i in range(1, 10):
        a = math.pi * i / 10
        p.line(0.5, 0.425, 0.5 - math.cos(a) * 0.26, 0.425 - math.sin(a) * 0.26 * k, "2f6a4a", 2)
    for i in range(5):
        x = 0.055 + i * 0.187
        w = 0.14
        arch(p, x, x + w, 0.53, 0.95, "3a2c28", "2f6a4a")
        for j in range(5):
            p.box(x + 0.012 + j * 0.026, 0.56, x + 0.016 + j * 0.026, 0.68, "2f6a4a")
        p.box(x, 0.68, x + w, 0.69, "2f6a4a")
        p.block(x + 0.006, 0.83, x + w - 0.006, 0.95, "a87848", 0.05)
        for j in range(6):
            p.ball(x + 0.02 + j * 0.02, 0.82, 0.013, ("e8413a", "f6d13c", "57a857", "f08a2e", "7a3fb0")[(i + j) % 5])
    for x in (0.02, 0.21, 0.397, 0.584, 0.771, 0.957):
        p.block(x, 0.46, x + 0.022, 0.95, "2f6a4a", 0.35)
    p.box(0.485, 0.0, 0.515, 0.1, "4a5a64")
    p.ball(0.5, 0.02, 0.014, "f2c84a")
    p.box(0.0, 0.95, 1.0, 1.0, "b8b0a0")


def crop_duster(p):
    """Sinop: avião agrícola amarelo, com as barras de pulverizar."""
    body = "f2b81c"
    p.box(0.02, 0.965, 0.98, 1.0, "9a7a58")
    p.poly([(0.03, 0.24), (0.1, 0.22), (0.2, 0.46), (0.06, 0.48)], body)  # leme
    p.poly([(0.03, 0.24), (0.1, 0.22), (0.125, 0.29), (0.035, 0.31)], "2f62b8")
    p.poly([(0.05, 0.44), (0.3, 0.4), (0.78, 0.36), (0.88, 0.46), (0.88, 0.68), (0.6, 0.74), (0.2, 0.6)], body)
    p.poly([(0.2, 0.6), (0.6, 0.74), (0.88, 0.68), (0.88, 0.62), (0.6, 0.66), (0.14, 0.54)], "c08c10")
    p.poly([(0.1, 0.49), (0.88, 0.52), (0.88, 0.57), (0.12, 0.53)], "2f62b8")
    p.poly([(0.0, 0.49), (0.15, 0.46), (0.19, 0.5), (0.02, 0.53)], "d8a010")
    p.poly([(0.46, 0.38), (0.51, 0.2), (0.6, 0.18), (0.67, 0.37)], "3a3d44")  # cabine
    p.poly([(0.48, 0.37), (0.52, 0.225), (0.555, 0.22), (0.555, 0.37)], "a8d4e4")
    p.poly([(0.57, 0.37), (0.57, 0.215), (0.595, 0.21), (0.65, 0.37)], "8fb8cc")
    p.block(0.86, 0.43, 0.92, 0.7, "5a5e68", 0.0)
    p.ball(0.93, 0.56, 0.026, "d8342c")
    p.box(0.945, 0.22, 0.957, 0.9, "2c2e36")
    p.box(0.945, 0.22, 0.957, 0.28, "f6d13c")
    p.box(0.945, 0.84, 0.957, 0.9, "f6d13c")
    p.poly([(0.36, 0.63), (0.68, 0.66), (0.62, 0.76), (0.24, 0.72)], body)  # asa
    p.poly([(0.24, 0.72), (0.62, 0.76), (0.63, 0.74), (0.27, 0.695)], "c08c10")
    p.poly([(0.26, 0.7), (0.31, 0.665), (0.35, 0.67), (0.3, 0.715)], "2f62b8")
    p.box(0.2, 0.79, 0.62, 0.805, "7e8690")
    for k in range(9):
        p.box(0.21 + k * 0.047, 0.77, 0.216 + k * 0.047, 0.84, "7e8690")
    p.line(0.68, 0.7, 0.72, 0.88, "5a5e68", 5)
    p.wheel(0.72, 0.885, 0.045)
    p.line(0.12, 0.55, 0.11, 0.9, "5a5e68", 3)
    p.wheel(0.11, 0.925, 0.02)


def mushroom_rock(p):
    """Chapada dos Guimarães: pedra em forma de cogumelo, esculpida pelo vento."""
    p.rocks(0.08, 0.92, 0.84, 1.0, "b86a44", 0.1, 6)
    for py in range(int(p.h * 0.05), int(p.h * 0.9)):
        v = py / p.h
        if v < 0.4:  # chapéu
            t = (v - 0.05) / 0.35
            half = 0.47 * math.sqrt(max(0.0, 1 - (1 - t) ** 2.4)) if t < 0.7 else 0.47 * (1 - ((t - 0.7) / 0.3) ** 2 * 0.45)
        else:
            t = (v - 0.4) / 0.5
            half = 0.13 + 0.1 * abs(t - 0.4) ** 1.2 + (0.13 * max(0.0, 1 - t * 9))
        half += math.sin(py * 0.45) * 0.008 + math.sin(py * 0.17) * 0.01
        cx = 0.5 + math.sin(py * 0.05) * 0.012
        for px in range(int(p.w * (cx - half)), int(p.w * (cx + half))):
            u = (px / p.w - cx) / half
            band = math.sin(py * 0.42 + math.sin(px * 0.06) * 1.2)
            col = (206, 104, 62) if band > 0.35 else (184, 82, 50) if band > -0.5 else (228, 150, 100)
            f = 1.12 if u < -0.5 else 1.0 if u < 0.3 else 0.82 if u < 0.7 else 0.66
            if 0.4 <= v < 0.46:
                f *= 0.66  # sombra do chapéu
            p.c.set(px, py, tuple(min(255, int(c * f)) for c in col))
    for x, r in ((0.32, 0.09), (0.55, 0.12), (0.72, 0.07)):
        p.canopy(x, 0.07 + abs(x - 0.5) * 0.12, r, 0.025, "6a9a40", 16)
    for x in (0.12, 0.88, 0.76):
        p.canopy(x, 0.95, 0.09, 0.045, "7a9a40", 18)


def deco_clock(p):
    """Três Lagoas: o relógio central, art déco, de 1936."""
    wall, blue = "f6f0dc", "3f7ab0"
    p.block(0.02, 0.95, 0.98, 1.0, "b8b0a0", 0.08)
    p.block(0.1, 0.89, 0.9, 0.95, "d8d0bc", 0.1)
    p.block(0.2, 0.78, 0.8, 0.89, wall, 0.2)
    p.block(0.28, 0.36, 0.72, 0.78, wall, 0.25)
    for x in (0.34, 0.45, 0.56):  # frisos verticais
        p.box(x, 0.4, x + 0.05, 0.76, blue)
        p.box(x + 0.034, 0.4, x + 0.05, 0.76, "2c5a88")
    p.block(0.2, 0.34, 0.8, 0.37, blue, 0.2)
    p.block(0.12, 0.1, 0.88, 0.34, wall, 0.16)
    p.block(0.08, 0.08, 0.92, 0.11, blue, 0.15)
    p.block(0.24, 0.045, 0.76, 0.08, wall, 0.2)
    p.block(0.36, 0.015, 0.64, 0.045, blue, 0.2)
    clock(p, 0.44, 0.222, 0.2, (-0.35, 0.4), (0.0, -0.75), "2c5a88")
    p.box(0.2, 0.86, 0.8, 0.875, blue)


def river_fort(p):
    """Corumbá: muralha do forte sobre o rio Paraguai, com os canhões."""
    stone = "d0b88c"
    p.block(0.0, 0.42, 1.0, 1.0, stone, 0.0)
    for r in range(9):
        y = 0.45 + r * 0.062
        x = -0.03 + (r % 2) * 0.03
        while x < 1:
            w = p.rng.uniform(0.045, 0.08)
            p.box(x, y, x + w - 0.004, y + 0.054, p.rng.choice(("c4a87a", "dcc89c", "b89a6c", "ccb488")))
            x += w
    p.box(0.0, 0.4, 1.0, 0.44, "f0e4c4")
    for k in range(6):  # ameias
        p.block(0.01 + k * 0.17, 0.24, 0.1 + k * 0.17, 0.41, "e4d4ac", 0.15)
    for k in range(5):  # canhões nas aberturas
        x = 0.115 + k * 0.17
        p.poly([(x - 0.012, 0.385), (x + 0.056, 0.36), (x + 0.056, 0.31), (x - 0.012, 0.325)], "2c2e36")
        p.box(x + 0.048, 0.3, x + 0.062, 0.37, "4a4e58")
        p.ball(x + 0.01, 0.395, 0.02, "7a4a2c")
    for x in (0.0, 0.82):  # guaritas
        p.block(x + 0.02, 0.2, x + 0.16, 0.66, "f0e4c4", 0.25)
        p.poly([(x + 0.03, 0.66), (x + 0.15, 0.66), (x + 0.09, 0.8)], "b89a6c")
        p.box(x + 0.075, 0.3, x + 0.1, 0.44, "2c2430")
        dome(p, x + 0.09, 0.2, 0.08, 0.13, "c4603c", 4)
        p.box(x + 0.086, 0.03, x + 0.094, 0.08, "3a3d44")
    arch(p, 0.44, 0.56, 0.6, 1.0, "5a3424", "f0e4c4")
    for k in range(4):
        p.box(0.455 + k * 0.028, 0.66, 0.46 + k * 0.028, 1.0, "3a2016")


def giant_bucket(p):
    """Caldas Novas: o balde gigante do parque aquático, virando água quente."""
    for x in (0.08, 0.86):
        p.block(x, 0.1, x + 0.06, 0.96, "2f86d8", 0.35)
    for y in (0.52, 0.74):
        p.block(0.08, y, 0.92, y + 0.025, "f6d13c", 0.0)
    p.line(0.12, 0.75, 0.88, 0.54, "f6d13c", 6)
    p.block(0.06, 0.09, 0.94, 0.13, "f6d13c", 0.0)
    p.oval(0.5, 0.95, 0.5, 0.05, "e8e0d0")
    p.water(0.5, 0.945, 0.45, 0.035, "49c0dc", "e4fafc")
    for k in range(26):  # cascata
        x = 0.1 + k * 0.0125
        p.line(0.24 + k * 0.004, 0.37, x, 0.94, ("49c0dc", "9adcec", "e4fafc")[k % 3], 3)
    p.oval(0.26, 0.93, 0.2, 0.03, "e4fafc", True)
    p.poly([(0.2, 0.36), (0.46, 0.13), (0.86, 0.33), (0.68, 0.51), (0.52, 0.5)], "e8413a")  # balde virado
    p.poly([(0.52, 0.5), (0.68, 0.51), (0.86, 0.33), (0.76, 0.28)], "b02c28")
    p.poly([(0.27, 0.3), (0.38, 0.2), (0.74, 0.44), (0.65, 0.48)], "f4f2ea")
    p.poly([(0.185, 0.37), (0.45, 0.115), (0.48, 0.14), (0.225, 0.39)], "f6d13c")
    p.ball(0.56, 0.3, 0.035, "5a5e68")
    for k in range(3):
        x0 = 0.42 + k * 0.17
        for i in range(20):
            t = i / 19
            if i % 5 != 4:
                p.oval(x0 + math.sin(t * 6 + k) * 0.025, 0.9 - t * 0.13, 0.014, 0.01, "e8f0f2", True)


def deco_cinema(p):
    """Pirenópolis: o cinema art déco, com marquise e pilastras em degraus."""
    wall, trim = "f0d8a0", "b8483c"
    p.block(0.04, 0.3, 0.96, 0.96, wall, 0.04)
    p.block(0.2, 0.14, 0.8, 0.3, wall, 0.04)
    p.block(0.34, 0.02, 0.66, 0.14, wall, 0.06)
    for x0, x1, y in ((0.04, 0.2, 0.3), (0.8, 0.96, 0.3), (0.2, 0.34, 0.14), (0.66, 0.8, 0.14), (0.34, 0.66, 0.02)):
        p.box(x0 - 0.01, y - 0.012, x1 + 0.01, y + 0.02, trim)
    for x in (0.38, 0.47, 0.56):
        p.box(x, 0.08, x + 0.05, 0.5, trim)
        p.box(x + 0.034, 0.08, x + 0.05, 0.5, "8c3028")
    for x in (0.1, 0.23, 0.68, 0.81):
        p.box(x - 0.01, 0.37, x + 0.1, 0.52, "fbf6ea")
        p.box(x, 0.38, x + 0.09, 0.51, "3a5a70")
        p.box(x, 0.38, x + 0.03, 0.43, "8fb3c4")
        p.box(x, 0.44, x + 0.09, 0.45, "fbf6ea")
    p.block(0.02, 0.56, 0.98, 0.63, "fbf6ea", 0.0)  # marquise com lâmpadas
    p.box(0.02, 0.615, 0.98, 0.635, trim)
    for k in range(23):
        p.ball(0.045 + k * 0.0415, 0.59, 0.011, "ffe27a" if k % 2 else "f08a2e")
    for x in (0.28, 0.42, 0.56):
        p.box(x, 0.67, x + 0.12, 0.95, "7a3a28")
        p.box(x + 0.015, 0.69, x + 0.105, 0.84, "e8b060")
        p.box(x + 0.055, 0.67, x + 0.065, 0.95, "5a281c")
    for x, c in ((0.09, "2f86d8"), (0.77, "37a857")):  # cartazes sem texto
        p.box(x, 0.68, x + 0.14, 0.89, "5a3f28")
        p.box(x + 0.012, 0.69, x + 0.128, 0.88, c)
        p.ball(x + 0.07, 0.75, 0.035, "f6d13c")
        p.poly([(x + 0.012, 0.88), (x + 0.05, 0.8), (x + 0.08, 0.84), (x + 0.1, 0.81), (x + 0.128, 0.88)], "2a2430")
    p.box(0.0, 0.955, 1.0, 1.0, "b8a890")


def deco_clock_tower(p):
    """Goiânia: a torre do relógio art déco, alta e escalonada."""
    wall, trim = "f0e0b8", "c87a3c"
    for k in range(3):
        p.block(0.02 + k * 0.07, 0.97 - k * 0.025, 0.98 - k * 0.07, 1.0 - k * 0.025, "c4bcae", 0.08)
    p.poly([(0.22, 0.92), (0.27, 0.32), (0.73, 0.32), (0.78, 0.92)], wall)
    p.poly([(0.64, 0.92), (0.62, 0.32), (0.73, 0.32), (0.78, 0.92)], "b8a880")
    for x in (0.33, 0.43, 0.53):
        p.box(x, 0.36, x + 0.055, 0.78, trim)
        p.box(x + 0.037, 0.36, x + 0.055, 0.78, "985824")
    for k in range(4):  # ziguezague
        p.poly([(0.3 + k * 0.08, 0.84), (0.34 + k * 0.08, 0.8), (0.38 + k * 0.08, 0.84)], trim)
    p.block(0.2, 0.305, 0.8, 0.33, trim, 0.15)
    p.block(0.24, 0.12, 0.76, 0.305, wall, 0.22)
    p.block(0.2, 0.105, 0.8, 0.125, trim, 0.15)
    p.block(0.31, 0.06, 0.69, 0.105, wall, 0.22)
    p.block(0.39, 0.03, 0.61, 0.06, trim, 0.22)
    p.box(0.48, 0.0, 0.52, 0.03, "5a5e68")
    clock(p, 0.45, 0.213, 0.17, (0.5, 0.0), (0.0, -0.75), "985824")
