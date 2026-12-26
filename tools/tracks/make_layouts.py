#!/usr/bin/env python3
"""Traçados das corridas, desenhados a partir de cada cidade.

Cada traçado é uma lista de cantos [x, y] vistos de cima, em sentido horário
na tela. O primeiro ponto é a largada e fica no meio de uma reta, com espaço
atrás para o grid. Os cantos são arredondados e gravados no campo `layout` da
corrida de mesmo nome em game/data/championship.json.

Nada de anel: cada pista precisa de reentrâncias, grampos ou zigue-zagues. O
script recusa traçado que some menos de MIN_TURNING graus de curva (um círculo
soma 360), que se cruze ou que não tenha reta para o grid.

Uso: python3 tools/tracks/make_layouts.py [--preview arquivo.png]
"""
import json
import math
import re
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "game/data/championship.json"
ROUND = 60  # distância do canto em que a curva começa
MIN_TURNING = 700
GRID = 0.055  # parte da volta que precisa ser reta antes da largada

LAYOUTS = {
    # Península: a orla do Atlântico em diagonal, a ponta do Farol da Barra e
    # o zigue-zague entre a Cidade Baixa e a Cidade Alta.
    "Salvador": [
        (560, 429), (330, 640), (200, 600), (190, 470), (330, 440), (320, 330), (180, 310), (190, 180), (330, 130),
        (480, 190), (520, 90), (930, 90)],
    # Cânions da Chapada Diamantina: entra e sai de três vales.
    "Lençóis": [
        (420, 620), (160, 620), (120, 480), (300, 430), (290, 340), (110, 310), (150, 150), (330, 110), (400, 330),
        (560, 330), (540, 120), (700, 80), (860, 180), (800, 330), (650, 420), (700, 520), (900, 520), (880, 620)],
    # A costa reta à direita e as duas entradas da baía do Pontal.
    "Ilhéus": [
        (864, 340), (860, 520), (760, 640), (600, 600), (560, 440), (430, 420), (400, 600), (240, 640), (130, 520),
        (200, 380), (380, 300), (330, 200), (180, 160), (260, 70), (600, 90), (650, 200), (760, 190), (800, 80),
        (870, 110)],
    # Falésias e a foz do rio Buranhém, que corta a cidade ao meio.
    "Porto Seguro": [
        (520, 560), (110, 560), (90, 400), (250, 370), (270, 250), (120, 200), (160, 80), (420, 90), (460, 260),
        (590, 270), (620, 110), (900, 90), (940, 230), (760, 290), (740, 400), (910, 440), (890, 560)],
    # Beira do São Francisco: comprida, contornando as ilhas do rio.
    "Petrolina": [
        (480, 176), (760, 170), (800, 80), (950, 90), (940, 300), (820, 330), (760, 260), (640, 300), (660, 430),
        (880, 460), (870, 590), (560, 570), (480, 450), (360, 440), (330, 590), (120, 600), (80, 450), (230, 360),
        (210, 270), (90, 250), (110, 180)],
    # O fole de uma sanfona aberta.
    "Caruaru": [
        (480, 600), (100, 600), (90, 160), (220, 110), (270, 380), (360, 380), (390, 130), (490, 130), (520, 380),
        (610, 380), (640, 130), (740, 130), (770, 380), (860, 370), (890, 170), (980, 200), (970, 600)],
    # Ladeiras curtas que dobram a cada quarteirão.
    "Olinda": [
        (164, 390), (160, 250), (290, 170), (240, 70), (430, 60), (500, 200), (400, 290), (460, 370), (600, 310),
        (620, 110), (780, 80), (850, 240), (720, 330), (760, 430), (890, 470), (830, 620), (640, 600), (600, 480),
        (480, 490), (440, 620), (170, 640)],
    # Ilhas ligadas por pontes: tudo em ângulo reto.
    "Recife": [
        (120, 340), (120, 120), (330, 110), (340, 250), (470, 250), (480, 90), (820, 100), (830, 260), (650, 280),
        (660, 390), (860, 400), (850, 610), (540, 600), (530, 440), (380, 430), (370, 610), (120, 610)],
    # Sobe enrolando na colina do Horto e desce por dentro.
    "Juazeiro do Norte": [
        (480, 640), (180, 630), (100, 480), (190, 400), (110, 250), (210, 90), (560, 70), (820, 130), (880, 330),
        (780, 480), (600, 470), (560, 340), (660, 270), (600, 200), (400, 210), (350, 350), (440, 540), (780, 560),
        (860, 640)],
    # A lua e a estrela talhadas na falésia.
    "Canoa Quebrada": [
        (130, 330), (130, 200), (260, 90), (480, 50), (700, 80), (830, 180), (640, 170), (450, 260), (620, 350),
        (430, 430), (520, 540), (700, 580), (860, 550), (740, 670), (500, 700), (260, 660), (130, 580)],
    # Avenida Beira-Mar no alto, o porto do Mucuripe na ponta e a cidade atrás.
    "Fortaleza": [
        (450, 151), (700, 140), (760, 50), (930, 60), (940, 200), (830, 230), (850, 360), (960, 420), (900, 600),
        (700, 610), (680, 440), (540, 420), (500, 560), (350, 620), (310, 440), (420, 330), (340, 260), (190, 330),
        (210, 520), (90, 500), (70, 170)],
    # O arco da Pedra Furada, com as bordas gastas pelo mar.
    "Jericoacoara": [
        (93, 370), (90, 180), (230, 60), (430, 110), (600, 50), (850, 130), (900, 340), (820, 450), (900, 620),
        (690, 640), (650, 450), (700, 330), (580, 230), (430, 290), (330, 230), (270, 360), (330, 500), (280, 640),
        (100, 630)],
    # As voltas do rio Preguiças entre as dunas.
    "Barreirinhas": [
        (360, 127), (480, 130), (540, 260), (420, 350), (500, 430), (680, 390), (700, 200), (780, 90), (940, 130),
        (930, 330), (820, 420), (850, 560), (700, 640), (420, 610), (300, 500), (330, 380), (240, 300), (110, 380),
        (60, 260), (120, 120)],
    # A ilha recortada pelas baías de São Marcos e São José.
    "São Luís": [
        (560, 645), (300, 640), (250, 520), (120, 500), (90, 330), (230, 300), (250, 180), (130, 110), (310, 50),
        (430, 140), (400, 290), (520, 330), (590, 220), (560, 80), (760, 60), (800, 200), (930, 250), (900, 430),
        (740, 400), (690, 510), (880, 560), (840, 650)],
    # Retas da Belém-Brasília e os retornos na beira do Tocantins.
    "Imperatriz": [
        (520, 110), (930, 110), (960, 260), (800, 290), (780, 400), (940, 450), (900, 600), (740, 590), (640, 470),
        (180, 470), (150, 600), (50, 580), (60, 360), (540, 340), (560, 230), (100, 220), (90, 110)],
    # Degraus de uma mesa de pedra da Chapada das Mesas.
    "Carolina": [
        (500, 650), (80, 650), (90, 520), (230, 500), (240, 350), (340, 330), (350, 170), (480, 150), (500, 60),
        (650, 70), (660, 200), (560, 260), (600, 360), (730, 330), (780, 180), (890, 210), (870, 420), (700, 470),
        (740, 560), (940, 560), (930, 650)],
}


