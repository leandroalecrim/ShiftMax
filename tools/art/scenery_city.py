"""Desenhos das ruas das cidades brasileiras para o atlas de make_scenery.py.

Cada objeto tem a própria escala (unidades de mundo por pixel) e é desenhado em
frações do tamanho, então mudar a escala só muda a definição.

Os prédios ficam colados na calçada e mostram duas faces: a fachada que dá para
a rua, em perspectiva, à esquerda (o jogo espelha o desenho do outro lado da
pista), e a empena virada para quem vem dirigindo.
"""
import math
import random

BUILDING_UNIT = 8.0
PROP_UNIT = 6.0
FINE_UNIT = 4.0  # o bueiro, que passa bem perto da câmera
BUILDINGS = {
    "apartment": (1700, 3600), "office_tower": (1800, 4400), "shop_house": (1600, 1750), "mural_building": (1700, 3100),
}
# O bueiro aparece no jogo 20% menor que aqui (SceneryCatalog): o desenho só fica mais denso.
PROPS = {
    "bus_stop": (1100, 820), "phone_booth": (330, 640), "newsstand": (900, 760), "dumpster": (820, 420),
    "food_cart": (640, 760), "graffiti_wall": (1500, 620), "traffic_light": (900, 1560),
    "stray_dog": (280, 230), "roadwork": (580, 360), "warning_branch": (190, 360), "manhole": (720, 340),
    "manhole_closed": (600, 230),
    "sign_bump": (460, 860), "sign_works": (460, 860), "sign_crossing": (460, 860),
}
SIZES = {**BUILDINGS, **PROPS}

FINE = ("manhole", "manhole_closed", "warning_branch")  # vistos de perto: pixels menores

EYE = 1000.0  # altura da câmera: as linhas da fachada fogem para ela
DEPTH = 2000.0  # comprimento da fachada na rua
FACADE = 0.42  # fração da largura do desenho que é a fachada da rua
FAR = 0.74  # tamanho do canto mais distante em relação ao mais perto

INK = (18, 20, 26)
GLASS = (74, 102, 128)
GLASS_HI = (142, 176, 196)
LIT = (255, 222, 138)


def pixel_size(kind):
    unit = BUILDING_UNIT if kind in BUILDINGS else FINE_UNIT if kind in FINE else PROP_UNIT
    w, h = SIZES[kind]
    return max(3, round(w / unit)), max(3, round(h / unit))


def draw(c, kind, w, h, hexc, ramp, shade, walk):
    """Desenha [kind] no Canvas; False se não é um objeto de cidade. [walk] põe
    as pernas do bicho no passo c.phase."""
    if kind in BUILDINGS:
        _building(c, kind, w, h, hexc, shade)
    elif kind in PROPS:
        _prop(c, kind, w, h, hexc, ramp, shade, walk)
    else:
        return False
    return True


def _building(c, kind, w, h, hexc, shade):
    height = SIZES[kind][1]
    street, gable = {
        "apartment": (_apartment_street, _apartment_gable), "office_tower": (_tower_street, _tower_gable),
        "shop_house": (_shop_street, _shop_gable), "mural_building": (_mural_street, _mural_gable),
    }[kind]
    edge = int(w * FACADE)
    for x in range(w):
        if x < edge:
            t = (x + 0.5) / edge
            size = FAR + (1.0 - FAR) * t
            along = DEPTH * (1.0 - t)  # distância do canto mais perto
        else:
            size, along = 1.0, (x - edge + 0.5) / (w - edge) * SIZES[kind][0] * (1.0 - FACADE)
        for y in range(h):
            # Altura no mundo deste pixel, desfazendo a fuga para o horizonte.
            up = EYE + ((h - y - 0.5) / h * height - EYE) / size
            if up < 0 or up > height:
                continue
            c.set(x, y, street(along, up, height, hexc, shade) if x < edge else gable(along, up, height, hexc, shade))
    # Quina iluminada entre as duas faces.
    for y in range(h):
        if c.get(edge, y) is not None:
            c.set(edge, y, shade(c.get(edge, y), 0.25))


def _noise(*key):
    return random.Random(str(key)).random()


def _shutter(along, up, base, shade):
    """Porta de aço de enrolar."""
    return shade(base, -0.22 if int(up / 34) % 2 else 0.0)


def _apartment_street(a, up, height, hexc, shade):
    wall, stripe, rail = hexc("e4d6bc"), hexc("b5623f"), hexc("d8dde0")
    if up < 420:  # guarita e grade do térreo
        if up < 60:
            return shade(wall, -0.4)
        return hexc("39424a") if int(a / 46) % 2 else hexc("7f8f7a")
    if up > height - 90:
        return shade(wall, 0.3)
    floor, y = divmod(up - 420, 380)
    x = a % 666
    if x < 70:
        return stripe
    if 110 < x < 600:
        if y < 150:  # guarda-corpo da sacada
            return shade(rail, -0.15) if y > 132 or int(x / 40) % 2 else shade(wall, -0.35)
        if y < 330:
            if _noise("ap", int(a / 666), floor) < 0.09:
                return LIT
            return GLASS_HI if x < 220 else GLASS
        return shade(wall, -0.45)
    return wall if y > 24 else shade(wall, -0.2)


