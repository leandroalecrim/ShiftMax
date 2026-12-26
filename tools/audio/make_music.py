#!/usr/bin/env python3
"""Compõe e sintetiza a trilha do jogo: corridas, menus, chegada e cenas.

Uso: python3 tools/audio/make_music.py [música...]   (numpy e ffmpeg)
Saída: game/assets/audio/music/*.ogg, 44100 Hz, estéreo.

Tudo é original e sai deste arquivo. São cinco estilos:

- race: síntese FM dos consoles de 16 bits, para as corridas. Acordes graves que
  ficam parados por dois compassos, uma figura curta que se repete por cima e
  melodia espaçada. MOODS muda o tom conforme o clima e a hora do dia.
- disco: house francesa, com laço filtrado e voz de robô (título e pódio).
- funk: riff distorcido e batida seca (boxes, oficina e carro novo).
- cinema: cordas graves, metais e tambores (abertura e campeão).
- slowed: fita desacelerada com muito eco (viagem e fim de campanha).

As notas são graus da escala (0 é a tônica, 7 a oitava acima), então o mesmo
tema toca em menor ou em maior trocando só o modo (ver Theme). O tempo é contado
em batidas, e cada compasso tem quatro.
"""
import functools
import multiprocessing
import os
import subprocess
import sys

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio", "music")
TAU = 2 * np.pi
TARGET_RMS = 0.13  # Mesmo volume médio em todas as músicas...
QUIET = {"campaign_end": 0.6}  # ...menos nestas (fração do volume).


def axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def smooth(x, low=None, high=None, order=2):
    """Passa-baixa e/ou passa-alta por FFT; em laço, não deixa emenda."""
    f = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = np.ones(len(f))
    if low:
        gain /= np.sqrt(1 + (f / low) ** (2 * order))
    if high:
        gain *= 1 / np.sqrt(1 + (high / np.maximum(f, 1e-3)) ** (2 * order))
    return np.fft.irfft(np.fft.rfft(x, axis=0) * (gain if x.ndim == 1 else gain[:, None]), len(x), axis=0)


# --- Vozes ------------------------------------------------------------------
# Envelope: (ataque, queda, sustentação, soltura), em segundos.


def shape(t, length, envelope):
    attack, decay, sustain, release = envelope
    body = np.minimum(t / attack, 1) * (sustain + (1 - sustain) * np.exp(-np.maximum(t - attack, 0) / decay))
    return body * np.clip((length - t) / release, 0, 1)


def vibrato(t, depth, rate=5.3):
    return depth * np.sin(TAU * rate * t) * np.clip(t / 0.4 - 0.5, 0, 1)


def fm(m, length, envelope, ratio=1, index=1.0, decay=0.3, feedback=0.0, vib=0.0, drive=0.0):
    """Dois operadores, como no chip FM: o brilho (index) cai com o tempo."""
    t = axis(length)
    p = TAU * hz(m) * t + vibrato(t, vib)
    mod = np.sin(ratio * p + feedback * np.sin(ratio * p))
    x = np.sin(p + index * (0.25 + 0.75 * np.exp(-t / decay)) * mod)
    return (np.tanh(drive * x) if drive else x) * shape(t, length, envelope)


def filtered(m, length, envelope, cut, q=0.8, odd=False, detune=0, vib=0.0, slide=0, drive=0.0):
    """Serra (ou quadrada, com [odd]) somada harmônico a harmônico, já com o
    filtro: cut é (base, abertura, queda), e a queda negativa abre devagar."""
    t = axis(length)
    coarse = t[::64]
    base, opening, decay = cut
    fall = np.exp(-coarse / decay) if decay > 0 else np.sin(np.pi * np.clip(coarse / length, 0, 1)) ** 1.3
    corner = base + opening * fall
    cents = detune + slide * np.exp(-t / 0.05) + 1200 / np.log(2) * vibrato(t, vib) * 0.02
    phase = TAU * np.cumsum(hz(m) * 2 ** (cents / 1200)) / RATE + m * 1.7 + detune
    out = np.zeros_like(t)
    for k in range(1, int(9000 / hz(m)) + 1, 2 if odd else 1):
        r = k * hz(m) / corner
        gain = 1 / np.sqrt((1 - r * r) ** 2 + (r / q) ** 2)
        if gain.max() / k > 2e-3:
            out += np.interp(t, coarse, gain) * np.sin(k * phase) / k
    out *= 0.8 if odd else 0.6
    return (np.tanh(drive * out) if drive else out) * shape(t, length, envelope)


VOWELS = {"a": (730, 1090, 2440), "o": (480, 850, 2400), "e": (480, 1850, 2550), "u": (320, 800, 2250),
          "i": (290, 2250, 3000)}


def robot(m, length, start, end):
    """Voz de robô: serras passando por formantes que deslizam entre vogais."""
    t = axis(length)
    u = np.clip(t / max(length * 0.6, 0.05), 0, 1)
    u = u * u * (3 - 2 * u)
    out = np.zeros_like(t)
    formants = list(zip(VOWELS[start], VOWELS[end], (110, 130, 200), (1, 0.75, 0.4)))
    for detune in (-9, 0, 9):
        phase = TAU * hz(m) * 2 ** (detune / 1200) * t + detune
        for k in range(1, int(5500 / hz(m))):
            gain = 0.10
            for a, b, width, level in formants:
                gain = gain + level * np.exp(-(((k * hz(m) - (a + (b - a) * u)) / width) ** 2) / 2)
            out += gain * np.sin(k * phase) / k ** 0.45
    return 0.28 * out * shape(t, length, (0.015, 1, 0.9, 0.05))


def deep(m, length, envelope, overtone):
    """Subgrave, com um pouco da oitava para soar em alto-falante pequeno."""
    t = axis(length)
    return (np.sin(TAU * hz(m) * t) + overtone * np.sin(2 * TAU * hz(m) * t)) * shape(t, length, envelope)


# --- Bateria ----------------------------------------------------------------


def noise(length, seed, **band):
    return smooth(np.random.default_rng(seed).standard_normal(int(length * RATE)), **band)


def kick(top, low, decay, click):
    t = axis(0.45)
    phase = TAU * np.cumsum(low + (top - low) * np.exp(-t / 0.028)) / RATE
    body = np.tanh(1.6 * np.sin(phase) * np.exp(-t / decay)) * np.clip((0.45 - t) / 0.05, 0, 1)
    return body + click * noise(0.45, 1, high=2500) * np.exp(-t / 0.004)


