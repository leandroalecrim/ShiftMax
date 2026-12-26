"""Elementos típicos de cada cidade para o atlas de make_scenery.py.

Como em scenery_city.py, cada objeto tem a própria escala (unidades de mundo por
pixel) e é desenhado em frações do tamanho. O jogo espelha o que fica à esquerda
da pista, por isso nada aqui tem letreiro.
"""
import math
import random

UNIT = 6.0
BIG_UNIT = 8.0
SPAN_UNIT = 10.0  # o que atravessa a pista
SIZES = {
    # Salvador.
    "acaraje_stall": (900, 820), "sound_truck": (960, 1500),
    "ribbon_span_a": (5200, 2300), "ribbon_span_b": (5200, 2300),
    # Lençóis.
    "townhouse_ochre": (1400, 1720), "townhouse_green": (1400, 1720), "river_pool": (1500, 560),
    # Ilhéus.
    "cacao_tree": (1100, 1400), "cacao_barge": (2100, 1080),
    # Porto Seguro.
    "discovery_mark": (620, 1000), "ribbon_fence": (1500, 460),
}
BIG = ("townhouse_ochre", "townhouse_green", "cacao_barge")
NO_OUTLINE = ("ribbon_span_a", "ribbon_span_b")  # o contorno taparia os vãos entre as fitas

INK = (18, 20, 26)
RIBBONS = ("e8413a", "f6d13c", "2f86d8", "f4f2ea", "37a857", "f08a2e", "e667a8", "7a4fb8", "39bfc8")


def pixel_size(kind):
    unit = SPAN_UNIT if kind.startswith("ribbon_span") else BIG_UNIT if kind in BIG else UNIT
    w, h = SIZES[kind]
    return max(3, round(w / unit)), max(3, round(h / unit))


def draw(c, kind, w, h, hexc, ramp, shade):
    """Desenha [kind] no Canvas; False se não é um elemento típico."""
    if kind not in SIZES:
        return False
    rng = random.Random(kind)  # próprio: não muda o sorteio dos outros desenhos
    if kind.startswith("ribbon_span"):
        _ribbon_span(c, w, h, rng, hexc, shade)
    elif kind.startswith("townhouse"):
        _townhouse(c, w, h, hexc, shade, *(("e0a03c", "2f5f9a") if kind.endswith("ochre") else ("7fb08a", "8a3b32")))
    else:
        {
            "acaraje_stall": _acaraje_stall, "sound_truck": _sound_truck, "river_pool": _river_pool,
            "cacao_tree": _cacao_tree, "cacao_barge": _cacao_barge, "discovery_mark": _discovery_mark,
            "ribbon_fence": _ribbon_fence,
        }[kind](c, w, h, rng, hexc, ramp, shade)
    return True


def _boxer(c, w, h):
    def box(x0, y0, x1, y1, col):
        c.rect(w * x0, h * y0, w * x1 - 1, h * y1 - 1, col)
    return box


def _ribbon(c, x, y, length, width, col, shade, sway=0.0):
    """Fitinha pendurada, com uma dobra mais escura e a ponta cortada."""
    for k in range(int(length)):
        t = k / length
        x0 = x + math.sin(t * 5.0 + x) * width * 0.35 + sway * t
        tone = shade(col, -0.22) if math.sin(t * 9.0 + x * 1.7) < -0.35 else col
        for i in range(width):
            if k > length - 3 and i == width // 2:
                continue
            c.set(x0 + i, y + k, tone)


