#!/usr/bin/env python3
"""Gera as texturas do chão da corrida (definição alta), em pixel art.

Saídas: game/assets/sprites/ground_<tipo>.png, tons de cinza de 512x512 que se
repetem nos dois sentidos. O jogo multiplica a cor da paleta por elas
(GroundTexture), por isso todas têm o mesmo tom médio (MEAN).

A largura toda é a largura da pista (4 faixas); a altura são 16 segmentos.

Uso: python3 tools/art/make_ground.py
"""
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "game/assets/sprites"
N = 512
MEAN = 230 / 255  # igual a GroundTexture.MEAN
SEGMENT = N // 16


def blob(a, x, y, w, h, v):
    a[np.ix_(np.arange(y, y + h) % N, np.arange(x, x + w) % N)] = v


def scatter(a, rng, count, widths, heights, tones):
    for _ in range(count):
        x, y = rng.integers(0, N, 2)
        blob(a, x, y, int(rng.integers(*widths)), int(rng.integers(*heights)), rng.choice(tones))


def wheel_tracks(centers, half):
    """0 a 1, em três degraus: onde os pneus mais passam."""
    x = (np.arange(N) + 0.5) / N
    v = sum(np.exp(-(((x - c) / half) ** 2)) for c in centers)
    return np.round(np.clip(v, 0, 1) * 2) / 2


def road(rng):
    a = np.full((N, N), 0.95)
    scatter(a, rng, 9000, (1, 3), (1, 2), [0.84, 0.89, 1.0, 1.0])
    centers = [(lane + side) / 4 for lane in range(4) for side in (0.28, 0.72)]
    a *= (1 - 0.055 * wheel_tracks(centers, 0.022))[None, :]
    for _ in range(7):  # rachaduras
        x, y = (int(v) for v in rng.integers(0, N, 2))
        for _ in range(int(rng.integers(40, 110))):
            blob(a, x, y, 1, 1, 0.72)
            x += int(rng.integers(-1, 2))
            y += int(rng.random() < 0.8)
    return a


def patch(rng):
    """Remendo (RoadPatches): brita mais grossa e as passadas do rolo."""
    a = np.full((N, N), 0.93)
    a[:, (np.arange(N) // 11) % 2 == 0] = 0.905
    scatter(a, rng, 5200, (1, 4), (1, 3), [0.80, 0.86, 0.98, 1.0])
    scatter(a, rng, 120, (6, 18), (3, 9), [0.87, 0.97])
    return a


def grass(rng):
    a = np.full((N, N), 0.92)
    scatter(a, rng, 7000, (2, 6), (2, 5), [0.80, 0.86, 1.0, 1.0])
    return a


def soft(rng):
    """Neve e areia dos lados da pista: ondas suaves e poucos grãos."""
    y, x = np.mgrid[0:N, 0:N] * (2 * np.pi / N)
    wave = np.sin(y * 9 + 1.5 * np.sin(x * 3)) + 0.6 * np.sin(y * 17 + 2 * np.sin(x * 5) + 1)
    a = 0.94 + 0.025 * np.round(wave * 1.2) / 1.2
    scatter(a, rng, 1500, (1, 4), (1, 3), [0.87, 1.0])
    return a


def dirt(rng):
    a = np.full((N, N), 0.93)
    scatter(a, rng, 260, (14, 50), (6, 20), [0.89, 0.96])
    scatter(a, rng, 6500, (1, 4), (1, 3), [0.80, 0.86, 1.0])
    scatter(a, rng, 240, (4, 8), (3, 5), [0.74])  # pedras: sombra e luz
    return a


def sand(rng):
    a = soft(rng)
    scatter(a, rng, 4000, (1, 3), (1, 2), [0.86, 1.0])
    return a


def cobble(rng):
    """Só o desgaste das pedras: as juntas são desenhadas pelo RoadSurface."""
    a = np.empty((N, N))
    size = N // 32
    for y in range(0, N, size):
        for x in range(0, N, size):
            tone = rng.choice([0.88, 0.92, 0.96])
            blob(a, x, y, size, size, tone)
            blob(a, x + 1, y + 1, size - 3, 2, min(1.0, tone + 0.06))
            blob(a, x, y + size - 1, size, 1, tone - 0.2)
            blob(a, x + size - 1, y, 1, size, tone - 0.2)
    scatter(a, rng, 2500, (1, 3), (1, 2), [0.82, 1.0])
    return a


def wood(rng):
    """Tábuas atravessadas, duas por segmento, com veios e pregos."""
    a = np.empty((N, N))
    plank = SEGMENT // 2
    for y in range(0, N, plank):
        tone = rng.choice([0.88, 0.92, 0.96])
        blob(a, 0, y, N, plank, tone)
        for _ in range(26):
            blob(a, int(rng.integers(N)), y + int(rng.integers(1, plank - 1)),
                 int(rng.integers(20, 90)), 1, tone + rng.choice([-0.08, -0.05, 0.04]))
        blob(a, 0, y + plank - 1, N, 1, 0.62)
        for x in (20, 128, 256, 384, 490):
            blob(a, x, y + plank // 2, 2, 2, 0.6)
    return a


def save(kind, a):
    # Leva a média ao tom comum sem estourar o branco.
    for _ in range(8):
        a = np.clip(a + (MEAN - a.mean()), 0, 1)
    Image.fromarray(np.round(a * 255).astype(np.uint8), "L").save(OUT / f"ground_{kind}.png", optimize=True)
    print(f"ground_{kind}.png: média {a.mean() * 255:.1f}")


def main():
    for i, make in enumerate((road, grass, soft, dirt, sand, cobble, wood, patch)):
        save(make.__name__, make(np.random.default_rng(100 + i)))


if __name__ == "__main__":
    main()
