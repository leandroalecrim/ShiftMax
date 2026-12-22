#!/usr/bin/env python3
"""Gera a arte da viagem entre países (TravelCutscene).

- travel_sea.png (512x96): o oceano do globo, que fica parado.
- travel_land.png: nuvens e continentes "desenrolados". Cada coluna guarda o
  que há da borda do globo para dentro; o jogo desenha as colunas seguindo a
  curva e desloca a faixa para o planeta girar. Sem deslocamento, o resultado
  é o mesmo globo de globe.png.
- travel_plane.png (168x64): avião de carga visto de lado, voando para a
  direita. As hélices são desenhadas pelo jogo.
- travel_stamp.png (84x40): carimbo do correio, para o cartão-postal.
- postcards.png + data/postcards.json: céu e chão do cartão de cada região; o
  marco do país (landmarks.png) vai por cima.

Uso: python3 tools/art/make_travel.py
"""
import json
import math
import random
from collections import Counter

from PIL import Image, ImageDraw

import make_globe as globe

ROOT = globe.ROOT
UI = ROOT / "assets/ui"
STRIP_W = 1400
SEA_W, SEA_H = globe.W, globe.H
INK = (4, 5, 7, 255)
BAYER4 = globe.BAYER4


# --- Globo --------------------------------------------------------------------

def _mix(a, b, t):
    return a + (b - a) * t


def _unroll(u):
    """0 até o fim do globo original, 1 depois dele (transição suave)."""
    t = min(1.0, max(0.0, (u - 512) / 120.0))
    return t * t * (3 - 2 * t)


def _top(u):
    """Primeira linha do globo na coluna u; plana depois da parte original."""
    dx = min(abs(u + 0.5 - globe.CX), globe.R - 1)
    return _mix(globe.CY - math.sqrt(globe.R**2 - dx * dx), 6.0, _unroll(u))


def _depth(u, d):
    if u >= 632:
        return float(d)
    dx = abs(u + 0.5 - globe.CX)
    edge = math.ceil(globe.CY - math.sqrt(globe.R**2 - dx * dx) - 0.5)
    return _mix(globe.depth(u, edge + d), d, _unroll(u))


SWIRLS = globe.SWIRLS + [
    (590, 34, 32, -2.5), (760, 30, 34, 2.6), (905, 52, 30, -2.4), (1040, 26, 32, 2.7),
    (1190, 44, 34, -2.6), (1330, 28, 30, 2.4),
]
# Continentes: centro (coluna, profundidade) e meio tamanho.
LANDS = [(690, 58, 76, 36), (985, 62, 96, 34), (1275, 56, 84, 38)]


def _clouds(u, y, dep):
    x, wy = u, y
    for sx, sy, r, turn in SWIRLS:
        dx, dy = x - sx, wy - sy
        dist = math.hypot(dx, dy)
        if dist < r * 1.6:
            a = turn * math.exp(-((dist / r) ** 2))
            ca, sa = math.cos(a), math.sin(a)
            x, wy = sx + dx * ca - dy * sa, sy + dx * sa + dy * ca
    n = globe.fbm(x / 26.0, wy / 13.0, globe.SEED)
    rim = max(0.0, 1.0 - dep / 26.0) * 0.42
    side = min(1.0, abs(u + 0.5 - globe.CX) / globe.CX) ** 2 * 0.22
    side = _mix(side, 0.05, _unroll(u))
    swirl = max(math.exp(-((math.hypot(u - sx, y - sy) / r) ** 2)) for sx, sy, r, _ in SWIRLS)
    return n + rim + side + swirl * 0.18


def _is_land(u, y, dep):
    if u < 512:
        return globe.is_land(u, y)
    if dep < 4:
        return False
    blob = max(1.0 - math.hypot((u - cx) / w, (y - cy) / h) for cx, cy, w, h in LANDS)
    return blob + (globe.fbm(u / 18.0, y / 18.0, globe.SEED + 100) - 0.5) * 0.9 > 0.12


