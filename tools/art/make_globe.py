#!/usr/bin/env python3
"""Gera o globo em pixel art do fundo da troca de país (fim de região).

Só o topo arqueado do planeta, para ficar recortado na base da tela: nuvens
grossas brancas e azul-claras com contorno preto na borda e nas laterais,
oceano em anéis concêntricos (índigo por fora, quase branco no centro) e uma
massa de terra marrom, verde-escura e oliva à esquerda. Fora do globo a
imagem é transparente; o jogo pinta o resto da tela de preto.

Saída: game/assets/ui/globe.png (512x96)

Uso: python3 tools/art/make_globe.py
"""
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
W, H = 512, 96
R = 420.0  # raio do planeta: a curva cai ~31 px nas bordas de uma tela 320
CX, CY = W / 2, 6 + R  # topo do globo 6 px abaixo do topo da imagem
SEED = 7

BLACK = (4, 5, 7)
# Oceano, de fora para dentro (anéis em volta do brilho central).
OCEAN = [
    (24, 22, 78),  # índigo
    (30, 44, 136),  # azul-escuro
    (38, 82, 186),  # azul-médio
    (66, 128, 224),
    (130, 190, 244),  # azul-claro
    (226, 244, 255),  # núcleo quase branco
]
OCEAN_EDGES = [150, 112, 80, 52, 28]  # raio de cada anel (do brilho)
GLOW = (CX, H + 18)  # centro do brilho, abaixo da base da imagem
CLOUD = [(252, 253, 255), (214, 234, 250), (150, 196, 236)]  # luz, meio, sombra
LAND = {
    "brown": (138, 92, 52),
    "olive": (112, 118, 50),
    "green": (46, 88, 42),
    "dark": (52, 40, 26),
}
BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def _hash(ix, iy, seed):
    n = (ix * 374761393 + iy * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def _noise(x, y, seed):
    ix, iy = math.floor(x), math.floor(y)
    fx, fy = x - ix, y - iy
    sx, sy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = _hash(ix, iy, seed), _hash(ix + 1, iy, seed)
    c, d = _hash(ix, iy + 1, seed), _hash(ix + 1, iy + 1, seed)
    return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy


def fbm(x, y, seed, octaves=4):
    total, amp, norm = 0.0, 1.0, 0.0
    for o in range(octaves):
        total += _noise(x, y, seed + o * 31) * amp
        norm += amp
        x, y, amp = x * 2.03, y * 2.03, amp * 0.5
    return total / norm


# Redemoinhos: (x, y, raio, giro). Torcem o ruído das nuvens em espiral.
SWIRLS = [(70, 40, 34, 2.6), (205, 22, 30, -2.2), (330, 26, 28, 2.4), (448, 52, 32, -2.8)]


def _swirl(x, y):
    for sx, sy, r, turn in SWIRLS:
        dx, dy = x - sx, y - sy
        d = math.hypot(dx, dy)
        if d < r * 1.6:
            a = turn * math.exp(-((d / r) ** 2))
            ca, sa = math.cos(a), math.sin(a)
            x, y = sx + dx * ca - dy * sa, sy + dx * sa + dy * ca
    return x, y


def depth(x, y):
    """Distância (px) da borda do globo para dentro; negativa fora dele."""
    return R - math.hypot(x + 0.5 - CX, y + 0.5 - CY)


def cloud_density(x, y):
    d = depth(x, y)
    if d < 0:
        return 0.0
    wx, wy = _swirl(x, y)
    n = fbm(wx / 26.0, wy / 13.0, SEED)
    rim = max(0.0, 1.0 - d / 26.0) * 0.42  # faixa grossa colada à curva
    side = (abs(x + 0.5 - CX) / CX) ** 2 * 0.22  # mais nuvem nas laterais
    swirl = 0.0
    for sx, sy, r, _ in SWIRLS:
        swirl = max(swirl, math.exp(-((math.hypot(x - sx, y - sy) / r) ** 2)) * 0.18)
    return n + rim + side + swirl


def is_land(x, y):
    if depth(x, y) < 4:
        return False
    # Continente centrado à esquerda, com bordas recortadas pelo ruído.
    dx, dy = (x - 120) / 74.0, (y - 66) / 34.0
    blob = 1.0 - math.hypot(dx, dy)
    return blob + (fbm(x / 18.0, y / 18.0, SEED + 100) - 0.5) * 0.9 > 0.12


def land_color(x, y):
    n = fbm(x / 14.0, y / 12.0, SEED + 200)
    t = fbm(x / 5.0, y / 2.5, SEED + 300)
    if t > 0.7:
        return LAND["dark"]  # textura escura (relevo)
    if n < 0.42:
        return LAND["green"]
    if n < 0.56:
        return LAND["olive"]
    return LAND["brown"]


def ocean_color(x, y):
    d = math.hypot(x + 0.5 - GLOW[0], (y + 0.5 - GLOW[1]) * 1.25)
    threshold = (BAYER4[y % 4][x % 4] + 0.5) / 16.0
    for i, edge in enumerate(OCEAN_EDGES):
        # Pontilhado de 4 px na troca de anel, como nas paletas de 16 bits.
        if d > edge + 4:
            return OCEAN[i]
        if d > edge - 4:
            return OCEAN[i] if (d - (edge - 4)) / 8.0 > threshold else OCEAN[i + 1]
    return OCEAN[-1]


def main():
    clouds = [[cloud_density(x, y) > 0.66 for x in range(W)] for y in range(H)]
    inside = [[depth(x, y) >= 0 for x in range(W)] for y in range(H)]
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()

    def cloud_at(x, y):
        return 0 <= x < W and 0 <= y < H and clouds[y][x]

    for y in range(H):
        for x in range(W):
            if not inside[y][x]:
                continue
            if clouds[y][x]:
                # Luz vem de cima: a base de cada nuvem fica sombreada.
                below = cloud_at(x, y + 1) and cloud_at(x, y + 2)
                above = cloud_at(x, y - 1) and cloud_at(x, y - 2)
                if not below:
                    c = CLOUD[2]
                elif not above or cloud_density(x, y) > 0.8:
                    c = CLOUD[0]
                else:
                    c = CLOUD[1]
            elif is_land(x, y):
                c = land_color(x, y)
            else:
                c = ocean_color(x, y)
            px[x, y] = c + (255,)

    # Contorno preto: em volta das nuvens e na borda do globo.
    out = img.copy()
    opx = out.load()
    for y in range(H):
        for x in range(W):
            edge_of_globe = inside[y][x] and depth(x, y) < 1.5
            near_cloud = not clouds[y][x] and any(
                cloud_at(x + dx, y + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))
            )
            if edge_of_globe or (near_cloud and inside[y][x]):
                opx[x, y] = BLACK + (255,)
    path = ROOT / "assets/ui/globe.png"
    out.save(path)
    print("ok:", path.relative_to(ROOT.parent))


if __name__ == "__main__":
    main()
