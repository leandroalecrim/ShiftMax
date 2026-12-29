"""Bichos típicos de cada região que atravessam a pista (RoadHazard.ANIMALS).

Gera:
  game/assets/sprites/typical/animals.png   atlas próprio: cada bicho parado e
                                            os 8 quadros do passo dele
  game/data/animal_sprites.json             região de cada desenho no atlas

De lado, virados para a direita (o jogo espelha), como os bichos de
make_scenery.py, de onde vêm a tela, os tons e o passo de quatro patas.

Uso: python3 tools/art/make_animals.py
"""
import json
import math
import random

import make_scenery as art
from make_scenery import INK, ROOT, Canvas, Bob, hexc, ramp

ATLAS = "animals"
SIZES = {  # Em pixels, na proporção de SceneryCatalog.TYPES.
    "goat": (62, 58), "armadillo": (52, 28),
    "tapir": (84, 53), "buffalo": (100, 69),
    "rhea": (58, 74), "seriema": (48, 54),
    "sheep": (60, 47), "horse": (96, 82),
}
# Quadris (x), altura do quadril, largura da perna, passo, altura do casco.
art.GAIT.update({
    "goat": ((0.2, 0.3, 0.55, 0.64), 0.62, 3, 0.13, 3),
    "armadillo": ((0.26, 0.36, 0.58, 0.67), 0.7, 3, 0.08, 0),
    "tapir": ((0.18, 0.29, 0.58, 0.68), 0.62, 6, 0.09, 2),
    "buffalo": ((0.16, 0.28, 0.58, 0.69), 0.6, 7, 0.09, 4),
    "sheep": ((0.24, 0.34, 0.58, 0.67), 0.68, 3, 0.1, 3),
    "horse": ((0.17, 0.27, 0.55, 0.64), 0.56, 5, 0.15, 4),
})
BIRDS = {  # Quadril (x, y), comprimento do passo e grossura da perna.
    "rhea": (0.42, 0.56, 0.2, 2),
    "seriema": (0.42, 0.56, 0.17, 1),
}


def legs(c, kind, near, far, hoof=None):
    """Pernas paradas ou no passo; devolve a tela do corpo."""
    if c.phase is not None:
        return art._walk(c, kind, c.w, c.h, near, far, hoof)
    hips, top, width, _, hoof_h = art.GAIT[kind]
    for i in (1, 3, 0, 2):
        x = c.w * hips[i]
        c.rect(x, c.h * top - 2, x + width - 1, c.h - 1, near if i in (0, 2) else far)
        if hoof_h:
            c.rect(x, c.h - hoof_h, x + width - 1, c.h - 1, hoof)
    return c


def bird_legs(c, kind, near, far):
    """Duas pernas finas, com o joelho dobrando para trás, como nas aves."""
    w, h = c.w, c.h
    hx, hy, stride, thick = BIRDS[kind]
    x0, y0, ground = w * hx, h * hy, h - 1
    for tone, turn, rest in ((far, 0.5, 0.05), (near, 0.0, -0.03)):
        if c.phase is None:
            foot, up = x0 + w * rest, 0.0
        else:
            a = math.tau * (c.phase + turn)
            foot, up = x0 + math.cos(a) * w * stride, max(0.0, -math.sin(a))
        y1 = ground - up * h * 0.14
        kx, ky = (x0 + foot) / 2 - w * (0.03 + 0.1 * up), (y0 + y1) / 2 - up * h * 0.03
        c.line(x0, y0, kx, ky, tone, thick + 1)
        c.line(kx, ky, foot, y1, tone, thick)
        c.line(foot, y1, foot + w * 0.08, y1, tone, 1)
    if c.phase is None:
        return c
    return Bob(c, 1 if math.cos(2 * math.tau * c.phase) > 0.0 else 0)


def oval(c, x, y, rx, ry, tones):
    """Elipse com luz do alto à esquerda (x, y, rx e ry em pixels)."""
    for py in range(int(y - ry), int(y + ry) + 1):
        for px in range(int(x - rx), int(x + rx) + 1):
            dx, dy = (px + 0.5 - x) / rx, (py + 0.5 - y) / ry
            if dx * dx + dy * dy <= 1.0:
                light = -dx * 0.3 - dy * 0.9
                c.set(px, py, tones[0 if light > 0.7 else 1 if light > 0.35 else 2 if light > -0.35 else 3])


