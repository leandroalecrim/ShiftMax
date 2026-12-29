#!/usr/bin/env python3
"""Gera a ambulância e o socorro de quem foi atropelado (pixel art original).

Saída: game/assets/sprites/rescue.png, com 2 pixels de folga entre os desenhos:
  y 0     ambulância vista por trás, 132x146: portas abertas e fechadas
  y 148   socorrista de lado, 72x100: parado e os 8 quadros empurrando a maca
  y 250   maca, 100x76: cada pessoa de scenery_people.py com o braço baixo e
          acenando

As medidas são as mesmas de Ambulance (game/scripts/road/ambulance.gd).

Uso: python3 tools/art/make_rescue.py
"""
from PIL import Image

import scenery_people
from make_scenery import GAIT_FRAMES, ROOT, Canvas, hexc, ramp, shade

VAN, MEDIC, BED = (132, 146), (72, 100), (100, 76)
WHITE, ORANGE, NAVY = ramp(hexc("eef1f4")), ramp(hexc("ef6a1f")), ramp(hexc("27406e"))
STEEL, GLASS, TIRE = ramp(hexc("9aa3ad")), ramp(hexc("3c5a78")), hexc("1c1d22")


def star(c, x, y, r):
    """Asterisco azul de seis pontas, o sinal de socorro."""
    for dx, dy in ((0, 1), (0.87, 0.5), (0.87, -0.5)):
        c.line(x - dx * r, y - dy * r, x + dx * r, y + dy * r, hexc("2f6fd0"), 4)


def van(opened):
    c = Canvas(*VAN)
    x0, x1 = 20, 111  # Carroceria.
    for wheel in (x0 + 5, x1 - 20):
        c.rect(wheel, 126, wheel + 15, 144, TIRE)
    # Teto arredondado e barra de luzes apagada (o jogo as acende).
    c.poly([(x0, 20), (x0 + 7, 9), (x1 - 7, 9), (x1, 20)], WHITE[0])
    c.rect(x0 + 13, 1, x1 - 13, 8, hexc("3a3e48"))
    c.rect(36, 1, 57, 7, hexc("8c2a26"))
    c.rect(74, 1, 95, 7, hexc("27508c"))
    c.rect(x0, 20, x1, 130, WHITE[2])
    c.rect(x0, 20, x0 + 5, 130, WHITE[1])
    c.rect(x1 - 6, 20, x1, 130, WHITE[3])
    c.rect(x0, 84, x1, 95, ORANGE[2])
    c.rect(x0, 84, x1, 85, ORANGE[1])
    c.rect(x0, 98, x1, 100, NAVY[2])
    for lamp in (x0 + 1, x1 - 5):
        c.rect(lamp, 104, lamp + 4, 116, hexc("d22f2a"))
        c.rect(lamp, 104, lamp + 4, 107, hexc("ffb02e"))
    # Vão das portas.
    d0, d1 = x0 + 9, x1 - 9
    if opened:
        c.rect(d0, 24, d1, 122, hexc("cfd9df"))
        c.rect(d0, 24, d1, 30, hexc("fff6d8"))  # Luz de dentro.
        c.rect(d0 + 14, 34, d1 - 14, 92, hexc("b4c1ca"))  # Fundo.
        c.rect(d0 + 24, 40, d1 - 24, 58, GLASS[2])
        c.rect(d0, 40, d0 + 12, 74, WHITE[3])  # Armários.
        c.rect(d1 - 12, 40, d1, 74, WHITE[3])
        for y in (51, 62):
            c.rect(d0, y, d0 + 12, y, STEEL[3])
            c.rect(d1 - 12, y, d1, y, STEEL[3])
        c.rect(d1 - 9, 77, d1 - 3, 92, hexc("2f8f6b"))  # Cilindro de oxigênio.
        c.poly([(d0 + 14, 92), (d1 - 14, 92), (d1, 122), (d0, 122)], STEEL[3])
        c.poly([(d0 + 24, 92), (d1 - 24, 92), (d1 - 16, 122), (d0 + 16, 122)], STEEL[2])
        # Portas viradas para fora, quase de perfil.
        for near, far in ((x0 + 6, 2), (x1 - 6, VAN[0] - 3)):
            c.poly([(near, 22), (far, 17), (far, 131), (near, 123)], WHITE[2 if far < near else 3])
            a, b = near + (far - near) * 0.25, near + (far - near) * 0.8
            c.poly([(a, 34), (b, 31), (b, 61), (a, 60)], GLASS[1])
            c.poly([(near, 84), (far, 84), (far, 97), (near, 95)], ORANGE[2])
    else:
        mid = (x0 + x1) // 2
        for a, b in ((d0, mid - 1), (mid + 1, d1)):
            c.rect(a, 24, b, 122, WHITE[1])
            c.rect(a, 24, a, 122, WHITE[4])
            c.rect(b, 24, b, 122, WHITE[4])
            c.rect(a, 84, b, 95, ORANGE[2])
            c.rect(a, 98, b, 100, NAVY[2])
            c.rect(a + 5, 32, b - 5, 56, GLASS[2])
            c.line(a + 8, 52, a + 20, 34, GLASS[0], 3)
            star(c, (a + b) / 2, 70, 9)
        c.rect(mid - 6, 104, mid - 3, 111, STEEL[3])
        c.rect(mid + 4, 104, mid + 7, 111, STEEL[3])
    c.rect(x0 - 2, 124, x1 + 2, 131, STEEL[2])
    c.rect(x0 - 2, 124, x1 + 2, 125, STEEL[0])
    for x in range(x0 + 2, x1, 14):
        c.rect(x, 127, x + 6, 130, hexc("f4c81e"))
    c.rect(55, 134, 77, 141, hexc("dfe4e8"))
    c.outline()
    return c