def snare(tone=185, decay=0.11):
    t = axis(0.32 + decay)
    body = np.sin(TAU * tone * t + 3 * np.exp(-t / 0.02)) * np.exp(-t / 0.07)
    return (0.55 * noise(0.32 + decay, 2, high=1400) * np.exp(-t / decay) + 0.8 * body) * np.clip((t[-1] - t) / 0.03, 0, 1)


def clap():
    t = axis(0.22)
    burst = sum(np.exp(-np.maximum(t - o, 0) / 0.006) * (t >= o) for o in (0, 0.011, 0.023))
    return noise(0.22, 3, high=900, low=6500) * (np.exp(-t / 0.055) * 0.7 + burst * 0.5) * np.clip((0.22 - t) / 0.03, 0, 1)


def hat(decay):
    t = axis(decay * 6)
    return noise(decay * 6, 4, high=7500, order=4) * np.exp(-t / decay)


def crash():
    t = axis(2.4)
    return noise(2.4, 5, high=3500) * np.exp(-t / 0.55) * np.clip((2.4 - t) / 0.2, 0, 1)


def tom(m):
    t = axis(0.5)
    return np.sin(TAU * np.cumsum(hz(m) * (1 + 0.7 * np.exp(-t / 0.05))) / RATE) * np.exp(-t / 0.13) * np.clip((0.5 - t) / 0.05, 0, 1)


def riser(length):
    """Ruído que abre até o corte seguinte."""
    t = axis(length)
    u = t / length
    return (noise(length, 6, low=900) * (1 - u) + noise(length, 7, high=1800, low=9000) * u) * u ** 2


SYNTH_KICK = (180, 49, 0.16, 0.3)
FM_KICK = (260, 52, 0.12, 0.12)
BIG_KICK = (150, 42, 0.26, 0.15)


# --- Mesa de som -------------------------------------------------------------


class Song:
    """Cada instrumento soma num canal estéreo. Em laço, o que passa do fim
    (notas, eco e sala) continua no começo, e a emenda não se ouve."""

    def __init__(self, bpm, beats, tail=None):
        self.beat = 60 / bpm
        self.loop = tail is None
        self.total = round((beats * self.beat + (tail or 0)) * RATE)
        self.bus = {}
        self.kicks = []
        self.cache = {}

    def put(self, bus, sound, beat, gain=1.0, pan=0.0):
        track = self.bus.setdefault(bus, np.zeros((self.total, 2)))
        stereo = sound[:, None] * [gain * min(1, 1 - pan), gain * min(1, 1 + pan)]
        start = round(beat * self.beat * RATE)
        while len(stereo) and start < self.total:
            count = min(len(stereo), self.total - start)
            track[start:start + count] += stereo[:count]
            stereo = stereo[count:] if self.loop else stereo[:0]
            start = 0

    def play(self, bus, beat, gain, voice, *args, pan=0.0, **more):
        key = (voice, args, tuple(more.items()))
        if key not in self.cache:
            self.cache[key] = voice(*args, **more)
        self.put(bus, self.cache[key], beat, gain, pan)

    def kick(self, beat, sort, gain=1.0):
        self.play("kick", beat, gain, kick, *sort)
        self.kicks.append(beat)

    def duck(self, bus, depth, release=0.5):
        """Abaixa o canal por um instante a cada bumbo."""
        if bus not in self.bus:
            return
        level = np.ones(self.total)
        t = np.arange(int(self.beat * RATE))
        dip = 1 - depth * (1 - np.clip(t / (release * self.beat * RATE), 0, 1)) ** 1.5 * np.minimum(t / 90, 1)
        for beat in self.kicks:
            start = round(beat * self.beat * RATE)
            part = level[start:start + len(dip)]
            np.minimum(part, dip[:len(part)], out=part)
        self.bus[bus] *= level[:, None]

    def shift(self, x, samples):
        out = np.roll(x, samples, axis=0)
        if not self.loop:
            out[:samples] = 0
        return out

    def echo(self, bus, beats, feedback, gain, low=2800):
        """Repetições que escurecem e trocam de lado."""
        if bus not in self.bus:
            return
        tap = self.bus[bus]
        out = tap.copy()
        for k in range(6):
            tap = smooth(self.shift(tap, round(beats * self.beat * RATE)), low=low, order=1)[:, ::-1]
            out += gain * feedback ** k * tap
        self.bus[bus] = out

    def room(self, bus, wet, seconds, low=3200):
        if bus in self.bus:
            self.bus[bus] = self.bus[bus] + wet * self.reverb(self.bus[bus], seconds, low)

    def reverb(self, x, seconds, low, delay=0.02):
        """Sala: ruído que decai, com a cauda mais escura que o começo."""
        t = axis(seconds * 1.3)
        grain = np.random.default_rng(3).standard_normal((len(t), 2))
        fall = np.exp(-6.9 * t / seconds)[:, None], np.exp(-4.6 * t / seconds)[:, None]
        impulse = smooth(grain, low=low) * fall[0] + 0.6 * smooth(grain, low=low / 4) * fall[1]
        impulse *= np.minimum(t / 0.012, 1)[:, None] / np.sqrt((impulse ** 2).sum(0))
        impulse = np.concatenate([np.zeros((int(delay * RATE), 2)), impulse])
        size = len(x) if self.loop else len(x) + len(impulse)
        if len(impulse) > size:
            impulse = impulse[:size]
        return np.fft.irfft(np.fft.rfft(x, size, axis=0) * np.fft.rfft(impulse, size, axis=0), size, axis=0)[:len(x)]

    def sweep(self, bus, points):
        """Filtro que abre e fecha no canal todo: [(batida, corte em Hz)]."""
        beats, corners = zip(*points)
        bank = np.geomspace(150, 16000, 20)
        curve = np.interp(np.arange(self.total) / RATE / self.beat, beats, np.log(corners))
        place = np.interp(curve, np.log(bank), np.arange(len(bank)))
        out = np.zeros_like(self.bus[bus])
        for i, corner in enumerate(bank):
            weight = np.clip(1 - abs(place - i), 0, 1)
            if weight.any():
                out += weight[:, None] * smooth(self.bus[bus], low=corner)
        self.bus[bus] = out

    def mix(self, **levels):
        return sum(levels.get(name, 1.0) * track for name, track in self.bus.items())


