#!/usr/bin/env python3
"""Gera os sons de tempo ruim das corridas (tudo original, sintetizado): o
aguaceiro e a ventania em laço e os trovões de perto e de longe.

Fica fora do make_audio.py, com sorteio próprio, para não mudar o ruído dos
outros efeitos.

Uso: python3 tools/audio/make_weather.py   (precisa de numpy)
Saída: game/assets/audio/sfx/{rain_heavy,thunder_near,thunder_far,wind}.wav
"""
import os

import numpy as np

from make_audio import RATE, ROOT, t_axis, write

RNG = np.random.default_rng(20261223)


def band_noise(seconds, low, high, slope=0.0):
    """Ruído entre low e high (Hz), com queda suave nas pontas. slope inclina o
    espectro (-1 = mais grave). Feito no espectro, então emenda sem estalo."""
    n = int(seconds * RATE)
    f = np.fft.rfftfreq(n, 1 / RATE)
    f[0] = f[1]
    shape = 1 / np.sqrt(1 + (low / f) ** 6) / np.sqrt(1 + (f / high) ** 6) * (f / low) ** slope
    out = np.fft.irfft(shape * np.exp(2j * np.pi * RNG.random(len(f))), n)
    return out / np.std(out)


def swells(seconds, count, start, end, width, fade):
    """Ondas de volume em momentos sorteados: o ribombar do trovão."""
    t = t_axis(seconds)
    out = np.zeros(len(t))
    for at in np.sort(RNG.uniform(start, end, count)):
        size = RNG.uniform(0.4, 1.0) * np.exp(-at / fade)
        w = RNG.uniform(*width)
        rise = np.clip((t - at) / (w * 0.25), 0, 1)
        out += size * rise * np.exp(-np.maximum(t - at, 0) / w)
    return out


def rain_heavy():
    # Massa de água cheia, com pingos grossos batendo por cima.
    d = 6.0
    n = int(d * RATE)
    body = band_noise(d, 250, 5000, -0.45)
    drops = np.zeros(n)
    for _ in range(900):
        k = int(RNG.uniform(0.004, 0.012) * RATE)
        hit = RNG.uniform(-1, 1, k) * np.exp(-np.linspace(0, 5, k)) * RNG.uniform(0.5, 2.0)
        # Os do fim continuam no começo, para o laço não ter emenda.
        drops[(RNG.integers(n) + np.arange(k)) % n] += hit
    write(os.path.join(ROOT, "sfx", "rain_heavy.wav"), body + drops, 0.6)


def thunder_near():
    # Estalo rasgado, pancada e ronco que vai embora.
    d = 5.0
    t = t_axis(d)
    tear = band_noise(d, 500, 7000, -0.3) * swells(d, 7, 0.0, 0.35, (0.02, 0.07), 0.4) * 1.3
    hit = band_noise(d, 60, 900, -0.5) * np.clip((t - 0.05) / 0.02, 0, 1) * np.exp(-t * 3.0) * 1.6
    roll = band_noise(d, 45, 320, -0.4) * swells(d, 9, 0.3, 3.2, (0.25, 0.7), 1.6)
    out = np.tanh((tear + hit + roll) * 0.6) * np.clip((d - t) / 1.2, 0, 1)
    write(os.path.join(ROOT, "sfx", "thunder_near.wav"), out, 0.95)


def thunder_far():
    # Só o ronco: chega aos poucos e rola por mais tempo.
    d = 6.0
    t = t_axis(d)
    roll = band_noise(d, 50, 240, -0.4) * swells(d, 12, 0.0, 4.0, (0.35, 0.9), 2.2)
    out = np.tanh(roll * 0.7) * np.clip(t / 0.3, 0, 1) * np.clip((d - t) / 1.5, 0, 1)
    write(os.path.join(ROOT, "sfx", "thunder_far.wav"), out, 0.9)


def wind():
    # Sopro grave e um assobio que sobe e desce, com ondas que fecham o laço.
    d = 8.0
    t = t_axis(d)
    wave = lambda turns, phase: 0.5 + 0.5 * np.sin(2 * np.pi * turns * t / d + phase)
    body = band_noise(d, 110, 700, -0.5) * (0.65 + 0.35 * wave(3, 0.4))
    low = band_noise(d, 480, 760) * wave(2, 0.0)
    high = band_noise(d, 820, 1250) * wave(3, 2.1) * wave(1, 1.0)
    write(os.path.join(ROOT, "sfx", "wind.wav"), body + 0.4 * low + 0.3 * high, 0.8)


if __name__ == "__main__":
    rain_heavy()
    thunder_near()
    thunder_far()
    wind()