def goat(c, w, h, rng):
    """Bode da caatinga: malhado, chifres para trás e barbicha."""
    fur, brown, horn = ramp(hexc("e8dcc6")), ramp(hexc("7a4a2c")), ramp(hexc("5a5048"))
    c = legs(c, "goat", brown[2], brown[4], horn[4])
    c.poly([(w * .12, h * .42), (w * .2, h * .36), (w * .6, h * .36), (w * .72, h * .42), (w * .7, h * .64), (w * .56, h * .7), (w * .24, h * .69), (w * .13, h * .6)], fur[2])
    c.poly([(w * .2, h * .36), (w * .6, h * .36), (w * .64, h * .42), (w * .16, h * .42)], fur[0])
    c.poly([(w * .2, h * .62), (w * .68, h * .6), (w * .56, h * .7), (w * .24, h * .69)], fur[3])
    c.poly([(w * .13, h * .42), (w * .3, h * .36), (w * .36, h * .5), (w * .26, h * .64), (w * .13, h * .6)], brown[2])
    c.poly([(w * .52, h * .38), (w * .66, h * .2), (w * .78, h * .24), (w * .73, h * .58), (w * .6, h * .6)], brown[2])
    c.poly([(w * .52, h * .38), (w * .66, h * .2), (w * .7, h * .21), (w * .58, h * .42)], brown[1])
    c.poly([(w * .64, h * .16), (w * .78, h * .14), (w * .95, h * .3), (w * .92, h * .37), (w * .82, h * .37), (w * .68, h * .29)], brown[1])
    c.poly([(w * .84, h * .23), (w * .95, h * .3), (w * .92, h * .37), (w * .82, h * .37)], fur[1])
    c.poly([(w * .82, h * .36), (w * .89, h * .37), (w * .84, h * .48)], fur[3])
    c.line(w * .72, h * .15, w * .66, h * .05, horn[1], 2)
    c.line(w * .66, h * .05, w * .54, h * .05, horn[2], 2)
    c.poly([(w * .64, h * .2), (w * .67, h * .27), (w * .53, h * .29)], brown[3])
    c.rect(w * .8, h * .21, w * .82, h * .24, INK)
    c.poly([(w * .13, h * .44), (w * .04, h * .3), (w * .1, h * .3), (w * .19, h * .4)], brown[3])


def armadillo(c, w, h, rng):
    """Tatu: carapaça em cintas, focinho fino e rabo comprido."""
    shell, skin = ramp(hexc("a98d6c")), ramp(hexc("c9a184"))
    c = legs(c, "armadillo", skin[3], skin[4])
    c.line(w * .2, h * .62, w * .02, h * .9, shell[3], 2)
    cx, cy, rx, ry = w * .45, h * .78, w * .3, h * .7
    for x in range(int(cx - rx), int(cx + rx) + 1):
        u = (x - cx) / rx
        top = cy - ry * math.sqrt(max(0.0, 1 - u * u))
        for y in range(int(top), int(cy) + 1):
            t = (y - top) / max(1.0, cy - top)
            tone = 0 if t < .16 else 1 if t < .4 else 2 if t < .75 else 3
            if abs(u) < .55 and int((x - cx + t * 2) % 5) == 0:
                tone = 4  # Junta entre as cintas.
            elif abs(u) >= .55 and (x + y * 2) % 4 == 0:
                tone = min(4, tone + 1)
            c.set(x, y, shell[tone])
    c.poly([(w * .7, h * .44), (w * .8, h * .4), (w * .99, h * .72), (w * .96, h * .8), (w * .72, h * .78)], skin[2])
    c.poly([(w * .71, h * .42), (w * .8, h * .38), (w * .9, h * .56), (w * .76, h * .56)], shell[1])
    for x in (.7, .76):
        c.poly([(w * x, h * .46), (w * (x - .01), h * .12), (w * (x + .06), h * .18), (w * (x + .06), h * .44)], skin[3])
    c.rect(w * .85, h * .58, w * .87, h * .62, INK)


