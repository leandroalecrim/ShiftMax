#!/usr/bin/env python3
"""Gera os pórticos de chegada: game/assets/sprites/gates/<uf>.png.

Um arquivo por estado, carregado só na corrida dele (veja FinishGate). Os
desenhos ficam em finish_gates.py. Passe siglas para gerar só alguns.
"""
import random
import sys

from PIL import Image

import finish_gates
from make_scenery import ROOT, Canvas


def main():
    out = ROOT / "assets/sprites/gates"
    out.mkdir(parents=True, exist_ok=True)
    for uf in sys.argv[1:] or finish_gates.ALL:
        c = Canvas(finish_gates.W, finish_gates.H)
        finish_gates.ALL[uf](finish_gates.GatePen(c, random.Random(uf)))
        c.outline()
        img = Image.new("RGBA", (c.w, c.h), (0, 0, 0, 0))
        img.putdata([(*map(int, px), 255) if px else (0, 0, 0, 0) for row in c.px for px in row])
        img.save(out / f"{uf}.png", optimize=True)
        print(uf)


if __name__ == "__main__":
    main()
