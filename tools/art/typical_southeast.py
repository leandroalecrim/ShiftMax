"""Elementos típicos de Minas Gerais, Rio de Janeiro e São Paulo."""
import math

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "mg": {
        "cheese_stall": (1000, 860, 6), "music_house": (1400, 1760, 7), "blue_walkway": (7000, 3200, 12),
        "stone_fountain": (1200, 1000, 6), "flower_carpet": (900, 760, 6), "pointed_obelisk": (560, 2300, 7), "bar_tables": (1100, 760, 6),
    },
    "rj": {
        "beach_stairs": (1700, 1300, 8), "colonial_house": (1300, 1050, 7),
        "early_plane": (1700, 1050, 7), "white_arches": (8000, 3600, 14),
    },
    "sp": {
        "chairlift": (5600, 2600, 10), "steam_train": (2200, 1000, 7), "leaning_building": (1500, 2800, 9),
        "sea_wall": (1500, 420, 6), "lantern_post": (460, 1500, 5), "red_gate": (5600, 2700, 10),
    },
}


def cheese_stall(p):
    """Venda de queijo canastra: prateleiras de queijos na varanda de telha."""
    p.tiles(0.0, 1.0, 0.1, 0.9, 0.0, 0.2, count=26)
    for x in (0.05, 0.9):
        p.block(x, 0.2, x + 0.05, 1.0, "7a5232")
    p.box(0.1, 0.2, 0.9, 0.62, "4a3626")
    p.person(0.3, 0.92, 0.62, "f4f2ea", skin="c8906a", hat="e0b860", legs=False)
    for r in range(2):
        y = 0.36 + r * 0.17
        p.box(0.46, y, 0.88, y + 0.02, "a87848")
        for k in range(4):
            p.block(0.475 + k * 0.103, y - 0.075, 0.565 + k * 0.103, y, "f0cc68" if (k + r) % 3 else "e0a848", 0.2)
            p.oval(0.52 + k * 0.103, y - 0.078, 0.045, 0.018, "f8e09a", True)
    p.block(0.03, 0.62, 0.97, 0.68, "a87848", 0.0)
    p.block(0.06, 0.68, 0.94, 0.98, "8a6038", 0.03)
    for k in range(6):
        p.box(0.19 + k * 0.13, 0.68, 0.196 + k * 0.13, 0.98, "5a3f28")
    for r in range(3):
        p.block(0.12 + r * 0.02, 0.57 - r * 0.055, 0.28 - r * 0.02, 0.62 - r * 0.055, "f0cc68")
    p.oval(0.5, 0.6, 0.1, 0.026, "f8e09a")
    p.poly([(0.5, 0.6), (0.62, 0.585), (0.6, 0.63)], "4a3626")
    p.block(0.7, 0.54, 0.76, 0.62, "e8a03c")
    p.block(0.79, 0.54, 0.85, 0.62, "9c3a2c")


def _colonial(p, wall, trim, floors, y0=0.17):
    """Casa colonial branca, com cunhais e molduras coloridas."""
    p.box(0.04, y0, 0.96, 1.0, wall)
    p.box(0.84, y0, 0.96, 1.0, "dcd8cc")
    p.tiles(0.0, 1.0, 0.1, 0.9, 0.0, y0, count=28)
    p.box(0.03, y0, 0.97, y0 + 0.022, trim)
    for x in (0.04, 0.915):
        p.block(x, y0, x + 0.045, 1.0, trim)
    p.box(0.04, 0.95, 0.96, 1.0, "9a948a")
    for i, (top, bottom, door) in enumerate(floors):
        for k, cx in enumerate((0.23, 0.5, 0.77)):
            low = bottom if not door or k == 1 else bottom - (bottom - top) * 0.3
            p.box(cx - 0.092, top - 0.02, cx + 0.092, low, trim)
            p.box(cx - 0.07, top, cx + 0.07, low, "2f3c46")
            for s in (-1, 1):
                if door and k == 1:
                    p.box(cx + s * 0.035 - 0.03, top + 0.01, cx + s * 0.035 + 0.03, low, "3a6a8c")
                else:
                    for gy in range(4):
                        p.box(cx + s * 0.035 - 0.027, top + 0.012 + gy * (low - top) / 4, cx + s * 0.035 + 0.027, top + (gy + 0.86) * (low - top) / 4, "8fb3c4")