def tapir(c, w, h, rng):
    """Anta: corpo pesado, tromba curta caída e pontas das orelhas claras."""
    fur, pale = ramp(hexc("6b5444")), ramp(hexc("a88c74"))
    c = legs(c, "tapir", fur[3], fur[4], INK)
    oval(c, w * .24, h * .45, w * .19, h * .28, fur)
    oval(c, w * .56, h * .46, w * .2, h * .27, fur)
    c.poly([(w * .2, h * .18), (w * .6, h * .2), (w * .7, h * .5), (w * .6, h * .7), (w * .2, h * .7)], fur[2])
    c.poly([(w * .16, h * .22), (w * .24, h * .17), (w * .62, h * .2), (w * .66, h * .28), (w * .16, h * .28)], fur[1])
    c.poly([(w * .2, h * .62), (w * .64, h * .6), (w * .56, h * .73), (w * .26, h * .73)], fur[3])
    c.poly([(w * .56, h * .24), (w * .7, h * .12), (w * .82, h * .18), (w * .8, h * .5), (w * .64, h * .62)], fur[2])
    c.line(w * .56, h * .21, w * .71, h * .1, fur[4], 2)
    c.poly([(w * .7, h * .13), (w * .82, h * .15), (w * .97, h * .34), (w * .98, h * .52), (w * .93, h * .55), (w * .9, h * .46), (w * .78, h * .47), (w * .7, h * .36)], fur[1])
    c.poly([(w * .76, h * .37), (w * .9, h * .42), (w * .86, h * .5), (w * .74, h * .52)], pale[2])
    for x in (.67, .73):
        c.rect(w * x, h * .04, w * x + 3, h * .16, fur[3])
        c.rect(w * x, h * .02, w * x + 3, h * .05, pale[0])
    c.rect(w * .83, h * .25, w * .845, h * .29, INK)
    c.rect(w * .05, h * .36, w * .07, h * .46, fur[4])


def buffalo(c, w, h, rng):
    """Búfalo do Marajó: preto, giba baixa e chifres largos curvados."""
    hide, horn = ramp(hexc("4b4852")), ramp(hexc("b9ad98"))
    c = legs(c, "buffalo", hide[3], hide[4], INK)
    c.poly([(w * .07, h * .36), (w * .14, h * .25), (w * .4, h * .28), (w * .58, h * .18), (w * .72, h * .26), (w * .76, h * .55), (w * .64, h * .72), (w * .22, h * .72), (w * .1, h * .6)], hide[2])
    c.poly([(w * .1, h * .3), (w * .14, h * .25), (w * .4, h * .28), (w * .58, h * .18), (w * .7, h * .24), (w * .6, h * .3), (w * .4, h * .37), (w * .12, h * .35)], hide[0])
    c.poly([(w * .14, h * .62), (w * .7, h * .6), (w * .64, h * .73), (w * .22, h * .73)], hide[4])
    c.line(w * .4, h * .42, w * .38, h * .6, hide[3], 1)
    c.line(w * .6, h * .34, w * .57, h * .6, hide[3], 1)
    c.poly([(w * .68, h * .27), (w * .84, h * .22), (w * .97, h * .5), (w * .95, h * .62), (w * .86, h * .62), (w * .74, h * .48)], hide[1])
    c.poly([(w * .87, h * .5), (w * .97, h * .5), (w * .95, h * .62), (w * .86, h * .62)], hide[4])
    c.rect(w * .93, h * .54, w * .94, h * .56, horn[3])
    c.poly([(w * .7, h * .3), (w * .74, h * .4), (w * .62, h * .43)], hide[3])
    for k in range(26):  # Chifre: sai da testa, desce e vira para cima e para trás.
        t = k / 25
        x = w * (.8 - .27 * t)
        y = h * (.24 + .12 * math.sin(math.pi * t) - .15 * t * t)
        c.rect(x, y, x + 1, y + (3 if t < .6 else 1), horn[1 if t < .5 else 2])
    c.rect(w * .85, h * .33, w * .865, h * .37, (240, 232, 210))
    c.line(w * .07, h * .36, w * .04, h * .68, hide[3], 2)
    c.rect(w * .03, h * .66, w * .055, h * .76, INK)


