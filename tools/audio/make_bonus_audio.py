#!/usr/bin/env python3
"""Gera o som da garrafa de nitro da pista, `pickup_nitro` (original,
sintetizado). A moeda usa o `coin`, de make_audio.py.

Uso: python3 tools/audio/make_bonus_audio.py   (precisa de numpy)
"""
import os

import numpy as np

from make_audio import RATE, ROOT, env, freq, lowpass, place, square, write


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


if __name__ == "__main__":
    out = os.path.join(ROOT, "sfx")
    write(os.path.join(out, "pickup_nitro.wav"), pickup_nitro(), 0.55)