def _acaraje_stall(c, w, h, rng, hexc, ramp, shade):
    """Baiana sentada atrás do tabuleiro, debaixo do guarda-sol."""
    box = _boxer(c, w, h)
    m = w * 0.46
    # Guarda-sol em gomos.
    c.poly([(m - w * 0.45, h * 0.24), (m, h * 0.13), (m + w * 0.45, h * 0.24)], hexc("22598f"))
    for k in range(9):
        a0, a1 = math.pi * (1 - k / 9), math.pi * (1 - (k + 1) / 9)
        c.poly([(m, 1), (m + math.cos(a0) * w * 0.45, h * 0.24 - math.sin(a0) * h * 0.1),
                (m + math.cos(a1) * w * 0.45, h * 0.24 - math.sin(a1) * h * 0.1)],
               hexc("f6d13c") if k % 2 else hexc("2f86d8") if k < 5 else hexc("2869ac"))
    for k in range(18):
        x = 0.01 + k * 0.05
        c.poly([(w * x, h * 0.235), (w * (x + 0.05), h * 0.235), (w * (x + 0.025), h * 0.29)],
               hexc("f4f2ea") if k % 2 else hexc("d8b52c"))
    box(0.45, 0.24, 0.475, 0.98, hexc("8a6a48"))
    # Baiana: saia rodada, bata de renda, colares e turbante.
    skin = ramp(hexc("7d5238"))
    bx = 0.68
    skirt = [(w * (bx - 0.1), h * 0.66), (w * (bx + 0.1), h * 0.66), (w * (bx + 0.29), h * 0.98), (w * (bx - 0.27), h * 0.98)]
    c.poly(skirt, hexc("f4f2ea"))
    for k in range(7):
        c.line(w * (bx - 0.07 + k * 0.024), h * 0.69, w * (bx - 0.22 + k * 0.075), h * 0.96, hexc("d3d6da"))
    for k in range(27):
        c.ball(w * (bx - 0.26 + k * 0.021), h * 0.965, 2, [hexc("ffffff"), hexc("f4f2ea"), hexc("e3e4e4"), hexc("d3d6da"), hexc("c2c6cc")])
    c.ball(w * bx, h * 0.6, w * 0.115, ramp(hexc("f0efe9")))
    for side in (-1, 1):
        c.ball(w * (bx + side * 0.115), h * 0.57, w * 0.055, ramp(hexc("f4f2ea")))
        c.line(w * (bx + side * 0.13), h * 0.6, w * (bx + side * 0.05), h * 0.69, skin[2], 4)
    c.ball(w * bx, h * 0.43, h * 0.062, skin)
    for k in range(9):  # colares
        a = math.pi * k / 8
        c.set(w * bx - math.cos(a) * w * 0.05, h * 0.5 + math.sin(a) * h * 0.06, hexc("e8413a"))
        c.set(w * bx - math.cos(a) * w * 0.035, h * 0.5 + math.sin(a) * h * 0.04, hexc("f6d13c"))
    turban = ramp(hexc("f7f5ee"))
    c.ball(w * bx, h * 0.375, h * 0.058, turban)
    c.ball(w * (bx + 0.035), h * 0.325, h * 0.028, turban)
    box(bx - 0.05, 0.385, bx + 0.05, 0.4, hexc("d3d6da"))
    for side in (-1, 1):  # olhos e brincos
        c.rect(w * (bx + side * 0.02), h * 0.43, w * (bx + side * 0.02) + 1, h * 0.43 + 1, INK)
        c.rect(w * (bx + side * 0.053), h * 0.455, w * (bx + side * 0.053) + 1, h * 0.455 + 2, hexc("f2c230"))
    c.rect(w * bx - 2, h * 0.463, w * bx + 2, h * 0.463, hexc("a5483f"))
    # Tabuleiro com toalha de renda, bolinhos, panelas e o tacho de dendê.
    box(0.04, 0.66, 0.56, 0.72, hexc("a8713c"))
    box(0.04, 0.66, 0.56, 0.675, hexc("cc9356"))
    box(0.05, 0.72, 0.55, 0.9, hexc("fbfaf4"))
    for k in range(13):
        c.poly([(w * (0.05 + k * 0.0385), h * 0.89), (w * (0.0885 + k * 0.0385), h * 0.89), (w * (0.069 + k * 0.0385), h * 0.93)], hexc("fbfaf4"))
        c.set(w * (0.069 + k * 0.0385), h * 0.87, hexc("b9bfc8"))
        c.set(w * (0.069 + k * 0.0385), h * 0.8, hexc("d3d6da"))
    for x in (0.07, 0.51):
        box(x, 0.9, x + 0.025, 0.99, hexc("7a5030"))
    for r in range(3):
        for k in range(5 - r):
            c.ball(w * (0.09 + k * 0.034 + r * 0.017), h * (0.645 - r * 0.03), 3.4, ramp(hexc("c46a1e")))
    for x, food in ((0.3, "f0c23a"), (0.38, "c8402c"), (0.46, "6fae3c")):
        c.ball(w * x, h * 0.63, w * 0.034, ramp(hexc("5a5f66")))
        box(x - 0.036, 0.6, x + 0.036, 0.62, hexc(food))


