#!/usr/bin/env python3
"""Gera a fonte miúda do HUD, para informações menos importantes.

Maiúsculas e algarismos de 4x5 pixels (a fonte normal, de make_font.py, é
5x7). Só tem os caracteres que o HUD usa nesse tamanho: câmbio e tempos.
Para escrever outra coisa com ela, desenhe aqui as letras que faltarem.

Saídas:
  game/assets/fonts/small_font.png  folha de glifos (células 6x7, 16 colunas)
  game/data/small_font.json         código do caractere, célula e largura

Uso: python3 tools/art/make_small_font.py
"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
CELL_W, CELL_H, COLS = 6, 7, 16
CAP_H = 5
ASCENT = 6  # do topo da célula até a linha de base

G = {
    " ": ["...."] * 5,
    # Algarismos, todos da mesma largura: o tempo não treme ao correr.
    "0": [".##.", "#..#", "#..#", "#..#", ".##."],
    "1": ["..#.", ".##.", "..#.", "..#.", ".###"],
    "2": ["###.", "...#", ".##.", "#...", "####"],
    "3": ["###.", "...#", ".##.", "...#", "###."],
    "4": ["#..#", "#..#", "####", "...#", "...#"],
    "5": ["####", "#...", "###.", "...#", "###."],
    "6": [".##.", "#...", "###.", "#..#", ".##."],
    "7": ["####", "...#", "..#.", ".#..", ".#.."],
    "8": [".##.", "#..#", ".##.", "#..#", ".##."],
    "9": [".##.", "#..#", ".###", "...#", ".##."],
    ":": [".", "#", ".", "#", "."],
    ".": [".", ".", ".", ".", "#"],
    "A": [".##.", "#..#", "####", "#..#", "#..#"],
    "E": ["####", "#...", "###.", "#...", "####"],
    "H": ["#..#", "#..#", "####", "#..#", "#..#"],
    "L": ["#...", "#...", "#...", "#...", "####"],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
    "N": ["#..#", "##.#", "#.##", "#..#", "#..#"],
    "O": [".##.", "#..#", "#..#", "#..#", ".##."],
    "R": ["###.", "#..#", "###.", "#.#.", "#..#"],
    "T": ["#####", "..#..", "..#..", "..#..", "..#.."],
    "U": ["#..#", "#..#", "#..#", "#..#", ".##."],
    "B": ["###.", "#..#", "###.", "#..#", "###."],
    "J": ["..##", "...#", "...#", "#..#", ".##."],
    "S": [".###", "#...", ".##.", "...#", "###."],
}


def main():
    rows_n = (len(G) + COLS - 1) // COLS
    img = Image.new("RGBA", (COLS * CELL_W, rows_n * CELL_H), (0, 0, 0, 0))
    glyphs = []
    for i, (ch, rows) in enumerate(G.items()):
        assert len(rows) == CAP_H and all(len(r) == len(rows[0]) for r in rows), ch
        ox, oy = (i % COLS) * CELL_W, (i // COLS) * CELL_H + ASCENT - CAP_H
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c == "#":
                    img.putpixel((ox + x, oy + y), (255, 255, 255, 255))
        glyphs.append([ord(ch), i, len(rows[0])])
    img.save(ROOT / "assets/fonts/small_font.png")
    meta = {"cell": [CELL_W, CELL_H], "columns": COLS, "ascent": ASCENT, "glyphs": glyphs}
    (ROOT / "data/small_font.json").write_text(json.dumps(meta, separators=(",", ":")) + "\n")
    print(f"{len(glyphs)} glifos, folha {img.size[0]}x{img.size[1]}")


if __name__ == "__main__":
    main()