def medic(frame):
    c = Canvas(*MEDIC)
    c.phase = None if frame == 0 else (frame - 1) / GAIT_FRAMES
    scenery_people.draw(c, "medic", *MEDIC, hexc, ramp, shade, umbrella=True)
    # Faixas refletivas no macacão.
    for y in range(MEDIC[1]):
        for x in range(MEDIC[0]):
            if y in (44, 45, 52, 53) and c.px[y][x] in NAVY:
                c.px[y][x] = ORANGE[2] if y < 50 else hexc("dfe4e8")
    c.outline()
    return c


def bed(kind, waving):
    """Maca de lado, com a cabeça da pessoa atrás (à esquerda), recostada."""
    c = Canvas(*BED)
    look = scenery_people.PEOPLE[kind]
    skin, hair, top = (ramp(hexc(look[k])) for k in ("skin", "hair", "top"))
    limb = scenery_people._limb
    # Pés em X e rodas.
    c.line(24, 52, 74, 69, STEEL[3], 2)
    c.line(76, 52, 26, 69, STEEL[2], 2)
    for x in (24, 76):
        limb(c, (x, 71), (x, 71), 3.5, 3.5, TIRE)
        c.set(x, 71, STEEL[1])
    # Encosto erguido e colchão.
    c.poly([(10, 27), (16, 25), (37, 45), (33, 50)], hexc("d9822b"))
    c.rect(32, 45, 92, 50, hexc("d9822b"))
    c.rect(8, 51, 94, 53, STEEL[1])
    limb(c, (17, 28), (21, 33), 5, 5, WHITE[1])  # Travesseiro.
    limb(c, (28, 34), (42, 42), 6.5, 6.5, top[2])
    limb(c, (30, 32), (42, 39), 3.5, 3.5, top[1])
    # Cobertor.
    limb(c, (44, 42), (86, 44), 6.5, 4.0, WHITE[2])
    limb(c, (44, 40), (84, 42), 3.5, 2.0, WHITE[0])
    c.rect(43, 36, 46, 49, NAVY[1])
    limb(c, (87, 39), (87, 43), 3.0, 3.0, WHITE[1])
    # Cabeça, com um curativo na testa e um sorriso.
    if kind == "ped_dress":
        limb(c, (14, 17), (14, 17), 5, 5, hair[3])
    limb(c, (22, 22), (22, 22), 7.6, 7.6, hair[2])
    limb(c, (24.5, 23), (24.5, 23), 6.0, 6.0, skin[2])
    limb(c, (26, 22), (26, 22), 3.4, 3.4, skin[1])
    c.rect(20, 16, 28, 18, WHITE[0])
    c.rect(27, 21, 28, 22, (18, 20, 26))
    c.rect(26, 26, 28, 26, skin[4])
    if waving:
        limb(c, (33, 34), (41, 24), 3.0, 2.6, top[1])
        limb(c, (41, 24), (39, 12), 2.5, 2.2, skin[2])
        limb(c, (39, 9), (39, 9), 3.2, 3.2, skin[1])
    else:
        limb(c, (33, 34), (43, 31), 3.0, 2.6, top[1])
        limb(c, (43, 31), (48, 20), 2.5, 2.2, skin[2])
        limb(c, (48.5, 17), (48.5, 17), 3.2, 3.2, skin[1])
    c.outline()
    return c


def main():
    kinds = list(scenery_people.PEOPLE)
    scenery_people.PEOPLE["medic"] = {
        "skin": "a86e48", "hair": "1f1713", "top": "27406e", "low": "27406e", "shoe": "1c1d22", "legs": "long",
    }
    scenery_people.GRIP = (0.86, 0.50)  # Mão na barra da maca.
    placed = [((i * (VAN[0] + 2), 0), van(i == 0)) for i in range(2)]
    placed += [((f * (MEDIC[0] + 2), 148), medic(f)) for f in range(GAIT_FRAMES + 1)]
    placed += [(((i * 2 + w) * (BED[0] + 2), 250), bed(k, w == 1)) for i, k in enumerate(kinds) for w in range(2)]
    img = Image.new("RGBA", (len(kinds) * 2 * (BED[0] + 2), 250 + BED[1] + 2), (0, 0, 0, 0))
    for (x0, y0), c in placed:
        for y, line in enumerate(c.px):
            for x, p in enumerate(line):
                if p is not None:
                    img.putpixel((x0 + x, y0 + y), tuple(p) + (255,))
    img.save(ROOT / "assets/sprites/rescue.png")


if __name__ == "__main__":
    main()