def music_house(p):
    """Sobrado com músicos tocando na sacada."""
    _colonial(p, "f4f2ea", "2f6ab8", ((0.24, 0.52, False), (0.64, 0.95, True)), 0.15)
    for k, (x, shirt, tone) in enumerate(((0.18, "24262e", "e0b030"), (0.36, "f4f2ea", "a85c2c"), (0.64, "24262e", "e0b030"), (0.82, "f4f2ea", "a85c2c"))):
        p.person(x, 0.57, 0.27, shirt, "24262e", ("c8906a", "8a5a3c", "a06c48", "6e4530")[k], legs=False)
        if k % 2:  # violino ou violão
            p.oval(x - 0.02, 0.44, 0.035, 0.022, tone)
            p.line(x, 0.435, x + 0.075, 0.41, "5a3420", 3)
        else:  # trompete
            p.line(x + 0.01, 0.345, x + 0.085, 0.335, tone, 4)
            p.ball(x + 0.09, 0.334, 0.022, tone)
    p.box(0.08, 0.53, 0.92, 0.555, "d8d2c2")
    p.box(0.08, 0.46, 0.92, 0.468, "18141a")
    for k in range(43):
        p.box(0.08 + k * 0.0196, 0.46, 0.085 + k * 0.0196, 0.53, "18141a")
    for k in range(5):  # colchas na sacada
        p.box(0.12 + k * 0.17, 0.47, 0.2 + k * 0.17, 0.525, ("d8342c", "f2b82c", "7a3fb0")[k % 3])


def blue_walkway(p):
    """Passadiço azul entre dois sobrados: a rua passa por baixo."""
    for x0, x1 in ((0.0, 0.165), (0.835, 1.0)):
        p.box(x0, 0.14, x1, 1.0, "f4f2ea")
        p.box(x1 - 0.02, 0.14, x1, 1.0, "2f6ab8")
        p.box(x0, 0.14, x0 + 0.02, 1.0, "2f6ab8")
        p.tiles(max(0, x0 - 0.008), min(1.0, x1 + 0.012), x0 + 0.02, x1 - 0.02, 0.02, 0.15, count=22)
        for cx in (x0 + 0.05, x0 + 0.115):
            for y0, y1 in ((0.23, 0.45), (0.6, 1.0 if cx < x0 + 0.1 else 0.82)):
                p.box(cx - 0.023, y0 - 0.02, cx + 0.023, y1, "2f6ab8")
                p.box(cx - 0.017, y0, cx + 0.017, y1, "2f3c46" if y1 < 1 else "3a5a8c")
                for g in range(4):
                    if y1 < 1:
                        p.box(cx - 0.014, y0 + 0.01 + g * (y1 - y0) / 4, cx + 0.014, y0 + (g + 0.8) * (y1 - y0) / 4, "8fb3c4")
        p.box(x0, 0.51, x1, 0.535, "2f6ab8")
    # O corredor suspenso, de madeira azul com janelas de treliça.
    p.tiles(0.15, 0.85, 0.17, 0.83, 0.06, 0.15, count=70)
    p.box(0.16, 0.15, 0.84, 0.43, "3f7ac8")
    p.box(0.16, 0.15, 0.84, 0.17, "6a9ce0")
    p.box(0.16, 0.405, 0.84, 0.445, "24508c")
    for k in range(10):
        x = 0.18 + k * 0.0655
        p.box(x, 0.19, x + 0.05, 0.3, "f4f2ea")
        p.box(x + 0.005, 0.2, x + 0.045, 0.29, "2f4654")
        for g in range(3):
            p.box(x + 0.012 + g * 0.012, 0.2, x + 0.014 + g * 0.012, 0.29, "f4f2ea")
        p.box(x + 0.005, 0.242, x + 0.045, 0.248, "f4f2ea")
        p.box(x, 0.32, x + 0.05, 0.39, "2f62a8")
        p.box(x + 0.005, 0.33, x + 0.045, 0.335, "6a9ce0")
    for s in (0, 1):  # mãos-francesas
        for k in range(26):
            t = k / 25
            x = 0.165 + t * 0.09
            y = 0.445 + 0.17 * (1 - t) ** 2
            p.box(1 - x - 0.006 if s else x, 0.44, 1 - x if s else x + 0.006, y, "24508c")


