"""Elementos típicos de Pernambuco, Ceará e Maranhão."""
import math

SIZES = {  # (largura, altura, unidades de mundo por pixel)
    "pe": {
        "carranca": (620, 900, 5), "vineyard": (1700, 640, 7),
        "clay_doll": (640, 1080, 6), "bonfire": (620, 760, 6),
        "giant_puppet_a": (720, 1500, 6), "giant_puppet_b": (720, 1500, 6),
        "shark_sign": (420, 900, 5), "umbrella_span_a": (5200, 2300, 10), "umbrella_span_b": (5200, 2300, 10),
    },
    "ce": {
        "pilgrim_truck": (1500, 980, 7), "dune_buggy": (900, 620, 6), "craft_stall": (1000, 860, 6),
        "pierced_rock": (1900, 1200, 8), "kite_sail": (900, 1900, 8), "cliff_cut": (8000, 2300, 14),
    },
    "ma": {
        "safari_truck": (1200, 860, 6), "reggae_wall": (1300, 1150, 6), "tile_house": (1300, 1500, 7),
        "babassu": (1200, 2300, 8), "rock_arch": (8000, 3000, 14),
    },
}


def carranca(p):
    """Carranca de proa: cara de bicho em madeira pintada, com crina e presas."""
    p.block(0.3, 0.74, 0.7, 1.0, "8a6a48")
    p.box(0.2, 0.72, 0.8, 0.77, "a8804e")
    for k in range(13):  # crina branca com pontas pretas
        a = math.pi * (0.88 + k * 0.103)
        x, y = 0.5 + math.cos(a) * 0.36, 0.4 + math.sin(a) * 0.29
        p.poly([(x - 0.07, y + 0.05), (x + 0.07, y + 0.05), (0.5 + math.cos(a) * 0.5, 0.4 + math.sin(a) * 0.4)], "2a2624" if k % 2 else "f4f0e4")
    for s in (-1, 1):  # orelhas
        p.poly([(0.5 + s * 0.2, 0.2), (0.5 + s * 0.36, 0.2), (0.5 + s * 0.36, 0.05)], "c8883c")
    p.poly([(0.18, 0.2), (0.82, 0.2), (0.86, 0.45), (0.76, 0.72), (0.24, 0.72), (0.14, 0.45)], "c8883c")
    p.poly([(0.68, 0.2), (0.82, 0.2), (0.86, 0.45), (0.76, 0.72), (0.66, 0.72)], "9c6628")
    for s in (-1, 1):
        x = 0.5 + s * 0.17
        p.poly([(x - 0.13, 0.22), (x + 0.13, 0.22), (0.5 + s * 0.05, 0.31)], "2a2624")
        p.oval(x, 0.325, 0.085, 0.055, "f4f0e4")
        p.ball(x, 0.33, 0.045, "d8342c")
        p.ball(x, 0.33, 0.02, "1c1c22")
    p.oval(0.5, 0.48, 0.25, 0.1, "d89a4c")  # focinho
    for s in (-1, 1):
        p.oval(0.5 + s * 0.11, 0.455, 0.05, 0.03, "4a2a14")
    p.box(0.24, 0.55, 0.76, 0.68, "a8201c")
    for k in range(7):
        x = 0.25 + k * 0.073
        p.poly([(x, 0.55), (x + 0.066, 0.55), (x + 0.033, 0.6 if k not in (0, 6) else 0.65)], "f8f4e8")
        p.poly([(x, 0.68), (x + 0.066, 0.68), (x + 0.033, 0.645 if k not in (0, 6) else 0.61)], "e4dcc8")


def vineyard(p):
    """Parreiras em latada, com cachos de uva."""
    for x in (0.03, 0.33, 0.63, 0.94):
        p.block(x, 0.22, x + 0.025, 1.0, "8a6a48")
    p.canopy(0.5, 0.24, 0.5, 0.19, "4f9a3c", 520)
    for k in range(17):
        x, y = 0.05 + k * 0.056, 0.38 + (k * 7 % 5) * 0.02
        for r in range(4):
            for i in range(4 - r):
                p.ball(x + (i - (3 - r) / 2) * 0.012, y + r * 0.045, 0.0095, "6a2f7c" if k % 4 else "9cc04a")
    for x in (0.18, 0.48, 0.79):
        p.line(x, 1.0, x + 0.02, 0.32, "5a4028", 4)
    for k in range(24):
        p.box(k * 0.042, 0.965, k * 0.042 + 0.03, 1.0, "6fa04a")