def _sound_truck(c, w, h, rng, hexc, ramp, shade):
    """Trio elétrico parado, visto de trás: paredão de caixas e palco em cima."""
    box = _boxer(c, w, h)
    steel, dark = ramp(hexc("b4bac2")), ramp(hexc("2c3038"))
    # Cobertura do palco e treliças.
    box(0.04, 0.03, 0.96, 0.08, hexc("f08a2e"))
    box(0.04, 0.03, 0.96, 0.042, hexc("ffc07a"))
    box(0.04, 0.08, 0.96, 0.095, hexc("a8571a"))
    for x in (0.06, 0.88):
        for x0 in (x, x + 0.045):
            box(x0, 0.09, x0 + 0.015, 0.4, steel[1])
        for k in range(6):
            y = 0.1 + k * 0.05
            c.line(w * x, h * y, w * (x + 0.055), h * (y + 0.05), steel[3])
    for k in range(6):  # refletores
        x = 0.17 + k * 0.132
        box(x - 0.022, 0.095, x + 0.022, 0.125, dark[1])
        c.ball(w * x, h * 0.13, w * 0.022, ramp(hexc(("ffe27a", "ff7ab8", "7ad8ff")[k % 3])))
    # Banda no palco.
    for x, shirt, skin in ((0.25, "e8413a", "7a4c34"), (0.5, "f6f2e6", "5e3a28"), (0.75, "37a857", "a06c48")):
        c.ball(w * x, h * 0.225, w * 0.042, ramp(hexc(skin)))
        c.ball(w * x, h * 0.208, w * 0.036, ramp(hexc("241a16")))
        box(x - 0.055, 0.252, x + 0.055, 0.36, hexc(shirt))
        box(x + 0.02, 0.252, x + 0.055, 0.36, shade(hexc(shirt), -0.2))
        for side in (-1, 1):
            c.line(w * (x + side * 0.055), h * 0.265, w * (x + side * 0.095), h * (0.3 if x != 0.5 else 0.19), hexc(skin), 4)
    c.line(w * 0.17, h * 0.33, w * 0.34, h * 0.285, hexc("f2c230"), 4)  # guitarra
    c.ball(w * 0.21, h * 0.325, w * 0.034, ramp(hexc("e8a020")))
    for x in (0.7, 0.8):  # tambores
        c.ball(w * x, h * 0.34, w * 0.045, ramp(hexc("f4f2ea")))
    # Guarda-corpo com faixas coloridas.
    box(0.02, 0.35, 0.98, 0.42, hexc("1f5fae"))
    for k in range(12):
        x = 0.02 + k * 0.08
        c.poly([(w * x, h * 0.42), (w * (x + 0.04), h * 0.35), (w * (x + 0.08), h * 0.42)], hexc(RIBBONS[(k * 2) % 9]))
    box(0.02, 0.345, 0.98, 0.353, steel[0])
    # Paredão de som.
    box(0.0, 0.42, 1.0, 0.86, dark[3])
    for r in range(3):
        for k in range(4):
            x, y = 0.02 + k * 0.242, 0.432 + r * 0.128
            box(x, y, x + 0.234, y + 0.12, dark[1])
            box(x + 0.01, y + 0.006, x + 0.224, y + 0.114, dark[2])
            if r < 2:
                c.ball(w * (x + 0.117), h * (y + 0.06), w * 0.085, ramp(hexc("565c66")))
                c.ball(w * (x + 0.117), h * (y + 0.06), w * 0.062, ramp(hexc("1c1f25")))
                c.ball(w * (x + 0.117), h * (y + 0.06), w * 0.026, ramp(hexc("7e8690")))
            else:  # cornetas
                box(x + 0.03, y + 0.02, x + 0.204, y + 0.1, dark[4])
                box(x + 0.05, y + 0.03, x + 0.184, y + 0.036, steel[2])
                box(x + 0.05, y + 0.06, x + 0.184, y + 0.066, steel[3])
                box(x + 0.05, y + 0.09, x + 0.184, y + 0.096, steel[4])
    # Para-choque, lanternas e rodas duplas.
    for x in (0.06, 0.74):
        box(x, 0.88, x + 0.2, 1.0, hexc("15161a"))
        box(x + 0.095, 0.88, x + 0.105, 1.0, hexc("3a3d44"))
        for k in range(3):
            box(x, 0.9 + k * 0.035, x + 0.2, 0.905 + k * 0.035, hexc("2a2c32"))
    box(0.0, 0.85, 1.0, 0.915, hexc("d8d4c8"))
    box(0.0, 0.905, 1.0, 0.915, hexc("8b887e"))
    for k in range(10):
        box(0.17 + k * 0.066, 0.868, 0.203 + k * 0.066, 0.895, hexc("d23a30"))
    for x in (0.02, 0.88):
        box(x, 0.862, x + 0.1, 0.9, hexc("a81f1c"))
        box(x + 0.01, 0.866, x + 0.05, 0.88, hexc("ff6a58"))


