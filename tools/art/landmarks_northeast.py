"""Marcos das cidades do Nordeste: um desenho só da cidade, uma vez por volta."""
import math

from scenery_pen import shade

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "ba": {"stone_market": (2300, 1350, 7), "cacao_palace": (2000, 1750, 7)},
    "pe": {"goat_statue": (1500, 1750, 7), "giant_couscous": (1500, 1650, 7), "dome_tower": (1500, 2700, 8)},
    "ce": {"cordel_stall": (1500, 1150, 6), "old_lighthouse": (1300, 2500, 8)},
    "ma": {"buriti_craft_hut": (1700, 1300, 7), "gargoyle_fountain": (2300, 1500, 7), "babassu_shed": (1900, 1250, 7)},
}


def arch(p, x0, x1, top, foot, col, rim=None):
    """Vão em arco de volta inteira, com moldura opcional."""
    def fill(a, b, y, c):
        r = (b - a) / 2
        ry = r * p.w / p.h
        p.oval((a + b) / 2, y + ry, r, ry, c, True)
        p.box(a, y + ry, b, foot, c)
    if rim:
        e = 0.012
        fill(x0 - e, x1 + e, top - e * p.w / p.h, rim)
    fill(x0, x1, top, col)


def dome(p, x, base, rx, ry, col, ribs=0):
    """Cúpula: só a metade de cima da elipse, com gomos opcionais."""
    tones = [shade(col, f) for f in (0.35, 0.15, 0.0, -0.25)]
    for py in range(int(p.h * (base - ry)), int(p.h * base)):
        dy = (base - (py + 0.5) / p.h) / ry
        half = rx * math.sqrt(max(0.0, 1.0 - dy * dy))
        for px in range(int(p.w * (x - half)), int(p.w * (x + half))):
            u = ((px + 0.5) / p.w - x) / max(half, 1e-6)
            tone = 0 if u < -0.55 else 1 if u < -0.1 else 2 if u < 0.5 else 3
            if ribs and int((math.asin(max(-1.0, min(1.0, u))) / math.pi + 0.5) * ribs * 4) % 4 == 0:
                tone = min(3, tone + 1)
            p.c.set(px, py, tones[tone])


def stone_market(p):
    """Lençóis: o mercado de pedra dos garimpeiros, com arcos e telhado de barro."""
    p.tiles(0.0, 1.0, 0.12, 0.88, 0.04, 0.3, count=44)
    p.block(0.03, 0.3, 0.97, 0.95, "c49a70", 0.04)
    for r in range(11):  # pedras aparentes
        y = 0.32 + r * 0.058
        x = 0.035 + (r % 2) * 0.02
        while x < 0.93:
            w = p.rng.uniform(0.03, 0.06)
            p.box(x, y, min(0.93, x + w), y + 0.05, p.rng.choice(("b88a60", "d0a880", "a87c58", "c89c74")))
            x += w + 0.006
    p.box(0.03, 0.3, 0.97, 0.33, "f0e4cc")
    for k in range(5):
        x = 0.085 + k * 0.175
        arch(p, x, x + 0.125, 0.42, 0.95, "3a2a22", "f0e4cc")
        p.box(x, 0.8, x + 0.125, 0.83, "a87848")
        for j in range(4):
            p.ball(x + 0.022 + j * 0.027, 0.785, 0.013, ("e8413a", "7fd0e0", "f6d13c", "57a857")[(j + k) % 4])
        p.box(x, 0.83, x + 0.125, 0.95, "7a5232")
    for k in range(3):
        p.box(0.02 - k * 0.007, 0.94 + k * 0.02, 0.98 + k * 0.007, 0.965 + k * 0.02, ("d8c8a8", "b8a488", "9a8870")[k])