def clay_doll(p):
    """Boneco de barro gigante: cangaceiro tocando sanfona."""
    p.block(0.12, 0.92, 0.88, 1.0, "a89a84")
    for x in (0.34, 0.53):
        p.block(x, 0.68, x + 0.14, 0.92, "3a6a9c")
        p.box(x - 0.03, 0.89, x + 0.15, 0.93, "3a2418")
    p.block(0.26, 0.42, 0.74, 0.7, "c98a3c")
    p.box(0.26, 0.66, 0.74, 0.7, "5a3420")
    p.box(0.42, 0.42, 0.58, 0.46, "d8383a")
    for s in (-1, 1):
        p.line(0.5 + s * 0.25, 0.46, 0.5 + s * 0.35, 0.58, "c98a3c", 11)
        p.ball(0.5 + s * 0.33, 0.6, 0.06, "b0623c")
    for k in range(9):  # fole da sanfona
        p.box(0.24 + k * 0.058, 0.5 + (k % 2) * 0.008, 0.298 + k * 0.058, 0.65, "d8383a" if k % 2 else "a82428")
    p.block(0.16, 0.49, 0.27, 0.66, "f2ead8")
    p.block(0.74, 0.49, 0.85, 0.66, "2c2e36")
    for k in range(6):
        p.box(0.17, 0.51 + k * 0.024, 0.22, 0.52 + k * 0.024, "1c1c22")
    p.ball(0.5, 0.32, 0.17, "b0623c")
    for s in (-1, 1):
        p.ball(0.5 + s * 0.065, 0.31, 0.026, "1c1410")
    p.line(0.44, 0.375, 0.56, 0.375, "6a2a1c", 3)
    # Chapéu de couro em meia-lua, com estrelas.
    p.poly([(0.14, 0.26), (0.24, 0.1), (0.5, 0.03), (0.76, 0.1), (0.86, 0.26), (0.68, 0.22), (0.5, 0.2), (0.32, 0.22)], "8a5a30")
    p.poly([(0.14, 0.26), (0.32, 0.22), (0.5, 0.2), (0.68, 0.22), (0.86, 0.26), (0.68, 0.25), (0.5, 0.235), (0.32, 0.25)], "5a3820")
    for x, y in ((0.34, 0.155), (0.5, 0.125), (0.66, 0.155)):
        p.ball(x, y, 0.034, "f2c84a")


def bonfire(p):
    """Fogueira de São João: toras empilhadas e chamas."""
    for k in range(5):
        y = 0.92 - k * 0.09
        inset = 0.06 + k * 0.035
        if k % 2 == 0:
            p.block(inset, y - 0.045, 1 - inset, y + 0.05, "8a5a34")
            for x in (inset, 1 - inset - 0.05):
                p.ball(x + 0.03, y, 0.045, "c89a62")
        else:
            for x in (inset + 0.02, 0.44, 1 - inset - 0.14):
                p.ball(x + 0.06, y, 0.06, "b07a48")
                p.ball(x + 0.06, y, 0.03, "8a5a34")
    for x, top, half, col in ((0.5, 0.0, 0.3, "e8501c"), (0.32, 0.18, 0.18, "e8501c"), (0.7, 0.14, 0.18, "e8501c"),
                              (0.5, 0.14, 0.2, "f8982a"), (0.36, 0.3, 0.11, "f8982a"), (0.66, 0.28, 0.11, "f8982a"),
                              (0.5, 0.3, 0.1, "ffe27a")):
        p.poly([(x - half, 0.55), (x - half * 0.9, 0.42), (x - half * 0.35, top + 0.14), (x + half * 0.12, top),
                (x + half * 0.3, top + 0.16), (x + half * 0.95, 0.4), (x + half, 0.55), (x, 0.62)], col)


