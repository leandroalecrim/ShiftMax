#!/usr/bin/env python3
"""Gera os sons dos bônus de pista e do vácuo (tudo original, sintetizado):
`pickup_nitro` (garrafa enchendo), `draft_wind` (laço do vento atrás do rival)
e `draft_boost` (sopro do embalo). A moeda usa o `coin`, de make_audio.py.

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


def draft_wind():
    # Ar passando rápido: ruído sem grave nem chiado, com o fim emendado no começo.
    rng = np.random.default_rng(9)
    n, fade = int(1.6 * RATE), int(0.3 * RATE)
    air = rng.uniform(-1, 1, n + fade)
    air = lowpass(air, 0.22)
    air -= lowpass(air, 0.05)
    t = np.linspace(0, math.pi / 2, fade)
    air[:fade] = air[:fade] * np.sin(t) + air[n:] * np.cos(t)
    return air[:n]


def draft_boost():
    # Sopro que se abre depressa e some.
    rng = np.random.default_rng(10)
    t = t_axis(0.8)
    air = rng.uniform(-1, 1, len(t))
    low, high = lowpass(air, 0.1), lowpass(air, 0.35)
    open_up = np.minimum(1, t * 6)
    return (low * (1 - open_up) * 2 + (high - low) * open_up) * np.minimum(1, t * 14) * np.exp(-t * 4)


if __name__ == "__main__":
    out = os.path.join(ROOT, "sfx")
    write(os.path.join(out, "pickup_nitro.wav"), pickup_nitro(), 0.55)
    write(os.path.join(out, "draft_wind.wav"), draft_wind(), 0.5)
    write(os.path.join(out, "draft_boost.wav"), draft_boost(), 0.6)