def cacao_palace(p):
    """Ilhéus: palacete dos coronéis do cacau, com sacos na porta."""
    wall, trim = "f0b8a0", "fbf6ea"
    p.block(0.06, 0.16, 0.94, 0.96, wall, 0.05)
    for y in (0.14, 0.53):
        p.box(0.04, y, 0.96, y + 0.035, trim)
    for k in range(17):  # balaustrada do telhado
        p.box(0.055 + k * 0.053, 0.08, 0.08 + k * 0.053, 0.14, trim)
    p.box(0.045, 0.065, 0.955, 0.085, trim)
    p.poly([(0.34, 0.09), (0.5, 0.0), (0.66, 0.09)], trim)
    p.oval(0.5, 0.06, 0.028, 0.02, "d8943c")
    for x in (0.06, 0.34, 0.64, 0.9):
        p.block(x, 0.17, x + 0.035, 0.96, trim, 0.3)
    for k in range(6):
        x = (0.13, 0.235, 0.42, 0.53, 0.715, 0.82)[k]
        arch(p, x, x + 0.06, 0.24, 0.5, "3f6a58", trim)
        p.box(x + 0.027, 0.26, x + 0.033, 0.5, trim)
        arch(p, x, x + 0.06, 0.63, 0.94, "5a3424", trim)
    p.box(0.38, 0.49, 0.63, 0.51, "2c2e36")  # sacada
    for k in range(13):
        p.box(0.38 + k * 0.0205, 0.42, 0.385 + k * 0.0205, 0.49, "2c2e36")
    p.box(0.38, 0.415, 0.632, 0.425, "2c2e36")
    p.box(0.0, 0.955, 1.0, 1.0, "b8b0a0")
    for x, y in ((0.12, 0.9), (0.2, 0.9), (0.16, 0.82), (0.8, 0.9), (0.88, 0.9)):
        p.oval(x, y, 0.045, 0.055, "c8a46c")
        p.box(x - 0.012, y - 0.06, x + 0.012, y - 0.04, "a8844c")
    for x, c in ((0.73, "e8a02c"), (0.7, "c8602c"), (0.76, "f0c040")):  # frutos de cacau
        p.oval(x, 0.94, 0.018, 0.026, c)


def goat_statue(p):
    """Petrolina: o bode gigante da praça da comida sertaneja."""
    p.block(0.02, 0.9, 0.98, 1.0, "b8a488", 0.06)
    p.block(0.1, 0.8, 0.9, 0.9, "d8c8a8", 0.06)
    for k in range(9):
        p.poly([(0.12 + k * 0.082, 0.87), (0.16 + k * 0.082, 0.83), (0.2 + k * 0.082, 0.87)], "b4553a")
    fur, dark = "e8dcc8", "8a5a38"
    for x, dx, c in ((0.27, 0.02, "b8a890"), (0.62, 0.02, "b8a890"), (0.2, 0.0, fur), (0.55, 0.0, fur)):
        p.poly([(x, 0.55), (x + 0.1, 0.55), (x + 0.075 + dx, 0.76), (x + 0.02 + dx, 0.76)], c)
        p.box(x + 0.012 + dx, 0.755, x + 0.085 + dx, 0.805, "3a2a22")
    p.oval(0.42, 0.49, 0.29, 0.125, fur)
    p.oval(0.32, 0.45, 0.13, 0.085, dark)
    p.poly([(0.13, 0.42), (0.07, 0.34), (0.13, 0.35), (0.2, 0.42)], dark)  # rabo
    p.poly([(0.55, 0.42), (0.66, 0.2), (0.8, 0.25), (0.72, 0.55)], fur)
    p.poly([(0.6, 0.58), (0.72, 0.55), (0.71, 0.45)], "c8bca8")
    for s, c in ((0.045, "7a6a54"), (0.0, "a89470")):  # chifres para trás
        for k in range(28):
            t = k / 27
            a = 0.1 - t * 3.3
            p.ball(0.6 + s + math.cos(a) * 0.13, 0.15 + math.sin(a) * 0.1, 0.03 * (1.1 - t * 0.75), c)
    p.oval(0.73, 0.21, 0.09, 0.065, dark)
    p.poly([(0.72, 0.15), (0.83, 0.2), (0.94, 0.28), (0.9, 0.325), (0.72, 0.28)], fur)
    p.oval(0.91, 0.295, 0.035, 0.03, "c8a898")
    p.poly([(0.64, 0.2), (0.54, 0.26), (0.66, 0.245)], dark)
    p.ball(0.79, 0.21, 0.016, "f6d13c")
    p.ball(0.795, 0.21, 0.008, "18141a")
    p.poly([(0.81, 0.31), (0.9, 0.325), (0.85, 0.42)], "f4f0e4")  # barba
    p.line(0.62, 0.36, 0.76, 0.38, "b8402c", 5)
    p.ball(0.71, 0.42, 0.026, "f2c040")