def _puppet(p, suit, trim, skin, woman):
    """Boneco gigante do carnaval: cabeça enorme, roupa até o chão."""
    p.poly([(0.3, 0.36), (0.7, 0.36), (0.88, 0.95), (0.12, 0.95)], suit)
    p.poly([(0.6, 0.36), (0.7, 0.36), (0.88, 0.95), (0.7, 0.95)], tuple(int(int(suit[i:i + 2], 16) * 0.75) for i in (0, 2, 4)))
    p.box(0.36, 0.95, 0.47, 1.0, "2c2420")
    p.box(0.53, 0.95, 0.64, 1.0, "2c2420")
    for s in (-1, 1):  # braços abertos
        p.line(0.5 + s * 0.2, 0.41, 0.5 + s * 0.4, 0.58, suit, 15)
        p.oval(0.5 + s * 0.43, 0.61, 0.065, 0.035, skin)
    if woman:
        for r in range(5):
            for k in range(6):
                p.ball(0.26 + k * 0.095 + (r % 2) * 0.03, 0.5 + r * 0.095, 0.024, trim)
    else:
        p.poly([(0.42, 0.36), (0.58, 0.36), (0.5, 0.6)], "f4f0e4")
        p.poly([(0.47, 0.37), (0.53, 0.37), (0.54, 0.54), (0.5, 0.58), (0.46, 0.54)], trim)
        for y in (0.66, 0.74, 0.82):
            p.ball(0.5, y, 0.022, trim)
    if woman:
        p.oval(0.5, 0.19, 0.37, 0.19, "3a1c14")
    p.oval(0.5, 0.21, 0.29, 0.165, skin)
    for s in (-1, 1):
        p.oval(0.5 + s * 0.11, 0.19, 0.055, 0.026, "fbfaf4")
        p.ball(0.5 + s * 0.11, 0.192, 0.026, "20303c")
        p.line(0.5 + s * 0.06, 0.152, 0.5 + s * 0.17, 0.148, "2a1a14", 3)
        p.oval(0.5 + s * 0.17, 0.25, 0.05, 0.022, "e88a78")
    p.oval(0.5, 0.225, 0.04, 0.024, skin)
    p.oval(0.5, 0.28, 0.075, 0.016, "a84a40")
    p.box(0.45, 0.273, 0.55, 0.281, "fbfaf4")
    if woman:
        p.oval(0.72, 0.09, 0.09, 0.045, "f2508c")
        p.ball(0.72, 0.09, 0.03, "f6d13c")
    else:
        p.line(0.4, 0.258, 0.6, 0.258, "2a1a14", 4)
        p.block(0.28, 0.005, 0.72, 0.085, trim)
        p.box(0.16, 0.08, 0.84, 0.105, trim)
        p.box(0.28, 0.06, 0.72, 0.08, "f4f0e4")


def giant_puppet_a(p):
    _puppet(p, "2a9a4a", "f6d13c", "d8a078", False)


def giant_puppet_b(p):
    _puppet(p, "e8403a", "f6f0dc", "b87a54", True)


def shark_sign(p):
    """Placa de alerta: barbatana de tubarão sobre as ondas."""
    p.block(0.44, 0.4, 0.56, 1.0, "9aa2aa")
    p.poly([(0.5, 0.0), (1.0, 0.24), (0.5, 0.48), (0.0, 0.24)], "1c1c22")
    p.poly([(0.5, 0.03), (0.94, 0.24), (0.5, 0.45), (0.06, 0.24)], "f6c92c")
    p.poly([(0.28, 0.29), (0.36, 0.2), (0.48, 0.125), (0.66, 0.1), (0.6, 0.18), (0.62, 0.24), (0.7, 0.29)], "1c1c22")
    for y in (0.3, 0.335):
        for k in range(7 if y < 0.31 else 5):
            x = (0.22 if y < 0.31 else 0.3) + k * 0.08
            p.line(x, y, x + 0.04, y - 0.012, "1c1c22", 4)
            p.line(x + 0.04, y - 0.012, x + 0.08, y, "1c1c22", 4)
    p.block(0.12, 0.52, 0.88, 0.66, "f4f0e4")
    p.box(0.12, 0.52, 0.88, 0.555, "d8383a")
    for y in (0.58, 0.61):  # ondas no lugar de texto
        for k in range(8):
            p.box(0.18 + k * 0.08, y + (k % 2) * 0.01, 0.26 + k * 0.08, y + 0.012 + (k % 2) * 0.01, "2f7fc0")


