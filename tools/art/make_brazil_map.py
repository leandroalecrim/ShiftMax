#!/usr/bin/env python3
"""Gera o mapa do Brasil da troca de estado e da viagem (TravelCutscene).

Saídas:
  game/assets/ui/brazil_map.png     mapa inteiro: mar, países vizinhos em
                                    cinza e os estados na cor da sua região
  game/assets/ui/brazil_states.png  silhueta branca de cada estado do
                                    campeonato, para o jogo tingir
  game/assets/ui/travel_plane.png   avião visto de cima, apontando para a
                                    direita, e a sombra dele
  game/assets/ui/brazil_regions.png contorno das cinco regiões, desenhado por
                                    cima dos estados tingidos
  game/assets/ui/brazil_small.png   país inteiro e reduzido, sem fundo, para a
                                    abertura (IntroCutscene); um ponto do mapa
                                    vezes SMALL cai no mesmo lugar aqui
  game/data/brazil_map.json         por estado: src (recorte em
                                    brazil_states.png), at (canto no mapa) e
                                    center (ponto da rota no mapa)
  game/data/brazil_labels.json      sigla de cada estado: at (centro do texto
                                    no mapa) e, nas que ficam fora do estado,
                                    line (ponta do traço dentro dele)

Contornos em brazil_states.json (origem e licença no próprio arquivo).

Uso: python3 tools/art/make_brazil_map.py
"""
import json
import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1] / "game"
UI = ROOT / "assets/ui"
SHAPES = json.loads((HERE / "brazil_states.json").read_text())
SIZE = (800, 640)  # mapa com folga de mar para a câmera em tela larga
AT = (150, 40)
SCALE = 0.86
SMALL = 0.3
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

REGIONS = {  # região: (estados, cor)
    "nordeste": ("ba pe ce ma pi rn pb al se", (226, 146, 58)),
    "norte": ("am pa to ac ro rr ap", (54, 148, 84)),
    "centro-oeste": ("mt ms go df", (206, 180, 70)),
    "sudeste": ("mg sp rj es", (196, 92, 84)),
    "sul": ("pr sc rs", (84, 132, 190)),
}
# Capital de cada estado do campeonato, no espaço do contorno original.
ROUTE = {
    "ba": (540, 275), "pe": (598, 214), "ce": (545, 150), "ma": (455, 128),
    "to": (408, 232), "pa": (404, 98), "am": (190, 130), "mt": (275, 310),
    "ms": (305, 410), "go": (383, 343), "mg": (455, 405), "rj": (490, 444),
    "sp": (420, 462), "pr": (390, 478), "sc": (388, 528), "rs": (352, 580),
}
LABEL = (15, 11)  # espaço da sigla, com o contorno
# Estados em que a sigla não cabe: ela vai ao lado, ligada por um traço.
OUTSIDE = {
    "al": ((690, 246), (660, 238)),
    "se": ((674, 262), (644, 250)),
    "rj": ((598, 437), (574, 420)),
    "df": ((489, 337), (502, 326)),
}
SEA = [(24, 62, 120), (30, 78, 142), (38, 96, 164)]
NEIGHBOR = (74, 92, 100)
INK = (18, 22, 34)
# América do Sul em volta do Brasil, bem simplificada (só para o país não
# parecer uma ilha): litoral do Pacífico fora do quadro.
CONTINENT = [
    (-400, -80), (300, -80), (318, 8), (352, 30), (368, 60), (300, 200), (300, 400),
    (330, 560), (352, 612), (322, 618), (292, 606), (262, 616), (230, 720), (-400, 720),
]


def place(p):
    return (AT[0] + p[0] * SCALE, AT[1] + p[1] * SCALE)


def shade(c, f):
    if f >= 0:
        return tuple(round(v + (255 - v) * f) for v in c)
    return tuple(round(v * (1 + f)) for v in c)


def state_mask(uf):
    """Máscara de 1 bit do estado no mapa inteiro."""
    mask = Image.new("L", SIZE)
    draw = ImageDraw.Draw(mask)
    for poly in SHAPES["states"][uf]:
        draw.polygon([place(p) for p in poly], fill=255)
    return mask