def giant_couscous(p):
    """Caruaru: a cuscuzeira gigante de São João soltando vapor."""
    for x in (0.2, 0.5, 0.8):  # fogueira por baixo
        p.line(x - 0.14, 0.99, x + 0.14, 0.94, "7a5232", 9)
        p.line(x - 0.14, 0.94, x + 0.14, 0.99, "8a6038", 9)
    for k in range(9):
        x = 0.16 + k * 0.085
        t = 0.8 + (k % 3) * 0.022
        p.poly([(x - 0.045, 0.95), (x + 0.045, 0.95), (x, t)], "f0702c")
        p.poly([(x - 0.022, 0.95), (x + 0.022, 0.95), (x, t + 0.06)], "ffd84a")
    p.block(0.2, 0.55, 0.8, 0.85, "c4ccd2", 0.16)
    p.box(0.24, 0.57, 0.3, 0.83, "eef4f6")
    p.box(0.2, 0.83, 0.8, 0.85, "7e8690")
    for s in (-1, 1):
        x = 0.5 + s * 0.35
        p.box(x - 0.05, 0.62, x + 0.05, 0.64, "3a3d44")
        p.box(x - 0.05, 0.71, x + 0.05, 0.73, "3a3d44")
        p.box(x + s * 0.035 - 0.015, 0.62, x + s * 0.035 + 0.015, 0.73, "3a3d44")
    p.block(0.15, 0.5, 0.85, 0.56, "9aa2aa", 0.1)
    p.oval(0.5, 0.36, 0.31, 0.16, "f2c22c")  # o cuscuz
    p.box(0.19, 0.36, 0.81, 0.5, "f2c22c")
    p.box(0.7, 0.36, 0.81, 0.5, "cc9a1c")
    for _ in range(260):
        x, y = p.rng.uniform(0.2, 0.8), p.rng.uniform(0.22, 0.49)
        if y > 0.36 or ((x - 0.5) / 0.3) ** 2 + ((y - 0.36) / 0.15) ** 2 < 1:
            p.box(x, y, x + 0.012, y + 0.008, p.rng.choice(("ffe27a", "d8a020", "ffd84a")))
    p.poly([(0.42, 0.225), (0.58, 0.225), (0.55, 0.265), (0.45, 0.265)], "fff0a8")  # manteiga
    for k in range(4):
        x0 = 0.28 + k * 0.15
        for i in range(24):
            if i % 5 == 4:
                continue
            t = i / 23
            r = 0.012 + 0.014 * math.sin(math.pi * t)
            p.oval(x0 + math.sin(t * 6 + k) * 0.03, 0.19 - t * 0.17, r, r, "e8f0f2", True)
    for k in range(15):
        c = ("e8413a", "2f86d8", "37a857", "f6d13c", "f2508c")[k % 5]
        p.poly([(0.155 + k * 0.046, 0.525), (0.195 + k * 0.046, 0.525), (0.175 + k * 0.046, 0.57)], c)