def stone_fountain(p):
    """Chafariz de pedra-sabão com carrancas e bacia."""
    p.poly([(0.1, 0.28), (0.24, 0.2), (0.3, 0.08), (0.5, 0.0), (0.7, 0.08), (0.76, 0.2), (0.9, 0.28), (0.9, 0.78), (0.1, 0.78)], "b8a888")
    p.box(0.16, 0.3, 0.84, 0.74, "f0ece0")
    p.box(0.1, 0.27, 0.9, 0.31, "8a7a5e")
    for x in (0.1, 0.36, 0.6, 0.86):
        p.block(x, 0.31, x + 0.045, 0.76, "a89878")
    p.poly([(0.5, 0.03), (0.6, 0.12), (0.5, 0.24), (0.4, 0.12)], "8a7a5e")
    p.ball(0.5, 0.13, 0.045, "d8c8a4")
    for x in (0.265, 0.51, 0.745):
        p.ball(x, 0.46, 0.05, "9a8a6a")
        p.box(x - 0.012, 0.49, x + 0.016, 0.78, "c8e8f0")
        p.box(x - 0.004, 0.49, x + 0.006, 0.78, "8cc4d8")
        for s in (-1, 1):
            p.box(x + s * 0.018 - 0.006, 0.44, x + s * 0.018 + 0.006, 0.455, "4a4030")
    p.block(0.04, 0.76, 0.96, 0.96, "b8a888", 0.06)
    p.box(0.07, 0.77, 0.93, 0.82, "4fa0b8")
    for k in range(9):
        p.box(0.1 + k * 0.09, 0.785 + (k % 2) * 0.014, 0.15 + k * 0.09, 0.793 + (k % 2) * 0.014, "d8f0f4")
    p.block(0.0, 0.95, 1.0, 1.0, "8a7a5e", 0.0)
    for k in range(20):
        p.box(p.rng.uniform(0.05, 0.9), p.rng.uniform(0.84, 0.93), 0, 0, "a89878")


def flower_carpet(p):
    """Tapete de serragem colorida secando em cavalete, só com flores."""
    p.poly([(0.06, 0.12), (0.94, 0.12), (1.0, 0.9), (0.0, 0.9)], "7a5232")
    p.poly([(0.09, 0.15), (0.91, 0.15), (0.965, 0.87), (0.035, 0.87)], "2f8a4a")
    p.poly([(0.14, 0.2), (0.86, 0.2), (0.9, 0.82), (0.1, 0.82)], "f6d13c")
    p.poly([(0.17, 0.23), (0.83, 0.23), (0.865, 0.79), (0.135, 0.79)], "7a3fb0")
    for x, y, r, col in ((0.5, 0.5, 0.16, "f4f2ea"), (0.27, 0.33, 0.08, "f2508c"), (0.73, 0.33, 0.08, "f2508c"), (0.25, 0.69, 0.09, "e8413a"), (0.75, 0.69, 0.09, "e8413a")):
        for k in range(8):
            a = math.tau * k / 8
            p.ball(x + math.cos(a) * r * 0.65, y + math.sin(a) * r * 0.65 * p.w / p.h, r * 0.36, col)
        p.ball(x, y, r * 0.4, "f6d13c")
    for x in (0.12, 0.84):
        p.block(x, 0.88, x + 0.04, 1.0, "5a3f28")
    p.box(0.1, 0.0, 0.13, 0.14, "5a3f28")
    p.box(0.87, 0.0, 0.9, 0.14, "5a3f28")
    for k in range(9):
        p.poly([(0.12 + k * 0.085, 0.02), (0.2 + k * 0.085, 0.02), (0.16 + k * 0.085, 0.1)], ("e8413a", "f6d13c", "2f86d8")[k % 3])


