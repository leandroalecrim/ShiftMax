#!/usr/bin/env python3
"""Gera as texturas do chão da corrida (definição alta), em pixel art.

Saídas: game/assets/sprites/ground_<tipo>.png, tons de cinza de 1024x512 que se
repetem nos dois sentidos. O jogo multiplica a cor da paleta por elas
(GroundTexture), por isso todas têm o mesmo tom médio (MEAN).

A largura toda é a largura da pista (4 faixas); a altura são 16 segmentos.

Uso: python3 tools/art/make_ground.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/sprites"
N = 1024  # largura
H = 512  # altura: a perspectiva achata o chão, então as linhas podem ser menos
MEAN = 230 / 255  # igual a GroundTexture.MEAN
BLOCK_MEAN = 0.6
SEGMENT = N // 16


def blob(a, x, y, w, h, v):
    a[np.ix_(np.arange(y, y + h) % len(a), np.arange(x, x + w) % N)] = v


def scatter(a, rng, count, widths, heights, tones):
    for _ in range(count):
        x, y = rng.integers(0, N), rng.integers(0, len(a))
        blob(a, x, y, int(rng.integers(*widths)), int(rng.integers(*heights)), rng.choice(tones))


def wheel_tracks(centers, half):
    """0 a 1, em três degraus: onde os pneus mais passam."""
    x = (np.arange(N) + 0.5) / N
    v = sum(np.exp(-(((x - c) / half) ** 2)) for c in centers)
    return np.round(np.clip(v, 0, 1) * 2) / 2


def walk(a, rng, steps, tone, width=1):
    """Risco que desce a textura tremendo: rachadura ou emenda de piche."""
    x, y = (int(v) for v in rng.integers(0, N, 2))
    drift = rng.choice([-1, 0, 1])
    for _ in range(steps):
        blob(a, x, y, width, 1, tone)
        x += int(rng.integers(-1, 2)) if rng.random() < 0.7 else int(drift)
        y += int(rng.random() < 0.8)


def road(rng):
    a = np.full((H, N), 0.94)
    scatter(a, rng, 420, (30, 110), (8, 26), [0.925, 0.93, 0.95, 0.96])  # manchas de desgaste
    scatter(a, rng, 17000, (1, 4), (1, 2), [0.74, 0.82, 0.88, 1.0, 1.0])  # brita
    scatter(a, rng, 4200, (2, 5), (1, 3), [0.80, 1.0])
    centers = [(lane + side) / 4 for lane in range(4) for side in (0.28, 0.72)]
    a *= (1 - 0.045 * wheel_tracks(centers, 0.022))[None, :]
    # Pingos de óleo no meio de cada faixa.
    for lane in range(4):
        for _ in range(110):
            x = int((lane + 0.5) / 4 * N + rng.normal(0, 9))
            blob(a, x, int(rng.integers(H)), int(rng.integers(2, 6)), int(rng.integers(2, 7)), 0.83)
    for _ in range(9):  # rachaduras
        walk(a, rng, int(rng.integers(90, 220)), 0.68)
    for _ in range(3):  # emendas de piche
        walk(a, rng, int(rng.integers(160, 320)), 0.76, 3)
    return a


def patch(rng):
    """Remendo (RoadPatches): brita mais grossa e as passadas do rolo."""
    a = np.full((H, N), 0.93)
    a[:, (np.arange(N) // 22) % 2 == 0] = 0.905
    scatter(a, rng, 18000, (1, 4), (1, 3), [0.80, 0.86, 0.98, 1.0])
    scatter(a, rng, 3000, (3, 6), (2, 4), [0.84, 0.99])
    scatter(a, rng, 260, (10, 34), (3, 10), [0.87, 0.97])
    return a


def grass(rng):
    """Gramado: manchas largas e milhares de tufos de folhas com a ponta clara."""
    a = np.full((H, N), 0.91)
    scatter(a, rng, 700, (24, 90), (6, 16), [0.84, 0.88, 0.95])
    scatter(a, rng, 3600, (6, 20), (3, 8), [0.78, 0.84, 0.97, 1.0])  # moitas
    for _ in range(9500):
        x, y = (int(v) for v in rng.integers((N, H)))
        tone = rng.choice([0.72, 0.78, 0.93])
        for blade in range(int(rng.integers(2, 5))):
            tall = int(rng.integers(2, 6))
            left = x + blade * 2 + int(rng.integers(0, 2))
            blob(a, left, y - tall, 1, tall, tone)
            blob(a, left, y - tall, 1, 1, 1.0)
        blob(a, x, y, 7, 1, 0.70)
    return a


def soft(rng):
    """Neve e areia dos lados da pista: ondas suaves e poucos grãos."""
    y, x = np.mgrid[0:H, 0:N] * (2 * np.pi / N)
    wave = np.sin(y * 36 + 1.5 * np.sin(x * 3)) + 0.6 * np.sin(y * 68 + 2 * np.sin(x * 5) + 1)
    a = 0.94 + 0.03 * np.round(wave * 1.6) / 1.6
    scatter(a, rng, 9000, (1, 3), (1, 2), [0.86, 0.90, 1.0])
    scatter(a, rng, 700, (2, 5), (2, 3), [0.84])
    return a


def pebbles(a, rng, count, sizes, light=1.0, dark=0.70):
    """Pedrinhas: luz em cima, sombra embaixo."""
    for _ in range(count):
        x, y = (int(v) for v in rng.integers((N, H)))
        w = int(rng.integers(*sizes))
        h = max(2, w * 2 // 3)
        blob(a, x + 1, y + h, w, 1, dark)
        blob(a, x, y, w, h, 0.86)
        blob(a, x + 1, y, max(1, w - 2), 1, light)


def dirt(rng):
    a = np.full((H, N), 0.93)
    scatter(a, rng, 620, (24, 90), (7, 22), [0.89, 0.91, 0.95, 0.965])
    scatter(a, rng, 14000, (1, 4), (1, 3), [0.80, 0.86, 1.0])
    pebbles(a, rng, 1100, (3, 9))
    for _ in range(26):  # terra ressecada
        walk(a, rng, int(rng.integers(20, 80)), 0.76)
    return a


def sand(rng):
    a = soft(rng)
    scatter(a, rng, 9000, (1, 3), (1, 2), [0.86, 1.0])
    pebbles(a, rng, 160, (2, 5))
    return a


def scatter_chips(a, rng, distance):
    """Furinhos e lascas do concreto, só na face dos blocos."""
    chips = np.zeros((N, N), bool)
    for _ in range(2600):
        x, y = rng.integers(0, N, 2)
        blob(chips, x, y, int(rng.integers(1, 4)), int(rng.integers(1, 3)), True)
    a[chips & (distance > 7.0)] -= 0.12
    np.clip(a, 0, 1, out=a)


def blocks(rng, centers, edge):
    """Blocos de concreto: cada um num tom, com quina clara, sombra e junta
    funda. [centers] é a lista de (x, y, tom); [edge] dá a distância de cada
    ponto à borda do bloco mais perto e o índice dele."""
    distance, which = edge
    tones = np.array([c[2] for c in centers])[which]
    a = tones.copy()
    x0 = np.array([c[0] for c in centers])[which]
    y0 = np.array([c[1] for c in centers])[which]
    y, x = np.mgrid[0:N, 0:N]
    side = ((x - x0 + N / 2) % N - N / 2) + ((y - y0 + N / 2) % N - N / 2)
    bevel = distance < 7.0
    a[bevel & (side < 0)] += 0.11
    a[bevel & (side >= 0)] -= 0.13
    grain = rng.choice([-0.05, 0.0, 0.0, 0.04], size=(N, N))
    a = np.clip(a + grain, 0, 1)
    a[distance < 2.4] = 0.2
    scatter_chips(a, rng, distance)
    return a


TONES = [0.42, 0.54, 0.66, 0.76, 0.84]


def cobble(rng):
    """Bloquete sextavado: 16 blocos na largura e uma fileira por segmento."""
    cell = N // 16
    centers = [((i + 0.5 * (row % 2)) * cell, (row + 0.5) * cell, rng.choice(TONES))
               for row in range(16) for i in range(16)]
    y, x = np.mgrid[0:N, 0:N] + 0.5
    best = np.full((N, N), 1e9)
    second = np.full((N, N), 1e9)
    which = np.zeros((N, N), int)
    for k, (cx, cy, _) in enumerate(centers):
        dx = (x - cx + N / 2) % N - N / 2
        dy = ((y - cy + N / 2) % N - N / 2) * 0.866  # hexágono regular
        d = np.hypot(dx, dy)
        closer = d < best
        second = np.where(closer, best, np.minimum(second, d))
        which[closer] = k
        best = np.where(closer, d, best)
    return blocks(rng, centers, ((second - best) / 2, which))


def octagon(rng):
    """Blocos de oito lados com um quadradinho escuro em cada encontro."""
    cell, cut = N // 16, 20.0
    centers = [((i + 0.5) * cell, (row + 0.5) * cell, rng.choice(TONES[1:]))
               for row in range(16) for i in range(16)]
    corners = [(i * cell, row * cell, rng.choice([0.34, 0.42, 0.5])) for row in range(16) for i in range(16)]
    y, x = np.mgrid[0:N, 0:N] + 0.5
    column, row = (x // cell).astype(int), (y // cell).astype(int)
    fx, fy = x % cell, y % cell
    side = np.minimum.reduce([fx, cell - fx, fy, cell - fy])
    corner = np.minimum(fx, cell - fx) + np.minimum(fy, cell - fy)  # distância à quina
    small = corner < cut
    distance = np.where(small, (cut - corner) / 1.41, np.minimum(side, (corner - cut) / 1.41))
    near = (np.round(y / cell).astype(int) % 16) * 16 + np.round(x / cell).astype(int) % 16
    which = np.where(small, 256 + near, row * 16 + column)
    return blocks(rng, centers + corners, (distance, which))


def mud(rng):
    """Terra encharcada: sulcos no sentido da pista e poças que brilham."""
    a = np.full((H, N), 0.88)
    scatter(a, rng, 900, (8, 40), (20, 85), [0.8, 0.84, 0.92])
    scatter(a, rng, 620, (4, 14), (10, 55), [0.7, 0.98, 1.0])
    scatter(a, rng, 9000, (1, 4), (1, 4), [0.72, 0.8, 0.95])
    return a


def wood(rng):
    """Tábuas atravessadas, duas por segmento, com veios e pregos."""
    a = np.empty((N, N))
    plank = SEGMENT // 2
    for y in range(0, N, plank):
        tone = rng.choice([0.88, 0.92, 0.96])
        blob(a, 0, y, N, plank, tone)
        for _ in range(64):
            blob(a, int(rng.integers(N)), y + int(rng.integers(1, plank - 2)),
                 int(rng.integers(30, 160)), 1, tone + rng.choice([-0.08, -0.05, 0.04]))
        blob(a, 0, y, N, 1, tone + 0.04)
        blob(a, 0, y + plank - 2, N, 2, 0.62)
        for x in (40, 256, 512, 768, 980):
            for side in (4, plank - 8):
                blob(a, x, y + side, 3, 3, 0.55)
                blob(a, x, y + side, 2, 1, 0.8)
    return a


def save(kind, a):
    a = a[:: len(a) // H]  # Blocos e tábuas são feitos quadrados.
    # Leva a média ao tom comum sem estourar o branco. Os blocos ficam mais
    # escuros (a cor deles na paleta compensa) para sobrar contraste.
    mean = BLOCK_MEAN if kind in ("cobble", "octagon") else MEAN
    for _ in range(8):
        a = np.clip(a + (mean - a.mean()), 0, 1)
    Image.fromarray(np.round(a * 255).astype(np.uint8), "L").save(OUT / f"ground_{kind}.png", optimize=True)
    print(f"ground_{kind}.png: média {a.mean() * 255:.1f}")


def main():
    for i, make in enumerate((road, grass, soft, dirt, sand, cobble, wood, patch, octagon, mud)):
        save(make.__name__, make(np.random.default_rng(100 + i)))


if __name__ == "__main__":
    main()