def dome_tower(p):
    """Recife: a torre do observatório do porto, com arco no térreo e cúpula."""
    wall, trim = "e8c890", "fbf6ea"
    p.block(0.14, 0.3, 0.86, 0.97, wall, 0.12)
    p.box(0.0, 0.965, 1.0, 1.0, "b8b0a0")
    for y in (0.29, 0.5, 0.7):
        p.block(0.1, y, 0.9, y + 0.02, trim, 0.1)
    for x in (0.14, 0.8):
        p.block(x, 0.31, x + 0.06, 0.965, trim, 0.3)
    arch(p, 0.36, 0.64, 0.75, 0.965, "2c2430", trim)
    for x in (0.25, 0.44, 0.63):
        arch(p, x, x + 0.12, 0.55, 0.67, "46647a", trim)
        arch(p, x, x + 0.12, 0.35, 0.47, "46647a", trim)
    p.block(0.25, 0.16, 0.75, 0.29, wall, 0.18)
    for k in range(9):  # balaustrada
        p.box(0.13 + k * 0.09, 0.26, 0.16 + k * 0.09, 0.29, trim)
    p.box(0.1, 0.25, 0.9, 0.262, trim)
    p.ball(0.5, 0.215, 0.075, trim)  # relógio
    p.ring(0.5, 0.215, 0.075, "5a3f28", 2)
    p.line(0.5, 0.215, 0.5, 0.19, "18141a", 2)
    p.line(0.5, 0.215, 0.54, 0.22, "18141a", 2)
    p.box(0.22, 0.15, 0.78, 0.165, trim)
    dome(p, 0.5, 0.15, 0.24, 0.1, "8a9aa4", 6)
    p.box(0.485, 0.0, 0.515, 0.06, "5a5e68")
    p.ball(0.5, 0.045, 0.03, "f2c84a")


def cordel_stall(p):
    """Juazeiro do Norte: banca de cordel, com os folhetos presos no barbante."""
    for x in (0.03, 0.93):
        p.block(x, 0.12, x + 0.04, 1.0, "7a5232", 0.3)
    p.box(0.07, 0.2, 0.93, 0.72, "e8d4a8")
    for k in range(10):  # lona
        x = k * 0.1
        p.poly([(0.05 + x * 0.9, 0.0), (0.05 + (x + 0.1) * 0.9, 0.0), (x + 0.1, 0.17), (x, 0.17)], "c8402c" if k % 2 else "f6e4b8")
        p.oval(x + 0.05, 0.17, 0.05, 0.035, "c8402c" if k % 2 else "f6e4b8", True)
    cols = ("f2c84a", "f08a6a", "9ad0b8", "f4f0e4", "a8c4e8", "f0a8c4")
    for r in range(3):
        y = 0.25 + r * 0.16
        p.line(0.07, y, 0.93, y, "8a6038", 1)
        for k in range(9):
            x = 0.085 + k * 0.094
            p.box(x, y, x + 0.07, y + 0.125, cols[(k + r * 2) % 6])
            p.box(x + 0.028, y - 0.012, x + 0.04, y + 0.018, "a87848")
            cx, cy, kind = x + 0.035, y + 0.07, (k + r) % 4  # xilogravuras
            if kind == 0:  # sol
                p.ball(cx, cy, 0.014, "24201c")
                for j in range(8):
                    a = math.tau * j / 8
                    p.line(cx, cy, cx + math.cos(a) * 0.024, cy + math.sin(a) * 0.032, "24201c", 1)
            elif kind == 1:  # chapéu de couro
                p.oval(cx, cy + 0.01, 0.026, 0.02, "24201c", True)
                p.poly([(cx - 0.026, cy), (cx + 0.026, cy), (cx, cy - 0.04)], "24201c")
            elif kind == 2:  # mandacaru
                p.box(cx - 0.004, cy - 0.035, cx + 0.006, cy + 0.04, "24201c")
                p.box(cx - 0.02, cy - 0.01, cx + 0.022, cy + 0.0, "24201c")
                p.box(cx - 0.02, cy - 0.03, cx - 0.013, cy, "24201c")
                p.box(cx + 0.015, cy - 0.025, cx + 0.022, cy, "24201c")
            else:  # pássaro
                p.oval(cx, cy, 0.02, 0.016, "24201c", True)
                p.poly([(cx, cy), (cx - 0.026, cy - 0.035), (cx + 0.006, cy - 0.01)], "24201c")
                p.box(cx + 0.016, cy - 0.022, cx + 0.028, cy - 0.006, "24201c")
    p.block(0.0, 0.7, 1.0, 0.76, "a87848", 0.0)
    p.block(0.04, 0.76, 0.96, 1.0, "8a6038", 0.03)
    for k in range(8):
        p.block(0.1 + k * 0.1, 0.665, 0.17 + k * 0.1, 0.7, cols[k % 6], 0.15)
        p.box(0.1 + k * 0.1, 0.682, 0.17 + k * 0.1, 0.686, "8a7a60")
    for k in range(7):
        x = 0.1 + k * 0.125
        p.poly([(x, 0.88), (x + 0.045, 0.81), (x + 0.09, 0.88), (x + 0.045, 0.95)], cols[k % 3])