def pointed_obelisk(p):
    """Obelisco de granito da praça, fino e pontudo."""
    p.block(0.04, 0.95, 0.96, 1.0, "a89c90")
    p.block(0.14, 0.9, 0.86, 0.95, "b8aca0")
    p.block(0.24, 0.78, 0.76, 0.9, "c4b8ac")
    p.poly([(0.33, 0.78), (0.42, 0.07), (0.5, 0.0), (0.58, 0.07), (0.67, 0.78)], "d0c4b8")
    p.poly([(0.5, 0.78), (0.5, 0.0), (0.58, 0.07), (0.67, 0.78)], "a0948a")
    for k in range(12):
        p.box(0.37, 0.12 + k * 0.055, 0.63, 0.123 + k * 0.055, "b0a498")
    for x in (0.08, 0.85):
        p.box(x, 0.8, x + 0.03, 0.95, "3a3d44")
        p.ball(x + 0.015, 0.79, 0.055, "ffe9a0")


def bar_tables(p):
    """Boteco: mesas de lata na calçada, guarda-sol e gente sentada."""
    p.box(0.485, 0.1, 0.505, 0.7, "e4e0d4")
    p.poly([(0.08, 0.26), (0.5, 0.12), (0.92, 0.26)], "a88a14")
    for k in range(8):
        a0, a1 = math.pi * (1 - k / 8), math.pi * (1 - (k + 1) / 8)
        p.poly([(0.5, 0.0), (0.5 + math.cos(a0) * 0.42, 0.26 - math.sin(a0) * 0.12), (0.5 + math.cos(a1) * 0.42, 0.26 - math.sin(a1) * 0.12)],
               "f6c92c" if k % 2 else "d8342c")
    p.poly([(0.08, 0.255), (0.92, 0.255), (0.9, 0.3), (0.1, 0.3)], "c4a01c")
    for x, shirt, skin in ((0.1, "2f86d8", "8a5a3c"), (0.4, "f4f2ea", "c8906a"), (0.62, "37a857", "6e4530"), (0.92, "e667a8", "a06c48")):
        p.ball(x, 0.44, 0.04, skin)
        p.box(x - 0.028, 0.385, x + 0.028, 0.415, "241a16")
        p.box(x - 0.05, 0.5, x + 0.05, 0.76, shirt)
        p.box(x - 0.055, 0.74, x + 0.055, 0.78, "d8342c")
        p.box(x - 0.05, 0.78, x - 0.035, 1.0, "9c1a20")
        p.box(x + 0.035, 0.78, x + 0.05, 1.0, "9c1a20")
    for x in (0.25, 0.77):
        p.block(x - 0.11, 0.66, x + 0.11, 0.7, "f6c92c", 0.0)
        p.line(x - 0.08, 0.7, x + 0.07, 0.98, "8a8f96", 3)
        p.line(x + 0.08, 0.7, x - 0.07, 0.98, "8a8f96", 3)
        p.oval(x - 0.045, 0.645, 0.04, 0.02, "f4f2ea")
        p.oval(x - 0.045, 0.625, 0.03, 0.022, "e0a03c")
        for dx in (0.0, 0.05):
            p.box(x + dx, 0.59, x + dx + 0.03, 0.66, "f08a2e")
            p.box(x + dx + 0.012, 0.55, x + dx + 0.017, 0.6, "f4f2ea")


def beach_stairs(p):
    """Escadaria de madeira descendo o morro até a praia."""
    p.rocks(0.0, 1.0, 0.02, 0.95, "8a9a58", 0.55, 14)
    for k in range(60):
        x, y = p.rng.uniform(0.05, 0.95), p.rng.uniform(0.16, 0.86)
        if y > 0.1 + 0.55 * abs(x * 2 - 1) ** 2.6:
            p.canopy(x, y, 0.035, 0.03, ("5f8a3c", "7a9a48")[k % 2], 7)
    pts = ((0.52, 0.06), (0.3, 0.28), (0.62, 0.5), (0.36, 0.72), (0.56, 0.93))
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        for k in range(15):
            t = k / 14
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            p.box(x - 0.045, y, x + 0.045, y + 0.012, "d8a868")
            p.box(x - 0.045, y + 0.012, x + 0.045, y + 0.018, "6c4828")
        for s in (-0.047, 0.047):
            p.line(x0 + s, y0 - 0.05, x1 + s, y1 - 0.05, "f4e8cc", 2)
            for k in range(4):
                t = k / 3
                p.line(x0 + s + (x1 - x0) * t, y0 - 0.05 + (y1 - y0) * t, x0 + s + (x1 - x0) * t, y0 + (y1 - y0) * t, "c89a62", 2)
    p.oval(0.5, 0.98, 0.5, 0.055, "f4ecd0", True)
    for x, shirt in ((0.41, "e8413a"), (0.5, "2f86d8")):
        p.person(x, 0.62 if x < 0.45 else 0.44, 0.13, shirt)


