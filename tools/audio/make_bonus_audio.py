#!/usr/bin/env python3
"""Gera os sons dos bônus de pista (tudo original, sintetizado):
`pickup_nitro` (garrafa enchendo) e `turbo` (empurrão da faixa de turbo). A
moeda usa o `coin`, de make_audio.py.

Uso: python3 tools/audio/make_bonus_audio.py   (precisa de numpy)
"""
import math
import os

import numpy as np

from make_audio import RATE, ROOT, env, freq, lowpass, place, square, t_axis, write


def pickup_nitro():
    # Válvula: chiado curto; depois três notas que sobem.
    rng = np.random.default_rng(7)
    buf = np.zeros(int(0.5 * RATE))
    hiss = rng.uniform(-1, 1, int(0.16 * RATE))
    place(buf, 0, (hiss - lowpass(hiss, 0.4)) * env(len(hiss), 0.002, 0.05, 0.3, 0.08) * 0.5)
    for i, note in enumerate(["G5", "C6", "E6"]):
        d = 0.24 if i == 2 else 0.07
        tone = square(freq(note), d, 0.25) * env(int(d * RATE), 0.002, 0.05, 0.5, d * 0.6)
        place(buf, int((0.05 + 0.065 * i) * RATE), tone * 0.6)
    return buf


def turbo():
    # Baque grave, tom que sobe rápido e sopro que se abre e some.
    rng = np.random.default_rng(8)
    d = 1.0
    t = t_axis(d)
    thump = np.sin(2 * math.pi * (45 * t + 6 * (1 - np.exp(-t * 18)))) * np.exp(-t * 11)
    sweep = 180 * t + 420 * t * t
    rise = np.sign(np.sin(2 * math.pi * sweep)) * np.exp(-t * 4.5) * np.minimum(1, t * 40)
    air = rng.uniform(-1, 1, len(t))
    air = (air - lowpass(air, 0.12)) * np.minimum(1, t * 12) * np.exp(-t * 3.2)
    return thump + lowpass(rise, 0.35) * 0.35 + air * 0.5


if __name__ == "__main__":
    out = os.path.join(ROOT, "sfx")
    write(os.path.join(out, "pickup_nitro.wav"), pickup_nitro(), 0.55)
    write(os.path.join(out, "turbo.wav"), turbo(), 0.85)