def rhea(c, w, h, rng):
    """Ema: corpo em almofada de penas cinzentas e pescoço comprido."""
    plume, neck, leg = ramp(hexc("9a8f86")), ramp(hexc("b8aa98")), ramp(hexc("a08a6a"))
    c = bird_legs(c, "rhea", leg[2], leg[4])
    oval(c, w * .38, h * .42, w * .34, h * .19, plume)
    c.poly([(w * .06, h * .38), (w * .3, h * .28), (w * .34, h * .56), (w * .1, h * .62), (w * .02, h * .52)], plume[2])
    for k in range(11):  # Penas soltas.
        x, y = w * (.06 + k * .05), h * (.36 + (k * 3 % 5) * .035)
        c.line(x, y, x - w * .05, y + h * .11, plume[(0, 3, 1, 4)[k % 4]], 1)
    c.line(w * .64, h * .42, w * .74, h * .3, neck[3], 5)
    c.line(w * .74, h * .3, w * .72, h * .08, neck[2], 3)
    c.line(w * .72, h * .3, w * .7, h * .1, neck[0], 1)
    c.poly([(w * .6, h * .34), (w * .76, h * .3), (w * .7, h * .48), (w * .58, h * .52)], INK)
    c.poly([(w * .67, h * .03), (w * .8, h * .02), (w * .84, h * .07), (w * .8, h * .1), (w * .68, h * .11)], neck[1])
    c.poly([(w * .82, h * .05), (w * .97, h * .09), (w * .82, h * .1)], leg[3])
    c.rect(w * .77, h * .05, w * .79, h * .065, INK)


def seriema(c, w, h, rng):
    """Seriema: topete espetado, bico vermelho, pernas altas e rabo listrado."""
    plume, dark, red = ramp(hexc("a5937e")), ramp(hexc("5c4a3c")), ramp(hexc("d5482e"))
    c = bird_legs(c, "seriema", red[2], red[4])
    c.poly([(w * .26, h * .38), (w * .3, h * .5), (w * .02, h * .66), (w * .0, h * .56)], dark[2])
    c.line(w * .08, h * .56, w * .11, h * .64, plume[0], 2)
    oval(c, w * .42, h * .44, w * .22, h * .14, plume)
    c.poly([(w * .24, h * .38), (w * .5, h * .36), (w * .46, h * .5), (w * .2, h * .52)], dark[1])
    for k in range(4):
        c.line(w * (.24 + k * .06), h * .4, w * (.21 + k * .06), h * .5, dark[3], 1)
    c.poly([(w * .5, h * .38), (w * .62, h * .16), (w * .72, h * .18), (w * .66, h * .46), (w * .56, h * .54)], plume[1])
    c.poly([(w * .64, h * .2), (w * .72, h * .18), (w * .66, h * .46), (w * .6, h * .52)], plume[0])
    c.poly([(w * .6, h * .12), (w * .72, h * .09), (w * .78, h * .14), (w * .74, h * .21), (w * .62, h * .21)], plume[2])
    c.poly([(w * .76, h * .13), (w * .95, h * .18), (w * .9, h * .22), (w * .75, h * .2)], red[2])
    for x, y in ((.7, .0), (.78, .01), (.62, .02)):
        c.line(w * .72, h * .11, w * x, h * y, dark[2], 1)
    c.rect(w * .7, h * .13, w * .73, h * .15, INK)