def colonial_house(p):
    """Casa térrea caiada, com molduras coloridas e ferragem na porta."""
    _colonial(p, "f8f6ee", "d8862c", ((0.4, 0.95, True),), 0.24)
    p.box(0.135, 0.3, 0.86, 0.315, "d8862c")
    p.box(0.46, 0.25, 0.54, 0.3, "18141a")
    p.box(0.475, 0.26, 0.525, 0.3, "ffe9a0")


def early_plane(p):
    """Réplica do avião-caixa de 1906 num pedestal."""
    p.block(0.27, 0.8, 0.41, 1.0, "b8b0a0")
    p.block(0.19, 0.94, 0.49, 1.0, "9a948a")
    cloth, spar = "f4ecd4", "7a5232"
    p.poly([(0.36, 0.5), (0.95, 0.42), (0.95, 0.52), (0.36, 0.6)], "e0d4b4")
    for y0, y1 in ((0.47, 0.39), (0.62, 0.54)):
        p.line(0.4, y0, 0.98, y1, spar, 2)
    for s in (-1, 1):  # asas em caixa, em V
        for y in (0.3, 0.56):
            p.poly([(0.34, y + 0.02), (0.34 + s * 0.33, y - 0.15), (0.34 + s * 0.33, y - 0.11), (0.34, y + 0.065)], cloth)
            p.line(0.34, y + 0.065, 0.34 + s * 0.33, y - 0.11, spar, 2)
        for k in range(4):
            x = 0.34 + s * (0.04 + k * 0.095)
            top = 0.31 - (0.04 + k * 0.095) * 0.51
            p.box(x - 0.003, top, x + 0.004, top + 0.27, spar)
            if k < 3:
                p.line(x, top + 0.02, x + s * 0.095, top + 0.2, "b4bac2")
        p.poly([(0.34 + s * 0.325, 0.15), (0.34 + s * 0.335, 0.15), (0.34 + s * 0.335, 0.43), (0.34 + s * 0.325, 0.43)], cloth)
    p.block(0.88, 0.34, 1.0, 0.54, cloth, 0.3)
    p.box(0.88, 0.43, 1.0, 0.445, spar)
    p.block(0.29, 0.57, 0.39, 0.7, "a87848")
    p.person(0.34, 0.78, 0.36, "24262e", skin="c8906a", hat="e8dcb8", legs=False)
    for x in (0.26, 0.42):
        p.ring(x, 0.77, 0.042, "3a3d44", 3)
        p.line(x, 0.77, 0.34, 0.68, spar, 2)
    p.line(0.2, 0.5, 0.2, 0.74, "5a3f28", 3)


