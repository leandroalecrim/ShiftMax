#!/usr/bin/env python3
"""Gera os pedestres de guarda-chuva (pixel art original), para dias de chuva.

Saída: game/assets/sprites/umbrellas.png, uma grade de células de 72x100 pixels:
  linhas 0 a 3   cada pessoa de scenery_people.py com o braço erguido: parada e,
                 em seguida, os 8 quadros da corrida
  linhas 4 a 7   o guarda-chuva de cada uma: fechado, meio aberto, aberto,
                 torcido pelo vento e virado do avesso

O guarda-chuva é um desenho à parte, preso pela mão: o jogo (Umbrella) o inclina
em volta de HOLD. As medidas aqui e lá têm de ser as mesmas.

Uso: python3 tools/art/make_umbrellas.py
"""
import math

from PIL import Image

import scenery_people
from make_scenery import GAIT_FRAMES, ROOT, Canvas, hexc, ramp, shade

CELL = (72, 100)
HOLD = (36, 56)  # Onde a mão segura, na célula do guarda-chuva.
RIM, TOP = 24, 6  # Altura da borda e do alto do pano aberto.
CLOTH = {  # Cores dos gomos, da frente para trás.
    "ped_fan": ("f4c81e", "1f9a50"),
    "ped_dress": ("8e4fc4", "b77ae0"),
    "ped_student": ("3fa9dc", "eef4f8"),
    "ped_office": ("3b3f4c", "3b3f4c"),
}
HALF = {0: 4.0, 1: 17.0, 2: 31.0}  # Meia largura do pano em cada estágio.
GORES = 6
TWISTED, INVERTED = 3, 4  # Estágios da ventania: meio virado e do avesso.
CUP = 27  # Fundo do pano virado do avesso.


def gore_at(u):
    """Gomo na posição u (-1 a 1) e quanto dele já passou (0 a 1)."""
    # Gomos vistos de lado: os da beirada são mais estreitos.
    angle = math.asin(max(-1.0, min(1.0, u))) / math.pi + 0.5
    gore = min(int(angle * GORES), GORES - 1)
    return gore, angle * GORES - gore


def blown(c, kind, stage):
    """Pano do avesso, como uma taça; no torcido, só o lado de trás virou."""
    tones = [ramp(hexc(h)) for h in CLOTH[kind]]
    rib = ramp(hexc("9aa3ad"))[4]
    half = 26
    for x in range(-half, half + 1):
        u = x / (half + 0.5)
        gore, within = gore_at(u)
        tone = tones[gore % 2]
        wave = 4.0 * math.sin(math.pi * within)
        if stage == TWISTED and x > 0:
            top = 14 + 18 * abs(u) ** 1.8
            bottom = 29 + 6 * abs(u) - wave
            inside = top
        else:
            top = 5 + 5 * (1.0 - abs(u)) + wave
            bottom = CUP - (CUP - 8) * abs(u) ** 1.9
            # Boca da taça: o lado de dentro aparece mais escuro.
            inside = top + 5.0 * math.sqrt(1.0 - u * u)
        for y in range(round(top), max(round(top), round(bottom)) + 1):
            level = 3 if y < inside else 1 if u < -0.2 else 2
            c.set(HOLD[0] + 0.5 + x, y, tone[level])
        if within * half < 1.6 and gore:
            for y in range(round(top), max(round(top), round(bottom)) + 1):
                c.set(HOLD[0] + 0.5 + x, y, rib)  # Varetas à mostra.


def umbrella(kind, stage):
    c = Canvas(*CELL)
    x0 = HOLD[0]
    metal, wood = ramp(hexc("9aa3ad")), ramp(hexc("6b3f22"))
    c.rect(x0, 3, x0 + 1, HOLD[1] + 4, metal[2])
    c.rect(x0 + 1, 3, x0 + 1, HOLD[1] + 4, metal[4])
    # Cabo em gancho.
    c.rect(x0, HOLD[1] - 3, x0 + 1, HOLD[1] + 9, wood[2])
    c.rect(x0 + 2, HOLD[1] + 9, x0 + 4, HOLD[1] + 10, wood[2])
    c.rect(x0 + 5, HOLD[1] + 6, x0 + 5, HOLD[1] + 9, wood[2])
    if stage in (TWISTED, INVERTED):
        blown(c, kind, stage)
        c.outline()
        return c
    half = HALF[stage]
    tones = [ramp(hexc(h)) for h in CLOTH[kind]]
    rim = {0: 36, 1: 32, 2: RIM}[stage]
    for x in range(int(-half), int(half) + 1):
        u = x / (half + 0.5)
        gore, within = gore_at(u)
        curve = math.sqrt(1.0 - u * u) if stage == 2 else 1.0 - abs(u) ** 1.3
        top = rim - (rim - TOP) * curve
        # Borda em ondas: o pano sobe entre as varetas.
        bottom = rim - 3.4 * math.sin(math.pi * within) * (stage > 0)
        tone = tones[gore % 2]
        for y in range(round(top), round(bottom) + 1):
            down = (y - TOP) / (rim - TOP)
            light = 1.0 - down * 0.8 - u * 0.7
            level = 0 if light > 1.15 else 1 if light > 0.75 else 2 if light > 0.1 else 3
            if stage and within * half < 1.6 and 0 < gore:
                level = min(level + 1, 4)  # Costura.
            c.set(x0 + 0.5 + x, y, tone[level])
    c.outline()
    return c


def person(kind, frame):
    c = Canvas(*CELL)
    c.phase = None if frame == 0 else (frame - 1) / GAIT_FRAMES
    scenery_people.draw(c, kind, *CELL, hexc, ramp, shade, umbrella=True)
    c.outline()
    return c


def main():
    kinds = list(scenery_people.PEOPLE)
    cells = {(i, f): person(k, f) for i, k in enumerate(kinds) for f in range(GAIT_FRAMES + 1)}
    cells.update({(len(kinds) + i, s): umbrella(k, s) for i, k in enumerate(kinds) for s in range(5)})
    # Dois pixels de folga, para as reduções não misturarem células.
    step = (CELL[0] + 2, CELL[1] + 2)
    img = Image.new("RGBA", (step[0] * (GAIT_FRAMES + 1), step[1] * len(kinds) * 2), (0, 0, 0, 0))
    for (row, col), c in cells.items():
        for y, line in enumerate(c.px):
            for x, p in enumerate(line):
                if p is not None:
                    img.putpixel((col * step[0] + x, row * step[1] + y), tuple(p) + (255,))
    img.save(ROOT / "assets/sprites/umbrellas.png")


if __name__ == "__main__":
    main()
