#!/usr/bin/env python3
"""Gera a tela de carregamento (game/boot_splash.png): a placa do logotipo sobre
a rodovia ao entardecer, no lugar do logotipo do Godot.

É a primeira coisa que se vê na versão web enquanto o jogo baixa. A barra de
progresso da página fica no pé da imagem, por isso o asfalto ali é liso. Usa o
que make_signs.py já gerou (logo.png e menu_sky.png); rode aquele antes.

Uso: python3 tools/art/make_splash.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

GAME = Path(__file__).resolve().parents[2] / "game"
W, H = 480, 270  # 16:9; sai ampliada 2 vezes, em pixels inteiros
HORIZON = 168
SKY_TOP = "#1b1f4a"  # Igual a boot_splash/bg_color: cobre as sobras da janela.
GRASS = ("#27503a", "#224735")
ROAD = ("#34363f", "#383a44")


def main():
    img = Image.new("RGB", (W, H), SKY_TOP)
    sky = Image.open(GAME / "assets/ui/menu_sky.png").convert("RGBA")
    img.paste(sky, ((W - sky.width) // 2, HORIZON - sky.height), sky)
    draw = ImageDraw.Draw(img)
    for y in range(HORIZON, H):
        t = (y - HORIZON + 1) / (H - HORIZON)
        band = int(5 / t + 0.3) % 2
        half = 6 + 168 * t
        mid = W / 2

        def span(a, b, color):
            draw.line([(round(mid + a), y), (round(mid + b), y)], fill=color)

        draw.line([(0, y), (W, y)], fill=GRASS[band])
        span(-1.08 * half, 1.08 * half, "#6b4a3e")
        span(-half, half, ROAD[band])
        for side in (-1, 1):
            span(side * 0.93 * half - 0.022 * half, side * 0.93 * half + 0.022 * half, "#e6f0f7")
    logo = Image.open(GAME / "assets/ui/logo.png").convert("RGBA")
    img.paste(logo, ((W - logo.width) // 2, 52), logo)
    img.resize((W * 2, H * 2), Image.NEAREST).quantize(64).save(GAME / "boot_splash.png", optimize=True)


if __name__ == "__main__":
    main()