def white_arches(p):
    """Aqueduto branco de dois andares, com o bondinho amarelo em cima."""
    white, dark = (246, 244, 236), (206, 204, 198)
    for px in range(p.w):
        u = px / p.w
        for py in range(int(p.h * 0.17), p.h):
            v = py / p.h
            # Vão central, por onde passa a pista.
            c = (u - 0.5) / 0.292
            if abs(c) < 1 and v > 0.66 - 0.2 * math.sqrt(1 - c * c):
                continue
            hole = False
            if v < 0.44:  # arcos de cima
                a = (u % 0.1 - 0.05) / 0.034
                hole = abs(a) < 1 and v > 0.3 - 0.07 * math.sqrt(1 - a * a) and v < 0.42
            elif abs(u - 0.5) > 0.32:  # arcos de baixo, nas pontas
                a = ((u - 0.02 if u < 0.5 else 0.98 - u) - 0.075) / 0.052
                hole = abs(a) < 1 and v > 0.62 - 0.08 * math.sqrt(1 - a * a)
            if hole:
                continue
            col = white
            if 0.17 <= v < 0.185 or 0.425 < v < 0.44:
                col = dark
            elif py % 23 == 0 or (px + (py // 23) * 9) % 37 == 0 and py % 3 == 0:
                col = (232, 230, 222)
            p.c.set(px, py, col)
            if abs(c) < 1.035 and v > 0.63 - 0.2 * math.sqrt(max(0.0, 1 - min(1.0, abs(c)) ** 2)) - 0.0:
                p.c.set(px, py, dark)
    for k in range(80):  # manchas da chuva
        x = p.rng.uniform(0.0, 0.98)
        px = int(x * p.w)
        for py in range(int(p.h * 0.19), int(p.h * p.rng.uniform(0.21, 0.27))):
            if p.c.get(px, py) == white:
                p.c.set(px, py, (222, 218, 206))
    p.box(0.0, 0.155, 1.0, 0.17, "8a8f96")
    # Bondinho.
    p.block(0.41, 0.02, 0.59, 0.04, "f4f2ea", 0.0)
    p.box(0.405, 0.035, 0.595, 0.045, "c4a01c")
    p.box(0.42, 0.045, 0.58, 0.115, "3a4a50")
    for k in range(8):
        p.box(0.418 + k * 0.0228, 0.045, 0.423 + k * 0.0228, 0.12, "f6c92c")
        if k < 7:
            p.ball(0.431 + k * 0.0228, 0.075, 0.005, ("8a5a3c", "c8906a", "6e4530")[k % 3])
            p.box(0.426 + k * 0.0228, 0.086, 0.437 + k * 0.0228, 0.11, ("e8413a", "2f86d8", "f4f2ea", "37a857")[k % 4])
    p.block(0.415, 0.108, 0.585, 0.14, "f6c92c", 0.0)
    p.box(0.415, 0.128, 0.585, 0.134, "2f6ab8")
    for x in (0.45, 0.55):
        p.ball(x, 0.147, 0.008, "24262c")


def chairlift(p):
    """Teleférico cruzando por cima da pista, com gente nas cadeirinhas."""
    for x in (0.012, 0.955):
        p.block(x, 0.05, x + 0.032, 1.0, "3f8a6a", 0.35)
        p.block(x - 0.012, 0.03, x + 0.045, 0.07, "2c5a48", 0.0)
        for s in (0.0, 0.028):
            p.ball(x + s + 0.002, 0.03, 0.009, "8a8f96")
    for px in range(p.w):
        t = px / p.w
        for y0 in (0.04, 0.075):
            y = p.h * (y0 + 0.16 * t * (1 - t))
            p.c.rect(px, y, px, y + 1, (42, 46, 54))
    for k in range(6):
        t = 0.13 + k * 0.148
        y = 0.055 + 0.16 * t * (1 - t)
        p.line(t, y, t, y + 0.13, "5a5e68", 3)
        col = ("e8413a", "f6d13c", "2f86d8")[k % 3]
        p.box(t - 0.026, y + 0.13, t + 0.026, y + 0.2, "5a5e68")
        for s in (-1, 1):
            x = t + s * 0.012
            p.ball(x, y + 0.12, 0.0085, ("e0a884", "a06c48", "8a5a3c")[(k + s) % 3])
            p.box(x - 0.01, y + 0.14, x + 0.01, y + 0.2, ("f08a2e", "7a4fb8", "f4f2ea", "37a857")[(k * 2 + s) % 4])
            p.box(x - 0.007, y + 0.215, x + 0.005, y + 0.27, "3c4a66")
        p.box(t - 0.03, y + 0.2, t + 0.03, y + 0.22, col)
        p.line(t - 0.03, y + 0.13, t - 0.03, y + 0.21, col, 2)
        p.line(t + 0.03, y + 0.13, t + 0.03, y + 0.21, col, 2)


def steam_train(p):
    """Maria-fumaça no trilho ao lado da pista, soltando fumaça."""
    p.box(0.0, 0.95, 1.0, 1.0, "8a7a68")
    for k in range(22):
        p.box(k * 0.046, 0.96, k * 0.046 + 0.024, 0.99, "5a3f28")
    p.box(0.0, 0.94, 1.0, 0.96, "a4a8b0")
    for k in range(9):  # fumaça para trás
        p.oval(0.8 - k * 0.075, 0.14 - 0.02 * math.sin(k * 1.4), 0.03 + k * 0.005, 0.055 + k * 0.007, "e4e4e8" if k % 2 else "d0d0d8")
    # Vagão de passageiros.
    p.block(0.0, 0.34, 0.33, 0.8, "8a2c24", 0.03)
    p.box(0.0, 0.31, 0.34, 0.37, "e8dcc0")
    for k in range(5):
        p.box(0.02 + k * 0.061, 0.43, 0.065 + k * 0.061, 0.6, "ffe9a0")
        p.box(0.02 + k * 0.061, 0.43, 0.065 + k * 0.061, 0.45, "5a1c18")
    p.box(0.0, 0.66, 0.33, 0.68, "e0b030")
    # Locomotiva.
    p.block(0.36, 0.3, 0.52, 0.8, "24262e", 0.06)
    p.box(0.345, 0.27, 0.54, 0.32, "8a2c24")
    p.box(0.39, 0.38, 0.485, 0.55, "ffe9a0")
    p.person(0.44, 0.75, 0.36, "3c5a8c", skin="a06c48", hat="24262e", legs=False)
    p.box(0.37, 0.56, 0.51, 0.78, "24262e")
    for y in range(int(p.h * 0.45), int(p.h * 0.74)):  # caldeira
        t = (y / p.h - 0.45) / 0.29
        col = "5a5e68" if 0.12 < t < 0.24 else "3a3d46" if t < 0.5 else "24262e" if t < 0.8 else "15161a"
        p.c.rect(p.w * 0.52, y, p.w * 0.92, y, tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)))
    for x in (0.58, 0.68, 0.78, 0.88):
        p.box(x, 0.45, x + 0.01, 0.74, "e0b030")
    p.block(0.64, 0.36, 0.69, 0.46, "e0b030")
    p.oval(0.665, 0.36, 0.025, 0.03, "f2d060")
    p.poly([(0.79, 0.46), (0.8, 0.3), (0.775, 0.2), (0.865, 0.2), (0.84, 0.3), (0.85, 0.46)], "24262e")
    p.box(0.77, 0.19, 0.87, 0.215, "8a2c24")
    p.oval(0.925, 0.595, 0.022, 0.145, "3a3d46")
    p.ball(0.94, 0.41, 0.022, "ffe9a0")
    p.box(0.36, 0.76, 0.95, 0.82, "8a2c24")
    p.poly([(0.93, 0.8), (1.0, 0.94), (0.92, 0.94)], "8a2c24")
    for x in (0.06, 0.13, 0.22, 0.29, 0.86):
        p.wheel(x, 0.885, 0.026)
    for x in (0.46, 0.585, 0.71):
        p.ball(x, 0.84, 0.052, "8a2c24")
        p.ring(x, 0.84, 0.046, "15161a", 3)
        p.ball(x, 0.84, 0.014, "e0b030")
    p.block(0.46, 0.83, 0.73, 0.85, "b4bac2", 0.0)