def _span_rope(t, sag):
    return 0.035 + 4 * t * (1 - t) * sag


def _umbrella_span(p, shift):
    """Sombrinhas de frevo penduradas de um lado ao outro da ladeira."""
    for x in (0.004, 0.987):
        p.block(x, 0.015, x + 0.0095, 1.0, "8a6a48")
    colors = ("e8413a", "f6d13c", "2f86d8", "37a857")
    for k in range(17):
        t = (k + 0.5) / 17
        x, y = 0.012 + t * 0.976, _span_rope(t, 0.07) + (0.06 if (k + shift) % 2 else 0.03)
        p.line(x, _span_rope(t, 0.07), x, y + 0.02, "e9dcc0")
        r = 0.0275
        rise = r * p.w / p.h
        for g in range(5):  # gomos
            a0, a1 = math.pi * (1 - g / 5), math.pi * (1 - (g + 1) / 5)
            p.poly([(x, y + rise * 1.2), (x + math.cos(a0) * r, y + rise * (1.2 - math.sin(a0))), (x + math.cos(a1) * r, y + rise * (1.2 - math.sin(a1)))],
                   colors[(g + k + shift) % 4])
        p.line(x, y + rise * 1.2, x, y + rise * 2.0, "f4f0e4")
    for px in range(int(p.w * 0.012), int(p.w * 0.988)):
        y = _span_rope(px / p.w, 0.07)
        p.c.rect(px, p.h * y, px, p.h * y + 1, (233, 220, 192))


def umbrella_span_a(p):
    _umbrella_span(p, 0)


def umbrella_span_b(p):
    _umbrella_span(p, 1)


def pilgrim_truck(p):
    """Pau de arara: caminhão de romeiros com lona e bancos de tábua."""
    p.poly([(0.02, 0.2), (0.08, 0.05), (0.62, 0.05), (0.68, 0.2)], "d8c49a")
    p.box(0.02, 0.18, 0.68, 0.23, "b09a6c")
    for x in (0.03, 0.24, 0.45, 0.655):
        p.box(x, 0.22, x + 0.015, 0.62, "7a5636")
    for k, (shirt, hat) in enumerate((("e8413a", "e8c878"), ("f4f2ea", None), ("2f86d8", "e8c878"), ("f6d13c", None), ("37a857", "e8c878"), ("e667a8", None))):
        x = 0.09 + k * 0.1
        p.ball(x, 0.36, 0.027, ("8a5a3c", "6e4530", "a06c48")[k % 3])
        p.box(x - 0.036, 0.41, x + 0.036, 0.58, shirt)
        if hat:
            p.box(x - 0.045, 0.315, x + 0.045, 0.335, hat)
            p.box(x - 0.022, 0.28, x + 0.022, 0.32, hat)
    p.block(0.0, 0.54, 0.7, 0.74, "2f8a6a", 0.06)
    for k in range(3):
        p.box(0.0, 0.59 + k * 0.05, 0.7, 0.6 + k * 0.05, "1f6048")
    p.block(0.71, 0.3, 0.88, 0.76, "d8742c")
    p.poly([(0.74, 0.35), (0.85, 0.35), (0.87, 0.5), (0.74, 0.5)], "8fb3c4")
    p.block(0.86, 0.5, 1.0, 0.76, "d8742c")
    p.box(0.985, 0.55, 1.0, 0.72, "c4ccd2")
    p.ball(0.975, 0.6, 0.02, "ffe9a0")
    p.box(0.0, 0.74, 1.0, 0.79, "2c2e36")
    for x in (0.16, 0.34, 0.86):
        p.wheel(x, 0.86, 0.088)


