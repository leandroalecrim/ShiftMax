#!/usr/bin/env python3
"""Gera os avatares dos pilotos (Avatars): o rosto grande das entrevistas e da
escolha do jogador, e o retrato pequeno dos menus.

A lista e a ordem das linhas vêm de game/data/avatars.json; a aparência de cada
um está em LOOKS, com o mesmo id. São pessoas inventadas: não desenhe ninguém
que exista.

Saídas:
  game/assets/sprites/avatars.png        linha = avatar; colunas = cada humor
                                         (HUMORES) em quatro quadros: calado,
                                         piscando, fala 1 e fala 2
  game/assets/sprites/avatars_small.png  um retrato por coluna, na mesma ordem

Uso: python3 tools/art/make_avatars.py
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_cars as mc  # noqa: E402
import make_interview as mi  # noqa: E402
from make_interview import BODY, INK, canvas, outlined  # noqa: E402

OUT = mc.ROOT / "assets/sprites"
DATA = mc.ROOT / "data/avatars.json"
HEAD = (52, 56)
SMALL = 28
HUMORES = ("smile", "neutral", "hostile_won", "hostile_lost")
# Pele: luz, base, sombra e lábio.
SKINS = {
    "clara": ("#fbdcc0", "#f0bf9b", "#c98f6c", "#a8564a"),
    "rosada": ("#f6cda6", "#e8b28a", "#c08560", "#9a4a3c"),
    "dourada": ("#fbdcae", "#edbf8c", "#c28f5e", "#a05a48"),
    "morena": ("#dfa97c", "#c68a5e", "#9a6540", "#7a3a2a"),
    "parda": ("#bd8255", "#a06a45", "#784a2e", "#6a2e22"),
    "escura": ("#8f5f42", "#744a33", "#523122", "#3a1712"),
    "retinta": ("#6f4936", "#563629", "#3a231a", "#28100d"),
}
# Cabelo: luz, base, sombra.
HAIRS = {
    "preto": ("#4a4654", "#25232c", "#131217"),
    "castanho": ("#7d5236", "#553522", "#372115"),
    "mel": ("#c08a4c", "#94632f", "#66421e"),
    "loiro": ("#f6da86", "#d9ad4e", "#a67a2c"),
    "ruivo": ("#e8803e", "#b9541f", "#803412"),
    "grisalho": ("#d5d8de", "#9da2ad", "#6d727e"),
    "branco": ("#ffffff", "#dcdfe6", "#a9aeba"),
}
LOOKS = {
    "topete": dict(skin="morena", hair="preto", style="quiff", beard="stubble"),
    "rabo": dict(skin="parda", hair="castanho", style="ponytail", lips=1, earring="#ffc726"),
    "black": dict(skin="escura", hair="preto", style="afro", beard="goatee"),
    "cachos": dict(skin="escura", hair="castanho", style="curls", lips=1, earring="#e6f0f7"),
    "bigode": dict(skin="rosada", hair="castanho", style="side", beard="moustache"),
    "chanel": dict(skin="clara", hair="preto", style="bob", lips=1),
    "barba": dict(skin="clara", hair="ruivo", style="short", beard="full"),
    "franjinha": dict(skin="dourada", hair="preto", style="textured", eyes="mono"),
    "careca": dict(skin="parda", hair="preto", style="bald", beard="goatee"),
    "loira": dict(skin="clara", hair="loiro", style="long", lips=1),
    "chapeu": dict(skin="morena", hair="preto", style="leather_hat", beard="moustache"),
    "oculos": dict(skin="morena", hair="preto", style="bun", lips=1, glasses="round"),
    "dreads": dict(skin="retinta", hair="castanho", style="dreads", beard="stubble"),
    "ruiva": dict(skin="clara", hair="ruivo", style="wavy", lips=1, freckles=1),
    "veterano": dict(skin="rosada", hair="branco", style="receding", beard="full", old=1),
    "avo": dict(skin="parda", hair="grisalho", style="bun", lips=1, old=1, glasses="round"),
    "bone": dict(skin="morena", hair="castanho", style="cap", cap="#2d8a4e"),
    "franja": dict(skin="morena", hair="preto", style="fringe", lips=1),
    "escuros": dict(skin="parda", hair="preto", style="buzz", glasses="dark"),
    "faixa": dict(skin="escura", hair="preto", style="tied", lips=1, band="#e2571e"),
    "mullet": dict(skin="rosada", hair="mel", style="mullet", beard="stubble"),
    "curto": dict(skin="rosada", hair="castanho", style="undercut", lips=1, earring="#ffc726"),
    "grisalho": dict(skin="parda", hair="grisalho", style="side", beard="full"),
    "ondulado": dict(skin="parda", hair="preto", style="wavy", lips=1, earring="#ffc726"),
    "nerd": dict(skin="clara", hair="castanho", style="bowl", glasses="square"),
    "crespo": dict(skin="retinta", hair="preto", style="short_afro", lips=1, earring="#ffc726"),
    "gorro": dict(skin="rosada", hair="loiro", style="beanie", cap="#2f6fb0", freckles=1),
    "lenco": dict(skin="escura", hair="preto", style="kerchief", band="#c9302c"),
}


def curls(d, spots, colors, r):
    """Cachos: bolas com a luz no alto de cada uma."""
    hi, base, lo = colors
    for x, y in spots:
        d.ellipse([x - r, y - r, x + r, y + r], fill=lo)
    for x, y in spots:
        d.ellipse([x - r, y - r, x + r - 1, y + r - 1], fill=base)
    for x, y in spots:
        d.rectangle([x - r + 2, y - r + 2, x - r + 3, y - r + 2], fill=hi)


def hair_back(d, style, colors):
    """O que fica atrás do rosto."""
    hi, base, lo = colors
    if style in ("long", "wavy", "fringe"):
        d.rounded_rectangle([7, 6, 44, 55], 12, fill=lo)
        d.rectangle([7, 40, 44, 55], fill=lo)
        if style == "wavy":
            for y in (28, 38, 48):
                d.ellipse([3, y - 5, 13, y + 6], fill=lo)
                d.ellipse([38, y - 5, 48, y + 6], fill=lo)
    elif style == "bob":
        d.rounded_rectangle([7, 6, 44, 46], 10, fill=lo)
    elif style == "mullet":
        d.polygon([(10, 26), (41, 26), (46, 54), (5, 54)], fill=lo)
        for x in range(6, 46, 5):
            d.line([(x + 2, 40), (x, 54)], fill=base)
    elif style == "ponytail":
        d.ellipse([37, 6, 49, 20], fill=base)
        d.polygon([(41, 12), (49, 14), (50, 34), (46, 44), (42, 30)], fill=base)
        d.line([(46, 14), (47, 38)], fill=hi)
        d.rectangle([38, 11, 41, 16], fill="#ffc726")
    elif style == "bun":
        d.ellipse([18, 0, 33, 12], fill=base)
        d.arc([20, 1, 31, 10], 180, 270, fill=hi)
        d.rectangle([20, 10, 31, 11], fill=lo)
    elif style == "tied":
        curls(d, [(17, 6), (25, 4), (33, 6), (21, 9), (30, 9)], colors, 5)
    elif style == "afro":
        curls(d, [(9, 25), (8, 18), (11, 11), (17, 6), (25, 5), (33, 6), (40, 11), (43, 18), (42, 25)], colors, 7)
    elif style == "curls":
        curls(d, [(8, 48), (43, 48), (6, 40), (45, 40), (7, 32), (44, 32), (6, 24), (45, 24), (9, 16), (42, 16)], colors, 6)
    elif style == "dreads":
        for x in (7, 10, 13, 38, 41, 44):
            d.line([(x, 16), (x, 50)], fill=lo, width=3)
            for y in range(18, 50, 4):
                d.point((x, y), fill=hi)
                d.point((x - 1, y + 1), fill=base)


def crown(d, colors, line=17, side=26, top=6):
    """Touca de cabelo até a linha da testa, com costeletas até side."""
    hi, base, lo = colors
    d.pieslice([10, top, 41, top + 38], 180, 360, fill=base)
    d.rectangle([10, top + 18, 12, side], fill=base)
    d.rectangle([39, top + 18, 41, side], fill=lo)
    d.arc([14, top + 2, 36, top + 26], 200, 285, fill=hi, width=2)


def hair_front(d, look, colors, skin):
    hi, base, lo = colors
    style = look["style"]
    # Testa: o rosto cobre a touca abaixo da linha do cabelo.
    def forehead(line, inset=0, r=6):
        d.rounded_rectangle([13 + inset, line, 38 - inset, 32], r, fill=skin[1])
        d.rectangle([14 + inset, line + 4, 15 + inset, 32], fill=skin[0])
        d.rectangle([37 - inset, line + 4, 38 - inset, 32], fill=skin[2])

    if style == "bald":
        d.rectangle([19, 11, 24, 12], fill=skin[0])
        d.rectangle([17, 13, 19, 14], fill=skin[0])
        d.rectangle([12, 24, 12, 29], fill=lo)
        d.rectangle([39, 24, 39, 29], fill=lo)
    elif style == "buzz":
        crown(d, (base, lo, lo), top=7)
        forehead(17, r=3)
    elif style == "receding":
        d.rectangle([10, 19, 12, 32], fill=base)
        d.rectangle([39, 19, 41, 32], fill=lo)
        d.pieslice([10, 8, 24, 30], 180, 285, fill=base)
        d.pieslice([27, 8, 41, 30], 255, 360, fill=lo)
        forehead(14, 1, 9)
        d.rectangle([20, 11, 26, 12], fill=skin[0])
    elif style in ("short", "side", "mullet"):
        crown(d, colors, side=29)
        forehead(16)
        if style == "short":
            for x in range(15, 37, 4):
                d.polygon([(x, 14), (x + 4, 14), (x + 1, 19)], fill=base)
        else:
            d.polygon([(13, 21), (17, 10), (38, 12), (38, 20), (30, 17), (20, 15)], fill=base)
            d.line([(18, 12), (32, 14)], fill=hi)
            d.line([(16, 9), (14, 17)], fill=lo)
    elif style == "quiff":
        crown(d, colors, side=30)
        forehead(17)
        d.polygon([(11, 18), (13, 5), (24, 0), (38, 2), (41, 9), (38, 16), (26, 17), (18, 14)], fill=base)
        d.line([(16, 8), (25, 3), (36, 5)], fill=hi, width=2)
        d.line([(18, 13), (28, 15), (37, 14)], fill=lo)
    elif style == "textured":  # Volume no alto e franja repicada de lado.
        crown(d, colors, side=29)
        forehead(17)
        d.polygon([(10, 20), (10, 11), (15, 4), (22, 2), (25, 4), (31, 2), (38, 6), (41, 12), (41, 20), (38, 16)], fill=base)
        for x, end in ((13, 22), (18, 23), (23, 22), (28, 20), (33, 19)):
            d.polygon([(x, 12), (x + 6, 12), (x + 1, end)], fill=base)
        for x in (15, 21, 27, 33):
            d.line([(x, 13), (x + 4, 6)], fill=hi)
        d.line([(18, 21), (22, 14)], fill=lo)
        d.line([(28, 19), (32, 13)], fill=lo)
    elif style in ("long", "wavy"):
        crown(d, colors, side=30)
        forehead(15)
        # Risca no meio e as mechas dos lados.
        d.polygon([(26, 8), (12, 14), (9, 46), (14, 50), (15, 26), (25, 16)], fill=base)
        d.polygon([(26, 8), (40, 14), (43, 46), (38, 50), (37, 26), (27, 16)], fill=base)
        d.line([(12, 20), (11, 44)], fill=hi)
        d.line([(16, 14), (22, 11)], fill=hi)
        d.line([(40, 20), (41, 44)], fill=lo)
        d.line([(26, 7), (26, 14)], fill=lo)
    elif style in ("bob", "fringe", "bowl"):
        crown(d, colors, side=30)
        forehead(20, r=2)
        d.rectangle([13, 14, 38, 21], fill=base)
        for x in range(16, 38, 5):
            d.line([(x, 14), (x, 21)], fill=lo)
        d.line([(15, 12), (33, 12)], fill=hi)
        if style != "bowl":
            end = 45 if style == "bob" else 54
            d.rounded_rectangle([8, 18, 14, end], 2, fill=base)
            d.rounded_rectangle([37, 18, 43, end], 2, fill=base)
            d.line([(10, 22), (10, end - 4)], fill=hi)
            d.line([(42, 22), (42, end - 3)], fill=lo)
        else:
            d.rectangle([10, 18, 13, 27], fill=base)
            d.rectangle([38, 18, 41, 27], fill=lo)
    elif style in ("ponytail", "bun", "tied"):
        crown(d, colors, side=27)
        forehead(16, r=9)
        for x in (18, 23, 28, 33):
            d.line([(x, 14), (25 + (x - 25) // 2, 8)], fill=lo)
        d.line([(17, 11), (22, 8)], fill=hi)
        if look.get("band"):
            d.polygon([(11, 17), (14, 12), (37, 12), (40, 17), (37, 17), (14, 17)], fill=look["band"])
            d.line([(15, 13), (30, 13)], fill="#ffffff")
    elif style in ("afro", "short_afro"):
        spots = [(12, 22), (12, 16), (17, 11), (22, 9), (28, 9), (34, 11), (39, 16), (39, 22)]
        curls(d, spots, colors, 5)
        d.rectangle([17, 11, 34, 16], fill=base)
        forehead(16, 1)
    elif style == "curls":
        curls(d, [(11, 24), (13, 17), (17, 11), (23, 8), (29, 8), (35, 11), (39, 17), (41, 24)], colors, 6)
        forehead(17, 3, 5)
        curls(d, [(19, 15), (27, 14), (33, 16)], colors, 4)
    elif style == "dreads":
        crown(d, colors, side=30)
        forehead(17)
        for x in range(13, 40, 4):
            d.line([(26 + (x - 26) // 2, 5), (x, 17)], fill=lo)
            d.point((26 + (x - 26) * 3 // 4, 11), fill=hi)
        d.rectangle([12, 14, 39, 17], fill="#2d8a4e")
        d.rectangle([12, 15, 39, 15], fill="#ffc726")
    elif style == "undercut":
        crown(d, (lo,) * 3, side=28)
        forehead(16)
        d.polygon([(14, 12), (20, 3), (34, 3), (43, 12), (43, 34), (39, 38), (38, 22), (30, 17), (17, 17)], fill=base)
        d.line([(18, 9), (32, 6), (40, 14)], fill=hi, width=2)
        d.line([(41, 20), (41, 33)], fill=lo)
    elif style in ("cap", "beanie"):
        color = Image.new("RGB", (1, 1), look["cap"]).getpixel((0, 0))
        dark = tuple(int(c * 0.65) for c in color)
        light = tuple(min(255, int(c * 1.2 + 30)) for c in color)
        crown(d, colors, side=31)
        forehead(16)
        d.pieslice([10, 3, 41, 37], 180, 360, fill=color)
        d.arc([14, 5, 34, 28], 200, 270, fill=light, width=2)
        if style == "cap":
            d.rectangle([20, 8, 31, 15], fill="#f0f0ec")
            d.rectangle([23, 10, 28, 13], fill=dark)
            d.rounded_rectangle([8, 17, 43, 21], 2, fill=dark)
            d.rectangle([11, 17, 40, 18], fill=color)
        else:
            d.ellipse([21, 0, 30, 6], fill="#f0f0ec")
            d.rounded_rectangle([9, 15, 42, 21], 2, fill=dark)
            for x in range(12, 42, 4):
                d.line([(x, 16), (x, 20)], fill=color)
            for x in (17, 27):
                d.rectangle([x, 11, x + 7, 12], fill="#f0f0ec")
    elif style == "leather_hat":
        crown(d, colors, side=30)
        forehead(18)
        d.polygon([(11, 15), (13, 4), (20, 1), (31, 1), (38, 4), (40, 15)], fill="#9a5f2c")
        d.line([(15, 5), (21, 3), (29, 3)], fill="#c98a4a", width=2)
        d.polygon([(2, 12), (8, 17), (43, 17), (49, 12), (46, 19), (38, 21), (13, 21), (5, 19)], fill="#7a451c")
        d.line([(8, 17), (43, 17)], fill="#c98a4a")
        for x in (18, 25, 32):
            d.polygon([(x, 9), (x + 2, 11), (x, 13), (x - 2, 11)], fill="#e8c07a")
    elif style == "kerchief":
        forehead(16)
        d.pieslice([10, 5, 41, 41], 180, 360, fill=look["band"])
        d.rectangle([10, 19, 41, 21], fill="#8c1d1a")
        d.polygon([(41, 18), (49, 22), (47, 30), (42, 23)], fill=look["band"])
        for x, y in ((16, 14), (22, 10), (28, 14), (34, 10), (35, 16), (22, 17)):
            d.rectangle([x, y, x + 1, y + 1], fill="#f4e9da")


def beard(d, kind, colors, skin, talking):
    hi, base, lo = colors
    if kind == "stubble":
        tone = tuple((np.array(ImageColor(skin[1])) * 0.72 + np.array(ImageColor(base)) * 0.28).astype(int))
        d.polygon([(13, 37), (17, 40), (34, 40), (38, 37), (37, 45), (31, 51), (20, 51), (14, 45)], fill=tone)
        d.rectangle([20, 41, 31, 46], fill=skin[1])
    elif kind == "full":
        d.polygon([(12, 30), (15, 38), (20, 39), (31, 39), (36, 38), (39, 30), (39, 45), (33, 54), (18, 54), (12, 45)], fill=base)
        d.line([(14, 38), (15, 46), (20, 52)], fill=hi)
        d.line([(37, 38), (37, 46), (32, 53)], fill=lo)
        d.rounded_rectangle([19, 41, 32, 46], 2, fill=skin[1])
    elif kind == "goatee":
        d.rounded_rectangle([19, 46, 32, 53], 3, fill=base)
        d.rectangle([22, 47, 26, 47], fill=hi)
        d.rectangle([18, 40, 19, 48], fill=base)
        d.rectangle([32, 40, 33, 48], fill=base)
        d.rectangle([19, 39, 32, 40], fill=base)
    if kind in ("moustache", "full"):
        d.polygon([(25, 38), (19, 39), (16, 43), (20, 42), (31, 42), (35, 43), (32, 39), (26, 38)], fill=base)
        d.line([(20, 40), (24, 39)], fill=hi)


def ImageColor(text):
    return Image.new("RGB", (1, 1), text).getpixel((0, 0))


def eyes(d, look, skin, hostile, blink):
    for x in (16, 29):
        if blink:
            d.rectangle([x, 31, x + 6, 31], fill=INK)
            continue
        top = 30 if hostile else 28
        if look.get("eyes") == "mono":  # Pálpebra lisa, com o canto de fora fino.
            top = max(top, 29)
            inner, outer = (x + 6, x) if x < 26 else (x, x + 6)
            d.rectangle([x, top, x + 6, 32], fill="#f6f4ee")
            d.point((inner, top), fill=skin[1])
            d.point((inner, 32), fill=skin[1])
            d.point((outer, 32), fill=skin[1])
            d.rectangle([x, top - 1, x + 6, top - 1], fill=INK)
            d.point((outer + (-1 if x < 26 else 1), top), fill=INK)
            d.rectangle([x + 2, top, x + 4, 32], fill=INK)
            d.point((x + 2, top), fill="#ffffff")
            continue
        d.rectangle([x, top, x + 6, 33], fill="#f6f4ee")
        d.rectangle([x, top - 1, x + 6, top - 1], fill=INK)
        d.rectangle([x + 2, top, x + 4, 33], fill="#3a2416")
        d.rectangle([x + 3, top + 1, x + 4, 32], fill=INK)
        d.point((x + 2, top), fill="#ffffff")
        if look.get("lips"):  # Cílios na ponta de fora.
            out = x - 1 if x < 26 else x + 7
            d.line([(out, top - 2), (out, top)], fill=INK)
        if look.get("old"):
            d.line([(x + 1, 36), (x + 5, 36)], fill=skin[2])


def brows(d, look, skin, humor):
    colors = HAIRS[look["hair"]]
    tone = colors[2] if look["hair"] not in ("branco", "grisalho") else colors[1]
    thick = 0 if look.get("lips") else 1
    hostile = humor.startswith("hostile")
    for k in range(8):
        if hostile:
            y = 25 + k // 2
        elif humor == "smile":
            y = 25 - min(k, 7 - k, 2)
        elif humor == "neutral":
            y = 25 if 0 < k < 7 else 26
        else:
            y = 25 - k // 3
        d.rectangle([15 + k, y, 15 + k, y + 1 + (thick if hostile else 0)], fill=tone)
        d.rectangle([36 - k, y, 36 - k, y + 1 + (thick if hostile else 0)], fill=tone)
    if hostile:
        d.rectangle([25, 27, 26, 28], fill=skin[2])


def glasses(d, kind):
    if kind == "dark":
        for x in (14, 27):
            d.rounded_rectangle([x, 27, x + 10, 35], 2, fill="#15171d")
            d.line([(x + 2, 29), (x + 5, 29)], fill="#7d8aa0")
            d.line([(x + 2, 30), (x + 3, 30)], fill="#4c566a")
        d.rectangle([24, 28, 27, 29], fill="#15171d")
        return
    color = "#23252e" if kind == "square" else "#b8862c"
    for x in (13, 27):
        if kind == "square":
            d.rectangle([x, 26, x + 11, 35], outline=color)
        else:
            d.rounded_rectangle([x, 26, x + 11, 36], 4, outline=color)
        d.point((x + 9, 28), fill="#ffffff")
    d.line([(24, 29), (27, 29)], fill=color)


def mouth(d, look, skin, humor, frame):
    hostile = humor.startswith("hostile")
    inside, teeth = "#5a1c1c", "#f4f1ea"
    lip = "#c8374a" if look.get("lips") and look["skin"] in ("clara", "rosada", "morena") else skin[3]
    if look.get("lips") and lip == skin[3]:
        lip = "#a02c3c"
    lo = skin[2]
    if frame == 2:
        if look.get("lips"):
            d.rounded_rectangle([19, 40, 32, 48], 3, fill=lip)
        d.rounded_rectangle([20, 41, 31, 47], 2, fill=inside)
        d.rectangle([21, 41, 30, 42], fill=teeth)
        if hostile:
            d.rectangle([21, 46, 30, 47], fill=teeth)
        else:
            d.rectangle([23, 46, 28, 47], fill="#b4545a")
    elif frame == 3:
        if look.get("lips"):
            d.rounded_rectangle([21, 41, 30, 46], 2, fill=lip)
        d.rounded_rectangle([22, 42, 29, 45], 1, fill=inside)
        d.rectangle([23, 42, 28, 42], fill=teeth)
    elif humor == "smile":
        d.rectangle([19, 42, 32, 43], fill=teeth)
        d.rectangle([21, 44, 30, 45], fill=teeth)
        d.line([(18, 41), (33, 41)], fill=lip)
        d.line([(19, 44), (21, 46), (30, 46), (32, 44)], fill=lip)
    elif humor == "neutral":
        d.line([(20, 43), (31, 43)], fill=lip)
        d.line([(22, 45), (29, 45)], fill=lip if look.get("lips") else lo)
    elif humor == "calm":  # Só nos retratos pequenos.
        d.line([(19, 42), (22, 44), (29, 44), (32, 42)], fill=lip)
        d.line([(22, 45), (29, 45)], fill=lip if look.get("lips") else lo)
    elif humor == "hostile_won":  # Sorriso de lado.
        d.line([(20, 45), (28, 44), (32, 41)], fill=lip)
        d.line([(29, 45), (32, 42)], fill=teeth)
        d.line([(33, 39), (34, 42)], fill=lo)
    else:
        d.line([(19, 45), (22, 43), (29, 43), (32, 45)], fill=lip)
        d.line([(22, 46), (29, 46)], fill=lip if look.get("lips") else lo)


def head(look, humor, frame):
    img, d = canvas(HEAD)
    skin, colors = SKINS[look["skin"]], HAIRS[look["hair"]]
    hi, base, lo, _ = skin
    hair_back(d, look["style"], colors)
    # Pescoço, orelhas e rosto.
    d.rectangle([19, 44, 32, 55], fill=lo)
    d.rectangle([20, 52, 27, 55], fill=base)
    for x in (9, 38):
        d.rounded_rectangle([x, 27, x + 4, 36], 2, fill=base if x < 26 else lo)
    d.rounded_rectangle([12, 8, 39, 46], 11, fill=base)
    d.polygon([(12, 30), (39, 30), (39, 41), (33, 51), (18, 51), (12, 41)], fill=base)
    d.rectangle([13, 24, 15, 40], fill=hi)
    d.polygon([(37, 22), (39, 22), (39, 41), (33, 51), (30, 51), (36, 42)], fill=lo)
    if look.get("freckles"):
        for x, y in ((17, 36), (19, 38), (21, 36), (30, 36), (32, 38), (34, 36)):
            d.point((x, y), fill=lo)
    if look.get("old"):
        d.line([(20, 21), (31, 21)], fill=lo)
        d.line([(18, 39), (17, 42)], fill=lo)
        d.line([(33, 39), (34, 42)], fill=lo)
    hair_front(d, look, colors, skin)
    if look.get("old") and look["style"] == "receding":
        d.line([(20, 18), (31, 18)], fill=lo)
    if look.get("beard"):
        beard(d, look["beard"], colors, skin, frame in (2, 3))
    hostile = humor.startswith("hostile")
    eyes(d, look, skin, hostile, frame == 1)
    brows(d, look, skin, humor)
    # Nariz.
    d.rectangle([25, 32, 26, 37], fill=hi)
    d.rectangle([27, 33, 27, 38], fill=lo)
    d.rectangle([23, 38, 28, 38], fill=lo)
    mouth(d, look, skin, humor, frame)
    if look.get("glasses"):
        glasses(d, look["glasses"])
    if look.get("earring"):
        d.rectangle([10, 36, 11, 38], fill=look["earring"])
        d.rectangle([40, 36, 41, 38], fill=look["earring"])
    return outlined(img)


def small(face, collar=True):
    """Retrato com metade do tamanho, com a gola de um macacão cinza ou só a
    cabeça (os pilotos em pé de make_pilots.py)."""
    side = SMALL * 2
    img = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    body = np.array(mi.body("rest"))
    for mark, tone in zip(mc.B, ("#f0f3f7", "#cfd6df", "#a7b1be", "#7c8796", "#566070")):
        body[(body[:, :, :3] == mark).all(axis=2), :3] = ImageColor(tone)
    if collar:
        img.paste(Image.fromarray(body, "RGBA"), ((side - BODY[0]) // 2, 48))
    img.alpha_composite(face, ((side - HEAD[0]) // 2, 0))
    px = np.array(img).astype(float)
    px[:, :, :3] *= px[:, :, 3:] / 255
    px = px.reshape(SMALL, 2, SMALL, 2, 4).mean(axis=(1, 3))
    solid = px[:, :, 3] > 100
    out = np.zeros((SMALL, SMALL, 4), np.uint8)
    out[solid, :3] = (px[solid, :3] * 255 / px[solid, 3:]).clip(0, 255)
    out[solid, 3] = 255
    return outlined(Image.fromarray(out, "RGBA"))


def main():
    ids = [entry["id"] for entry in json.loads(DATA.read_text(encoding="utf-8"))["avatars"]]
    assert sorted(ids) == sorted(LOOKS), "avatars.json e LOOKS têm ids diferentes"
    sheet = Image.new("RGBA", (HEAD[0] * len(HUMORES) * 4, HEAD[1] * len(ids)))
    faces = Image.new("RGBA", (SMALL * len(ids), SMALL))
    for row, name in enumerate(ids):
        for m, humor in enumerate(HUMORES):
            for f in range(4):
                sheet.paste(head(LOOKS[name], humor, f), ((m * 4 + f) * HEAD[0], row * HEAD[1]))
        faces.paste(small(head(LOOKS[name], "calm", 0)), (row * SMALL, 0))
    sheet.save(OUT / "avatars.png", optimize=True)
    faces.save(OUT / "avatars_small.png", optimize=True)


if __name__ == "__main__":
    main()