def make_map():
    rng = random.Random(27)
    img = Image.new("RGB", SIZE)
    px = img.load()
    land = Image.new("L", SIZE)
    draw = ImageDraw.Draw(land)
    draw.polygon([place(p) for p in CONTINENT], fill=255)
    owner = {}
    masks = {}
    for region, (states, color) in REGIONS.items():
        for uf in states.split():
            masks[uf] = state_mask(uf)
            m = masks[uf].load()
            box = masks[uf].getbbox()
            for y in range(box[1], box[3]):
                for x in range(box[0], box[2]):
                    if m[x, y]:
                        owner[x, y] = (uf, color)
            land.paste(255, mask=masks[uf])
    # Mar: mais claro perto da costa, com pontilhado, e ondas curtas.
    near = land.filter(ImageFilter.BoxBlur(16)).load()
    ground = land.load()
    for y in range(SIZE[1]):
        for x in range(SIZE[0]):
            v = min(1.99, near[x, y] / 255 * 4.5)
            k = int(v)
            if v - k > (BAYER[y % 4][x % 4] + 0.5) / 16:
                k += 1
            px[x, y] = SEA[min(2, k)]
    draw = ImageDraw.Draw(img)
    for _ in range(420):
        x, y = rng.randrange(SIZE[0]), rng.randrange(SIZE[1])
        if not ground[x, y]:
            draw.line((x, y, x + rng.randint(2, 6), y), fill=shade(SEA[2], 0.18))
    # Terra: vizinhos em cinza; estados com luz a noroeste e textura.
    for y in range(SIZE[1]):
        for x in range(SIZE[0]):
            if not ground[x, y]:
                continue
            uf, color = owner.get((x, y), ("", NEIGHBOR))
            tone = (0, 0.08, -0.08)[rng.choices((0, 1, 2), (88, 6, 6))[0]]
            around = [(x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1)]
            border = [q for q in around if owner.get(q, ("",))[0] != uf]
            if border and uf:
                # Fronteira de 1 px: só do lado direito e de baixo de cada estado.
                outer = any(q not in owner for q in border)
                if outer or any(q in ((x + 1, y), (x, y + 1)) for q in border):
                    px[x, y] = INK if outer else shade(color, -0.45)
                    continue
                tone = 0.28
            px[x, y] = shade(color, tone)
    img.quantize(64, dither=Image.Dither.NONE).save(UI / "brazil_map.png", optimize=True)
    return masks


def make_regions(masks):
    """Contorno de cada região: divisa escura e grossa, com um filete claro na
    cor da região por dentro. Fica à parte do mapa porque o dourado dos estados
    vencidos cobriria a divisa."""
    wide = ImageFilter.MaxFilter(3)
    lands = []
    for states, color in REGIONS.values():
        land = Image.new("L", SIZE)
        for uf in states.split():
            land = ImageChops.lighter(land, masks[uf])
        # Fecha os canais de 1 ou 2 px do litoral, que virariam borrões.
        lands.append((land.filter(wide).filter(ImageFilter.MinFilter(3)), color))
    out = Image.new("RGBA", SIZE)
    ink = Image.new("L", SIZE)
    for i, (land, _) in enumerate(lands):
        # Contorno por fora; na divisa, os dois lados somam uma linha de 2 px.
        ink = ImageChops.lighter(ink, ImageChops.subtract(land.filter(wide), land))
        for other, _ in lands[:i]:
            ink = ImageChops.lighter(ink, ImageChops.darker(land, other))
    for land, color in lands:
        inner = ImageChops.subtract(land, ink)
        core = inner.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MinFilter(3))
        out.paste(shade(color, 0.55) + (255,), mask=ImageChops.subtract(inner, core))
    out.paste(INK + (255,), mask=ink)
    out.save(UI / "brazil_regions.png", optimize=True)


def make_small(masks):
    """País inteiro numa tela só: um ponto do mapa grande por pixel, com as
    divisas refeitas para continuarem com 1 px. Quem está fora do campeonato
    fica apagado."""
    w, h = (round(v * SMALL) for v in SIZE)
    owner = {}
    for region, (states, color) in REGIONS.items():
        for uf in states.split():
            m = masks[uf].load()
            for y in range(h):
                for x in range(w):
                    if m[int((x + 0.5) / SMALL), int((y + 0.5) / SMALL)]:
                        owner[x, y] = (uf, region, color)
    out = Image.new("RGBA", (w, h))
    px = out.load()
    for y in range(h):
        for x in range(w):
            around = [owner.get(q) for q in ((x + 1, y), (x, y + 1), (x - 1, y), (x, y - 1))]
            mine = owner.get((x, y))
            if not mine:
                if any(around):
                    px[x, y] = INK + (255,)
                continue
            color = mine[2] if mine[0] in ROUTE else shade(mine[2], -0.4)
            ahead = [q for q in around[:2] if q and q[0] != mine[0]]
            if any(q[1] != mine[1] for q in ahead):
                color = INK
            elif ahead:
                color = shade(mine[2], -0.5)
            elif not around[3] or not around[2]:
                color = shade(color, 0.3)
            px[x, y] = color + (255,)
    out.save(UI / "brazil_small.png", optimize=True)


def make_states(masks):
    pieces = {uf: masks[uf].crop(masks[uf].getbbox()) for uf in ROUTE}
    sheet_w, x, y, shelf, meta = 512, 0, 0, 0, {}
    for uf in sorted(pieces, key=lambda u: -pieces[u].height):
        w, h = pieces[uf].size
        if x + w > sheet_w:
            x, y, shelf = 0, y + shelf + 1, 0
        box = masks[uf].getbbox()
        center = [round(v) for v in place(ROUTE[uf])]
        if not masks[uf].getpixel(tuple(center)):
            raise SystemExit(f"{uf}: a capital {center} ficou fora do estado")
        meta[uf] = {"src": [x, y, w, h], "at": [box[0], box[1]], "center": center}
        x += w + 1
        shelf = max(shelf, h)
    sheet = Image.new("RGBA", (sheet_w, y + shelf), (255, 255, 255, 0))
    for uf, piece in pieces.items():
        sheet.paste((255, 255, 255, 255), tuple(meta[uf]["src"][:2]), piece)
    sheet.save(UI / "brazil_states.png", optimize=True)
    lines = [f'\t"{uf}": {json.dumps(meta[uf])}' for uf in ROUTE]
    (ROOT / "data/brazil_map.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")