def _apartment_gable(a, up, height, hexc, shade):
    wall = shade(hexc("e4d6bc"), -0.16)
    if up > height - 90:
        return shade(wall, 0.2)
    if up < 420:
        return shade(wall, -0.18)
    floor, y = divmod(up - 420, 380)
    for x0 in (170, 640):
        if x0 < a < x0 + 170 and 140 < y < 300:
            return LIT if _noise("apg", x0, floor) < 0.09 else GLASS if a < x0 + 110 else GLASS_HI
        if x0 + 20 < a < x0 + 140 and 40 < y < 110 and _noise("ac", x0, floor) < 0.55:
            return hexc("f0f1ee") if y > 60 else hexc("9aa0a2")  # ar-condicionado
    if 440 < a < 500:
        return hexc("b5623f")
    # Marcas de chuva escorrendo do alto.
    if _noise("rain", int(a / 24)) < 0.12 and up > height * (0.45 + 0.4 * _noise("len", int(a / 24))):
        return shade(wall, -0.12)
    return shade(wall, -0.12) if y < 18 else wall


def _tower_street(a, up, height, hexc, shade):
    frame = hexc("c9d2d6")
    if up < 460:
        return hexc("e9e2cf") if a % 500 < 90 or up > 400 else hexc("2f4654")
    if up > height - 130:
        return hexc("5b666e")
    floor, y = divmod(up - 460, 300)
    if y < 70 or a % 250 < 26:
        return frame if y < 70 else shade(frame, -0.25)
    if _noise("tw", int(a / 250), floor) < 0.09:
        return LIT
    sky = min(1.0, up / height)
    return tuple(round(p + (q - p) * sky) for p, q in zip(hexc("2d5a78"), hexc("8fc3dc")))


def _tower_gable(a, up, height, hexc, shade):
    if up > height - 130:
        return hexc("4b555c")
    if a < 90 or a > 950:
        return hexc("aab4b8")
    floor, y = divmod(up - 160, 300)
    if y < 60:
        return hexc("9aa5aa")
    if a % 215 < 18:
        return hexc("4a6474")
    if _noise("tg", int(a / 215), floor) < 0.09:
        return LIT
    band = math.sin((a + up * 0.5) / 420.0)  # reflexo diagonal do céu
    return hexc("5b93b0") if band > 0.45 else hexc("366581") if band > -0.3 else hexc("2a5169")


def _shop_street(a, up, height, hexc, shade):
    wall = hexc("e0a33a") if a < 1000 else hexc("4f9f8f")
    trim = hexc("f3eddc")
    x = a % 1000
    if up > height - 80:
        return trim
    if up < 60:
        return hexc("7a6f66")
    if up < 620:  # loja: porta de aço ou vitrine
        if x < 80 or x > 920:
            return wall
        if a < 1000:
            return _shutter(a, up, hexc("a9b1b5"), shade)
        return hexc("f6d98a") if up > 420 else hexc("d1543f") if int(a / 90) % 3 == 0 else hexc("4a3a34")
    if up < 790:  # toldo listrado
        return hexc("f2efe6") if int(a / 100) % 2 else (hexc("c93a32") if a < 1000 else hexc("2d6fb0"))
    if 940 < up < 1420:
        for x0 in (170, 620):
            if x0 - 30 < x < x0 + 240:
                if x < x0 or x > x0 + 210 or up < 965 or up > 1395:
                    return trim
                return LIT if _noise("sh", int(a / 1000), x0) < 0.15 else GLASS
    return wall


def _shop_gable(a, up, height, hexc, shade):
    wall = hexc("c98f35")
    if up > height - 80:
        return hexc("b9b2a2")
    # Reboco caído mostrando o tijolo.
    if (a - 700) ** 2 / 190 ** 2 + (up - 1150) ** 2 / 150 ** 2 < 0.8 + 0.4 * _noise("tj", int(a / 60), int(up / 60)):
        return hexc("8f4a34") if int(up / 32) % 2 and int(a / 64) % 3 else hexc("b0694a")
    if up < 640:  # cartazes de show colados em fila
        if 180 < up < 560 and 90 < a < 850:
            k = int((a - 90) / 190)
            if (a - 90) % 190 < 172:
                base = [hexc("e2483d"), hexc("f4d03f"), hexc("2f7fc0"), hexc("3fa65a")][k % 4]
                return shade(base, 0.6) if 300 < up < 350 or 430 < up < 460 else base
        return shade(wall, -0.25)
    return shade(wall, -0.1) if _noise("m", int(a / 90), int(up / 200)) < 0.2 else wall