def old_lighthouse(p):
    """Fortaleza: o velho farol do Mucuripe, com a base de escadas."""
    wall = "f4ead4"
    p.block(0.0, 0.93, 1.0, 1.0, "c8b898", 0.06)
    p.block(0.08, 0.72, 0.92, 0.93, wall, 0.12)
    p.box(0.06, 0.705, 0.94, 0.725, "d8a058")
    for s in (-1, 1):  # escadas dos dois lados
        for k in range(8):
            x = 0.5 + s * (0.12 + k * 0.042)
            p.box(min(x, x + s * 0.05), 0.73 + k * 0.025, max(x, x + s * 0.05), 0.93, "d0c0a0" if k % 2 else "e4d6ba")
    arch(p, 0.42, 0.58, 0.77, 0.93, "5a3424", "d8a058")
    p.poly([(0.3, 0.71), (0.36, 0.27), (0.64, 0.27), (0.7, 0.71)], wall)
    p.poly([(0.44, 0.71), (0.46, 0.27), (0.36, 0.27), (0.3, 0.71)], "fffaf0")
    p.poly([(0.6, 0.71), (0.57, 0.27), (0.64, 0.27), (0.7, 0.71)], "b8ac94")
    for y in (0.34, 0.47, 0.6):
        p.box(0.47, y, 0.55, y + 0.05, "3a4a5a")
        p.box(0.46, y - 0.01, 0.56, y, "d8a058")
    p.block(0.27, 0.25, 0.73, 0.275, "d8a058", 0.15)
    for k in range(9):
        p.box(0.28 + k * 0.054, 0.205, 0.292 + k * 0.054, 0.25, "3a3d44")
    p.box(0.27, 0.2, 0.73, 0.209, "3a3d44")
    p.box(0.37, 0.12, 0.63, 0.25, "ffe9a0")
    p.box(0.44, 0.12, 0.56, 0.25, "fff8dc")
    for x in (0.37, 0.45, 0.54, 0.62):
        p.box(x, 0.12, x + 0.012, 0.25, "8c2a20")
    dome(p, 0.5, 0.125, 0.17, 0.065, "c03a2c", 5)
    p.box(0.33, 0.12, 0.67, 0.135, "8c2a20")
    p.box(0.49, 0.0, 0.51, 0.07, "3a3d44")
    p.ball(0.5, 0.05, 0.025, "c03a2c")