def make_globe_layers():
    sea = Image.new("RGBA", (SEA_W, SEA_H), (0, 0, 0, 0))
    px = sea.load()
    for y in range(SEA_H):
        for x in range(SEA_W):
            d = globe.depth(x, y)
            if d >= 0:
                px[x, y] = INK if d < 1.5 else globe.ocean_color(x, y) + (255,)
    sea.save(UI / "travel_sea.png")

    tops = [math.ceil(_top(u) - 0.5) for u in range(STRIP_W)]
    deps = [[_depth(u, d) for u in range(STRIP_W)] for d in range(SEA_H)]
    dens = [[_clouds(u, tops[u] + d, deps[d][u]) for u in range(STRIP_W)] for d in range(SEA_H)]

    def cloud(u, y):
        """Nuvem na coluna u, linha y da imagem (as colunas têm topos próprios)."""
        if not 0 <= u < STRIP_W:
            return False
        d = y - tops[u]
        return 0 <= d < SEA_H and dens[d][u] > 0.66

    strip = Image.new("RGBA", (STRIP_W, SEA_H), (0, 0, 0, 0))
    px = strip.load()
    for u in range(STRIP_W):
        for d in range(SEA_H):
            y = tops[u] + d
            if d == 0:
                continue  # o contorno do globo é o de travel_sea.png, que não gira
            if deps[d][u] < 1.5:
                px[u, d] = globe.CLOUD[0] + (255,)
            elif cloud(u, y):
                if not (cloud(u, y + 1) and cloud(u, y + 2)):
                    c = globe.CLOUD[2]
                elif not (cloud(u, y - 1) and cloud(u, y - 2)) or dens[d][u] > 0.8:
                    c = globe.CLOUD[0]
                else:
                    c = globe.CLOUD[1]
                px[u, d] = c + (255,)
            elif any(cloud(u + i, y + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                px[u, d] = INK
            elif _is_land(u, y, deps[d][u]):
                px[u, d] = globe.land_color(u, y) + (255,)
    strip.save(UI / "travel_land.png")


# --- Avião --------------------------------------------------------------------

PLANE = (168, 64)
S = 4  # desenha em 4x e reduz pela cor mais comum de cada bloco


def _reduce(big, size):
    out = Image.new("RGBA", size, (0, 0, 0, 0))
    src, dst = big.load(), out.load()
    for y in range(size[1]):
        for x in range(size[0]):
            block = Counter(src[x * S + i, y * S + j] for i in range(S) for j in range(S))
            c = block.most_common(1)[0][0]
            if c[3]:
                dst[x, y] = c
    return out


def _outline(img):
    out = img.copy()
    src, dst = img.load(), out.load()
    w, h = img.size
    for y in range(h):
        for x in range(w):
            if src[x, y][3]:
                continue
            for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + i < w and 0 <= y + j < h and src[x + i, y + j][3]:
                    dst[x, y] = INK
                    break
    return out


def make_plane():
    # Fuselagem, asa e motores em camadas: cada uma ganha o próprio contorno.
    layers = []
    draw = None

    def layer():
        nonlocal draw
        layers.append(Image.new("RGBA", (PLANE[0] * S, PLANE[1] * S), (0, 0, 0, 0)))
        draw = ImageDraw.Draw(layers[-1])

    def poly(points, color):
        draw.polygon([(round(x * S), round(y * S)) for x, y in points], fill=color + (255,))

    def oval(x0, y0, x1, y1, color):
        draw.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=color + (255,))

    white, light, mid, dark = (244, 248, 252), (206, 218, 230), (142, 158, 178), (84, 98, 120)
    deep, orange, ember = (48, 58, 78), (255, 90, 36), (168, 48, 15)
    glass, shine = (34, 60, 104), (134, 196, 240)

    layer()
    # Asa e estabilizador do outro lado, no escuro.
    poly([(84, 21), (100, 21), (108, 9), (100, 9)], dark)
    poly([(10, 9), (22, 9), (26, 4), (19, 4)], dark)
    # Fuselagem: topo reto, barriga que sobe para a cauda (rampa de carga).
    top = [(6, 21), (20, 19), (60, 18), (132, 18)]
    nose = [(142, 20), (151, 25), (157, 31), (158, 34), (155, 38), (146, 41)]
    belly = [(130, 43), (58, 43), (40, 38), (6, 24)]
    poly(top + nose + belly, white)
    poly([(6, 23), (156, 33), (158, 34), (155, 38), (146, 41)] + belly, light)
    poly([(28, 32), (152, 37), (155, 38), (146, 41)] + belly[:3], mid)
    poly([(48, 40), (140, 41), (146, 41), (130, 43), (58, 43)], dark)
    # Faixa da equipe, da cauda ao bico.
    poly([(10, 24), (50, 30), (157, 31), (158, 34), (50, 34), (16, 26)], orange)
    poly([(24, 29), (50, 33), (158, 33), (157, 35), (50, 35)], ember)
    # Porta de carga e linhas dos painéis.
    draw.line([(41 * S, 36 * S), (58 * S, 42 * S)], fill=deep + (255,), width=S)
    poly([(116, 24), (122, 24), (122, 37), (116, 37)], light)
    poly([(117, 25), (121, 25), (121, 30), (117, 30)], white)
    # Cabine.
    poly([(139, 21), (143, 21), (150, 26), (149, 28), (139, 27)], glass)
    poly([(140, 22), (142, 22), (146, 26), (143, 26)], shine)
    # Cauda: deriva alta com a ponta laranja e o estabilizador em T.
    poly([(12, 21), (36, 20), (24, 4), (10, 4)], white)
    poly([(12, 21), (20, 20), (15, 4), (10, 4)], light)
    poly([(11, 13), (30.5, 13), (24, 4), (10, 4)], orange)
    poly([(11.5, 13), (17.5, 13), (15, 4), (10, 4)], ember)
    poly([(4, 8), (24, 5), (26, 7), (12, 12), (2, 12)], light)
    poly([(2, 10.5), (24, 7), (26, 7), (12, 12), (2, 12)], mid)
    # Trem de pouso recolhido.
    oval(66, 38, 98, 48, mid)
    poly([(67, 43), (97, 43), (94, 47), (70, 47)], dark)
    layer()
    # Asa de cá: sai do alto da fuselagem e vem na direção da câmera.
    poly([(66, 17), (104, 17), (106, 20), (72, 54), (58, 54)], light)
    poly([(66, 17), (74, 17), (63, 54), (58, 54)], mid)
    poly([(100, 17), (104, 17), (106, 20), (72, 54), (69, 54)], white)
    poly([(60.4, 47), (78, 47), (72, 54), (58, 54)], orange)
    poly([(60.4, 47), (65, 47), (63, 54), (58, 54)], ember)
    # Motores à frente da asa.
    for x, y in ((98, 27), (84, 40)):
        layer()
        poly([(x - 14, y - 2), (x + 8, y - 4), (x + 14, y - 2), (x + 14, y + 4),
              (x + 6, y + 6), (x - 8, y + 4)], mid)
        poly([(x - 10, y - 2), (x + 8, y - 4), (x + 14, y - 2), (x + 14, y), (x - 12, y)], white)
        poly([(x - 10, y + 3), (x + 14, y + 2), (x + 14, y + 4), (x + 6, y + 6)], dark)
        poly([(x + 14, y - 2), (x + 18, y), (x + 18, y + 2), (x + 14, y + 4)], orange)
    parts = [_reduce(big, PLANE) for big in layers]
    # Janelas de 2 px, desenhadas já no tamanho final.
    px = parts[0].load()
    for x in range(46, 64, 6):
        for i in range(2):
            px[x + i, 25] = glass + (255,)
            px[x + i, 26] = glass + (255,)
    plane = Image.new("RGBA", PLANE, (0, 0, 0, 0))
    for part in parts:
        plane.alpha_composite(_outline(part))
    plane.save(UI / "travel_plane.png")


# --- Carimbo ------------------------------------------------------------------

def make_stamp():
    img = Image.new("RGBA", (84, 40), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    ink = (34, 40, 96, 255)
    draw.ellipse((0, 0, 39, 39), outline=ink, width=2)
    draw.ellipse((5, 5, 34, 34), outline=ink)
    for k in range(5):
        for x in range(41, 84):
            y = 8 + k * 6 + round(1.6 * math.sin((x - 41) / 14 * math.tau))
            img.putpixel((x, y), ink)
            img.putpixel((x, y + 1), ink)
    # Falhas de tinta.
    rng = random.Random(5)
    px = img.load()
    for _ in range(150):
        px[rng.randrange(84), rng.randrange(40)] = (0, 0, 0, 0)
    img.save(UI / "travel_stamp.png")


# --- Fundos dos cartões ---------------------------------------------------------

CARD = (256, 112)
GROUND_Y = 90  # horizonte; o marco apoia as bases um pouco abaixo
# região: (céu alto, céu baixo, sol, montanhas ao fundo, chão)
# sol: (x, y, raio, cor) ou None; chão: grass, sand, sea, snow ou plaza.
DAY = ((58, 128, 214), (176, 222, 248))
SCENES = {
    "usa": ((52, 78, 170), (255, 186, 120), (204, 62, 13, (255, 236, 170)), (120, 92, 140), "sea"),
    "canada": (*DAY, None, (110, 146, 186), "grass"),
    "south_america": ((30, 120, 210), (150, 226, 240), (44, 26, 12, (255, 246, 190)), (52, 128, 104), "sea"),
    "britain": ((104, 126, 168), (214, 220, 228), None, (136, 150, 166), "grass"),
    "ireland": ((92, 150, 206), (214, 236, 236), None, (86, 146, 104), "grass"),
    "france": ((92, 96, 190), (255, 196, 190), (52, 60, 11, (255, 240, 200)), (140, 124, 170), "grass"),
    "spain": ((40, 122, 210), (250, 224, 170), (206, 28, 13, (255, 240, 160)), (184, 132, 92), "sand"),
    "italy": ((70, 132, 206), (252, 214, 168), (208, 44, 12, (255, 236, 170)), (128, 142, 120), "plaza"),
    "switzerland": (*DAY, (46, 26, 11, (255, 250, 214)), (150, 180, 214), "grass"),
    "germany": ((74, 124, 196), (216, 226, 220), None, (92, 124, 120), "grass"),
    "scandinavia": ((14, 20, 62), (52, 92, 130), None, (44, 62, 100), "snow"),
    "greece": ((26, 104, 206), (170, 224, 248), (210, 26, 12, (255, 250, 204)), (120, 150, 180), "sea"),
    "egypt": ((224, 128, 62), (255, 222, 140), (196, 50, 16, (255, 246, 190)), (206, 142, 82), "sand"),
    "india": ((120, 110, 190), (255, 204, 170), (206, 56, 14, (255, 226, 170)), (170, 130, 160), "plaza"),
    "japan": ((104, 138, 206), (255, 210, 216), (204, 40, 16, (238, 74, 66)), (134, 142, 184), "sea"),
    "australasia": ((34, 116, 204), (164, 224, 242), (44, 30, 12, (255, 246, 190)), (80, 126, 150), "sea"),
}
GROUND = {
    "grass": [(112, 178, 72), (84, 150, 58), (62, 122, 48), (46, 98, 42)],
    "sand": [(238, 202, 128), (222, 180, 104), (200, 154, 82), (174, 128, 66)],
    "sea": [(120, 196, 230), (66, 150, 210), (40, 114, 184), (28, 84, 152)],
    "snow": [(196, 214, 240), (166, 190, 226), (134, 162, 208), (106, 134, 186)],
    "plaza": [(226, 208, 180), (208, 188, 158), (186, 164, 136), (160, 138, 114)],
}


def _lerp(a, b, t):
    return tuple(round(_mix(p, q, t)) for p, q in zip(a, b))


def _scene(name, index):
    high, low, sun, hills, ground = SCENES[name]
    img = Image.new("RGB", CARD)
    px = img.load()
    bands = [_lerp(high, low, k / 9) for k in range(10)]
    for y in range(GROUND_Y):
        for x in range(CARD[0]):
            # Pontilhado entre as faixas do céu, como nas paletas de 16 bits.
            v = y / (GROUND_Y - 1) * 9
            k = int(v)
            up = v - k > (BAYER4[y % 4][x % 4] + 0.5) / 16
            px[x, y] = bands[min(9, k + up)]
    draw = ImageDraw.Draw(img)
    rng = random.Random(100 + index)
    if name == "scandinavia":
        for _ in range(60):
            draw.point((rng.randrange(256), rng.randrange(60)), (220, 230, 255))
        # Aurora boreal: cortinas verticais que ondulam.
        for x in range(256):
            for wave, color in ((0, (84, 232, 160)), (1, (120, 150, 240))):
                base = 40 + wave * 9 + 10 * math.sin(x / 31 + wave * 2) + 4 * math.sin(x / 9)
                size = 20 + 8 * math.sin(x / 5 + wave)
                for y in range(int(base - size), int(base)):
                    if 0 <= y < GROUND_Y:
                        force = (y - base + size) / size
                        if force * 0.8 > (BAYER4[y % 4][x % 4] + 0.5) / 16:
                            px[x, y] = _lerp(px[x, y], color, 0.6)
    if sun:
        sx, sy, r, color = sun
        halo = _lerp(color, low, 0.55)
        for y in range(max(0, sy - r - 6), min(GROUND_Y, sy + r + 7)):
            for x in range(max(0, sx - r - 6), min(256, sx + r + 7)):
                d = math.hypot(x - sx, y - sy)
                if d <= r:
                    px[x, y] = color
                elif d < r + 6 and (r + 6 - d) / 6 > (BAYER4[y % 4][x % 4] + 0.5) / 16:
                    px[x, y] = halo
    if name != "scandinavia":
        for _ in range(4):
            cx, cy = rng.randrange(256), rng.randrange(12, 46)
            cloud = _lerp((255, 255, 255), low, 0.15)
            for _ in range(6):
                w, dx = rng.randrange(6, 14), rng.randrange(-20, 20)
                draw.ellipse((cx + dx - w, cy - w // 3 - 1, cx + dx + w, cy + w // 3), fill=cloud)
            draw.line((cx - 24, cy + 4, cx + 24, cy + 4), fill=_lerp(cloud, high, 0.25))
    # Duas linhas de montanhas, a de trás mais clara.
    for layer in range(2):
        tone = _lerp(hills, low, 0.45 - 0.35 * layer)
        for x in range(256):
            n = globe.fbm(x / (34.0 - layer * 10), layer * 9.0, 300 + index)
            h = int((n - 0.25) * (54 - layer * 26))
            for y in range(max(0, GROUND_Y - h), GROUND_Y):
                lit = y - (GROUND_Y - h) < 2
                px[x, y] = _lerp(tone, (255, 255, 255), 0.25) if lit else tone
    tones = GROUND[ground]
    for y in range(GROUND_Y, CARD[1]):
        v = (y - GROUND_Y) / (CARD[1] - GROUND_Y) * 3.4
        for x in range(256):
            k = min(3, int(v))
            if v - k > (BAYER4[y % 4][x % 4] + 0.5) / 16:
                k = min(3, k + 1)
            px[x, y] = tones[k]
    for _ in range(46):
        x, y = rng.randrange(256), rng.randrange(GROUND_Y + 2, CARD[1])
        size = 2 + (y - GROUND_Y) // 4
        if ground in ("sea", "snow"):
            draw.line((x, y, x + size * 2, y), fill=_lerp(tones[0], (255, 255, 255), 0.5))
        elif ground == "grass":
            draw.line((x, y, x, y - size // 2), fill=tones[3])
            draw.line((x + 2, y, x + 2, y - size // 2), fill=tones[0])
        else:
            draw.line((x, y, x + size, y), fill=tones[3])
    return img


def make_postcards():
    columns = 4
    rows = math.ceil(len(SCENES) / columns)
    atlas = Image.new("RGB", (CARD[0] * columns, CARD[1] * rows))
    regions = {}
    for i, name in enumerate(SCENES):
        at = (i % columns * CARD[0], i // columns * CARD[1])
        atlas.paste(_scene(name, i), at)
        regions[name] = [*at, *CARD]
    atlas.save(UI / "postcards.png")
    text = "{\n" + ",\n".join(f"\t{json.dumps(k)}: {v}" for k, v in regions.items()) + "\n}\n"
    (ROOT / "data/postcards.json").write_text(text)


if __name__ == "__main__":
    make_globe_layers()
    make_plane()
    make_stamp()
    make_postcards()
    print("ok: travel_*.png e postcards.png")