def _mural_street(a, up, height, hexc, shade):
    wall = hexc("b9bdb8")
    if up < 480:
        x = a % 660
        if x < 60:
            return shade(wall, -0.3)
        return hexc("d9b23c") if up > 390 else _shutter(a, up, hexc("6f8aa0") if a < 1320 else hexc("9aa39c"), shade)
    if up > height - 70:
        return shade(wall, 0.35)
    floor, y = divmod(up - 480, 370)
    x = a % 400
    if 70 < x < 330 and 110 < y < 310:
        return LIT if _noise("mu", int(a / 400), floor) < 0.09 else GLASS if x > 150 else GLASS_HI
    return shade(wall, -0.22) if y < 26 else wall


def _mural_gable(a, up, height, hexc, shade):
    """Empena pintada de cima a baixo: arara, sol e folhagem."""
    if up > height - 70:
        return hexc("8d918c")
    if up < 200:
        return hexc("6b6f6c")
    x, y = a / 986.0, (up - 200) / (height - 270)
    if 0.03 > x or x > 0.97:
        return hexc("989c97")
    if (x - 0.5) ** 2 * 1.0 + ((y - 0.7) * 2.4) ** 2 * 0.95 < 0.13:  # sol atrás da arara
        base = hexc("f7c531")
    else:
        base = hexc("1f8f9c") if y > 0.42 + 0.05 * math.sin(x * 9) else hexc("e4572e")
    # Cauda, corpo e asa.
    if 0.08 < y < 0.45 and abs(x - 0.42 - (0.45 - y) * 0.25) < 0.045 + 0.05 * y:
        base = hexc("2457b5") if int(y * 22) % 2 else hexc("d62f3c")
    if ((x - 0.46) / 0.19) ** 2 + ((y - 0.58) / 0.19) ** 2 < 1:
        base = hexc("d62f3c")
    if ((x - 0.38) / 0.12) ** 2 + ((y - 0.52) / 0.17) ** 2 < 1:
        base = hexc("f2c230") if y > 0.58 else hexc("2457b5")
    # Cabeça, rosto branco, olho e bico.
    if ((x - 0.56) / 0.15) ** 2 + ((y - 0.77) / 0.075) ** 2 < 1:
        base = hexc("d62f3c")
    if ((x - 0.62) / 0.085) ** 2 + ((y - 0.77) / 0.045) ** 2 < 1:
        base = hexc("f6f1e4")
    if ((x - 0.76) / 0.09) ** 2 + ((y - 0.745) / 0.06) ** 2 < 1 and x > 0.69:
        base = hexc("2a2622")
    if ((x - 0.62) / 0.022) ** 2 + ((y - 0.782) / 0.012) ** 2 < 1:
        base = INK
    # Folhas no pé do mural.
    for k in range(6):
        cx = 0.08 + k * 0.17
        if y < 0.24 - abs(x - cx) * (1.6 + (k % 3) * 0.6):
            base = hexc("2f9a4c") if k % 2 else hexc("1d6d3a")
            if abs(x - cx) < 0.012:
                base = hexc("9ed46a")
    return base


