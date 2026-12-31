#!/usr/bin/env python3
"""Gera o corpo dos pilotos em pé ao lado do carro (PilotSprite): boxes, desafio
e fichas dos rivais.

O macacão usa as cores-marcador de make_cars.py, que o jogo pinta na cor do
carro. A cabeça é a de make_avatars.py com metade do tamanho, numa folha à parte
e na mesma ordem de avatars.json; ela entra por cima da gola.

Saídas:
  game/assets/sprites/pilot_bodies.png  capacete debaixo do braço e braços cruzados
  game/assets/sprites/pilot_heads.png   uma cabeça por coluna

Uso: python3 tools/art/make_pilots.py
"""
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_avatars as ma  # noqa: E402
from make_interview import B, GLOVE, GLOVE_HI, GLOVE_LO, PAD, SHADE, WHITE, outlined  # noqa: E402

BODY = (44, 50)
CX = 21
BOOT, BOOT_HI = "#1c1f28", "#3d4352"


def base(d):
    """Pernas, tronco e gola, de frente e com a luz da esquerda."""
    # Pernas: a esquerda da tela sustenta o peso, a outra abre um pouco.
    d.polygon([(CX - 9, 21), (CX, 21), (CX - 1, 44), (CX - 8, 44)], fill=B[2])
    d.polygon([(CX, 21), (CX + 9, 21), (CX + 11, 44), (CX + 4, 44)], fill=B[3])
    d.line([(CX - 8, 23), (CX - 7, 43)], fill=B[1])
    d.line([(CX + 2, 25), (CX + 5, 43)], fill=B[2])
    d.line([(CX, 24), (CX, 28)], fill=B[4])
    d.line([(CX - 7, 34), (CX - 3, 34)], fill=B[3])
    d.line([(CX + 5, 34), (CX + 8, 34)], fill=B[4])
    # Botas.
    d.rounded_rectangle([CX - 10, 43, CX - 1, 47], 1, fill=BOOT)
    d.rounded_rectangle([CX + 4, 43, CX + 13, 47], 1, fill=BOOT)
    d.line([(CX - 8, 44), (CX - 4, 44)], fill=BOOT_HI)
    d.line([(CX + 6, 44), (CX + 9, 44)], fill=BOOT_HI)
    # Tronco, mais largo nos ombros.
    d.polygon([(CX - 5, 3), (CX - 12, 5), (CX - 12, 10), (CX - 9, 21), (CX + 9, 21), (CX + 12, 10), (CX + 12, 5), (CX + 5, 3)], fill=B[2])
    d.polygon([(CX - 5, 3), (CX - 12, 5), (CX - 12, 10), (CX - 9, 21), (CX - 7, 21), (CX - 9, 8)], fill=B[1])
    d.polygon([(CX + 7, 4), (CX + 12, 5), (CX + 12, 10), (CX + 9, 21), (CX + 6, 21), (CX + 8, 9)], fill=B[3])
    # Gola, zíper, emblema, faixa do peito e cinto.
    d.polygon([(CX - 6, 2), (CX + 6, 2), (CX + 2, 7), (CX - 2, 7)], fill=B[3])
    d.line([(CX, 6), (CX, 20)], fill=B[4])
    d.rectangle([CX - 8, 7, CX - 4, 8], fill="#ffc726")
    d.rectangle([CX - 10, 11, CX + 10, 13], fill=WHITE)
    d.rectangle([CX + 6, 11, CX + 10, 13], fill=SHADE)
    d.rectangle([CX - 9, 20, CX + 9, 21], fill=PAD)
    d.rectangle([CX - 1, 20, CX + 1, 21], fill=SHADE)


def arm(d, points, color, light):
    d.line(points, fill=color, width=5, joint="curve")
    d.line([(x - 1, y) for x, y in points], fill=light)


def body(pose):
    img = Image.new("RGBA", BODY, (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    base(d)
    if pose == "helmet":
        # Braço solto, um pouco afastado do corpo.
        limb = layer()
        e = ImageDraw.Draw(limb)
        arm(e, [(CX - 12, 7), (CX - 14, 15), (CX - 14, 22)], B[2], B[1])
        e.rounded_rectangle([CX - 17, 22, CX - 12, 27], 1, fill=GLOVE)
        e.line([(CX - 16, 23), (CX - 16, 25)], fill=GLOVE_HI)
        img.alpha_composite(outlined(limb))
        # Capacete preso entre o braço e o quadril.
        limb = layer()
        e = ImageDraw.Draw(limb)
        e.rounded_rectangle([CX + 5, 13, CX + 18, 26], 5, fill=WHITE)
        e.rectangle([CX + 15, 17, CX + 18, 24], fill=SHADE)
        e.rectangle([CX + 10, 13, CX + 12, 16], fill=B[2])
        e.rounded_rectangle([CX + 6, 17, CX + 16, 21], 1, fill="#1b2436")
        e.line([(CX + 8, 18), (CX + 11, 18)], fill="#6f8fb8")
        e.line([(CX + 8, 25), (CX + 15, 25)], fill=SHADE)
        img.alpha_composite(outlined(limb))
        limb = layer()
        e = ImageDraw.Draw(limb)
        arm(e, [(CX + 13, 7), (CX + 17, 14), (CX + 17, 20)], B[3], B[2])
        e.rounded_rectangle([CX + 11, 22, CX + 18, 26], 1, fill=GLOVE)
        for y in (23, 25):
            e.line([(CX + 11, y), (CX + 15, y)], fill=GLOVE_LO)
        img.alpha_composite(outlined(limb))
    else:
        for side, color, light in ((-1, B[2], B[1]), (1, B[3], B[2])):
            limb = layer()
            arm(ImageDraw.Draw(limb), [(CX + side * 12, 7), (CX + side * 14, 14)], color, light)
            img.alpha_composite(outlined(limb))
        limb = layer()
        e = ImageDraw.Draw(limb)
        e.line([(CX + 14, 15), (CX - 6, 17)], fill=B[3], width=5)
        e.rounded_rectangle([CX - 10, 14, CX - 5, 19], 1, fill=GLOVE)
        img.alpha_composite(outlined(limb))
        limb = layer()
        e = ImageDraw.Draw(limb)
        e.line([(CX - 14, 15), (CX + 6, 13)], fill=B[2], width=5)
        e.line([(CX - 13, 13), (CX + 5, 11)], fill=B[1])
        e.rounded_rectangle([CX + 5, 10, CX + 10, 15], 1, fill=GLOVE)
        e.line([(CX + 6, 11), (CX + 8, 11)], fill=GLOVE_HI)
        img.alpha_composite(outlined(limb))
    return outlined(img)


def layer():
    return Image.new("RGBA", BODY, (0, 0, 0, 0))


def main():
    poses = ("helmet", "crossed")
    bodies = Image.new("RGBA", (BODY[0] * len(poses), BODY[1]))
    for i, pose in enumerate(poses):
        bodies.paste(body(pose), (i * BODY[0], 0))
    bodies.save(ma.OUT / "pilot_bodies.png", optimize=True)
    ids = [entry["id"] for entry in json.loads(ma.DATA.read_text(encoding="utf-8"))["avatars"]]
    heads = Image.new("RGBA", (ma.SMALL * len(ids), ma.SMALL))
    for i, name in enumerate(ids):
        heads.paste(ma.small(ma.head(ma.LOOKS[name], "calm", 0), False), (i * ma.SMALL, 0))
    heads.save(ma.OUT / "pilot_heads.png", optimize=True)


if __name__ == "__main__":
    main()