def buriti_craft_hut(p):
    """Barreirinhas: palhoça das artesãs, com bolsas e chapéus de fibra de buriti."""
    for x in (0.08, 0.48, 0.88):
        p.block(x, 0.3, x + 0.03, 1.0, "8a6038", 0.3)
    p.box(0.1, 0.36, 0.9, 0.72, "4a3626")
    p.poly([(0.5, 0.0), (0.62, 0.02), (1.0, 0.4), (0.0, 0.4), (0.38, 0.02)], "c8a058")
    for r in range(5):  # camadas de palha
        y = 0.08 + r * 0.075
        half = 0.13 + r * 0.088
        for k in range(int(half * 120)):
            x = 0.5 - half + k / 60
            p.line(x, y, x + (x - 0.5) * 0.12, y + 0.08, p.rng.choice(("e0c078", "b08840", "d0a860", "987434")), 1)
    for k in range(60):
        x = 0.01 + k * 0.0165
        p.line(x, 0.38, x, 0.4 + p.rng.uniform(0.02, 0.06), "b08840", 2)
    cols = ("e8a83c", "c84a6a", "3f8f6a", "d86a2c", "6a4a9a")
    for k in range(8):  # bolsas penduradas
        x = 0.16 + k * 0.092
        c = cols[k % 5]
        p.ring(x, 0.51, 0.02, "e0c078", 1)
        p.poly([(x - 0.03, 0.53), (x + 0.03, 0.53), (x + 0.036, 0.64), (x - 0.036, 0.64)], "e4c888")
        for j in range(3):
            p.box(x - 0.032, 0.545 + j * 0.034, x + 0.033, 0.56 + j * 0.034, c)
    p.block(0.03, 0.72, 0.97, 0.77, "a87848", 0.0)
    p.box(0.06, 0.77, 0.94, 0.98, "d8b878")
    for r in range(5):  # esteira trançada
        for k in range(28):
            if (r + k) % 2:
                p.box(0.06 + k * 0.0314, 0.77 + r * 0.042, 0.0914 + k * 0.0314, 0.812 + r * 0.042, "b08840")
    for x, c in ((0.17, "c84a6a"), (0.35, "3f8f6a"), (0.66, "d86a2c"), (0.84, "6a4a9a")):  # chapéus
        p.oval(x, 0.71, 0.07, 0.022, "e4c888")
        p.oval(x, 0.675, 0.038, 0.04, "f0d8a0")
        p.box(x - 0.038, 0.685, x + 0.038, 0.7, c)


def gargoyle_fountain(p):
    """São Luís: a fonte de parede azul, com cinco carrancas que jorram água."""
    wall, trim = "6ab4dc", "fbf6ea"
    p.block(0.05, 0.3, 0.95, 0.9, wall, 0.02)
    p.poly([(0.05, 0.3), (0.2, 0.27), (0.3, 0.16), (0.42, 0.13), (0.5, 0.05), (0.58, 0.13), (0.7, 0.16), (0.8, 0.27), (0.95, 0.3)], trim)
    p.poly([(0.1, 0.3), (0.22, 0.285), (0.32, 0.19), (0.43, 0.16), (0.5, 0.09), (0.57, 0.16), (0.68, 0.19), (0.78, 0.285), (0.9, 0.3)], wall)
    p.box(0.03, 0.29, 0.97, 0.325, trim)
    for x in (0.03, 0.91):
        p.block(x, 0.2, x + 0.06, 0.9, trim, 0.3)
        p.poly([(x, 0.2), (x + 0.03, 0.09), (x + 0.06, 0.2)], trim)
        p.ball(x + 0.03, 0.09, 0.014, trim)
    p.ball(0.5, 0.2, 0.03, trim)
    p.ring(0.5, 0.2, 0.024, "d8a83c", 1)
    for x in (0.2, 0.45, 0.7):  # janelas gradeadas das galerias
        arch(p, x, x + 0.1, 0.37, 0.56, "20242c", trim)
        for k in range(4):
            p.box(x + 0.014 + k * 0.023, 0.4, x + 0.019 + k * 0.023, 0.56, "7e8690")
        p.box(x, 0.48, x + 0.1, 0.49, "7e8690")
    p.box(0.09, 0.6, 0.91, 0.625, trim)
    for k in range(5):
        x = 0.17 + k * 0.165
        p.ball(x, 0.69, 0.034, "c8bca4")  # carranca de pedra
        for s in (-1, 1):
            p.ball(x + s * 0.012, 0.68, 0.006, "2a2624")
            p.poly([(x + s * 0.02, 0.655), (x + s * 0.04, 0.63), (x + s * 0.032, 0.68)], "a89c84")
        p.box(x - 0.012, 0.705, x + 0.013, 0.722, "2a2624")
        p.box(x - 0.007, 0.715, x + 0.008, 0.9, "e4fafc")
        p.box(x + 0.002, 0.715, x + 0.008, 0.9, "9adcec")
        p.oval(x, 0.895, 0.03, 0.02, "e4fafc", True)
    p.block(0.0, 0.9, 1.0, 1.0, "b8a890", 0.0)
    p.box(0.08, 0.895, 0.92, 0.93, "39a0c0")
    for k in range(5):
        p.oval(0.17 + k * 0.165, 0.91, 0.034, 0.012, "e4fafc", True)
    for k in range(16):
        p.box(0.02 + k * 0.062, 0.94, 0.024 + k * 0.062, 1.0, "8a7c68")


