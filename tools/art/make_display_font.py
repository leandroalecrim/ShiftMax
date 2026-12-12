#!/usr/bin/env python3
"""Gera a fonte de destaque (negrito) do Shift Max, usada em botões, placas
e títulos dos menus.

Desenhada à mão em tamanho real (sem ampliar a fonte pequena): maiúsculas de
9 linhas com hastes de 2 pixels, acentos de traço fino com 1 linha de folga
e cedilha abaixo da linha de base. Minúsculas usam as maiúsculas.

Saídas:
  game/assets/fonts/display_font.png  folha de glifos (células 10x15, 16 colunas)
  game/data/display_font.json         código do caractere, célula e largura

Uso: python3 tools/art/make_display_font.py
"""
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2] / "game"
CELL_W, CELL_H, COLS = 10, 15, 16
CAP_TOP = 3  # linhas 0-2: acento (2 linhas) e folga (1 linha)
CAP_H = 9
ASCENT = CAP_TOP + CAP_H  # do topo da célula até a linha de base

G = {}


def g(ch, *rows):
    assert all(len(r) == len(rows[0]) for r in rows), ch
    G[ch] = list(rows)


H7 = "##...##"
g("A", ".#####.", H7, H7, H7, "#######", H7, H7, H7, H7)
g("B", "######.", H7, H7, "##..##.", "######.", H7, H7, H7, "######.")
g("C", ".#####.", H7, "##.....", "##.....", "##.....", "##.....", "##.....", H7, ".#####.")
g("D", "#####..", "##..##.", H7, H7, H7, H7, H7, "##..##.", "#####..")
g("E", "#######", "##.....", "##.....", "##.....", "######.", "##.....", "##.....", "##.....", "#######")
g("F", "#######", "##.....", "##.....", "##.....", "######.", "##.....", "##.....", "##.....", "##.....")
g("G", ".#####.", H7, "##.....", "##.....", "##..###", H7, H7, H7, ".######")
g("H", H7, H7, H7, H7, "#######", H7, H7, H7, H7)
g("I", "######", "..##..", "..##..", "..##..", "..##..", "..##..", "..##..", "..##..", "######")
g("J", "..#####", "....##.", "....##.", "....##.", "....##.", "....##.", "##..##.", "##..##.", ".####..")
g("K", H7, "##..##.", "##.##..", "####...", "###....", "####...", "##.##..", "##..##.", H7)
g("L", "##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "##.....", "#######")
M8 = "##....##"
g("M", M8, "###..###", "########", "##.##.##", "##.##.##", M8, M8, M8, M8)
g("N", H7, "###..##", "####.##", "##.####", "##..###", H7, H7, H7, H7)
g("O", ".#####.", H7, H7, H7, H7, H7, H7, H7, ".#####.")
g("P", "######.", H7, H7, H7, "######.", "##.....", "##.....", "##.....", "##.....")
g("Q", ".#####.", H7, H7, H7, H7, "##.#.##", "##..###", "##..##.", ".###.##")
g("R", "######.", H7, H7, H7, "######.", "####...", "##.##..", "##..##.", H7)
g("S", ".######", "##.....", "##.....", "##.....", ".#####.", ".....##", ".....##", ".....##", "######.")
T8 = "...##..."
g("T", "########", T8, T8, T8, T8, T8, T8, T8, T8)
g("U", H7, H7, H7, H7, H7, H7, H7, H7, ".#####.")
g("V", H7, H7, H7, H7, H7, ".##.##.", ".##.##.", "..###..", "..###..")
g("W", M8, M8, M8, M8, "##.##.##", "##.##.##", "########", "###..###", M8)
g("X", H7, H7, ".##.##.", "..###..", "..###..", "..###..", ".##.##.", H7, H7)
g("Y", M8, M8, ".##..##.", "..####..", T8, T8, T8, T8, T8)
g("Z", "#######", ".....##", "....##.", "...##..", "..##...", ".##....", "##.....", "##.....", "#######")
# Algarismos
g("0", ".#####.", H7, "##..###", "##.####", "####.##", "###..##", H7, H7, ".#####.")
g("1", "..##..", ".###..", "####..", "..##..", "..##..", "..##..", "..##..", "..##..", "######")
g("2", ".#####.", H7, ".....##", ".....##", "...###.", ".###...", "##.....", "##.....", "#######")
g("3", ".#####.", H7, ".....##", ".....##", "..####.", ".....##", ".....##", H7, ".#####.")
g("4", "....##.", "...###.", "..####.", ".##.##.", "##..##.", "#######", "....##.", "....##.", "....##.")
g("5", "#######", "##.....", "##.....", "######.", ".....##", ".....##", ".....##", H7, ".#####.")
g("6", "..####.", ".##....", "##.....", "##.....", "######.", H7, H7, H7, ".#####.")
g("7", "#######", ".....##", ".....##", "....##.", "...##..", "..##...", "..##...", "..##...", "..##...")
g("8", ".#####.", H7, H7, H7, ".#####.", H7, H7, H7, ".#####.")
g("9", ".#####.", H7, H7, H7, ".######", ".....##", ".....##", "....##.", ".####..")
# Pontuação e símbolos
E2 = ".."
g(" ", "....")
g(".", E2, E2, E2, E2, E2, E2, E2, "##", "##")
g(",", E2, E2, E2, E2, E2, E2, E2, "##", "##", ".#", "#.")
g(":", E2, E2, "##", "##", E2, E2, E2, "##", "##")
g("!", "##", "##", "##", "##", "##", "##", E2, "##", "##")
g("'", "##", "##", ".#", E2, E2, E2, E2, E2, E2)
g("?", ".#####.", H7, ".....##", "....##.", "...##..", "...##..", ".......", "...##..", "...##..")
E5 = "....."
g("-", E5, E5, E5, E5, "#####", "#####", E5, E5, E5)
g("+", "......", "......", "..##..", "..##..", "######", "######", "..##..", "..##..", "......")
g("/", "....##", "....##", "...##.", "...##.", "..##..", ".##...", ".##...", "##....", "##....")
g("(", "..##", ".##.", "##..", "##..", "##..", "##..", "##..", ".##.", "..##")
g(")", "##..", ".##.", "..##", "..##", "..##", "..##", "..##", ".##.", "##..")
g("%", "##...##", "##...##", "....##.", "...##..", "..##...", ".##....", "##.....", "##...##", "##...##")
g("º", "####", "#..#", "####", "....", "####", "....", "....", "....", "....")
g("×", "......", "......", "##..##", ".####.", "..##..", ".####.", "##..##", "......", "......")
g("←", "........", "...##...", "..##....", ".##.....", "########", ".##.....", "..##....", "...##...", "........")
g("→", "........", "...##...", "....##..", ".....##.", "########", ".....##.", "....##..", "...##...", "........")
g("↑", "...##...", "..####..", ".##..##.", "##.##.##", "...##...", "...##...", "...##...", "...##...", "........")
g("↓", "........", "...##...", "...##...", "...##...", "...##...", "##.##.##", ".##..##.", "..####..", "...##...")

# Acentos de traço fino (2 linhas), centrados sobre a letra.
ACCENTS = {
    "acute": ["...##", "..##."],
    "grave": ["##...", ".##.."],
    "circ": ["..#..", ".#.#."],
    "tilde": [".##.#", "#.##."],
}
ACCENTED = {
    "Á": ("A", "acute"), "À": ("A", "grave"), "Â": ("A", "circ"), "Ã": ("A", "tilde"),
    "É": ("E", "acute"), "Ê": ("E", "circ"), "Í": ("I", "acute"),
    "Ó": ("O", "acute"), "Ô": ("O", "circ"), "Õ": ("O", "tilde"), "Ú": ("U", "acute"),
}
CEDILLA = ["..##...", "...##..", "..##..."]


def bitmap(ch):
    """Devolve (linhas da célula, largura)."""
    cell = [[0] * CELL_W for _ in range(CELL_H)]

    def put(rows, top, left=0):
        for y, row in enumerate(rows):
            for x, c in enumerate(row):
                if c == "#":
                    cell[top + y][left + x] = 1

    upper = ch.upper()
    if upper in ACCENTED:
        base, accent = ACCENTED[upper]
        rows = G[base]
        width = len(rows[0])
        mark = ACCENTS[accent]
        put(rows, CAP_TOP)
        put(mark, 0, (width - len(mark[0]) + 1) // 2)
        return cell, width
    if upper == "Ç":
        rows = G["C"]
        put(rows, CAP_TOP)
        put(CEDILLA, CAP_TOP + CAP_H, 0)
        return cell, len(rows[0])
    rows = G[upper] if upper in G else G[ch]
    put(rows, CAP_TOP)
    return cell, len(rows[0])


def chars():
    out = [c for c in G]
    out += [c.lower() for c in G if c.isalpha() and c.isascii()]
    out += list(ACCENTED) + [c.lower() for c in ACCENTED] + ["Ç", "ç"]
    return out


def main():
    cs = chars()
    rows_n = (len(cs) + COLS - 1) // COLS
    img = Image.new("RGBA", (COLS * CELL_W, rows_n * CELL_H), (0, 0, 0, 0))
    glyphs = []
    for i, ch in enumerate(cs):
        cell, width = bitmap(ch)
        ox, oy = (i % COLS) * CELL_W, (i // COLS) * CELL_H
        for y in range(CELL_H):
            for x in range(CELL_W):
                if cell[y][x]:
                    img.putpixel((ox + x, oy + y), (255, 255, 255, 255))
        glyphs.append([ord(ch), i, width])
    (ROOT / "assets/fonts").mkdir(parents=True, exist_ok=True)
    img.save(ROOT / "assets/fonts/display_font.png")
    meta = {"cell": [CELL_W, CELL_H], "columns": COLS, "ascent": ASCENT, "glyphs": glyphs}
    (ROOT / "data/display_font.json").write_text(json.dumps(meta, separators=(",", ":")) + "\n")
    print(f"{len(glyphs)} glifos, folha {img.size[0]}x{img.size[1]}")


if __name__ == "__main__":
    main()