def _ribbon_span(c, w, h, rng, hexc, shade):
    """Corda de fitinhas de um lado ao outro da rua, presa em dois mastros."""
    pole, light = hexc("8a6a48"), hexc("b8936a")
    for x in (2, w - 7):
        c.rect(x, 4, x + 4, h - 1, pole)
        c.rect(x, 4, x + 1, h - 1, light)
        for k in range(9):  # mastro enfeitado
            c.rect(x, h * 0.42 + k * 12, x + 4, h * 0.42 + k * 12 + 4, hexc(RIBBONS[k % 9]))
        c.ball(x + 2.5, 4, 4, [hexc("fff2b0"), hexc("f6d13c"), hexc("f6d13c"), hexc("c89a20"), hexc("9a7414")])
    left, right = 5, w - 6

    def rope(x):
        t = (x - left) / (right - left)
        return 8 + 4 * t * (1 - t) * h * 0.075

    x = left + 6
    k = rng.randrange(9)
    while x < right - 6:
        length = h * rng.uniform(0.16, 0.27)
        _ribbon(c, x, rope(x) + 1, length, 3, hexc(RIBBONS[k % 9]), shade, rng.uniform(-3, 3))
        k += rng.choice((1, 2, 4))
        x += rng.choice((4, 5, 5, 6))
    for x in range(left, right + 1):
        c.rect(x, rope(x), x, rope(x) + 1, hexc("e9dcc0"))


def _townhouse(c, w, h, hexc, shade, wall_hex, trim_hex):
    """Sobrado do garimpo: porta e janelas em arco, sacada de ferro e telhado colonial."""
    box = _boxer(c, w, h)
    wall, trim, white = hexc(wall_hex), hexc(trim_hex), hexc("f4f0e4")
    box(0.04, 0.16, 0.96, 1.0, wall)
    box(0.82, 0.16, 0.96, 1.0, shade(wall, -0.12))
    for _ in range(26):  # reboco gasto
        k = random.Random(f"{wall_hex}{_}")
        x, y = k.uniform(0.09, 0.88), k.uniform(0.2, 0.9)
        box(x, y, x + k.uniform(0.02, 0.05), y + 0.008, shade(wall, k.choice((-0.1, 0.12))))
    # Telhado de barro com beiral.
    c.poly([(w * 0.1, 0), (w * 0.9, 0), (w, h * 0.15), (0, h * 0.15)], hexc("b4553a"))
    for k in range(26):
        x = k / 25
        c.line(w * (0.1 + x * 0.8), 0, w * x, h * 0.148, hexc("8c3d2a") if k % 2 else hexc("cf7450"))
    box(0.0, 0.14, 1.0, 0.16, hexc("8c3d2a"))
    box(0.03, 0.16, 0.97, 0.185, white)
    box(0.03, 0.178, 0.97, 0.187, shade(white, -0.25))
    # Cunhais, friso entre os andares e barrado.
    for x in (0.04, 0.91):
        box(x, 0.185, x + 0.05, 1.0, white)
        box(x + 0.04, 0.185, x + 0.05, 1.0, shade(white, -0.2))
    box(0.04, 0.565, 0.96, 0.59, white)
    box(0.04, 0.94, 0.96, 1.0, shade(trim, -0.15))

    def opening(cx, top, bottom, half, door):
        def arch(grow, col):
            r = w * (half + grow)
            y = h * top + w * half * 0.55
            for px in range(int(w * cx - r), int(w * cx + r)):
                u = (px + 0.5 - w * cx) / r
                c.rect(px, y - r * 0.55 * math.sqrt(max(0.0, 1 - u * u)), px, h * bottom - 1, col)
        arch(0.022, white)
        arch(0.0, trim)
        y0 = h * top + w * half * 0.55
        for side in (-1, 1):
            x0 = w * cx + (side * w * half * 0.5) - w * half * 0.36
            x1 = x0 + w * half * 0.72
            if door:
                c.rect(x0, y0 + 4, x1, h * bottom - 5, shade(trim, -0.22))
                c.rect(x0 + 2, y0 + 6, x1 - 2, h * bottom - 24, shade(trim, 0.12))
            else:
                c.rect(x0, y0 + 2, x1, h * bottom - 4, hexc("2f4654"))
                c.line(x0 + 1, h * bottom - 8, x1 - 1, y0 + 6, hexc("8fb3c4"), 2)
                c.rect(x0, (y0 + h * bottom) / 2, x1, (y0 + h * bottom) / 2 + 1, trim)
        c.rect(w * cx - 1, y0, w * cx, h * bottom - 1, shade(trim, -0.35))

    for cx in (0.24, 0.5, 0.76):
        opening(cx, 0.25, 0.54, 0.075, False)
        opening(cx, 0.65, 1.0 if cx == 0.5 else 0.88, 0.08, cx == 0.5)
    # Sacada corrida, de ferro.
    box(0.12, 0.535, 0.88, 0.56, hexc("d8d2c2"))
    box(0.12, 0.552, 0.88, 0.56, hexc("8f8a7c"))
    box(0.12, 0.455, 0.88, 0.463, INK)
    for k in range(39):
        box(0.12 + k * 0.0197, 0.46, 0.126 + k * 0.0197, 0.535, INK)
    # Vasos na sacada e lampião.
    for x in (0.37, 0.63):
        c.ball(w * x, h * 0.45, w * 0.035, [hexc(v) for v in ("ff9ac8", "e667a8", "3f8f45", "2f7038", "245a2c")])
    box(0.135, 0.68, 0.15, 0.7, INK)
    box(0.115, 0.7, 0.165, 0.75, INK)
    box(0.125, 0.707, 0.155, 0.742, hexc("ffe9a0"))