def slow_down(x, song, speed, wet=0.9, seconds=5.0):
    """Fita desacelerada: mais lenta e mais grave, com oscilação e muito eco."""
    size = round(len(x) / speed)
    t = np.arange(size) / size
    turns = round(size / RATE * 0.55)  # Número inteiro de voltas: a emenda fecha.
    place = np.arange(size) * speed + RATE * 0.0011 * np.sin(TAU * turns * t)
    if song.loop:
        track = np.stack([np.interp(place, np.arange(len(x)), x[:, i], period=len(x)) for i in (0, 1)], 1)
    else:
        track = np.stack([np.interp(place, np.arange(len(x)), x[:, i]) for i in (0, 1)], 1)
    low = smooth(track, low=170)
    track = smooth(track, low=5200, order=1)
    return 0.62 * track + wet * song.reverb(smooth(track, high=220), seconds, 2600, 0.045) + 0.55 * low


def master(x, level, drive=1.3, tone=16000):
    """Tira o grave inaudível, centra os graves e iguala o volume."""
    x = smooth(x, low=tone, high=30)
    side = smooth((x[:, 0] - x[:, 1]) / 2, high=140)
    middle = x.mean(1)
    x = np.stack([middle + side, middle - side], 1)
    for _ in range(4):
        x = x * TARGET_RMS / np.sqrt((x ** 2).mean())
        x = np.tanh(drive * x) / drive
    return x * level


# --- Harmonia -----------------------------------------------------------------

MODES = {"minor": (0, 2, 3, 5, 7, 8, 10), "major": (0, 2, 4, 5, 7, 9, 10)}


class Theme:
    """Um tema em graus da escala. Cada trecho (a, b) tem 8 compassos: a lista
    de (baixo, acorde) por compasso e a melodia [(batida, duração, grau)]. No
    baixo -17 o acorde é o quinto grau, e o sétimo da escala sobe meio tom."""

    def __init__(self, tonic, bpm, figure, a, b):
        self.tonic, self.bpm, self.figure = tonic, bpm, figure
        self.parts = {"a": a, "b": b}

    def note(self, degree, bar, part, mode, key):
        octave, step = divmod(degree, 7)
        raised = step == 6 and self.parts[part][0][bar % 8][0] == -17
        return self.tonic + key + 12 * octave + (11 if raised else MODES[mode][step])


def pairs(*chords):
    """Acordes de dois compassos; uma tupla de dois dá um compasso a cada."""
    bars = []
    for chord in chords:
        bars += list(chord) if isinstance(chord[0], tuple) else [chord, chord]
    return bars


ONE = Theme(62, 130, (0, 3, 1, 2, 3, 1, 2, 3), (
    pairs((-14, (-3, 0, 1, 2)), (-15, (-4, -1, 1, 4)), (-18, (-2, 0, 2, 4)),
          ((-16, (-3, 0, 2, 5)), (-17, (-3, -1, 1, 3)))),
    [(0, 3, 4), (3, 1, 6), (4, 2, 3), (6, 1, 2), (7, 1, 1), (8, 3, 1), (11, 1, 3), (12, 4, 6), (16, 3, 5), (19, 1, 4),
     (20, 2, 3), (22, 2, 4), (24, 3, 2), (27, 1, 3), (28, 2, 1), (30, 2, 6)],
), (
    pairs((-16, (-2, 0, 2, 4)), (-15, (-4, -1, 1, 3)), (-14, (-3, 0, 2, 4)), (-17, (-3, -1, 1, 3))),
    [(0, 1.5, 7), (1.5, 1.5, 9), (3, 1, 7), (4, 3, 5), (7, 1, 6), (8, 1.5, 8), (9.5, 1.5, 6), (11, 1, 8), (12, 3, 6),
     (15, 1, 4), (16, 3, 7), (19, 1, 9), (20, 4, 4), (24, 2, 8), (26, 2, 6), (28, 3, 4), (31, 1, 6)],
))
TWO = Theme(64, 140, (0, 2, 3, 0, 2, 3, 1, 2), (
    pairs((-14, (-3, 0, 2, 4)), (-17, (-3, -1, 1, 4)), (-16, (-2, 0, 2, 4)),
          ((-18, (-2, 0, 3, 5)), (-15, (-1, 1, 3, 6)))),
    [(0, 2.5, 4), (2.5, 1.5, 7), (4, 4, 4), (8, 2.5, 6), (10.5, 1.5, 4), (12, 3, 1), (15, 1, 3), (16, 2.5, 2),
     (18.5, 1.5, 4), (20, 4, 5), (24, 2.5, 5), (26.5, 1.5, 3), (28, 2, 6), (30, 2, 8)],
), (
    pairs((-18, (-2, 0, 3, 5)), (-14, (-3, 0, 2, 4)), (-15, (-1, 1, 3, 6)), (-17, (-3, -1, 1, 4))),
    [(0, 1, 5), (1, 1, 7), (2, 2, 5), (4, 3, 3), (7, 1, 4), (8, 1, 4), (9, 1, 7), (10, 2, 4), (12, 4, 2), (16, 1, 6),
     (17, 1, 8), (18, 2, 6), (20, 3, 3), (23, 1, 5), (24, 2, 4), (26, 2, 6), (28, 4, 8)],
))
THREE = Theme(60, 150, (3, 2, 1, 0, 1, 2, 3, 1), (
    pairs((-14, (-3, 0, 2, 4)), (-11, (-4, -2, 0, 3)), (-15, (-4, -1, 1, 3)),
          ((-14, (-3, 0, 2, 4)), (-17, (-3, -1, 1, 4)))),
    [(0, 3, 4), (3, 1, 6), (4, 4, 7), (8, 3, 5), (11, 1, 7), (12, 4, 3), (16, 3, 6), (19, 1, 8), (20, 4, 3),
     (24, 3, 2), (27, 1, 4), (28, 2, 6), (30, 2, 1)],
), (
    pairs((-16, (-2, 0, 2, 5)), (-11, (-4, -2, 0, 3)), (-14, (-3, 0, 2, 4)), (-15, (-4, -1, 1, 3))),
    [(0, 1.5, 7), (1.5, 1.5, 5), (3, 1, 7), (4, 4, 9), (8, 1.5, 7), (9.5, 1.5, 5), (11, 1, 3), (12, 4, 5),
     (16, 1.5, 4), (17.5, 1.5, 7), (19, 1, 9), (20, 4, 7), (24, 1.5, 8), (25.5, 1.5, 6), (27, 1, 3), (28, 4, 6)],
))


# --- Corridas -------------------------------------------------------------------