def soften(corners):
    """Troca cada canto por dois pontos nas retas vizinhas e o próprio canto."""
    out = [corners[0]]
    n = len(corners)
    for i in range(1, n):
        x, y = corners[i]
        for side in (corners[i - 1], None, corners[(i + 1) % n]):
            if side is None:
                out.append((x, y))
                continue
            size = math.dist(side, (x, y))
            t = min(ROUND, size * 0.4) / size
            out.append((round(x + (side[0] - x) * t), round(y + (side[1] - y) * t)))
    return out


def turning(corners):
    """(soma com sinal, soma absoluta) das curvas, em graus."""
    n = len(corners)
    heads = [math.atan2(corners[(i + 1) % n][1] - y, corners[(i + 1) % n][0] - x) for i, (x, y) in enumerate(corners)]
    steps = [(heads[i] - heads[i - 1] + math.pi) % math.tau - math.pi for i in range(n)]
    return math.degrees(sum(steps)), math.degrees(sum(map(abs, steps)))


def crosses(corners):
    n = len(corners)

    def side(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    for i in range(n):
        a, b = corners[i], corners[(i + 1) % n]
        for j in range(i + 2, n - (i == 0)):
            c, d = corners[j], corners[(j + 1) % n]
            if side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0:
                return True
    return False


def check(name, corners):
    total, absolute = turning(corners)
    size = sum(math.dist(corners[i - 1], p) for i, p in enumerate(corners))
    grid = math.dist(corners[-1], corners[0]) - ROUND
    problems = []
    if abs(total - 360) > 1:
        problems.append(f"a volta soma {total:.0f} graus, não 360")
    if absolute < MIN_TURNING:
        problems.append(f"simples demais: {absolute:.0f} graus de curva")
    if crosses(corners):
        problems.append("o traçado se cruza")
    if grid < size * GRID:
        problems.append(f"grid curto: {grid / size:.1%} da volta")
    if problems:
        raise SystemExit(f"{name}: " + "; ".join(problems))
    print(f"{name}: {absolute:.0f} graus de curva")


def preview(path):
    from PIL import Image, ImageDraw

    cell, cols = 260, 4
    rows = math.ceil(len(LAYOUTS) / cols)
    img = Image.new("RGB", (cell * cols, cell * rows), (30, 40, 50))
    draw = ImageDraw.Draw(img)
    for i, (name, corners) in enumerate(LAYOUTS.items()):
        pts = soften(corners)
        for _ in range(3):
            pts = [
                (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                for a, b in zip(pts, pts[1:] + pts[:1]) for t in (0.25, 0.75)
            ]
        ox, oy = i % cols * cell + 5, i // cols * cell + 30
        pts = [(ox + x * 0.25, oy + y * 0.3) for x, y in pts]
        draw.line(pts + pts[:1], fill=(255, 220, 60), width=4)
        x, y = pts[0]
        draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(255, 40, 40))
        draw.text((ox + 4, oy - 24), name.encode("latin-1", "replace").decode("latin-1"), fill="white")
    img.save(path)


def main():
    for name, corners in LAYOUTS.items():
        check(name, corners)
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])
    text = DATA.read_text()
    for name, corners in LAYOUTS.items():
        points = json.dumps([list(p) for p in soften(corners)])
        text, count = re.subn(
            r'("name": "%s",[^{}]*?"layout": )\[\[.*?\]\]' % re.escape(name), lambda m: m[1] + points, text, count=1)
        if count != 1:
            raise SystemExit(f"{name}: corrida sem campo layout em {DATA.name}")
    DATA.write_text(text)


if __name__ == "__main__":
    main()