def _river_pool(c, w, h, rng, hexc, ramp, shade):
    """Caldeirão de rio: poço cor de chá entre lajes de pedra rosada, com queda-d'água."""
    stone = ramp(hexc("b87a66"))
    deep, mid, glint = hexc("4a2414"), hexc("7a3f1c"), hexc("c07c3a")

    def slab(x0, y0, x1, y1, bulge):
        """Laje arredondada com o topo claro e estratos."""
        for x in range(int(w * x0), int(w * x1)):
            u = (x / w - x0) / (x1 - x0) * 2 - 1
            top = h * y0 + h * bulge * abs(u) ** 2.6 + math.sin(x * 0.21) * 1.2
            for y in range(int(top), int(h * y1)):
                t = (y - top) / max(1.0, h * y1 - top)
                tone = 0 if t < 0.12 else 1 if t < 0.34 else 2 if t < 0.62 else 3
                if int(y + math.sin(x * 0.13) * 2) % 9 == 0 and t > 0.2:
                    tone = min(4, tone + 1)
                c.set(x, y, stone[tone])

    slab(0.0, 0.2, 0.42, 1.0, 0.35)
    slab(0.56, 0.12, 1.0, 1.0, 0.4)
    slab(0.3, 0.02, 0.72, 0.62, 0.22)
    # Queda-d'água na fenda.
    for x in range(int(w * 0.44), int(w * 0.55)):
        for y in range(int(h * 0.12), int(h * 0.58)):
            c.set(x, y, hexc(("f6fbfb", "d2e6ea", "e8f4f4", "b4d2da")[(x * 7 + (y // 5) * (x % 3)) % 4]))
    # O poço.
    cx, cy, rx, ry = w * 0.5, h * 0.7, w * 0.36, h * 0.19
    for y in range(int(cy - ry - 4), int(cy + ry + 5)):
        for x in range(int(cx - rx - 6), int(cx + rx + 7)):
            d = ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 + 0.06 * math.sin(x * 0.17)
            if d < 1.0:
                c.set(x, y, deep if d < 0.5 else mid if d < 0.86 else glint)
            elif d < 1.14 and y < cy:
                c.set(x, y, stone[4])
    for k in range(16):
        x, y = cx + rng.uniform(-0.7, 0.6) * rx, cy + rng.uniform(-0.6, 0.6) * ry
        c.rect(x, y, x + rng.randint(4, 11), y, glint)
    for k in range(24):
        c.ball(cx + rng.uniform(-0.2, 0.22) * rx, h * 0.56 + rng.uniform(-3, 5), 2.4, [hexc("ffffff")] * 3 + [hexc("d2e6ea")] * 2)
    slab(0.2, 0.92, 0.8, 1.0, 0.05)
    slab(0.06, 0.78, 0.36, 1.0, 0.16)
    slab(0.62, 0.82, 0.9, 1.0, 0.14)
    leaves = ramp(hexc("5f9a3c"))
    for x, y, r in ((0.05, 0.36, 0.035), (0.09, 0.32, 0.03), (0.9, 0.26, 0.04), (0.95, 0.32, 0.032), (0.33, 0.1, 0.028)):
        c.ball(w * x, h * y, w * r, leaves, rng, 0.2)


def _cacao_tree(c, w, h, rng, hexc, ramp, shade):
    """Cacaueiro: copa baixa de folhas compridas e frutos presos no tronco."""
    bark = ramp(hexc("6f5138"))
    trunks = [((0.5, 1.0), (0.47, 0.66), (0.3, 0.36)), ((0.52, 1.0), (0.54, 0.62), (0.72, 0.34)), ((0.51, 0.8), (0.52, 0.5), (0.5, 0.3))]
    leaf_tones = [hexc(v) for v in ("2a6a30", "347c38", "43924a", "225628", "5cab52", "9a5a34")]

    def leaf(x, y, size, col):
        a = rng.uniform(0.5, 2.6)
        dx, dy = math.cos(a) * size, math.sin(a) * size
        c.poly([(x, y), (x + dx * 0.5 - dy * 0.26, y + dy * 0.5 + dx * 0.26), (x + dx, y + dy), (x + dx * 0.5 + dy * 0.26, y + dy * 0.5 - dx * 0.26)], col)
        c.line(x, y, x + dx * 0.9, y + dy * 0.9, shade(col, 0.22))

    blobs = ((0.5, 0.2, 0.3), (0.24, 0.3, 0.2), (0.77, 0.29, 0.2), (0.38, 0.34, 0.2), (0.62, 0.35, 0.2))
    for bx, by, r in blobs:
        c.ball(w * bx, h * by, w * r, [hexc(v) for v in ("347c38", "2a6a30", "225628", "1b4722", "163a1c")], rng, 0.2)
    for pts in trunks:
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            c.line(w * x0, h * y0, w * x1, h * y1, bark[3], 9)
            c.line(w * x0 - 2, h * y0, w * x1 - 2, h * y1, bark[1], 4)
    for k in range(250):
        bx, by, r = blobs[k % 5]
        a, d = rng.uniform(0, math.tau), math.sqrt(rng.random()) * r
        y = h * by + math.sin(a) * d * w * 0.95
        tone = leaf_tones[4 if rng.random() < 0.25 and y < h * 0.25 else 5 if rng.random() < 0.04 else rng.randrange(4)]
        leaf(w * bx + math.cos(a) * d * w, y, rng.uniform(13, 21), tone)
    for x, y, tint in ((0.42, 0.6, "f2b524"), (0.56, 0.63, "e8902a"), (0.47, 0.71, "f6cf3c"), (0.6, 0.53, "f2b524"),
                       (0.35, 0.51, "d8602c"), (0.55, 0.78, "f2b524"), (0.44, 0.83, "e8902a"), (0.68, 0.47, "f6cf3c")):
        pod = ramp(hexc(tint))
        for k in range(17):  # fruto em gomos, pontudo embaixo
            t = k / 16
            half = 5.6 * math.sin(math.pi * min(1.0, 0.14 + t * 0.86)) ** 0.7
            for i in range(int(-half), int(half) + 1):
                c.set(w * x + i, h * y + k, pod[4] if i in (-2, 2) else pod[0] if -5 < i < -2 else pod[2] if i < 3 else pod[3])
        c.rect(w * x - 1, h * y - 3, w * x, h * y, bark[4])
    for k in range(12):  # folhas secas no chão
        leaf(w * rng.uniform(0.3, 0.7), h * rng.uniform(0.965, 0.98), 8, hexc("9a6a3c"))


def _cacao_barge(c, w, h, rng, hexc, ramp, shade):
    """Barcaça: tablado de secar cacau ao sol, com o telhado corrediço aberto."""
    box = _boxer(c, w, h)
    wood = ramp(hexc("9a7048"))
    # Telhado de duas águas, corrido para o lado.
    c.poly([(w * 0.5, h * 0.3), (w * 0.72, h * 0.02), (w * 0.94, h * 0.02), (w, h * 0.3)], hexc("b4553a"))
    for k in range(22):
        t = k / 21
        c.line(w * (0.72 + t * 0.22), h * 0.02, w * (0.5 + t * 0.5), h * 0.3, hexc("8c3d2a") if k % 2 else hexc("cf7450"))
    for k in range(1, 5):
        t = k / 5
        c.line(w * (0.72 - 0.22 * t), h * (0.02 + 0.28 * t), w * (0.94 + 0.06 * t), h * (0.02 + 0.28 * t), hexc("8c3d2a"))
    box(0.71, 0.0, 0.95, 0.03, hexc("8c3d2a"))
    box(0.5, 0.29, 1.0, 0.32, hexc("7a5030"))
    for x in (0.52, 0.75, 0.965):
        box(x, 0.32, x + 0.015, 0.56, wood[3])
    box(0.535, 0.32, 0.965, 0.52, hexc("4a3626"))
    # Amêndoas espalhadas no tablado.
    c.poly([(w * 0.06, h * 0.46), (w * 0.94, h * 0.46), (w, h * 0.6), (0, h * 0.6)], hexc("7a3f24"))
    for k in range(900):
        x, t = rng.random(), rng.random()
        edge = 0.06 * (1 - t)
        if x < edge or x > 1 - edge:
            continue
        px, py = w * x, h * (0.465 + t * 0.13)
        c.rect(px, py, px + 1, py, hexc(rng.choice(("a85c32", "8c4a28", "5f2f1a", "c07a48"))))
    # Trabalhador com o rodo.
    x = 0.27
    box(x - 0.022, 0.4, x - 0.003, 0.55, hexc("3c4a66"))
    box(x + 0.003, 0.4, x + 0.022, 0.55, hexc("33405a"))
    box(x - 0.026, 0.26, x + 0.026, 0.42, hexc("f0e4c4"))
    box(x + 0.01, 0.26, x + 0.026, 0.42, hexc("cfc2a0"))
    c.ball(w * x, h * 0.215, w * 0.02, ramp(hexc("6e4530")))
    box(x - 0.04, 0.185, x + 0.04, 0.2, hexc("e0b860"))
    box(x - 0.02, 0.145, x + 0.02, 0.19, hexc("e0b860"))
    c.line(w * (x + 0.02), h * 0.3, w * (x + 0.05), h * 0.37, hexc("6e4530"), 3)
    c.line(w * (x + 0.035), h * 0.28, w * (x + 0.12), h * 0.53, wood[1], 2)
    box(x + 0.09, 0.525, x + 0.15, 0.55, wood[2])
    # Beirada, trilho, tábuas e pilotis.
    box(0.0, 0.59, 1.0, 0.7, wood[2])
    box(0.0, 0.59, 1.0, 0.605, wood[0])
    box(0.0, 0.645, 1.0, 0.652, wood[4])
    box(0.0, 0.69, 1.0, 0.715, wood[4])
    for k in range(9):
        box(0.05 + k * 0.112, 0.605, 0.053 + k * 0.112, 0.69, wood[4])
    box(0.02, 0.715, 0.98, 0.9, hexc("3a2c22"))
    for k in range(6):
        x = 0.02 + k * 0.183
        box(x, 0.71, x + 0.04, 1.0, hexc("c4bcae"))
        box(x + 0.028, 0.71, x + 0.04, 1.0, hexc("8f887c"))
    # Sacos de cacau.
    for x, y in ((0.62, 0.49), (0.68, 0.49), (0.65, 0.43)):
        c.ball(w * x, h * y, w * 0.032, ramp(hexc("c8a46c")))


def _discovery_mark(c, w, h, rng, hexc, ramp, shade):
    """Marco de pedra com a cruz, protegido por vidro, sobre degraus."""
    box = _boxer(c, w, h)
    stone = ramp(hexc("cfc6ae"))
    for k, (x, y) in enumerate(((0.0, 0.93), (0.08, 0.86), (0.16, 0.79))):
        box(x, y, 1 - x, y + 0.075, stone[2])
        box(x, y, 1 - x, y + 0.014, stone[0])
        box(1 - x - 0.09, y + 0.014, 1 - x, y + 0.075, stone[3])
    # Vidro da redoma, com o céu refletido.
    box(0.2, 0.1, 0.8, 0.79, hexc("9cc4cc"))
    box(0.2, 0.1, 0.36, 0.79, hexc("b8d8dc"))
    box(0.7, 0.1, 0.8, 0.79, hexc("84adb8"))
    # Coluna gasta com a cruz em relevo.
    box(0.37, 0.24, 0.63, 0.79, stone[2])
    box(0.37, 0.24, 0.43, 0.79, stone[1])
    box(0.57, 0.24, 0.63, 0.79, stone[3])
    box(0.34, 0.18, 0.66, 0.25, stone[1])
    box(0.34, 0.235, 0.66, 0.25, stone[4])
    box(0.33, 0.73, 0.67, 0.79, stone[1])
    for k in range(40):
        x, y = rng.uniform(0.38, 0.6), rng.uniform(0.27, 0.72)
        box(x, y, x + 0.025, y + 0.008, stone[rng.choice((1, 3))])
    cx, cy, r = w * 0.5, h * 0.36, w * 0.115
    red = hexc("a8443a")
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):  # braços que abrem nas pontas
        c.poly([(cx - dy * r * 0.18, cy - dx * r * 0.18), (cx + dx * r - dy * r * 0.62, cy + dy * r - dx * r * 0.62),
                (cx + dx * r + dy * r * 0.62, cy + dy * r + dx * r * 0.62), (cx + dy * r * 0.18, cy + dx * r * 0.18)], red)
    c.poly([(w * 0.42, h * 0.5), (w * 0.58, h * 0.5), (w * 0.58, h * 0.6), (w * 0.5, h * 0.66), (w * 0.42, h * 0.6)], stone[4])
    c.poly([(w * 0.445, h * 0.515), (w * 0.555, h * 0.515), (w * 0.555, h * 0.595), (w * 0.5, h * 0.64), (w * 0.445, h * 0.595)], stone[1])
    # Reflexos e caixilho.
    for x0, x1 in ((0.23, 0.33), (0.27, 0.35)):
        c.line(w * x0, h * 0.45, w * x1, h * 0.2, hexc("eefafa"), 2)
    frame = hexc("4a5660")
    for x in (0.2, 0.775):
        box(x, 0.1, x + 0.025, 0.79, frame)
    c.poly([(w * 0.17, h * 0.1), (w * 0.5, 1), (w * 0.83, h * 0.1)], hexc("a9cad2"))
    c.poly([(w * 0.5, 1), (w * 0.83, h * 0.1), (w * 0.5, h * 0.1)], hexc("84adb8"))
    box(0.17, 0.092, 0.83, 0.115, frame)


def _ribbon_fence(c, w, h, rng, hexc, ramp, shade):
    """Gradil coberto de fitinhas amarradas."""
    box = _boxer(c, w, h)
    iron = ramp(hexc("3f5a4a"))
    for y in (0.16, 0.5, 0.86):
        box(0.0, y, 1.0, y + 0.045, iron[2])
        box(0.0, y, 1.0, y + 0.015, iron[0])
    for k in range(26):
        x = 0.02 + k * 0.038
        box(x, 0.08, x + 0.008, 0.95, iron[2])
        c.poly([(w * (x - 0.004), h * 0.09), (w * (x + 0.012), h * 0.09), (w * (x + 0.004), 0)], iron[1])
    for x in (0.0, 0.485, 0.97):
        box(x, 0.05, x + 0.03, 1.0, iron[1])
        box(x + 0.02, 0.05, x + 0.03, 1.0, iron[4])
    k = 0
    for y in (0.52, 0.18):
        x = 0.01
        while x < 0.985:
            _ribbon(c, w * x, h * y, h * rng.uniform(0.22, 0.42), 3, hexc(RIBBONS[k % 9]), shade, rng.uniform(-5, 5))
            k += rng.choice((1, 2, 4))
            x += rng.uniform(0.011, 0.02)