def leaning_building(p):
    """Prédio torto da orla, inclinado para o lado."""
    lean = 0.13
    for py in range(p.h):
        v = py / p.h
        dx = lean * (1 - v)
        for px in range(p.w):
            u = px / p.w - dx - 0.04
            if not 0 <= u < 0.8:
                continue
            col = (232, 226, 208) if u < 0.6 else (178, 172, 156)
            if v < 0.02:
                col = (150, 146, 134)
            elif v > 0.9:
                col = (92, 84, 74) if (u * 10) % 1 < 0.75 and u < 0.6 else col
            else:
                fy = (v - 0.03) / 0.087 % 1
                if u < 0.6:
                    fx = u / 0.2 % 1
                    if 0.12 < fx < 0.88:
                        if 0.2 < fy < 0.62:
                            col = (142, 176, 196) if fx < 0.36 else (74, 102, 128)
                        elif 0.62 <= fy < 0.92:
                            col = (47, 134, 160)
                    if fy < 0.07:
                        col = (206, 198, 178)
                elif 0.66 < u < 0.74 and 0.25 < fy < 0.6:
                    col = (74, 102, 128)
            p.c.set(px, py, col)
    p.canopy(0.12, 0.965, 0.11, 0.035, "3f8f45", 26)
    p.canopy(0.8, 0.965, 0.12, 0.035, "3f8f45", 26)