def _manhole(c, w, h, hexc, shade):
    """Bueiro aberto: aro de concreto, poço de tijolo e a tampa de ferro
    apoiada na borda, meio levantada. O poço fica no centro do desenho."""
    cx, cy = w * 0.5, h * 0.66
    rx, ry = w * 0.32, h * 0.25
    asphalt, concrete, brick = hexc("3c3b41"), hexc("bdb7ab"), hexc("8a5644")
    for y in range(h):
        for x in range(w):
            dx, dy = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            d = math.hypot(dx, dy)
            angle = math.atan2(dy, dx)
            # Asfalto quebrado em volta, com a borda irregular.
            if d < 1.27 + 0.03 * math.sin(angle * 7) + 0.03 * math.sin(angle * 13 + 1):
                c.set(x, y, shade(asphalt, 0.12 if _noise("asf", x // 2, y // 2) < 0.2 else 0.0))
            if d < 1.19:  # aro de concreto: claro em cima, com juntas
                joint = abs(math.sin(angle * 4)) < 0.05
                c.set(x, y, shade(concrete, -0.4 if joint else 0.25 if dy > 0.3 else -0.05))
            if d < 1.0:
                c.set(x, y, shade(concrete, -0.55))
            # Boca do poço: o fundo desce, então a parede de trás aparece em cima.
            if d < 0.93:
                depth = (y + 0.5 - (cy - ry * 0.93 * math.sqrt(max(0.0, 1 - (dx / 0.93) ** 2)))) / ry
                if depth < 0.85:
                    row = int(depth / 0.17)
                    seam = depth % 0.17 < 0.045 or (dx * 5 + row * 0.5) % 1.0 < 0.1
                    c.set(x, y, shade(brick, -0.25 - 0.75 * depth - (0.2 if seam else 0.0)))
                else:
                    c.set(x, y, (10, 10, 14))
    # Tampa: disco pouco inclinado, com espessura. Cobre quase toda a boca e
    # deixa só uma fresta em meia-lua à esquerda.
    _iron_lid(c, w * 0.625, h * 0.54, w * 0.285, h * 0.25, -0.16, max(3, round(h * 0.085)), hexc, shade)


def _manhole_closed(c, w, h, hexc, shade):
    """Bueiro fechado: a tampa de ferro encaixada no aro, um dedo mais alta."""
    cx, cy = w * 0.5, h * 0.53
    asphalt, concrete = hexc("3c3b41"), hexc("a39d92")
    for y in range(h):
        for x in range(w):
            dx, dy = (x + 0.5 - cx) / (w * 0.4), (y + 0.5 - cy) / (h * 0.37)
            d, angle = math.hypot(dx, dy), math.atan2(dy, dx)
            if d < 1.2 + 0.03 * math.sin(angle * 5) + 0.02 * math.sin(angle * 11 + 1):
                c.set(x, y, shade(asphalt, 0.12 if _noise("asf", x // 2, y // 2) < 0.2 else 0.0))
            if d < 1.13:
                joint = abs(math.sin(angle * 4 + 0.6)) < 0.05
                c.set(x, y, shade(concrete, -0.4 if joint else 0.22 if dy > 0.3 else -0.08))
            if d < 0.98:  # vão entre o aro e a tampa
                c.set(x, y, (20, 20, 24))
    _iron_lid(c, cx, cy - 1, w * 0.36, h * 0.325, 0.0, 2, hexc, shade)


def _iron_lid(c, tx, ty, a, b, tilt, thick, hexc, shade):
    """Tampa de ferro com centro (tx, ty) e raios a e b, [thick] pixels de
    espessura e a sombra dela no que já está desenhado."""
    iron = hexc("8b9098")
    cos, sin = math.cos(tilt), math.sin(tilt)

    def local(x, y):
        px, py = x + 0.5 - tx, y + 0.5 - ty
        return (px * cos + py * sin) / a, (-px * sin + py * cos) / b

    for y in range(c.h):  # sombra da tampa sobre o aro e o poço
        for x in range(c.w):
            u, v = local(x + 1, y - thick * 2)
            if u * u + v * v < 1.0 and c.get(x, y) is not None:
                c.set(x, y, shade(c.get(x, y), -0.5))
    for k in range(thick, -1, -1):
        for y in range(c.h):
            for x in range(c.w):
                u, v = local(x, y - k)
                r = math.hypot(u, v)
                if r > 1.0:
                    continue
                if k > 0:
                    c.set(x, y, shade(iron, -0.62 if k > 1 else -0.35))
                    continue
                tone = 0.12 - 0.22 * (u * 0.6 + v * 0.8)  # luz do alto à esquerda
                if r > 0.9:
                    tone += 0.3 if v < 0.2 else 0.05
                elif r > 0.82:
                    tone -= 0.4
                elif 0.5 < r < 0.56:
                    tone -= 0.32
                elif abs(v) < 0.07 and 0.24 < abs(u) < 0.42:
                    tone = -0.85  # furos de içar
                else:  # ressaltos antiderrapantes em xadrez
                    gu, gv = (u * 6.5) % 1.0, (v * 6.5) % 1.0
                    stud = gu < 0.55 and gv < 0.55
                    tone += 0.22 if stud and gv < 0.28 else 0.04 if stud else -0.2
                # Ferrugem em manchas.
                rust = math.sin(u * 5.3 + 1.7) + math.sin(v * 6.1 + u * 2.0) + 0.5 * _noise("fer", x, y) > 1.75
                c.set(x, y, shade(hexc("94694a") if rust else iron, max(-0.9, min(0.7, tone))))


def _leaf(c, x, y, angle, size, color, shade):
    """Folha pontuda que sai de (x, y): metade clara, metade escura e a nervura."""
    cos, sin = math.cos(angle), math.sin(angle)
    reach = int(size) + 1
    for py in range(int(y) - reach, int(y) + reach + 1):
        for px in range(int(x) - reach, int(x) + reach + 1):
            u = ((px - x) * cos + (py - y) * sin) / size
            v = (-(px - x) * sin + (py - y) * cos) / size
            if not 0.0 <= u <= 1.0 or abs(v) > 0.34 * math.sin(math.pi * u**0.8):
                continue
            up = v * cos < 0.0  # o lado virado para o céu
            c.set(px, py, shade(color, -0.3 if abs(v) < 0.05 else 0.2 if up else -0.12))


def _warning_branch(c, w, h, hexc, shade):
    """Galho com um pano vermelho: o aviso de buraco posto pelos vizinhos."""
    bark = hexc("7a5634")

    def trunk_x(y):
        return w * (0.5 + 0.035 * math.sin(y / h * 7.0) - 0.05 * (1 - y / h))

    twigs = [  # altura em que sai do tronco, ponta (x, y)
        (0.66, 0.2, 0.52), (0.6, 0.84, 0.47), (0.46, 0.16, 0.3),
        (0.4, 0.86, 0.23), (0.28, 0.26, 0.12), (0.24, 0.7, 0.08),
    ]
    greens = [hexc("2c6b34"), hexc("3f8f3c"), hexc("5aad45")]

    def leaves(tone, spread, size):
        for n, (y0, x1, y1) in enumerate([*twigs, (0.2, 0.46, 0.06)]):
            x0 = trunk_x(h * y0)
            out = math.atan2(h * (y1 - y0), w * x1 - x0)
            for k in range(5):
                t = 0.5 + 0.125 * k
                lx, ly = x0 + (w * x1 - x0) * t, h * (y0 + (y1 - y0) * t)
                turn = (spread if k % 2 else -spread) * (1.25 - 0.8 * t) + 0.5 * _noise("folha", n, k + tone * 9) - 0.25
                _leaf(c, lx, ly, out + turn, size, greens[tone], shade)

    leaves(0, 1.9, h * 0.12)
    for y0, x1, y1 in twigs:
        c.line(trunk_x(h * y0), h * y0, w * x1, h * y1, shade(bark, -0.2), 2)
    for y in range(int(h * 0.1), h):  # tronco: luz à esquerda, sulcos e nós
        half = 1.2 + 2.0 * y / h
        mid = trunk_x(y)
        for x in range(round(mid - half), round(mid + half) + 1):
            side = (x - mid) / half
            groove = _noise("casca", x, y // 5) < 0.3
            knot = y % 23 < 2
            c.set(x, y, shade(bark, 0.3 - 0.4 * (side + 1) / 2 * 1.6 - (0.25 if groove else 0.0) - (0.2 if knot else 0.0)))
    leaves(1, 1.3, h * 0.105)
    leaves(2, 0.7, h * 0.085)

    # Pano amarrado no tronco: dobras que ondulam, bainha e ponta rasgada.
    red = hexc("e0322a")
    left, top, tall = trunk_x(h * 0.42) - 2, h * 0.38, h * 0.25
    for x in range(int(left), w):
        t = (x - left) / (w - left)
        wave = math.sin(t * 9.0)
        y0 = top + h * 0.03 * wave * t + h * 0.05 * t
        y1 = y0 + tall * (0.62 + 0.38 * min(1.0, t * 3))
        for y in range(round(y0), round(y1) + 1):
            v = (y - y0) / (y1 - y0)
            if t > 0.96 - 0.14 * abs(math.sin(v * 8.0)):
                continue
            fold = math.cos(t * 9.0 + v * 1.4)
            tone = 0.32 * fold - 0.12 * v
            if (x + y) % 2 and abs(fold) < 0.35:
                tone -= 0.1  # trama do tecido na passagem da luz
            if v < 0.06 or v > 0.93:
                tone -= 0.28
            c.set(x, y, shade(red, tone))
    c.rect(left - 1, h * 0.44, left + 6, h * 0.48, shade(red, -0.4))  # nó
    c.rect(left, h * 0.44, left + 3, h * 0.455, shade(red, 0.25))


def _prop(c, kind, w, h, hexc, ramp, shade, walk):
    m = w / 2
    steel, dark = ramp(hexc("9aa2aa")), ramp(hexc("3a3f47"))

    def box(x0, y0, x1, y1, col):
        c.rect(w * x0, h * y0, w * x1 - 1, h * y1 - 1, col)

    if kind == "bus_stop":
        # Abrigo de vidro com banco, painel e gente esperando.
        box(0.06, 0.14, 0.94, 0.9, hexc("8fb3bd"))
        for k in range(3):
            box(0.08 + k * 0.29, 0.17, 0.33 + k * 0.29, 0.86, hexc("a9cad2"))
            c.line(w * (0.1 + k * 0.29), h * 0.55, w * (0.26 + k * 0.29), h * 0.2, hexc("d3e7ea"), 2)
        box(0.0, 0.0, 1.0, 0.11, hexc("1f5fae"))
        box(0.0, 0.0, 1.0, 0.03, hexc("5b95d8"))
        box(0.0, 0.11, 1.0, 0.15, dark[3])
        for x in (0.05, 0.92):
            box(x, 0.12, x + 0.035, 1.0, dark[2])
        box(0.72, 0.24, 0.91, 0.82, hexc("f0e9d4"))
        box(0.74, 0.28, 0.89, 0.54, hexc("e2483d"))
        box(0.74, 0.6, 0.89, 0.64, dark[1])
        box(0.12, 0.68, 0.66, 0.74, hexc("b07a42"))
        for x in (0.16, 0.6):
            box(x, 0.74, x + 0.02, 0.94, dark[2])
        for x, shirt, pants in ((0.2, "f2c230", "2f4f80"), (0.36, "3fa65a", "4a4038"), (0.53, "d8d4cc", "7a3f58")):
            c.ball(w * (x + 0.035), h * 0.36, h * 0.055, ramp(hexc("7d5238")))
            box(x, 0.42, x + 0.07, 0.68, hexc(shirt))
            box(x, 0.66, x + 0.075, 0.95, hexc(pants))
    elif kind == "phone_booth":
        # Orelhão: a concha azul no poste, com o aparelho dentro.
        box(0.44, 0.36, 0.56, 1.0, steel[2])
        box(0.52, 0.36, 0.56, 1.0, steel[4])
        shell = ramp(hexc("1f74c4"))
        c.ball(m, h * 0.26, w * 0.49, shell)
        c.rect(0, h * 0.44, w, h * 0.52, None)
        c.poly([(w * 0.18, h * 0.46), (w * 0.2, h * 0.22), (w * 0.36, h * 0.12), (w * 0.64, h * 0.12), (w * 0.8, h * 0.22), (w * 0.82, h * 0.46)], shell[4])
        box(0.36, 0.2, 0.64, 0.42, hexc("c8ccd0"))
        box(0.4, 0.23, 0.6, 0.28, hexc("33483c"))
        box(0.42, 0.31, 0.58, 0.39, dark[2])
        box(0.3, 0.22, 0.36, 0.38, INK)
        box(0.44, 0.44, 0.56, 0.54, steel[2])
    elif kind == "newsstand":
        # Banca de jornal: caixa de metal com revistas na frente.
        box(0.03, 0.12, 0.97, 1.0, hexc("2e8056"))
        box(0.03, 0.12, 0.07, 1.0, hexc("56a87c"))
        box(0.0, 0.0, 1.0, 0.14, hexc("d9dcd6"))
        box(0.0, 0.1, 1.0, 0.14, hexc("8b918c"))
        box(0.12, 0.2, 0.88, 0.92, hexc("2a2f2c"))
        tints = ["e2483d", "f4d03f", "2f7fc0", "f2efe6", "e87fb0", "3fa65a", "f08a2e"]
        for r in range(4):
            for k in range(7):
                if r == 1 and k in (3, 4):
                    continue
                x, y = 0.14 + k * 0.104, 0.23 + r * 0.17
                box(x, y, x + 0.085, y + 0.14, hexc(tints[(k * 3 + r * 5) % 7]))
                box(x + 0.012, y + 0.02, x + 0.07, y + 0.04, hexc("fbf8ee"))
        c.ball(w * 0.51, h * 0.45, h * 0.055, ramp(hexc("a06c48")))
        box(0.45, 0.5, 0.57, 0.57, hexc("e8e4d8"))
    elif kind == "dumpster":
        # Caçamba de entulho, com a carga passando da borda.
        rubble = [hexc("a8604a"), hexc("b8b2a6"), hexc("8d867c"), hexc("cfc8ba"), hexc("7a5a40")]
        for k in range(26):
            x = 0.12 + _noise("x", k) * 0.72
            y = 0.1 + _noise("y", k) * 0.26 + abs(x - 0.5) * 0.3
            c.poly([(w * x, h * y), (w * (x + 0.1), h * (y + 0.04)), (w * (x + 0.08), h * 0.5), (w * (x - 0.02), h * 0.48)], rubble[k % 5])
        c.line(w * 0.6, h * 0.42, w * 0.78, h * 0.02, hexc("9a6a3c"), 3)
        body = ramp(hexc("e2b22a"))
        c.poly([(0, h * 0.38), (w, h * 0.38), (w * 0.86, h * 0.97), (w * 0.14, h * 0.97)], body[2])
        c.poly([(0, h * 0.38), (w * 0.1, h * 0.38), (w * 0.22, h * 0.97), (w * 0.14, h * 0.97)], body[1])
        box(0.0, 0.34, 1.0, 0.44, body[3])
        for x in (0.32, 0.5, 0.68):
            box(x - 0.012, 0.44, x + 0.012, 0.96, body[3])
        for k in range(4):  # faixa refletiva
            box(0.2 + k * 0.15, 0.62, 0.275 + k * 0.15, 0.7, hexc("d23a30"))
            box(0.275 + k * 0.15, 0.62, 0.35 + k * 0.15, 0.7, hexc("f4f2ea"))
    elif kind == "food_cart":
        # Carrinho de rua com guarda-sol.
        for k in range(8):
            a0, a1 = math.pi * (1 - k / 8), math.pi * (1 - (k + 1) / 8)
            c.poly([(m, 0), (m + math.cos(a0) * w * 0.5, h * 0.27 - math.sin(a0) * h * 0.08),
                    (m + math.cos(a1) * w * 0.5, h * 0.27 - math.sin(a1) * h * 0.08)], hexc("f2efe6") if k % 2 else hexc("d8382e"))
        c.poly([(0, h * 0.26), (w, h * 0.26), (w * 0.94, h * 0.31), (w * 0.06, h * 0.31)], hexc("a82a24"))
        box(0.48, 0.28, 0.52, 0.62, steel[3])
        c.ball(w * 0.8, h * 0.42, h * 0.055, ramp(hexc("8a5a3c")))
        box(0.71, 0.48, 0.89, 0.76, hexc("f4f4ee"))
        box(0.73, 0.76, 0.87, 0.98, hexc("3c4a66"))
        box(0.1, 0.4, 0.62, 0.6, hexc("bcd6dc"))
        box(0.13, 0.5, 0.59, 0.59, hexc("e9b84c"))
        box(0.06, 0.6, 0.68, 0.84, hexc("2f7fc0"))
        box(0.06, 0.6, 0.68, 0.64, hexc("f4d03f"))
        for x in (0.2, 0.54):
            c.ball(w * x, h * 0.9, h * 0.075, dark)
            c.ball(w * x, h * 0.9, h * 0.03, steel)
    elif kind == "graffiti_wall":
        # Muro de tijolo com grafite e pichação.
        box(0.0, 0.05, 1.0, 1.0, hexc("b9b4a8"))
        box(0.0, 0.0, 1.0, 0.07, hexc("8b867b"))
        for k in range(5):
            x = 0.09 + k * 0.17
            fill, rim = [("f08a2e", "7a2fa0"), ("37b6c8", "1d3f8f"), ("f4d03f", "c22f52")][k % 3]
            top = 0.24 + 0.05 * math.sin(k * 2.0)
            c.poly([(w * (x - 0.01), h * 0.82), (w * (x + 0.02), h * (top - 0.05)), (w * (x + 0.16), h * top), (w * (x + 0.14), h * 0.86)], hexc(rim))
            c.poly([(w * (x + 0.012), h * 0.76), (w * (x + 0.035), h * (top + 0.02)), (w * (x + 0.138), h * (top + 0.06)), (w * (x + 0.12), h * 0.8)], hexc(fill))
            c.line(w * (x + 0.05), h * 0.6, w * (x + 0.11), h * (top + 0.16), hexc("fbf8ee"), 3)
        for k in range(9):
            x = 0.03 + k * 0.105
            c.line(w * x, h * 0.95, w * (x + 0.03), h * 0.88, INK, 2)
            c.line(w * (x + 0.03), h * 0.88, w * (x + 0.05), h * 0.95, INK, 2)
        box(0.0, 0.97, 1.0, 1.0, hexc("6d685f"))
    elif kind == "traffic_light":
        # Semáforo com braço sobre a pista (para a esquerda do desenho).
        box(0.9, 0.04, 0.96, 1.0, dark[1])
        box(0.94, 0.04, 0.96, 1.0, dark[3])
        box(0.06, 0.04, 0.94, 0.065, dark[1])
        for x, y in ((0.06, 0.0), (0.84, 0.4)):
            box(x, y, x + 0.15, y + 0.27, INK)
            for k, tint in enumerate(("5a1f1c", "5c4a16", "38e07a")):
                c.ball(w * (x + 0.075), h * (y + 0.05 + k * 0.083), w * 0.052, ramp(hexc(tint)))
    elif kind == "stray_dog":
        # Vira-lata caramelo, correndo para a direita.
        fur, pale = ramp(hexc("c98a45")), ramp(hexc("e9c795"))
        if c.phase is not None:
            c = walk(c, kind, w, h, fur[3], fur[4])
        for x0, x1, col in () if c.phase is not None else ((0.24, 0.12, fur[4]), (0.3, 0.36, fur[3]), (0.62, 0.54, fur[4]), (0.68, 0.8, fur[3])):
            c.line(w * x0, h * 0.62, w * x1, h * 0.94, col, 4)
        c.poly([(w * 0.14, h * 0.4), (w * 0.3, h * 0.33), (w * 0.62, h * 0.33), (w * 0.76, h * 0.4), (w * 0.72, h * 0.66), (w * 0.48, h * 0.62), (w * 0.2, h * 0.66)], fur[2])
        c.poly([(w * 0.16, h * 0.4), (w * 0.3, h * 0.33), (w * 0.62, h * 0.33), (w * 0.6, h * 0.41)], fur[1])
        c.poly([(w * 0.56, h * 0.52), (w * 0.74, h * 0.46), (w * 0.72, h * 0.66)], pale[2])
        c.line(w * 0.16, h * 0.42, w * 0.03, h * 0.14, fur[2], 4)
        c.poly([(w * 0.62, h * 0.42), (w * 0.66, h * 0.14), (w * 0.84, h * 0.12), (w * 0.88, h * 0.3), (w * 0.76, h * 0.48)], fur[2])
        c.poly([(w * 0.8, h * 0.2), (w * 0.99, h * 0.27), (w * 0.98, h * 0.37), (w * 0.8, h * 0.4)], pale[2])
        c.rect(w * 0.94, h * 0.25, w * 0.98, h * 0.3, INK)
        c.poly([(w * 0.66, h * 0.16), (w * 0.62, h * 0.02), (w * 0.74, h * 0.12)], fur[4])
        c.poly([(w * 0.74, h * 0.14), (w * 0.76, 0), (w * 0.83, h * 0.13)], fur[3])
        c.rect(w * 0.8, h * 0.19, w * 0.82, h * 0.22, INK)
    elif kind == "roadwork":
        # Cavalete de obra listrado, com lanterna e monte de terra.
        for k in range(5):
            c.ball(w * (0.2 + k * 0.15), h * 0.98, h * (0.2 + 0.05 * (k % 2)), ramp(hexc("9a6a44")))
        for x in (0.1, 0.84):
            box(x, 0.12, x + 0.06, 1.0, hexc("e8e4da"))
        for y in (0.2, 0.52):
            for x in range(int(w * 0.02), int(w * 0.98)):
                for yy in range(int(h * y), int(h * (y + 0.22))):
                    c.set(x, yy, hexc("f07a1e") if int((x + yy) / (w * 0.1)) % 2 else hexc("f6f3ea"))
        for x in (0.13, 0.87):
            c.ball(w * x, h * 0.09, h * 0.09, ramp(hexc("ffb52e")))
    elif kind == "manhole":
        _manhole(c, w, h, hexc, shade)
    elif kind == "manhole_closed":
        _manhole_closed(c, w, h, hexc, shade)
    elif kind == "warning_branch":
        _warning_branch(c, w, h, hexc, shade)
    else:  # sign_bump, sign_works, sign_crossing
        board = hexc("f5c21c") if kind != "sign_works" else hexc("f07a1e")
        r = w / 2 - 1
        c.rect(m - 2, r * 1.8, m + 2, h - 1, steel[2])
        c.rect(m + 1, r * 1.8, m + 2, h - 1, steel[4])
        c.poly([(m, 0), (w - 1, r + 1), (m, 2 * r + 1), (0, r + 1)], INK)
        c.poly([(m, 5), (w - 6, r + 1), (m, 2 * r - 3), (5, r + 1)], board)
        if kind == "sign_bump":
            for x in range(int(m - r * 0.5), int(m + r * 0.5)):
                t = (x - m) / (r * 0.36)
                top = r + 6 - (max(0.0, 1 - t * t) ** 0.5) * r * 0.3
                c.rect(x, top, x, r + 9, INK)
        elif kind == "sign_crossing":  # pessoa na faixa
            c.ball(m + r * 0.08, r * 0.5, r * 0.11, [INK] * 5)
            c.line(m + r * 0.05, r * 0.68, m - r * 0.02, r * 1.0, INK, 5)
            c.line(m - r * 0.02, r * 1.0, m + r * 0.2, r * 1.3, INK, 4)
            c.line(m - r * 0.02, r * 1.0, m - r * 0.24, r * 1.28, INK, 4)
            c.line(m + r * 0.04, r * 0.72, m + r * 0.28, r * 0.92, INK, 3)
            c.line(m + r * 0.04, r * 0.72, m - r * 0.22, r * 0.94, INK, 3)
            for x in (-0.36, -0.12, 0.12, 0.36):
                c.rect(m + r * (x - 0.07), r * 1.42, m + r * (x + 0.05), r * 1.5, INK)
        else:  # homem cavando
            c.ball(m - r * 0.05, r * 0.62, r * 0.11, [INK] * 5)
            c.line(m - r * 0.08, r * 0.76, m - r * 0.22, r * 1.1, INK, 5)
            c.line(m - r * 0.22, r * 1.1, m - r * 0.36, r * 1.42, INK, 4)
            c.line(m - r * 0.22, r * 1.1, m - r * 0.05, r * 1.4, INK, 4)
            c.line(m - r * 0.06, r * 0.82, m + r * 0.28, r * 1.18, INK, 3)
            c.poly([(m + r * 0.1, r * 1.42), (m + r * 0.32, r * 1.12), (m + r * 0.54, r * 1.42)], INK)