def make_labels(masks):
    """Lugar da sigla: o mais longe possível das divisas e da capital."""
    half = (LABEL[0] // 2, LABEL[1] // 2)
    lines = []
    for uf, mask in masks.items():
        if uf in OUTSIDE:
            at, line = OUTSIDE[uf]
            if not mask.getpixel(line):
                raise SystemExit(f"{uf}: o traço da sigla não chega ao estado")
            lines.append(f'\t"{uf}": {json.dumps({"at": at, "line": line})}')
            continue
        # O mínimo no espaço da sigla só é 255 quando ela cabe inteira.
        room = {}
        inner = mask
        for grown in range(0, 13):
            fits = inner
            for axis in (0, 1):
                fits = slide_min(fits, half[axis], axis)
            box = fits.getbbox()
            if not box:
                break
            px = fits.load()
            for y in range(box[1], box[3]):
                for x in range(box[0], box[2]):
                    if px[x, y]:
                        room[x, y] = grown
            inner = inner.filter(ImageFilter.MinFilter(3))
        if not room:
            raise SystemExit(f"{uf}: a sigla não cabe no estado")
        capital = place(ROUTE[uf]) if uf in ROUTE else None
        middle = [sum(p[k] for p in room) / len(room) for k in (0, 1)]

        def score(p):
            far = min(18, math.dist(p, capital)) if capital else 0
            return room[p] * 2 + far * 1.5 - math.dist(p, middle) * 0.1

        lines.append(f'\t"{uf}": {json.dumps({"at": max(sorted(room), key=score)})}')
    (ROOT / "data/brazil_labels.json").write_text("{\n" + ",\n".join(lines) + "\n}\n")


def slide_min(mask, reach, axis):
    """Mínimo de cada ponto com os vizinhos até [reach] num eixo (0 = x)."""
    out = mask
    for d in range(-reach, reach + 1):
        moved = Image.new("L", mask.size)
        moved.paste(mask, (d, 0) if axis == 0 else (0, d))
        out = ImageChops.darker(out, moved)
    return out


def make_plane():
    """Avião de carga da equipe visto de cima, em 4x e reduzido."""
    k = 4
    big = Image.new("RGBA", (56 * k, 56 * k))
    d = ImageDraw.Draw(big)

    def poly(pts, c):
        d.polygon([(x * k, y * k) for x, y in pts], fill=c)

    white, gray, red = (236, 240, 246), (166, 178, 196), (214, 52, 44)
    for s in (1, -1):  # asas e cauda, espelhadas no eixo
        def m(pts):
            return [(x, 28 + s * y) for x, y in pts]
        poly(m([(34, 2), (26, 25), (18, 25), (24, 2)]), white if s < 0 else gray)
        poly(m([(24, 19), (20, 25), (18, 25), (21, 19)]), red)
        poly(m([(9, 2), (5, 11), (1, 11), (3, 2)]), white if s < 0 else gray)
        for x, y in ((30, 9), (27, 16)):
            poly(m([(x - 3, y - 2), (x + 4, y - 2), (x + 4, y + 2), (x - 3, y + 2)]), (92, 104, 128))
            poly(m([(x + 4, y - 4), (x + 5, y - 4), (x + 5, y + 4), (x + 4, y + 4)]), (214, 226, 238))
    d.rounded_rectangle((2 * k, 24 * k, 52 * k, 32 * k), 4 * k, fill=white)
    d.rectangle((4 * k, 29 * k, 48 * k, 31 * k), fill=gray)
    d.rectangle((4 * k, 27 * k, 40 * k, 28 * k), fill=red)
    poly([(45, 25), (49, 26), (49, 30), (45, 31)], (44, 66, 104))
    small = big.resize((56, 56), Image.BOX)
    p = small.load()
    out = Image.new("RGBA", (112, 56))
    o = out.load()
    solid = {(x, y) for x in range(56) for y in range(56) if p[x, y][3] > 120}
    for x in range(56):
        for y in range(56):
            if (x, y) in solid:
                o[x, y] = p[x, y][:3] + (255,)
                o[x + 56, y] = (255, 255, 255, 255)
            elif any(q in solid for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
                o[x, y] = INK + (255,)
    out.save(UI / "travel_plane.png", optimize=True)


if __name__ == "__main__":
    state_masks = make_map()
    make_regions(state_masks)
    make_small(state_masks)
    make_states(state_masks)
    make_labels(state_masks)
    make_plane()
    print("ok: brazil_map.png, brazil_regions.png, brazil_small.png, brazil_states.png e travel_plane.png")