def sheep(c, w, h, rng):
    """Ovelha: lã em tufos e cara escura."""
    wool, face = ramp(hexc("ece6d8")), ramp(hexc("4a4040"))
    c = legs(c, "sheep", face[2], face[4], INK)
    for x, y, r in ((.2, .44, .13), (.32, .3, .13), (.46, .26, .13), (.6, .32, .13), (.66, .46, .12), (.3, .56, .13), (.46, .58, .13), (.58, .56, .12), (.44, .43, .17)):
        c.ball(w * x, h * y, w * r, wool, rng, .1)
    for _ in range(26):
        x, y = w * rng.uniform(.14, .68), h * rng.uniform(.18, .66)
        c.line(x, y, x + 2, y, wool[3 if y > h * .42 else 1])
    c.poly([(w * .7, h * .24), (w * .82, h * .2), (w * .97, h * .44), (w * .92, h * .54), (w * .82, h * .52), (w * .7, h * .4)], face[2])
    c.poly([(w * .72, h * .25), (w * .82, h * .2), (w * .9, h * .32), (w * .84, h * .32)], face[0])
    c.ball(w * .73, h * .2, w * .08, wool)
    c.poly([(w * .7, h * .28), (w * .74, h * .35), (w * .6, h * .4)], face[3])
    c.rect(w * .85, h * .33, w * .87, h * .36, (240, 236, 226))
    c.ball(w * .09, h * .42, w * .05, wool)


def horse(c, w, h, rng):
    """Cavalo crioulo: baio, com crina, rabo e canelas escuras."""
    coat, dark = ramp(hexc("b8803e")), ramp(hexc("33241e"))
    c = legs(c, "horse", coat[3], dark[1], dark[4])
    c.poly([(w * .1, h * .4), (w * .16, h * .32), (w * .3, h * .33), (w * .56, h * .32), (w * .7, h * .36), (w * .7, h * .54), (w * .6, h * .62), (w * .4, h * .6), (w * .22, h * .63), (w * .11, h * .54)], coat[2])
    c.poly([(w * .12, h * .37), (w * .16, h * .32), (w * .3, h * .33), (w * .56, h * .32), (w * .6, h * .38), (w * .3, h * .4)], coat[0])
    c.poly([(w * .2, h * .57), (w * .66, h * .54), (w * .6, h * .62), (w * .4, h * .6), (w * .22, h * .63)], coat[3])
    c.poly([(w * .54, h * .34), (w * .68, h * .1), (w * .79, h * .14), (w * .74, h * .3), (w * .7, h * .48), (w * .6, h * .48)], coat[2])
    c.poly([(w * .72, h * .16), (w * .79, h * .14), (w * .74, h * .3), (w * .7, h * .48), (w * .67, h * .4)], coat[3])
    c.poly([(w * .69, h * .08), (w * .79, h * .07), (w * .96, h * .25), (w * .95, h * .32), (w * .88, h * .33), (w * .78, h * .22), (w * .7, h * .19)], coat[1])
    c.poly([(w * .89, h * .21), (w * .96, h * .25), (w * .95, h * .32), (w * .88, h * .33)], dark[1])
    c.line(w * .8, h * .1, w * .89, h * .2, (240, 234, 222), 1)
    c.poly([(w * .53, h * .34), (w * .5, h * .3), (w * .64, h * .07), (w * .73, h * .05), (w * .7, h * .13), (w * .62, h * .28)], dark[2])
    c.poly([(w * .71, h * .09), (w * .72, 1), (w * .77, h * .08)], coat[2])
    c.rect(w * .8, h * .13, w * .815, h * .16, INK)
    c.poly([(w * .13, h * .36), (w * .07, h * .36), (w * .02, h * .55), (w * .03, h * .76), (w * .09, h * .7), (w * .11, h * .5)], dark[2])
    c.line(w * .07, h * .42, w * .05, h * .68, dark[0], 1)


def frame(kind, step):
    """Quadro [step] do passo de um bicho (None = parado)."""
    c = Canvas(*SIZES[kind])
    c.phase = None if step is None else step / art.GAIT_FRAMES
    globals()[kind](c, c.w, c.h, random.Random(kind))
    c.outline()
    return c


def main():
    sprites = {}
    for kind in SIZES:
        sprites[kind] = frame(kind, None)
        for i in range(art.GAIT_FRAMES):
            sprites[f"{kind}_walk{i}"] = frame(kind, i)
    regions = art.pack(sprites, ROOT / f"assets/sprites/typical/{ATLAS}.png", ATLAS)
    lines = ",\n".join(f"\t{json.dumps(k)}: {json.dumps(r)}" for k, r in sorted(regions.items()))
    (ROOT / "data/animal_sprites.json").write_text("{\n" + lines + "\n}\n")


if __name__ == "__main__":
    main()