# Desenhos em colcheias: graus acima do baixo do compasso (None é pausa).
BASS = {
    "drive": (0, 0, 0, 7, 0, 0, 7, 0),
    "bounce": (0, None, 7, 0, None, 7, 0, 7),
    "funk": (0, None, 0, 7, None, 4, 7, 4),
    "gallop": (0, 0, 7, 0, 0, 7, 0, 4),
}
# Bumbo e caixa, em batidas; o segundo bumbo entra nos compassos ímpares.
GROOVES = {
    "rock": ((0, 2), (1.5,), (1, 3)),
    "dance": ((0, 1, 2, 3), (), (1, 3)),
    "half": ((0, 2.5), (1.5,), (2,)),
    "double": ((0, 0.5, 2, 2.5), (1.5, 3.5), (1, 3)),
    "pulse": ((0, 2), (), ()),
}


def brass(s, beat, length, m, gain):
    s.play("lead", beat, gain, fm, m, length, (0.012, 0.8, 0.7, 0.06), 1, 3.6, 0.9, 1.1, 0.06, 1.7)
    s.play("lead", beat, gain * 0.66, fm, m - 12, length, (0.012, 0.8, 0.7, 0.06), 2, 1.2, 0.4, 0, 0.06)


def guitar(s, beat, length, m, gain):
    for detune, pan in ((-6, -0.3), (6, 0.3)):
        s.play("lead", beat, gain * 0.6, filtered, m, length, (0.01, 1.2, 0.8, 0.06), (2600, 900, 0.3), 1.2, False, detune,
               0.06, -60, 4.0, pan=pan)


def bell(s, beat, length, m, gain):
    s.play("lead", beat, gain * 0.55, fm, m + 12, length + 0.6, (0.004, 0.5, 0.12, 0.5), 3.5, 1.6, 0.25)
    s.play("lead", beat, gain * 0.9, fm, m, length + 0.3, (0.01, 0.7, 0.4, 0.3), 1, 0.8, 0.5)


def flute(s, beat, length, m, gain):
    s.play("lead", beat, gain * 1.2, fm, m, length, (0.05, 1.0, 0.8, 0.12), 1, 0.7, 0.8, 0.4, 0.09)


def square(s, beat, length, m, gain):
    s.play("lead", beat, gain * 0.9, filtered, m, length, (0.015, 1.0, 0.75, 0.08), (1500, 1800, 0.35), 1.5, True, 0, 0.07)


# Tom de cada momento da corrida. "key" em semitons, "speed" multiplica o
# andamento, "power" são quintas distorcidas, "wet" é o tamanho do eco e "tone",
# o corte dos agudos. Sem momento (nublado de dia), o tema toca como é.
PLAIN = dict(mode="minor", key=0, speed=1.0, groove="rock", bass="drive", lead=brass, octave=0, pad=1.0, power=0.0,
             sub=0.0, saws=0.0, wet=1.0, tone=16000, thirds=False, claps=False)
MOODS = {
    # Com mais graves e com mais sintetizadores, para revezar com o tema.
    "bass": dict(sub=0.42, bass="gallop", key=-2, groove="dance"),
    "synth": dict(saws=0.11, lead=square, groove="dance", claps=True),
    # Céu aberto: em maior.
    "sunny": dict(mode="major", speed=1.06, groove="dance", bass="bounce", octave=12, pad=0.7, thirds=True, claps=True),
    "morning": dict(mode="major", key=2, lead=flute, bass="bounce", octave=12, pad=0.8, wet=1.3, thirds=True),
    "afternoon": dict(mode="major", key=-2, speed=1.02, bass="funk", pad=0.8, claps=True, thirds=True),
    # Escuro ou fechado: em menor, cada vez mais pesado.
    "night": dict(lead=square, saws=0.05, sub=0.2, wet=1.5, tone=11000),
    "deep_night": dict(key=-4, speed=0.92, groove="half", lead=guitar, power=0.17, sub=0.45, wet=1.8, tone=8000),
    "rain": dict(key=-3, speed=0.92, groove="half", power=0.11, sub=0.4, wet=2.4, tone=6500),
    "storm": dict(key=-4, speed=1.04, groove="double", bass="gallop", lead=guitar, power=0.2, sub=0.3, wet=1.5, tone=9500),
    "snow": dict(key=3, speed=0.95, lead=bell, bass="bounce", octave=12, saws=0.05, wet=2.2),
    "fog": dict(key=-2, speed=0.9, groove="pulse", lead=flute, sub=0.4, saws=0.04, wet=2.8, tone=6000),
}

# (trecho, bateria, melodia, dobra): a figura e o bumbo sozinhos abrem e voltam
# no meio, como descanso.
RACE_FORM = (("a", "pulse", False, False), ("a", "full", True, False), ("b", "full", True, False),
             ("a", "break", False, False), ("a", "full", True, True), ("b", "full", True, True))