def sea_wall(p):
    """Mureta da praia: arcos vazados em sequência."""
    white, grey = "f4f2ea", "c8c8c4"
    p.block(0.0, 0.05, 1.0, 0.22, white, 0.0)
    p.box(0.0, 0.18, 1.0, 0.23, grey)
    p.box(0.0, 0.8, 1.0, 1.0, white)
    p.box(0.0, 0.93, 1.0, 1.0, grey)
    for k in range(6):
        x0 = k / 6
        for i in range(int(p.w / 6) + 1):
            u = i / (p.w / 6) * 2 - 1
            top = 0.8 - 0.56 * math.sqrt(max(0.0, 1 - min(1.0, abs(u) / 0.82) ** 2))
            p.box(x0 + i / p.w, 0.22, x0 + (i + 1) / p.w, top if abs(u) < 0.82 else 0.82, white)
            if abs(u) < 0.82:
                p.box(x0 + i / p.w, top - 0.045, x0 + (i + 1) / p.w, top, grey)
        p.ball(x0 + 1 / 12, 0.92, 0.012, "2f6ab8")


def lantern_post(p):
    """Poste vermelho com três globos de lanterna oriental."""
    p.block(0.45, 0.12, 0.55, 1.0, "c8281e", 0.35)
    p.block(0.34, 0.93, 0.66, 1.0, "8a1a14")
    p.box(0.14, 0.12, 0.86, 0.15, "c8281e")
    p.poly([(0.05, 0.1), (0.14, 0.12), (0.86, 0.12), (0.95, 0.1), (0.86, 0.085), (0.14, 0.085)], "24262e")
    for x, y in ((0.2, 0.27), (0.8, 0.27), (0.5, 0.06)):
        if y > 0.2:
            p.box(x - 0.01, 0.15, x + 0.012, 0.2, "24262e")
        p.oval(x, y, 0.19, 0.06, "fff4cc")
        for k in range(3):
            p.box(x - 0.17, y - 0.032 + k * 0.03, x + 0.17, y - 0.03 + k * 0.03, "e0c070")
        p.box(x - 0.09, y - 0.064, x + 0.09, y - 0.05, "24262e")
        p.box(x - 0.09, y + 0.05, x + 0.09, y + 0.064, "24262e")


def red_gate(p):
    """Portal vermelho em estilo oriental sobre a rua, com lanternas."""
    red, dark = "d8301f", "24262e"
    for x in (0.045, 0.895):
        p.block(x, 0.14, x + 0.06, 0.94, red, 0.3)
        p.block(x - 0.012, 0.93, x + 0.072, 1.0, dark, 0.0)
    for k in range(p.w):  # travessa de cima, curva nas pontas
        u = abs(k / p.w - 0.5) * 2
        y = 0.075 - 0.07 * u ** 3
        p.box(k / p.w, y, (k + 1) / p.w, y + 0.045, dark)
        p.box(k / p.w, y + 0.045, (k + 1) / p.w, y + 0.11, red)
        p.box(k / p.w, y + 0.045, (k + 1) / p.w, y + 0.054, "f0705c")
    p.block(0.02, 0.27, 0.98, 0.335, red, 0.0)
    p.box(0.02, 0.32, 0.98, 0.335, "9c1c12")
    p.block(0.46, 0.17, 0.54, 0.275, red, 0.0)
    p.ball(0.5, 0.222, 0.02, "f6d13c")
    for k in range(12):
        x = 0.135 + k * 0.0665
        p.box(x - 0.001, 0.335, x + 0.002, 0.37, dark)
        p.oval(x, 0.41, 0.0165, 0.042, "ff5a3c" if k % 2 else "fff0b8")
        p.box(x - 0.008, 0.366, x + 0.009, 0.374, dark)
        p.box(x - 0.008, 0.447, x + 0.009, 0.455, "f6d13c")