def dune_buggy(p):
    """Bugue parado na areia, com a capota de lona."""
    p.poly([(0.22, 0.06), (0.66, 0.06), (0.72, 0.14), (0.18, 0.14)], "f4f0e4")
    for x0, x1 in ((0.22, 0.2), (0.44, 0.44), (0.68, 0.76)):
        p.line(x0, 0.12, x1, 0.5, "3a3d44", 3)
    p.poly([(0.7, 0.2), (0.72, 0.2), (0.8, 0.5), (0.77, 0.5)], "a9cad2")
    for x in (0.31, 0.54):
        p.block(x, 0.32, x + 0.1, 0.55, "2c2e36")
    p.poly([(0.02, 0.5), (0.16, 0.44), (0.62, 0.5), (0.78, 0.46), (0.96, 0.54), (1.0, 0.72), (0.0, 0.74)], "f0a82a")
    p.poly([(0.02, 0.5), (0.16, 0.44), (0.62, 0.5), (0.78, 0.46), (0.96, 0.54), (0.97, 0.58), (0.0, 0.57)], "ffd06a")
    p.box(0.0, 0.7, 1.0, 0.76, "a86a18")
    p.ball(0.95, 0.6, 0.035, "fff4c8")
    p.box(0.0, 0.58, 0.03, 0.66, "d8383a")
    for x in (0.2, 0.8):
        p.ball(x, 0.76, 0.16, "a86a18")
        p.wheel(x, 0.8, 0.13)


def craft_stall(p):
    """Barraca da feirinha: rendas, redes, bolsas de palha e lagostas de barro."""
    for x in (0.04, 0.93):
        p.block(x, 0.16, x + 0.03, 1.0, "9aa2aa")
    for k in range(8):
        p.poly([(0.0 + k * 0.125, 0.18), (0.06 + k * 0.11, 0.0), (0.17 + k * 0.11, 0.0), (0.125 + k * 0.125, 0.18)], "f4f2ea" if k % 2 else "1f9a9a")
        p.oval(0.0625 + k * 0.125, 0.19, 0.062, 0.03, "e0ded4" if k % 2 else "167878")
    p.box(0.07, 0.2, 0.93, 0.66, "5a4636")
    for k, col in enumerate(("f4f2ea", "e8413a", "f6d13c", "2f86d8", "f4f2ea")):  # panos pendurados
        x = 0.09 + k * 0.13
        p.box(x, 0.23, x + 0.11, 0.5 + (k % 2) * 0.06, col)
        for y in range(4):
            p.box(x + 0.01, 0.28 + y * 0.055, x + 0.1, 0.29 + y * 0.055, "c8b89a" if k % 4 == 0 else "f4f2ea")
    p.person(0.82, 0.8, 0.52, "e667a8", skin="8a5a3c", legs=False)
    p.block(0.02, 0.64, 0.98, 0.72, "c89a62", 0.04)
    p.box(0.04, 0.72, 0.96, 0.96, "2f7fc0")
    for k in range(12):
        p.poly([(0.04 + k * 0.077, 0.96), (0.117 + k * 0.077, 0.96), (0.078 + k * 0.077, 0.99)], "f4f2ea")
        p.box(0.04 + k * 0.077, 0.76, 0.078 + k * 0.077, 0.78, "f6d13c")
    for k, col in enumerate(("e0b860", "d8502c", "e0b860", "c4683c", "e0b860")):
        p.oval(0.12 + k * 0.13, 0.6, 0.045, 0.05, col)
        p.ring(0.12 + k * 0.13, 0.55, 0.022, "a87838")


def pierced_rock(p):
    """Rocha furada pelo mar, com a água passando por baixo."""
    p.rocks(0.0, 1.0, 0.02, 0.96, "a8764e", 0.5, 11)
    for px in range(int(p.w * 0.36), int(p.w * 0.68)):  # o furo
        u = (px / p.w - 0.36) / 0.32 * 2 - 1
        top = p.h * (0.36 + 0.3 * u * u + 0.02 * math.sin(px * 0.3))
        for py in range(int(top), int(p.h * 0.93)):
            p.c.set(px, py, None)
        p.c.rect(px, top - 3, px, top - 1, (92, 60, 38))
    p.oval(0.52, 0.94, 0.5, 0.055, "3f9ab0", True)
    for k in range(18):
        p.box(0.06 + k * 0.05, 0.91 + (k % 3) * 0.022, 0.1 + k * 0.05, 0.92 + (k % 3) * 0.022, "e4f4f4")
    p.rocks(0.0, 0.22, 0.78, 1.0, "8a5e3e", 0.15)
    p.rocks(0.8, 1.0, 0.82, 1.0, "8a5e3e", 0.12)