def race(theme, mood="", form=RACE_FORM):
    look = dict(PLAIN, **MOODS.get(mood, {}))
    s = Song(theme.bpm * look["speed"], len(form) * 32)
    b = s.beat
    kicks, extra, snares = GROOVES[look["groove"]]
    for index, (part, drums, sings, doubled) in enumerate(form):
        chords, melody = theme.parts[part]
        full = drums == "full"
        for bar in range(8):
            q = (index * 8 + bar) * 4
            low, chord = chords[bar]
            note = functools.partial(theme.note, bar=bar, part=part, mode=look["mode"], key=look["key"])
            root = note(low)
            # Acorde parado enquanto o baixo não muda.
            if bar == 0 or chords[bar - 1] != chords[bar]:
                hold = 2 if bar < 7 and chords[bar + 1] == chords[bar] else 1
                length = hold * 4 * b
                slow = (0.02, 1.5, 0.75, 0.12)
                for m, pan in ((root + 12, -0.3), (note(low + 4) + 12, 0.3), (root + 24, 0)):
                    s.play("pad", q, 0.27 * look["pad"], fm, m, length, slow, 1, 3.4, 2.5, 1.1, 0, 2.2, pan=pan)
                if drums != "break":
                    s.play("bass", q, 0.24 if full else 0.5, deep, root, length, slow, 0.35)
                    if look["sub"]:
                        s.play("bass", q, look["sub"], deep, root if root >= 33 else root + 12, length, slow, 0.5)
                if look["power"] and full:
                    for m, detune, pan in ((root + 12, -7, -0.5), (note(low + 4) + 12, 6, 0.5), (root, 4, 0)):
                        s.play("power", q, look["power"], filtered, m, length, (0.01, 2.0, 0.7, 0.1), (1700, 1200, 0.5), 1,
                               False, detune, 0, 0, 5.0, pan=pan)
                if look["saws"]:
                    for m, detune, pan in zip(chord, (-8, 7, -6, 9), (-0.7, 0.7, -0.35, 0.35)):
                        s.play("saws", q, look["saws"], filtered, note(m), length, (0.25, 3, 0.9, 0.25), (700, 1900, -1), 0.8,
                               False, detune, pan=pan)
            for i in range(8):
                m = note(chord[theme.figure[i]]) + 12 + look["octave"]
                quiet = 0.5 if look["octave"] else 1.0
                s.play("arp", q + i / 2, 0.34 * quiet, fm, m, 0.8 * b, (0.004, 0.16, 0.15, 0.08), 2, 1.0, 0.1,
                       pan=0.25 if i % 2 else -0.25)
                step = BASS[look["bass"]][i]
                if full and step is not None:
                    s.play("bass", q + i / 2, 0.55, fm, note(low + step), 0.42 * b, (0.004, 0.3, 0.6, 0.03), 1, 3.4, 0.12, 0.8,
                           0, 1.8)
            fill = bar == 7
            if full:
                for k in kicks + (extra if bar % 2 else ()):
                    s.kick(q + k, FM_KICK)
                for k in snares:
                    if not (fill and k == 3):
                        s.play("drums", q + k, 0.75, snare)
                        if look["claps"]:
                            s.play("drums", q + k, 0.35, clap)
                for i in range(8):
                    loud = 0.3 if snares else 0.12
                    s.play("drums", q + i / 2, loud, hat, 0.05 if i % 2 else 0.018)
            elif drums == "break" or bar >= 4:
                for k in (0, 2) if look["groove"] in ("half", "pulse") else range(4):
                    s.kick(q + k, FM_KICK, 0.9)
            if fill:
                for i, m in enumerate((50, 50, 47, 47, 43, 43)):
                    s.play("drums", q + 2.5 + i / 4, 0.5, tom, m)
        if full:
            s.play("drums", index * 32, 0.22, crash)
        if sings:
            for beat, length, degree in melody:
                note = functools.partial(theme.note, bar=int(beat // 4), part=part, mode=look["mode"], key=look["key"])
                look["lead"](s, index * 32 + beat, length * b * 0.97, note(degree), 0.33)
                if doubled:  # Na volta, uma segunda voz por baixo.
                    under = note(degree - 2) if look["thirds"] else note(degree) - 12
                    look["lead"](s, index * 32 + beat, length * b * 0.97, under, 0.17)
    wet = look["wet"]
    s.echo("lead", 0.75, 0.45, 0.32 * min(wet, 1.6))
    s.echo("arp", 0.75, 0.5, 0.35 * min(wet, 1.6))
    s.room("arp", 0.25 * wet, 1.2 + 0.6 * wet)
    s.room("lead", 0.22 * wet, 1.2 + 0.6 * wet)
    s.room("pad", 0.18 * wet, 1.3 + 0.6 * wet)
    s.room("drums", 0.08 * wet, 0.6 + 0.5 * wet)
    s.duck("saws", 0.5)
    return s, s.mix(), dict(tone=look["tone"])


# --- Menus e cenas ------------------------------------------------------------------


def bars_of(theme, part, mode, key, count, start=0):
    """[(batida, nota, baixo, acorde, compasso)] de [count] compassos."""
    for i in range(count):
        low, chord = theme.parts[part][0][i % 8]
        yield start + i * 4, functools.partial(theme.note, bar=i, part=part, mode=mode, key=key), low, chord, i


def disco(s, theme, part, start, count, mode="minor", key=0, drums=2, voice=False, harmony=False):
    """House francesa. drums: 0 sem bateria, 1 só bumbo e chimbal, 2 completa."""
    b = s.beat
    line = (0, 0, 7, 0, 4, 0, 6, 7, 0, 0, 7, 0, 4, 6, 7, 4)
    chop = (1, 0, 0.4, 1, 0.4, 0, 1, 0.5, 0, 0.5, 1, 0, 0.8, 0, 1, 0.5)
    for q, note, low, chord, i in bars_of(theme, part, mode, key, count, start):
        for k in range(4):
            if drums:
                s.kick(q + k, SYNTH_KICK)
                s.play("drums", q + k + 0.5, 0.39, hat, 0.06)
                for o in (0.25, 0.75):
                    s.play("drums", q + k + o, 0.17, hat, 0.012)
            if drums > 1 and k % 2:
                s.play("drums", q + k, 0.7, clap)
        for j in range(16):
            s.play("loop", q + j / 4, 0.52, filtered, note(low + line[j]), 0.23 * b, (0.003, 0.2, 0.7, 0.02), (300, 2200, 0.035),
                   2.2, drive=1.6)
            if chop[j]:
                for m, pan in zip(chord, (-0.6, 0.6, -0.3, 0.3)):
                    s.play("loop", q + j / 4, 0.12 * chop[j], fm, note(m) + 12, 0.3 * b, (0.003, 0.1, 0.35, 0.03), 1, 1.3, 0.06, pan=pan)
                    s.play("loop", q + j / 4, 0.05 * chop[j], filtered, note(m) + 12, 0.3 * b, (0.003, 0.1, 0.35, 0.03),
                           (3500, 0, 1), pan=pan)
        for m in chord[1:]:
            for detune, pan in ((-11, -0.7), (10, 0.7)):
                s.play("loop", q, 0.055, filtered, note(m) + 12, 4 * b, (0.12, 3, 0.9, 0.1), (4200, 0, 1), 0.8, False, detune, pan=pan)
    if voice:
        vowels = "aeouioaeeoauaoei"
        chords, melody = theme.parts[part]
        for index, (beat, length, degree) in enumerate(m for r in range(count // 8) for m in
                                                       ((x[0] + r * 32, x[1], x[2]) for x in melody)):
            bar = int(beat // 4) % 8
            note = functools.partial(theme.note, bar=bar, part=part, mode=mode, key=key)
            sound = vowels[index % 16], vowels[(index + 5) % 16]
            s.play("voice", start + beat, 0.72, robot, note(degree) - 12, length * b * 0.95, *sound)
            for m in [d for d in chords[bar][1] if d < degree][-2:] if harmony else ():
                s.play("voice", start + beat, 0.29, robot, note(m) - (12 if m > 0 else 0), length * b * 0.95, *sound,
                       pan=0.3 if m % 2 else -0.3)


def disco_mix(s):
    s.duck("loop", 0.72)
    s.echo("voice", 0.75, 0.35, 0.22)
    s.room("voice", 0.16, 1.1, 5000)
    s.room("drums", 0.08, 0.6, 6000)


def funk(s, theme, part, start, count, mode="minor", key=0, drums=2, opening=(0.2, 1.0), lead=False, pad=False):
    """Riff distorcido que o filtro vai abrindo e batida seca."""
    b = s.beat
    riff = ((0, 0.75, 0), (0.75, 0.25, 7), (1.5, 0.5, 6), (2, 0.75, 4), (2.75, 0.25, 6), (3.25, 0.5, 2), (3.75, 0.25, 3))
    line = ((0, 0.7, 0), (0.75, 0.2, 0), (1.5, 0.45, 0), (2.5, 0.2, 7), (2.75, 0.2, 0), (3.25, 0.6, 0))
    for q, note, low, chord, i in bars_of(theme, part, mode, key, count, start):
        for k in range(4 if drums else 0):
            s.kick(q + k, SYNTH_KICK, 0.9)
            s.play("drums", q + k + 0.5, 0.4, hat, 0.045)
            if drums > 1:
                if k % 2:
                    s.play("drums", q + k, 1.0, clap)
                    s.play("drums", q + k, 0.54, snare, 170)
                for o in (0.25, 0.75):
                    s.play("drums", q + k + o, 0.23, hat, 0.014)
        wide = opening[0] + (opening[1] - opening[0]) * i / max(count - 1, 1)
        for index, (o, length, step) in enumerate(riff):
            corner = round((350 + 1500 * wide ** 1.5) * (1 + 0.35 * np.sin(i * 1.9 + index)))
            cut = (corner * 0.55, corner * 1.7, 0.13)
            for m, level, odd in ((note(low + 14 + step), 1.0, False), (note(low + 7 + step), 0.7, True)):
                s.play("riff", q + o, 0.32 * level, filtered, m, length * b * 0.95, (0.004, 0.5, 0.75, 0.02), cut, 4.5, odd, 0, 0,
                       -120 if length > 0.5 else 0, 3.2)
        for o, length, step in line:
            s.play("bass", q + o, 0.52, filtered, note(low + step), length * b, (0.004, 0.4, 0.8, 0.02), (180, 500, 0.07), 1.6, drive=2.0)
        if pad:
            for m, detune, side in zip(chord, (-8, 5, -4, 8), (-0.6, 0.6, -0.3, 0.3)):
                s.play("pad", q, 0.13, filtered, note(m), 4 * b, (0.1, 2, 0.9, 0.1), (1100, 0, 1), 0.9, False, detune, pan=side)
        if lead:
            for beat, length, degree in theme.parts[part][1]:
                if int(beat // 4) == i % 8:
                    s.play("lead", start + i // 8 * 32 + beat, 0.25, filtered, note(degree), length * b * 0.95, (0.008, 0.8, 0.75, 0.04),
                           (700, 2200, 0.3), 3, True, 0, 0.1, -200, 2.2)


def funk_mix(s):
    s.echo("lead", 0.75, 0.4, 0.25)
    s.room("lead", 0.15, 1.2, 4000)
    s.room("drums", 0.1, 0.7, 5000)
    s.duck("bass", 0.7, 0.4)
    s.duck("riff", 0.35, 0.4)
    s.duck("pad", 0.8)


def strings(s, beat, beats, notes, gain, bright=1.0):
    length = beats * s.beat
    for m, pan in zip(notes, (-0.2, 0.2, -0.6, 0.6, -0.4, 0.4)):
        for detune in (-8, 7):
            s.play("strings", beat, 0.11 * gain, filtered, m, length, (min(0.35, length / 4), 4, 0.95, 0.3), (350, 2100 * bright, -1),
                   0.8, False, detune, 0.03, pan=pan)


def horns(s, beat, root, gain=1.0):
    for m in (root, root + 12):
        s.play("horns", beat, 0.4 * gain, filtered, m, 2.2, (0.03, 0.9, 0.2, 0.4), (300, 1500, 0.5), 1, drive=2.0)


def cinema(s, theme, part, start, count, mode="minor", key=0, drums=True, melody=False, bright=1.0):
    """Cordas graves, metais, sequência de sintetizador e tambores."""
    b = s.beat
    for q, note, low, chord, i in bars_of(theme, part, mode, key, count, start):
        root = note(low)
        strings(s, q, 4, (root + 12, note(low + 4) + 12, *map(note, chord)), 1.0, bright)
        s.play("sub", q, 0.4, deep, root, 4 * b, (0.03, 3, 0.8, 0.15), 0.35)
        if i % 2 == 0:
            horns(s, q, root)
        for j in range(16):
            m = note(chord[theme.figure[j % 8]]) if j % 3 else root + 24
            corner = round(500 + 1500 * bright * (i + 1) / count)
            s.play("arp", q + j / 4, 0.28, filtered, m, 0.24 * b, (0.003, 0.2, 0.6, 0.02), (corner / 2, corner * 1.5, 0.06), 3.5,
                   drive=1.5, pan=0.35 * (-1) ** j)
        if drums:
            s.kick(q, BIG_KICK)
            s.kick(q + (2.5 if i % 2 else 2), BIG_KICK, 0.85)
            for k in (1, 3):
                s.play("drums", q + k, 0.6, snare, 140, 0.2)
            if i % 4 == 3:
                for j, m in enumerate((45, 43, 40, 38)):
                    s.play("drums", q + 3 + j / 4, 0.7, tom, m)
    if melody:
        for beat, length, degree in theme.parts[part][1]:
            if beat < count * 4:
                m = theme.note(degree, int(beat // 4), part, mode, key)
                for octave, level in ((0, 0.16), (-12, 0.13)):
                    for detune, pan in ((-7, -0.35), (7, 0.35)):
                        s.play("lead", start + beat, level, filtered, m + octave, length * b, (0.09, 2, 0.9, 0.1), (1800, 0, 1), 1, False,
                               detune, 0.05, pan=pan)


def cinema_mix(s):
    s.echo("arp", 0.75, 0.45, 0.3)
    for bus, depth in (("strings", 0.45), ("sub", 0.8), ("arp", 0.4)):
        s.duck(bus, depth, 0.4)
    for bus, wet, seconds in (("strings", 0.45, 3.2), ("lead", 0.5, 3.2), ("drums", 0.35, 2.2), ("horns", 0.4, 3), ("arp", 0.15, 2)):
        s.room(bus, wet, seconds)


def title():
    """Título e menu principal: disco. Começa no clarão da abertura, então já
    entra com a banda; no meio, o filtro fecha e abre de novo."""
    s = Song(122, 160)
    s.play("drums", 0, 0.4, crash)
    disco(s, ONE, "a", 0, 8)
    disco(s, ONE, "a", 32, 8, voice=True)
    disco(s, ONE, "b", 64, 8, drums=1)
    disco(s, ONE, "a", 96, 8, voice=True, harmony=True)
    disco(s, ONE, "b", 128, 8, voice=True, harmony=True)
    for beat in (32, 96, 128):
        s.play("drums", beat, 0.3, crash)
    s.sweep("loop", [(0, 9000), (56, 12000), (64, 420), (80, 600), (95, 7000), (96, 9000), (160, 9000)])
    disco_mix(s)
    return s, s.mix(kick=0.8), dict(drive=1.5)


def garage():
    """Boxes, oficina, concessionária e resultado: funk sujo."""
    s = Song(112, 160)
    funk(s, ONE, "a", 0, 8, drums=1, opening=(0.1, 0.5))
    funk(s, ONE, "a", 32, 8, opening=(0.5, 0.9), pad=True)
    funk(s, ONE, "b", 64, 8, opening=(0.7, 1.0), pad=True, lead=True)
    funk(s, ONE, "a", 96, 8, opening=(0.9, 0.3), drums=1)
    funk(s, ONE, "a", 128, 8, opening=(0.4, 0.9), pad=True, lead=True)
    funk_mix(s)
    return s, s.mix(kick=0.8, bass=0.9), dict(drive=1.5)


def travel():
    """Fim de região e viagem: o tema das corridas em fita lenta, com eco."""
    form = (("a", "pulse", False, False), ("a", "full", True, False), ("b", "full", True, False),
            ("a", "break", False, False), ("a", "full", True, False))
    s, x, _ = race(ONE, "", form)
    return s, slow_down(x, s, 0.8), {}


def finish():
    """Vinheta de chegada (Mega Drive, em maior): quatro compassos e um acorde."""
    s = Song(140, 16, tail=2.6)
    b = s.beat
    note = functools.partial(ONE.note, bar=0, part="a", mode="major", key=0)
    for beat, beats, low, chord in ((0, 4, -14, (0, 2, 4)), (4, 4, -18, (0, 3, 5)), (8, 4, -15, (1, 3, 6)), (12, 6, -14, (2, 4, 7))):
        for i in range(round(beats * 2)) if beat < 12 else ():
            s.play("bass", beat + i / 2, 0.55, fm, note(low + (7 if i % 4 == 3 else 0)), 0.42 * b, (0.004, 0.3, 0.6, 0.03), 1, 3.4, 0.12,
                   0.8, 0, 1.8)
            s.play("arp", beat + i / 2, 0.3, fm, note(chord[i % 3]) + 12, 0.8 * b, (0.004, 0.16, 0.15, 0.08), 2, 1.0, 0.1)
        for m, pan in ((note(low) + 12, -0.3), (note(low + 4) + 12, 0.3), *((note(d), 0) for d in chord)):
            s.play("pad", beat, 0.2, fm, m, beats * b, (0.02, 1.5, 0.6, 0.5), 1, 3.0, 1.5, 1.1, 0, 2.0, pan=pan)
        for k in range(4) if beat < 12 else (0,):
            s.kick(beat + k, FM_KICK)
            if k % 2:
                s.play("drums", beat + k, 0.75, snare)
        s.play("drums", beat, 0.25 if beat else 0.4, crash)
    for i, m in enumerate((50, 50, 47, 43)):
        s.play("drums", 11 + i / 4, 0.5, tom, m)
    for beat, length, degree in ((0, 0.5, 4), (0.5, 0.5, 4), (1, 1, 7), (2, 1, 9), (3, 1, 7), (4, 1.5, 10), (5.5, 0.5, 9), (6, 2, 7),
                                 (8, 1, 8), (9, 1, 10), (10, 2, 8), (12, 5, 11)):
        for under, level in ((0, 0.33), (-2, 0.18)):
            brass(s, beat, length * b * 0.97, note(degree + under), level)
    s.echo("lead", 0.75, 0.4, 0.25)
    for bus in ("lead", "pad", "arp", "drums"):
        s.room(bus, 0.2, 1.8)
    return s, s.mix(), dict(fade=1.2)


def intro():
    """Abertura (IntroCutscene): cinema, 120 bpm, 11 s. Os cortes da cena, aos
    2, 6, 7,5, 9 e 11 s, são as batidas 4, 12, 15, 18 e 22."""
    s = Song(120, 22, tail=0)
    note = functools.partial(ONE.note, bar=0, part="a", mode="minor", key=0)
    b = s.beat
    s.play("sub", 0, 0.5, deep, 38, 4 * b, (0.4, 3, 0.9, 0.1), 0.35)
    s.play("fx", 0, 0.35, riser, 4 * b)
    cinema(s, ONE, "b", 4, 2, bright=0.7)  # Rodovia: a sequência dispara.
    for beat, length, degree in ((4, 1.5, 2), (5.5, 1.5, 4), (7, 1, 7), (8, 3, 5), (11, 1, 6)):
        for detune, pan in ((-7, -0.35), (7, 0.35)):
            s.play("lead", beat, 0.2, filtered, note(degree), length * b, (0.05, 2, 0.9, 0.1), (2200, 0, 1), 1, False, detune, 0.05, pan=pan)
    for beat, beats, low, chord in ((12, 3, -15, (-4, -1, 1, 3)), (15, 3, -17, (-3, -1, 1, 3)), (18, 4, -14, (-3, 0, 2, 4))):
        notes = [note(d) + (1 if low == -17 and d % 7 == 6 else 0) for d in chord]
        root = note(low)
        strings(s, beat, beats, (root + 12, note(low + 4) + 12, *notes), 1.1, 1.3)
        s.play("sub", beat, 0.45, deep, root, beats * b, (0.02, 3, 0.8, 0.1), 0.35)
        horns(s, beat, root, 1.2)
        s.kick(beat, BIG_KICK, 1.1)
        s.play("drums", beat, 0.35, crash)
        steps = 4 if beat < 18 else 0
        for j in range(beats * steps):
            s.play("arp", beat + j / 4, 0.3, filtered, notes[ONE.figure[j % 8]] + (12 if beat == 15 else 0), 0.24 * b, (0.003, 0.2, 0.6, 0.02),
                   (900, 2600, 0.06), 3.5, drive=1.5, pan=0.35 * (-1) ** j)
        if beat == 15:  # Conta-giros no vermelho: os tambores aceleram.
            for j in range(12):
                s.play("drums", 15 + j / 4, 0.35 + 0.04 * j, tom, 38 + j)
    s.play("fx", 18, 0.7, riser, 4 * b)
    s.play("drums", 4, 0.4, crash)
    cinema_mix(s)
    return s, s.mix(kick=0.8), {}


def podium():
    """Pódio (PodiumCutscene): disco em maior. O laço fica abafado durante a
    festa típica e a subida dos degraus e abre no clarão, aos 6 s (batida 12)."""
    s = Song(120, 76)
    disco(s, TWO, "b", 0, 3, "major", drums=1)
    s.play("fx", 4, 0.3, riser, 8 * s.beat)
    disco(s, TWO, "a", 12, 8, "major", voice=True, harmony=True)
    disco(s, TWO, "b", 44, 8, "major", voice=True, harmony=True)
    for beat in (12, 44):
        s.play("drums", beat, 0.4, crash)
    s.sweep("loop", [(0, 350), (10, 1200), (11.9, 5000), (12, 10000), (76, 10000)])
    disco_mix(s)
    return s, s.mix(kick=0.8), dict(drive=1.5)


def champion():
    """Campeão (ChampionCutscene): cinema em maior, e a festa vira disco. As
    seis batidas de preparação duram 3,1 s, até o clarão do título."""
    s = Song(6 * 60 / 3.1, 102)
    low = functools.partial(ONE.note, bar=0, part="a", mode="major", key=0)
    strings(s, 0, 6, [low(d) for d in (-11, -7, -4, -2, 0, 3)], 0.6)
    s.play("sub", 0, 0.22, deep, low(-18), 6 * s.beat, (0.05, 3, 0.9, 0.1), 0.35)
    s.play("fx", 0, 0.55, riser, 6 * s.beat)
    for j in range(16):
        s.play("drums", 2 + j / 4, 0.08 + 0.025 * j, tom, 38 + j // 4 * 2)
    cinema(s, ONE, "a", 6, 8, "major", melody=True, bright=1.4)
    disco(s, ONE, "a", 38, 8, "major", voice=True, harmony=True)
    cinema(s, ONE, "b", 70, 8, "major", melody=True, bright=1.6)
    for beat in (6, 38, 70):
        s.play("drums", beat, 0.45, crash)
    cinema_mix(s)
    s.duck("loop", 0.72)
    s.room("voice", 0.2, 1.4, 5000)
    return s, s.mix(kick=0.8), {}


def new_car():
    """Carro novo (NewCarCutscene): funk, já com a banda toda no clarão."""
    s = Song(112, 64)
    s.play("drums", 0, 0.5, crash)
    funk(s, TWO, "a", 0, 8, opening=(1.0, 1.0), pad=True)
    funk(s, TWO, "b", 32, 8, opening=(0.8, 1.0), pad=True, lead=True)
    funk_mix(s)
    return s, s.mix(kick=0.8, bass=0.9), dict(drive=1.5)


def campaign_end():
    """Fim de campanha (CampaignEndCutscene): fita lenta, 10 s. O último acorde
    cai com o título, aos 6 s: batida 10, depois de desacelerar."""
    s = Song(125, 16, tail=0.32)
    b = s.beat
    note = functools.partial(ONE.note, bar=0, part="a", mode="minor", key=0)
    for beat, beats, low, chord in ((0, 4, -14, (-3, 0, 1, 2)), (4, 3, -15, (-4, -1, 1, 4)), (7, 3, -18, (-2, 0, 2, 4)), (10, 6.6, -14, (-3, 0, 2, 4))):
        for m, pan in ((note(low) + 12, -0.3), (note(low + 4) + 12, 0.3)):
            s.play("pad", beat, 0.3, fm, m, beats * b, (0.03, 1.5, 0.7, 0.2), 1, 2.2, 1.5, 1.0, 0, 1.6, pan=pan)
        s.play("bass", beat, 0.5, deep, note(low), beats * b, (0.02, 1.5, 0.75, 0.2), 0.35)
        for i in range(round(beats * 2) if beat < 10 else 6):
            s.play("arp", beat + i / 2, 0.32 if beat < 10 else 0.32 - 0.05 * i, fm, note(chord[ONE.figure[i % 8]]) + 12, 0.8 * b,
                   (0.004, 0.16, 0.15, 0.08), 2, 1.0, 0.1, pan=0.25 if i % 2 else -0.25)
    for beat, length, degree in ((0, 3, 4), (3, 1, 3), (4, 3, 1), (7, 2, 2), (9, 1, 1), (10, 5, 0)):
        flute(s, beat, length * b, note(degree), 0.36)
    s.kick(10, BIG_KICK, 0.7)
    s.echo("arp", 0.75, 0.5, 0.4)
    s.echo("lead", 0.75, 0.45, 0.3)
    return s, slow_down(s.mix(), s, 0.8, 0.8, 4.0), dict(fade=2.5)


SONGS = {f.__name__: f for f in (title, garage, travel, finish, intro, podium, champion, new_car, campaign_end)}
for number, subject in enumerate((ONE, TWO, THREE), 1):
    SONGS[f"race{number}"] = functools.partial(race, subject)
    for name in MOODS:
        SONGS[f"race{number}_{name}"] = functools.partial(race, subject, name)


def render(name):
    song, mix, finishing = SONGS[name]()
    fade = finishing.pop("fade", 0)
    x = master(mix, QUIET.get(name, 1.0), **finishing)
    if fade:
        x *= np.clip((len(x) - np.arange(len(x))) / RATE / fade, 0, 1)[:, None]
    pcm = (np.clip(x, -1, 1) * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".ogg")
    # As corridas são muitas: arquivos menores.
    quality = "1.5" if name.startswith("race") else "4"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
         "-c:a", "libvorbis", "-q:a", quality, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path],
        input=pcm.tobytes(), check=True)
    peak = np.abs(pcm).max() / 32767
    seam = np.abs(np.diff(np.concatenate([x[-400:], x[:400]]), axis=0)).max() if song.loop else 0
    return f"{name}.ogg: {len(pcm) / RATE:.1f} s, pico {peak:.2f}, emenda {seam:.2f}, {os.path.getsize(path) // 1024} KB"


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    chosen = sys.argv[1:] or list(SONGS)
    with multiprocessing.Pool(min(4, len(chosen))) as pool:
        for line in pool.imap(render, chosen):
            print(line, flush=True)
