#!/usr/bin/env python3
"""Gera a arte do cenário da oficina (Workshop): a parede, os objetos, a
mecânica e o carro que fica no elevador.

Os carros saem dos mesmos modelos 3D de make_cars.py, de lado como em
make_car_sides.py, já no tamanho em que aparecem. O painel de ferramentas, a
bancada, os pneus e o extintor são os da garagem de make_garage.py.

Saídas, em game/assets/sprites:
  workshop_cars.png      um carro por linha, de lado, com a frente à esquerda
  workshop_mechanic.png  mecânica: calada, falando e dois quadros trabalhando
  workshop_props.png     objetos, nas posições de PROPS (repetidas em workshop.gd)
  workshop_wall.png      parede de blocos, que se repete na horizontal

Uso: python3 tools/art/make_workshop.py
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_car_spin as spin  # noqa: E402
import make_cars as mc  # noqa: E402
import make_garage as mg  # noqa: E402

OUT = mg.OUT
CAR = (156, 54)
CAR_ANCHOR = (78, 46)  # centro do carro no chão
CAR_PPM = 28.0  # pixels por metro

MECHANIC = (34, 50)
INK = mg.INK
SKIN, SKIN_LO = "#8f5a3a", "#6d412a"
HAIR = "#1d1310"
CAP, CAP_LO = "#ffc726", "#d99a12"
SUIT, SUIT_HI, SUIT_LO = "#3f5f7a", "#5c82a1", "#2a4257"
SHIRT = "#e6e2d6"
GLOVE, BOOT = "#c9702f", "#20222a"
STEEL, STEEL_LO = "#d5dbe0", "#7d8792"

WALL = (36, 123)
DADO = 72  # altura em que começa o barrado escuro

# Nome: (x, y, largura, altura) no atlas.
PROPS = {
    "tools": (0, 0, 57, 33),
    "bench": (58, 0, 61, 42),
    "tires": (120, 0, 27, 37),
    "extinguisher": (148, 0, 11, 20),
    "drum": (0, 43, 22, 30),
    "hook": (24, 43, 15, 19),
    "bucket": (40, 43, 26, 30),
    "paint": (67, 43, 26, 30),
}


def cars():
    fw, fh = CAR
    mc.FW, mc.FH, mc.ANCHOR, mc.BASE_WIDTH = fw, fh, CAR_ANCHOR, CAR_PPM * 2
    mc.PITCH, mc.CAM_DIST = np.radians(5), 14.0
    sheet = np.zeros((fh * len(mc.MODELS), fw, 4), np.uint8)
    for row, (name, build) in enumerate(mc.MODELS):
        mc._bias = mc.SHADE_BIAS.get(name, 0.0)
        mesh = build(0.0)[0]
        mc.lower_body(mesh)
        spin.center_mesh(mesh)
        sheet[row * fh : (row + 1) * fh] = mc.render(mesh, -90.0)
    return Image.fromarray(sheet, "RGBA")


def outline(img):
    """Contorno de um pixel em volta de tudo."""
    out = np.array(img)
    alpha = out[:, :, 3] > 0
    grown = alpha.copy()
    grown[1:] |= alpha[:-1]
    grown[:-1] |= alpha[1:]
    grown[:, 1:] |= alpha[:, :-1]
    grown[:, :-1] |= alpha[:, 1:]
    out[grown & ~alpha] = (*INK, 255)
    return Image.fromarray(out, "RGBA")


def mechanic(talking=False, swing=-1):
    """Virada para o carro, à direita. [swing] 0 ou 1 = quadro do trabalho."""
    img = Image.new("RGBA", MECHANIC, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def r(x, y, w, h, color):
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=color)

    # Botas e pernas do macacão.
    r(9, 45, 7, 3, BOOT)
    r(16, 45, 7, 3, BOOT)
    r(9, 32, 6, 13, SUIT)
    r(16, 32, 6, 13, SUIT)
    r(9, 32, 1, 13, SUIT_HI)
    r(14, 33, 2, 12, SUIT_LO)
    r(20, 32, 2, 13, SUIT_LO)
    r(10, 38, 4, 3, SUIT_LO)  # joelheira
    # Camiseta, peito do macacão, alças e cinto de ferramentas.
    r(9, 16, 13, 17, SHIRT)
    r(10, 21, 11, 12, SUIT)
    r(20, 21, 1, 12, SUIT_LO)
    r(11, 16, 2, 5, SUIT_HI)
    r(18, 16, 2, 5, SUIT_HI)
    r(13, 23, 5, 4, SUIT_LO)
    r(13, 23, 5, 1, CAP)
    r(9, 31, 13, 2, "#5a3a22")
    r(9, 33, 3, 4, "#7a5230")
    r(10, 30, 1, 3, STEEL)
    # Braço de trás, na cintura.
    r(6, 17, 3, 6, SHIRT)
    r(5, 23, 3, 5, SKIN)
    r(6, 28, 4, 3, GLOVE)
    # Braço da frente com a chave.
    if swing < 0:
        r(22, 17, 3, 6, SHIRT)
        r(23, 23, 3, 5, SKIN)
        r(23, 28, 4, 3, GLOVE)
        r(24, 31, 2, 9, STEEL)
        r(23, 40, 4, 2, STEEL)
        r(23, 42, 1, 2, STEEL)
        r(26, 42, 1, 2, STEEL)
        r(25, 32, 1, 8, STEEL_LO)
    else:
        y = 14 if swing == 0 else 20
        r(21, 17, 4, 4, SHIRT)
        r(24, y + 1 if swing == 0 else 18, 4, 4, SKIN)
        r(27, y, 3, 4, GLOVE)
        r(30, y - 5, 2, 12, STEEL)
        r(29, y - 8, 1, 3, STEEL)
        r(32, y - 8, 1, 3, STEEL)
        r(29, y - 6, 4, 2, STEEL)
    # Pescoço, cabeça de perfil para a direita, rabo de cavalo e boné.
    r(13, 13, 5, 3, SKIN_LO)
    r(10, 5, 11, 9, SKIN)
    r(21, 9, 1, 2, SKIN)
    r(10, 5, 4, 7, HAIR)
    r(7, 7, 3, 8, HAIR)
    r(6, 9, 1, 5, HAIR)
    r(11, 13, 9, 1, SKIN_LO)
    r(14, 9, 1, 2, SKIN_LO)  # orelha
    r(17, 8, 1, 2, INK)
    r(20, 8, 1, 2, INK)
    r(16, 7, 2, 1, HAIR)
    r(20, 7, 1, 1, HAIR)
    if talking:
        r(17, 11, 4, 2, "#5a1c1c")
        r(17, 11, 4, 1, "#eef3f7")
    else:
        r(17, 12, 3, 1, "#5a2a20")
    r(10, 1, 11, 5, CAP)
    r(11, 0, 8, 1, CAP)
    r(10, 5, 14, 1, CAP_LO)
    r(20, 4, 4, 1, CAP)
    return outline(img)


def from_garage(draw, area):
    img = Image.new("RGBA", (mg.W, mg.H), (0, 0, 0, 0))
    draw(ImageDraw.Draw(img))
    return img.crop(area)


def drum(d, x, y):
    base, hi, lo = (170, 62, 38), (214, 104, 70), (108, 36, 24)
    d.rounded_rectangle([x, y, x + 21, y + 29], 2, fill=base, outline=INK)
    d.rectangle([x + 3, y + 2, x + 5, y + 27], fill=hi)
    d.rectangle([x + 16, y + 2, x + 20, y + 27], fill=lo)
    for rib in (9, 19):
        d.line([(x + 1, y + rib), (x + 20, y + rib)], fill=lo)
        d.line([(x + 1, y + rib + 1), (x + 20, y + rib + 1)], fill=hi)
    d.line([(x + 2, y + 1), (x + 19, y + 1)], fill=hi)
    # Gota de óleo no rótulo.
    d.rectangle([x + 7, y + 11, x + 14, y + 18], fill=(230, 226, 214))
    d.polygon([(x + 10, y + 12), (x + 8, y + 16), (x + 13, y + 16), (x + 11, y + 12)], fill=INK)
    d.line([(x + 9, y + 17), (x + 12, y + 17)], fill=INK)


def hook(d, x, y):
    """Moitão da talha, amarelo, com o gancho de aço."""
    d.rectangle([x + 2, y, x + 12, y + 9], fill=(255, 199, 38), outline=INK)
    d.line([(x + 3, y + 1), (x + 11, y + 1)], fill=(255, 232, 140))
    d.rectangle([x + 3, y + 7, x + 11, y + 8], fill=(217, 154, 18))
    d.rectangle([x + 6, y + 3, x + 8, y + 5], fill=INK)
    for px, py in ((7, 10), (7, 11), (8, 12), (9, 13), (9, 14), (8, 15), (7, 16), (6, 16), (5, 15)):
        d.rectangle([x + px - 1, y + py, x + px + 1, y + py + 1], fill=INK)
    for px, py in ((7, 10), (7, 11), (8, 12), (9, 13), (9, 14), (8, 15), (7, 16), (6, 16), (5, 15)):
        d.point((x + px, y + py), fill=(213, 219, 224))


def bucket(d, x, y):
    """Lata de tinta pendurada pela alça; a tinta vai à parte (paint)."""
    d.arc([x + 3, y, x + 22, y + 22], 180, 360, fill=INK, width=3)
    d.arc([x + 4, y + 1, x + 21, y + 21], 180, 360, fill=(157, 166, 176), width=1)
    d.rectangle([x + 1, y + 10, x + 24, y + 29], fill=(150, 159, 170), outline=INK)
    d.rectangle([x + 4, y + 12, x + 6, y + 28], fill=(213, 219, 224))
    d.rectangle([x + 19, y + 12, x + 23, y + 28], fill=(98, 107, 119))
    d.rectangle([x, y + 9, x + 25, y + 12], fill=(190, 198, 206), outline=INK)


def paint(d, x, y):
    """Tinta em branco, tingida pelo jogo: boca da lata, pingos e rótulo."""
    white, shade = (255, 255, 255), (200, 200, 200)
    d.rectangle([x + 1, y + 10, x + 24, y + 11], fill=white)
    for px, length in ((3, 5), (7, 9), (8, 9), (12, 4), (16, 7), (17, 7), (21, 5)):
        d.line([(x + px, y + 10), (x + px, y + 10 + length)], fill=white)
    d.rectangle([x + 4, y + 21, x + 21, y + 26], fill=white)
    d.line([(x + 4, y + 26), (x + 21, y + 26)], fill=shade)


def props():
    img = Image.new("RGBA", (160, 74), (0, 0, 0, 0))
    img.paste(from_garage(mg.tools, (20, 34, 77, 67)), PROPS["tools"][:2])
    img.paste(from_garage(mg.bench, (14, 66, 75, 108)), PROPS["bench"][:2])
    img.paste(from_garage(mg.right_side, (210, 72, 237, 109)), PROPS["tires"][:2])
    img.paste(from_garage(mg.right_side, (199, 53, 210, 73)), PROPS["extinguisher"][:2])
    d = ImageDraw.Draw(img)
    for name, draw in (("drum", drum), ("hook", hook), ("bucket", bucket), ("paint", paint)):
        draw(d, *PROPS[name][:2])
    return img


def wall():
    """Blocos de concreto pintados: claros em cima, barrado escuro embaixo."""
    w, h = WALL
    img = Image.new("RGB", WALL)
    d = ImageDraw.Draw(img)
    for row, y in enumerate(range(0, h, 9)):
        # A luz vem do alto: cada fiada é um pouco mais escura que a de cima.
        fade = 1.0 - 0.022 * row
        low = y >= DADO
        face = (52, 72, 82) if low else (112, 120, 124)
        face = tuple(int(v * fade) for v in face)
        joint = tuple(int(v * 0.84) for v in face)
        light = tuple(min(255, int(v * 1.07)) for v in face)
        d.rectangle([0, y, w - 1, y + 8], fill=face)
        d.line([(0, y + 8), (w - 1, y + 8)], fill=joint)
        for x in ((8, 26) if row % 2 else (17, 35)):
            d.line([(x, y), (x, y + 8)], fill=joint)
        d.line([(0, y), (w - 1, y)], fill=light)
    d.rectangle([0, h - 5, w - 1, h - 1], fill=(30, 34, 42))
    d.line([(0, h - 5), (w - 1, h - 5)], fill=(66, 74, 86))
    return img


def main():
    cars().save(OUT / "workshop_cars.png", optimize=True)
    poses = [mechanic(), mechanic(talking=True), mechanic(swing=0), mechanic(swing=1)]
    sheet = Image.new("RGBA", (MECHANIC[0] * len(poses), MECHANIC[1]))
    for i, pose in enumerate(poses):
        sheet.paste(pose, (i * MECHANIC[0], 0))
    sheet.save(OUT / "workshop_mechanic.png", optimize=True)
    props().save(OUT / "workshop_props.png", optimize=True)
    wall().save(OUT / "workshop_wall.png", optimize=True)


if __name__ == "__main__":
    main()