def babassu_shed(p):
    """Imperatriz: barracão do babaçu, com montes de coco, cofos e o machado."""
    for x in (0.06, 0.9):
        p.block(x, 0.28, x + 0.035, 0.98, "7a5232", 0.3)
    p.box(0.1, 0.36, 0.9, 0.75, "3f2e22")
    p.poly([(0.16, 0.04), (0.84, 0.04), (1.0, 0.38), (0.0, 0.38)], "b89850")
    for k in range(150):
        x, y = p.rng.random(), p.rng.uniform(0.05, 0.33)
        if abs(x - 0.5) < 0.34 + (y - 0.04) * 0.45:
            p.line(x, y, x + (x - 0.5) * 0.08, y + 0.06, p.rng.choice(("d8bc70", "987a38", "c8a85c")), 2)
    for k in range(50):
        p.line(0.01 + k * 0.02, 0.36, 0.01 + k * 0.02, 0.4 + p.rng.uniform(0.0, 0.05), "987a38", 2)
    p.block(0.55, 0.62, 0.88, 0.66, "a87848", 0.0)  # prateleira de azeite
    for k in range(6):
        x = 0.575 + k * 0.05
        p.block(x, 0.52, x + 0.028, 0.62, "f0d060" if k % 2 else "f8ecb0", 0.25)
        p.box(x + 0.007, 0.49, x + 0.021, 0.52, "c8402c")
    for cx, n, base in ((0.27, 7, 0.95), (0.66, 6, 0.95)):  # montes de coco
        for r in range(4):
            for k in range(n - r):
                x = cx + (k - (n - r - 1) / 2) * 0.055
                y = base - r * 0.07
                p.oval(x, y, 0.029, 0.045, ("a86a34", "8a5428", "b87a40")[(k + r) % 3])
                p.box(x - 0.006, y - 0.047, x + 0.008, y - 0.033, "e0c088")
    p.oval(0.87, 0.88, 0.1, 0.1, "d8bc70")  # cofo de palha
    for k in range(6):
        p.line(0.78 + k * 0.034, 0.82, 0.8 + k * 0.034, 0.97, "987a38", 2)
    p.oval(0.87, 0.8, 0.09, 0.03, "8a5428")
    p.line(0.44, 0.96, 0.5, 0.66, "8a6038", 5)
    p.poly([(0.47, 0.64), (0.55, 0.62), (0.56, 0.74), (0.485, 0.7)], "c4ccd2")