def kite_sail(p):
    """Vela de kitesurf no ar, presa ao velejador na lagoa."""
    for k in range(40):
        a = math.pi * (0.08 + 0.84 * k / 39)
        x, y = 0.5 - math.cos(a) * 0.48, 0.17 - math.sin(a) * 0.15
        col = ("f2508c", "f6d13c", "39bfc8", "f2508c")[k // 10]
        p.line(x, y, 0.5 - math.cos(a) * 0.4, y + 0.055, col, 4)
    for x in (0.06, 0.36, 0.64, 0.94):
        p.line(x, 0.17 if x in (0.06, 0.94) else 0.07, 0.52, 0.74, "f4f2ea")
    p.water(0.5, 0.96, 0.5, 0.04, "39a8b8", "d8f4f4")
    p.poly([(0.32, 0.945), (0.74, 0.92), (0.76, 0.93), (0.34, 0.96)], "f6d13c")
    p.line(0.48, 0.93, 0.44, 0.85, "8a5a3c", 5)
    p.line(0.58, 0.925, 0.5, 0.86, "8a5a3c", 5)
    p.line(0.46, 0.86, 0.4, 0.78, "2c3038", 9)
    p.line(0.42, 0.79, 0.53, 0.745, "8a5a3c", 4)
    p.ball(0.385, 0.755, 0.055, "8a5a3c")


def cliff_cut(p):
    """Corte na falésia vermelha: paredões dos dois lados e a lua com a estrela."""
    grooves = {}
    for _ in range(16):
        x = p.rng.randrange(int(p.w * 0.215))
        grooves[x] = grooves[x + 1] = p.rng.uniform(0.15, 0.7)
    for side in (0, 1):
        for px in range(int(p.w * 0.215)):
            u = px / (p.w * 0.215)  # 0 fora, 1 na beira da pista
            top = p.h * (0.04 + 0.05 * math.sin(px * 0.09) + 0.03 * math.sin(px * 0.031 + 2) + 0.2 * max(0.0, u - 0.8) * 5 * 0.9)
            x = p.w - 1 - px if side else px
            for py in range(int(max(0, top)), p.h):
                t = py / p.h
                band = math.sin(py * 0.16 + math.sin(px * 0.05) * 2.2)
                col = "c8502c" if band > 0.45 else "b0432a" if band > -0.4 else "e08a54"
                if t < 0.14:
                    col = "e8a06a"
                if px in grooves and t > grooves[px]:  # sulcos da chuva
                    col = "8c3020"
                if u > 0.93:
                    col = "7a2a1c" if side else "e8a474"
                p.c.set(x, py, tuple(int(col[i:i + 2], 16) for i in (0, 2, 4)))
        for k in range(9):
            x = 0.01 + k * 0.022
            p.canopy(1 - x if side else x, 0.045 + (k % 3) * 0.015, 0.014, 0.022, "5f9a3c", 7)
    # Lua crescente e estrela entalhadas, só no paredão da direita.
    p.ball(0.885, 0.42, 0.034, "f4dcb4")
    p.c.ball(p.w * 0.897, p.h * 0.405, p.w * 0.029, [(176, 67, 42)] * 5)
    star = []
    for k in range(10):
        a, r = -math.pi / 2 + k * math.pi / 5, 0.014 if k % 2 == 0 else 0.006
        star.append((0.906 + math.cos(a) * r, 0.41 + math.sin(a) * r * p.w / p.h))
    p.poly(star, "f4dcb4")


def safari_truck(p):
    """4x4 aberto com bancos em degraus e turistas."""
    p.poly([(0.08, 0.02), (0.68, 0.02), (0.72, 0.09), (0.04, 0.09)], "f4f0e4")
    for x in (0.07, 0.36, 0.67):
        p.box(x, 0.08, x + 0.014, 0.55, "3a3d44")
    for k, (shirt, skin) in enumerate((("f2508c", "e0a884"), ("f6d13c", "8a5a3c"), ("f4f2ea", "a06c48"), ("39bfc8", "d8a078"), ("e8413a", "6e4530"))):
        x, y = 0.13 + k * 0.115, 0.22 + k * 0.012
        p.ball(x, y, 0.032, skin)
        p.box(x - 0.042, y + 0.05, x + 0.042, y + 0.24, shirt)
        p.box(x - 0.045, y - 0.045, x + 0.045, y - 0.025, "e8d8a8")
    for k in range(5):
        p.box(0.08 + k * 0.115, 0.42, 0.18 + k * 0.115, 0.52, "2c5a8a")
    p.block(0.02, 0.5, 0.7, 0.7, "e8e4d4", 0.05)
    p.box(0.02, 0.58, 0.7, 0.62, "2f8a6a")
    p.block(0.68, 0.3, 0.84, 0.72, "e8e4d4")
    p.poly([(0.71, 0.34), (0.8, 0.34), (0.83, 0.48), (0.71, 0.48)], "8fb3c4")
    p.block(0.82, 0.48, 1.0, 0.72, "e8e4d4")
    p.box(0.68, 0.58, 0.98, 0.62, "2f8a6a")
    p.ball(0.975, 0.56, 0.022, "ffe9a0")
    p.box(0.0, 0.69, 1.0, 0.75, "2c2e36")
    for x in (0.2, 0.83):
        p.ball(x, 0.76, 0.13, "3a3d44")
        p.wheel(x, 0.83, 0.115)


def reggae_wall(p):
    """Radiola: paredão de caixas de som em verde, amarelo e vermelho."""
    p.box(0.0, 0.06, 1.0, 0.98, "24262c")
    for row, (y, col) in enumerate(((0.08, "2f9a4a"), (0.38, "f2c02c"), (0.68, "d8342c"))):
        for k in range(4):
            x = 0.012 + k * 0.247
            p.block(x, y, x + 0.236, y + 0.285, col, 0.06)
            if row == 0:
                p.box(x + 0.03, y + 0.05, x + 0.206, y + 0.13, "1c1c22")
                p.box(x + 0.05, y + 0.08, x + 0.186, y + 0.09, "7e8690")
                for i in (0.07, 0.166):
                    p.ball(x + i, y + 0.2, 0.032, "2c2e36")
                    p.ball(x + i, y + 0.2, 0.013, "b4bac2")
            else:
                p.ball(x + 0.118, y + 0.143, 0.1, "4a4e58")
                p.ball(x + 0.118, y + 0.143, 0.078, "1c1f25")
                p.ball(x + 0.118, y + 0.143, 0.033, "9aa2aa")
    for x in (0.1, 0.9):
        p.box(x - 0.03, 0.965, x + 0.03, 1.0, "15161a")
    for k in range(9):
        p.ball(0.06 + k * 0.11, 0.035, 0.018, ("ffe27a", "ff7ab8", "7ad8ff")[k % 3])


def tile_house(p):
    """Sobrado com a fachada coberta de azulejos."""
    for r in range(28):
        for k in range(24):
            x, y = 0.04 + k * 0.0384, 0.15 + r * 0.0304
            p.box(x, y, x + 0.0384, y + 0.0304, "e8eef2" if (r + k) % 2 else "9cc0dc")
            p.box(x + 0.012, y + 0.01, x + 0.026, y + 0.021, "2f62a8" if (r + k) % 2 else "f4f6f4")
    p.tiles(0.0, 1.0, 0.08, 0.92, 0.0, 0.13)
    p.box(0.02, 0.13, 0.98, 0.165, "f4f0e4")
    for x in (0.04, 0.92):
        p.block(x, 0.165, x + 0.045, 1.0, "f4f0e4")
    p.box(0.04, 0.55, 0.96, 0.58, "f4f0e4")
    for cx in (0.24, 0.5, 0.76):
        for y0, y1 in ((0.24, 0.53), (0.66, 1.0)):
            p.box(cx - 0.095, y0 - 0.02, cx + 0.095, y1, "f4f0e4")
            p.oval(cx, y0 - 0.015, 0.095, 0.035, "f4f0e4", True)
            p.oval(cx, y0, 0.072, 0.028, "3a6a4c", True)
            p.box(cx - 0.072, y0, cx + 0.072, y1, "2f5a40")
            for s in (-1, 1):
                p.box(cx + s * 0.037 - 0.027, y0 + 0.02, cx + s * 0.037 + 0.027, y1 - 0.02, "4f8a64")
                for k in range(6):
                    p.box(cx + s * 0.037 - 0.027, y0 + 0.04 + k * 0.035, cx + s * 0.037 + 0.027, y0 + 0.046 + k * 0.035, "2f5a40")
    p.box(0.12, 0.525, 0.88, 0.545, "d8d2c2")
    p.box(0.12, 0.44, 0.88, 0.447, "18141a")
    for k in range(37):
        p.box(0.12 + k * 0.0208, 0.44, 0.126 + k * 0.0208, 0.525, "18141a")


def babassu(p):
    """Palmeira babaçu: folhas compridas para cima e cachos de coco."""
    p.block(0.46, 0.4, 0.55, 1.0, "8a7458", 0.3)
    for k in range(17):
        p.box(0.46, 0.42 + k * 0.034, 0.55, 0.424 + k * 0.034, "5e4c38")
    for k, a in enumerate((-2.9, -2.6, -0.24, -0.54, -2.3, -0.84, -2.02, -1.12, -1.78, -1.36, -1.57)):
        p.frond(0.505, 0.38, 0.47 if k < 4 else 0.52, a, ("2f7a38", "3f9444", "57ac50")[k % 3], 0.35 if k > 6 else 0.62)
    for x, y in ((0.41, 0.44), (0.59, 0.45), (0.5, 0.475)):
        p.line(0.505, 0.39, x, y, "a87838", 3)
        for i in range(9):
            p.ball(x + ((i * 5) % 7 - 3) * 0.013, y + i * 0.008, 0.02, "a8682c")


def rock_arch(p):
    """Portal de pedra: a pista passa pela abertura na rocha vermelha."""
    cracks = {p.rng.randrange(p.w): p.rng.uniform(0.0, 0.8) for _ in range(50)}
    for px in range(p.w):
        u = abs(px / p.w - 0.5) * 2  # 0 no meio, 1 na ponta
        top = p.h * (0.03 + 0.3 * max(0.0, u - 0.55) ** 1.2 * 1.6 + 0.018 * math.sin(px * 0.07) + 0.012 * math.sin(px * 0.19))
        hole = p.h * 1.1
        if u < 0.61:  # abertura: teto irregular e lados quase retos
            hole = p.h * (0.34 + 0.05 * math.sin(px * 0.045 + 1) + 0.66 * max(0.0, (u - 0.44) / 0.17) ** 2.4)
        for py in range(int(top), min(p.h, int(hole))):
            band = math.sin(py * 0.13 + math.sin(px * 0.03) * 1.8)
            col = (200, 100, 62) if band > 0.4 else (178, 82, 50) if band > -0.45 else (222, 138, 88)
            if py - top < 5:
                col = (240, 176, 120)
            if hole - py < 9 and u < 0.62:
                col = (104, 44, 30) if px > p.w / 2 or py < p.h * 0.5 else (150, 66, 42)
            if px in cracks and cracks[px] < py / p.h < cracks[px] + 0.25:
                col = tuple(int(v * 0.72) for v in col)
            p.c.set(px, py, col)
    for x in (0.05, 0.1, 0.2, 0.31, 0.44, 0.58, 0.71, 0.83, 0.93):
        u = abs(x - 0.5) * 2
        p.canopy(x, 0.035 + 0.48 * max(0.0, u - 0.55) ** 1.2, 0.02, 0.025, "6a9a40", 12)
