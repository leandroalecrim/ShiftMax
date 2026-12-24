#!/usr/bin/env python3
"""Compõe e sintetiza a trilha do jogo: menus, corridas, chegada e cenas.

Uso: python3 tools/audio/make_music.py [música...]   (numpy e ffmpeg)
Saída: game/assets/audio/music/*.ogg, 44100 Hz, estéreo.

Tudo é original e sai deste arquivo. O estilo é a eletrônica dos anos 1990
(trance, house e funk) com a síntese FM dos consoles de 16 bits: ondas serra,
piano e baixo de órgão de house, linha ácida com filtro, metais e bateria
eletrônica. O bumbo abaixa os outros instrumentos por um instante ("pump").

Cada música é uma lista de seções. A melodia usa "nota/duração", em
semicolcheias ("-" é pausa), e cada compasso soma 16, ou "steps" quando a seção
tem compassos mais curtos para acertar um corte da cena. Os acompanhamentos são
desenhos de 16 posições que seguem o acorde do compasso (ver PATTERNS).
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
NOTES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHAPES = {"": (0, 4, 7), "m": (0, 3, 7)}
TARGET_RMS = 0.13  # Mesmo volume médio em todas as músicas...
QUIET = {"campaign_end": 0.6}  # ...menos nestas (fração do volume).
# Músicas que tocam uma vez: segundos a mais no fim e duração do sumiço.
ONE_SHOT = {"finish": (1.6, 0.8), "intro": (0.0, 0.0), "campaign_end": (0.0, 2.5)}


def pitch_class(name):
    return (NOTES[name[0]] + {"#": 1, "b": -1}.get(name[1:2], 0)) % 12


def midi(note):
    return 12 * (int(note[-1]) + 1) + NOTES[note[0]] + {"#": 1, "b": -1}.get(note[1], 0)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def chord_notes(chord):
    """Nome do acorde ("F#m") -> classe da fundamental e intervalos."""
    minor = chord.endswith("m")
    return pitch_class(chord), SHAPES["m" if minor else ""]


def voicing(chord, low):
    """As três notas do acorde na posição mais próxima acima de [low]."""
    root, shape = chord_notes(chord)
    return sorted(low + (root + s - low) % 12 for s in shape)


# --- Instrumentos -----------------------------------------------------------

def axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def gate(t, length, attack, release):
    """Sobe em [attack], segura até [length] e some em [release]."""
    return np.clip(t / attack, 0, 1) * np.clip((length + release - t) / release, 0, 1)


def bass(m, length):
    t = axis(length + 0.04)
    ph = TAU * hz(m) * t
    snap = np.sin(ph * 3) * 1.6 * np.exp(-t * 38)
    growl = np.sin(ph) * (0.5 + 1.5 * np.exp(-t * 9))
    s = np.sin(ph + growl + snap) + 0.35 * np.sin(ph * 2 + growl * 0.5) * np.exp(-t * 5)
    return s * np.exp(-t * 1.6) * gate(t, length, 0.003, 0.035)


def lead(m, length):
    """Metal sintético: abre no ataque e ganha vibrato só na nota longa."""
    t = axis(length + 0.09)
    vib = 0.0045 * np.sin(TAU * 5.2 * t) * np.clip((t - 0.28) / 0.3, 0, 1)
    out = 0.0
    for detune in (0.9975, 1.0025):
        ph = TAU * np.cumsum(hz(m) * detune * (1 + vib)) / RATE
        index = 1.1 + 1.1 * np.exp(-t * 7)
        mod = np.sin(ph + 0.6 * np.sin(ph))
        out = out + np.sin(ph + index * mod)
    level = 0.72 + 0.28 * np.exp(-t * 6)
    return 0.5 * out * level * gate(t, length, 0.012, 0.08)


def keys(m, length):
    """Piano elétrico: sino curto por cima de uma senoide macia."""
    t = axis(length + 0.25)
    ph = TAU * hz(m) * t
    tine = np.sin(ph * 7) * 0.45 * np.exp(-t * 16)
    s = np.sin(ph + tine + 0.55 * np.sin(ph) * np.exp(-t * 3))
    return s * np.exp(-t * 2.2) * gate(t, length, 0.004, 0.24)


def pad(m, length):
    t = axis(length + 0.35)
    out = 0.0
    for detune in (0.996, 1.0, 1.004):
        ph = TAU * hz(m) * detune * t + detune * 900
        out = out + np.sin(ph + 0.6 * np.sin(ph + 0.4 * np.sin(TAU * 0.4 * t)))
    return out / 3 * gate(t, length, 0.18, 0.35)


def brass(m, length):
    t = axis(length + 0.07)
    ph = TAU * hz(m) * t
    index = 1.7 * np.clip(t / 0.02, 0, 1) * np.exp(-t * 9) + 0.5
    s = np.sin(ph + index * np.sin(ph)) + 0.5 * np.sin(ph * 1.004 + index * np.sin(ph * 1.004))
    return 0.7 * s * np.exp(-t * 3) * gate(t, length, 0.008, 0.06)


def smooth(x, cutoff):
    """Passa-baixa suave (corte em Hz) no domínio da frequência."""
    size = len(x) + RATE // 20
    spectrum = np.fft.rfft(x, size, axis=0)
    f = np.fft.rfftfreq(size, 1 / RATE)
    curve = 1 / (1 + (f / cutoff) ** 4)
    return np.fft.irfft(spectrum * (curve if x.ndim == 1 else curve[:, None]), size, axis=0)[: len(x)]


def saw(f, t, phase=0.0):
    """Onda serra com os degraus arredondados, para não chiar no agudo."""
    step = f / RATE
    ph = (f * t + phase) % 1.0
    out = 2 * ph - 1
    after, before = ph < step, ph > 1 - step
    x = ph[after] / step
    out[after] -= 2 * x - x * x - 1
    x = (ph[before] - 1) / step
    out[before] -= x * x + 2 * x + 1
    return out


def trance(m, length, side):
    """Serras desafinadas; [side] muda as fases, e cada lado soa diferente."""
    t = axis(length + 0.12)
    out = 0.0
    for k, detune in enumerate((-0.011, -0.006, 0.0, 0.005, 0.012)):
        out = out + saw(hz(m) * (1 + detune), t, (0.37 * k + 0.21 * side) % 1.0)
    body = smooth(out / 2.6, 3800)
    return body * (0.75 + 0.25 * np.exp(-t * 9)) * gate(t, length, 0.006, 0.11)


def acid(m, length, accent):
    """Linha ácida: serra com filtro ressonante que fecha a cada nota."""
    t = axis(length + 0.02)
    f = hz(m)
    cutoff = (320 + (2600 if accent else 1300) * np.exp(-t * (14 if accent else 20)))
    out = np.zeros(len(t))
    for k in range(1, int(min(48, 9000 / f)) + 1):
        ratio = k * f / cutoff
        response = 1 / np.sqrt((1 - ratio ** 2) ** 2 + (0.24 * ratio) ** 2)
        out += np.sin(TAU * f * k * t) / k * np.minimum(response, 4.5)
    return np.tanh(out * 0.5) * np.exp(-t * 3) * gate(t, length, 0.003, 0.018)


def piano(m, length):
    """Piano de house: ataque brilhante e corpo curto."""
    t = axis(length + 0.12)
    ph = TAU * hz(m) * t
    index = 2.1 * np.exp(-t * 7) + 0.35
    s = np.sin(ph + index * np.sin(ph)) + 0.35 * np.sin(ph * 2.003 + index * 0.8 * np.sin(ph * 4)) * np.exp(-t * 10)
    return 0.8 * s * np.exp(-t * 3.2) * gate(t, length, 0.002, 0.11)


def organ_bass(m, length):
    """Baixo de órgão, redondo e com um estalo no ataque."""
    t = axis(length + 0.03)
    ph = TAU * hz(m) * t
    s = np.sin(ph) + 0.55 * np.sin(ph * 2) * np.exp(-t * 7) + 0.4 * np.sin(ph * 3) * np.exp(-t * 16)
    return s * np.exp(-t * 2.4) * gate(t, length, 0.003, 0.028)


def sub(m, length):
    """Subgrave: quase uma senoide, sentida mais do que ouvida."""
    t = axis(length)
    ph = TAU * hz(m) * t
    return np.tanh(1.3 * np.sin(ph) + 0.12 * np.sin(ph * 2)) * gate(t, length - 0.02, 0.012, 0.02)


def reese(m, length):
    """Baixo encorpado: serras quase iguais que ondulam entre si."""
    t = axis(length + 0.03)
    f = hz(m)
    body = saw(f * 0.993, t) + saw(f * 1.007, t, 0.3) + 0.6 * saw(f * 2.004, t, 0.7)
    body = smooth(body, 420) + 0.35 * smooth(body, 1300) * np.exp(-t * 6)
    return np.tanh(body * 0.9 + 0.7 * np.sin(TAU * f * t)) * np.exp(-t * 0.8) * gate(t, length, 0.004, 0.028)


def power(m, length, muted):
    """Quinta distorcida e grave; abafada e curta quando [muted]."""
    t = axis(length + 0.05)
    raw = saw(hz(m) * 0.997, t) + saw(hz(m) * 1.003, t, 0.4) + saw(hz(m + 7), t, 0.2) + 0.7 * saw(hz(m + 12), t, 0.6)
    s = smooth(np.tanh(raw * 1.6), 1300 if muted else 2300)
    return s * np.exp(-t * (14 if muted else 1.4)) * gate(t, length, 0.004, 0.045)


def pluck(m, length):
    """Sintetizador dedilhado: serra que abre e fecha num instante."""
    t = axis(length + 0.1)
    f = hz(m)
    raw = saw(f * 0.998, t) + saw(f * 1.003, t, 0.4)
    shine = np.exp(-t * 26)
    tone = smooth(raw, 1000) * (1 - shine) + smooth(raw, 5200) * shine
    return tone * 0.6 * np.exp(-t * 7) * gate(t, length, 0.002, 0.09)


def stab(m, length):
    """Acorde curto de sintetizador, no lugar do piano."""
    t = axis(length + 0.08)
    raw = saw(hz(m) * 0.994, t) + saw(hz(m), t, 0.3) + saw(hz(m) * 1.007, t, 0.6)
    return smooth(raw, 3000) * 0.5 * np.exp(-t * 5) * gate(t, length, 0.003, 0.07)


def strings(m, length, side):
    """Cordas de sintetizador, largas e lentas."""
    t = axis(length + 0.4)
    raw = 0.0
    for k, detune in enumerate((-0.008, -0.003, 0.004, 0.009)):
        raw = raw + saw(hz(m) * (1 + detune + 0.001 * side), t, (0.29 * k + 0.17 * side) % 1.0)
    return smooth(raw, 1900) / 2.2 * gate(t, length, 0.12, 0.38)


def mono(m, length):
    """Solo de sintetizador: pulso que muda de largura, com vibrato."""
    t = axis(length + 0.08)
    vib = 0.005 * np.sin(TAU * 5.6 * t) * np.clip((t - 0.18) / 0.2, 0, 1)
    ph = np.cumsum(hz(m) * (1 + vib)) / RATE
    width = 0.32 + 0.12 * np.sin(TAU * 0.9 * t + m)
    # Pulso somado harmônico a harmônico, para não chiar.
    out = 0.0
    for k in range(1, int(min(18, 7000 / hz(m))) + 1):
        out = out + np.sin(np.pi * k * width) / k * np.cos(TAU * k * ph) / (1 + (k * hz(m) / 3200) ** 2)
    return out * (0.8 + 0.2 * np.exp(-t * 8)) * gate(t, length, 0.006, 0.075)


def riser(seconds, rng):
    """Sopro que cresce e abre até o fim da seção."""
    t = axis(seconds)
    x = t / seconds
    white = rng.uniform(-1, 1, len(t))
    dark, light = smooth(white, 900), white - smooth(white, 2500)
    return (dark * (1 - x) + smooth(light, 9000) * x) * x ** 2


def drum_kit(rng):
    def noise(seconds):
        return rng.uniform(-1, 1, int(seconds * RATE))

    def bright(x, cutoff):
        return x - smooth(x, cutoff)

    kit = {}
    t = axis(0.28)
    ph = TAU * np.cumsum(48 + 130 * np.exp(-t * 38)) / RATE
    kit["kick"] = np.sin(ph) * np.exp(-t * 13) + bright(noise(0.28), 1500) * np.exp(-t * 300) * 0.25
    t = axis(0.26)
    body = np.sin(TAU * np.cumsum(175 + 90 * np.exp(-t * 50)) / RATE) * np.exp(-t * 24)
    kit["snare"] = body * 0.7 + smooth(bright(noise(0.26), 900), 7500) * np.exp(-t * 17) * 0.75
    t = axis(0.06)
    kit["hat"] = smooth(bright(noise(0.06), 6000), 11000) * np.exp(-t * 75)
    t = axis(0.3)
    kit["open"] = smooth(bright(noise(0.3), 5500), 11000) * np.exp(-t * 12)
    t = axis(1.8)
    kit["crash"] = smooth(bright(noise(1.8), 3000), 9500) * np.exp(-t * 2.6)
    t = axis(0.32)
    for name, f in (("tom1", 165), ("tom2", 125), ("tom3", 92)):
        kit[name] = np.sin(TAU * np.cumsum(f * (1 + 0.5 * np.exp(-t * 30))) / RATE) * np.exp(-t * 11)
    t = axis(0.2)
    claps = sum(np.where(t >= d, np.exp(-(t - d) * k), 0) for d, k in ((0, 160), (0.011, 160), (0.022, 24)))
    kit["clap"] = smooth(bright(noise(0.2), 900), 5000) * claps * 0.6
    return kit


# --- Desenhos de acompanhamento ---------------------------------------------
# Baixo: r fundamental, o oitava, f quinta, s sétima, n chega ao próximo acorde.
# Acordes e bateria: X forte, x normal, g fraco. Arpejo: 0-5 sobem pelo acorde.
# "." sustenta e "-" é pausa.
PATTERNS = {
    "bass": {
        "drive": "r.r.r.o.r.r.o.n.",
        "funk": "r..r-.o.-.r.f.sn",
        "hold": "r...............",
        "offbeat": "--r.--r.--r.--o.",
        "trance": "-.rr-.rr-.rr-.ro",
        "house": "r..r--o.-.r.-.f.",
        "dub": "r..r..r.--r.o.n.",
        "deep": "r.....r.--r...o.",
        "riff": "r.r-o.r-s.r.f-sn",
    },
    # Linha ácida: maiúscula é acento. t é a terça do acorde.
    "acid": {
        "squelch": "R-rOr-tR-rOr-rfS",
        "low": "R-r-r-R-r-r-R-o-",
    },
    # Quintas distorcidas: x é abafado.
    "power": {
        "chug": "X.xxX.xxX.xxX.X.",
        "gallop": "X.xxx.xxX.xxx.X.",
        "open": "X.....X...X.....",
    },
    "comp": {
        "hold": "X...............",
        "off": "--x.--x.--x.--x.",
        "hits": "X.----x.--x.----",
        "house": "X.-x.-X.-.x.-X.-",
        "rave": "X.-X.-X.-X.-X.X.",
        "pump": "--X.--X.--X.--X.",
    },
    "arp": {
        "wave": "0.2.3.2.1.2.4.2.",
        "run": "0.1.2.3.4.3.2.1.",
        "pulse": "0.-.3.-.2.-.4.-.",
        "skip": "0..2..4.0..2..3.",
        "cascade": "5432432132104321",
        "drops": "5.-3-.4.--1.-3.-",
    },
    "drums": {
        "club": {"kick": "X---X---X---X---", "clap": "----X-------X---", "hat": "g-g-g-gxg-g-g-gx",
                 "open": "--x---x---x---x-"},
        "stomp": {"kick": "X--gX---X--gX-x-", "clap": "----X-------X---", "snare": "------------X---",
                  "hat": "--g---g---g---g-", "open": "--g---x---g---x-"},
        "pulse": {"kick": "X-------X-------", "hat": "x-g-x-g-x-g-x-g-"},
        "house": {"kick": "X---X---X---X---", "clap": "----X-------X---", "snare": "-------g-g-----g",
                  "hat": "x-gxx-gxx-gxx-gx", "open": "--X---X---X---X-"},
        "break": {"kick": "X---X---X-x-X---", "snare": "----X--x-x--X--x", "hat": "x-xgx-xgx-xgx-xg",
                  "open": "--x---x---x---x-"},
        "roll": {"kick": "X---X---X---X---", "snare": "g-g-g-g-g-g-x-x-"},
        "rush": {"kick": "X---X---X-X-X-X-", "snare": "x-x-x-x-xxxxXXXX"},
        "swell": {"snare": "ggggggggxxxxXXXX"},
        "heart": {"kick": "x--g------------"},
        "breeze": {"kick": "x---x---x---x---", "clap": "----x-------x---", "hat": "x-gxx-gxx-gxx-gx"},
        "skate": {"kick": "X-----x---x-----", "clap": "--------X-------", "hat": "x-g-x-g-x-g-x-gg", "open": "--g-------g-----"},
        "hats": {"hat": "x-g-x-g-x-g-x-g-"},
        "fill": {"kick": "X-----x---------", "snare": "----X---X-xX----", "tom1": "------------X---",
                 "tom2": "-------------X--", "tom3": "--------------X-", "hat": "x-g-x-g---------"},
    },
}
# Levadas que ganham uma virada no último compasso da seção.
FILLED = ("club", "house", "break", "stomp")
ACCENT = {"X": 1.0, "x": 0.72, "g": 0.34}
STEREO = {"hat": 0.25, "open": 0.25, "crash": -0.3, "tom1": 0.35, "tom3": -0.35, "clap": -0.1}
DRUM_LEVEL = {"kick": 0.85, "snare": 0.95, "hat": 0.62, "open": 0.5, "crash": 0.6,
              "tom1": 0.7, "tom2": 0.7, "tom3": 0.75, "clap": 1.1}


def held(pattern):
    """Desenho -> [(posição, símbolo, duração em semicolcheias)]."""
    out = []
    for i, symbol in enumerate(pattern):
        if symbol not in ".-":
            end = i + 1
            while end < len(pattern) and pattern[end] == ".":
                end += 1
            out.append((i, symbol, end - i))
    return out


class Song:
    """Mesa de som: cada instrumento soma em estéreo, com envio para o eco."""

    def __init__(self, bpm, steps, seed, tail=None, key=0):
        self.step = 60.0 / bpm / 4
        self.key = key  # Semitons a mais em todas as notas.
        self.loop = tail is None
        self.total = round(steps * self.step * RATE) + int((tail or 0) * RATE)
        self.dry = np.zeros((self.total, 2))
        self.echo = np.zeros((self.total, 2))
        self.room = np.zeros((self.total, 2))
        self.beat = np.zeros((self.total, 2))  # Bumbo e baixo, que não cedem.
        self.duck = np.ones(self.total)
        self.rng = np.random.default_rng(seed)
        self.kit = drum_kit(self.rng)
        self.cache = {}

    def add(self, position, sound, gain, pan=0.0, echo=0.0, room=0.0, solid=False):
        """Soma [sound] na semicolcheia [position]. Em laço, o que passa do
        fim continua no começo, e a emenda não se ouve. [solid] não cede ao
        bumbo (ver pump)."""
        sides = np.sqrt([(1 - pan) / 2, (1 + pan) / 2]) * gain
        stereo = sound[:, None] * sides
        start = round(position * self.step * RATE)
        while len(stereo):
            count = min(len(stereo), self.total - start)
            for bus, amount in ((self.beat if solid else self.dry, 1.0), (self.echo, echo), (self.room, room)):
                if amount:
                    bus[start:start + count] += stereo[:count] * amount
            stereo = stereo[count:] if self.loop else stereo[:0]
            start = 0

    def pump(self, position):
        """Abaixa os outros instrumentos por um instante, junto com o bumbo."""
        start = round(position * self.step * RATE)
        dip = 1 - 0.62 * np.exp(-((axis(4 * self.step) / (1.9 * self.step)) ** 2))
        dip = dip[: self.total - start]
        self.duck[start:start + len(dip)] = np.minimum(self.duck[start:start + len(dip)], dip)

    def note(self, voice, m, steps, position, gain, *extra, **mix):
        key = (voice, m, steps, extra)
        if key not in self.cache:
            self.cache[key] = voice(m + self.key, steps * self.step, *extra)
        self.add(position, self.cache[key], gain, **mix)

    def master(self, level, fade):
        for bus in (self.dry, self.echo, self.room):
            bus *= self.duck[:, None]
        # Eco de colcheia pontuada, alternando os lados.
        wet = np.zeros_like(self.dry)
        tap = self.echo
        delay = round(3 * self.step * RATE)
        for k in range(1, 5):
            tap = tap[:, ::-1] * 0.45
            wet += self.shift(tap, delay * k)
        # Sala: ruído que decai em cerca de 1 s.
        t = axis(1.1)
        rng = np.random.default_rng(7)
        impulse = smooth(rng.normal(size=(len(t), 2)) * np.exp(-t * 6)[:, None], 4500)
        impulse /= np.sqrt((impulse ** 2).sum(0))
        size = self.total if self.loop else self.total + len(t)
        spectrum = np.fft.rfft(self.room + wet * 0.3, size, axis=0) * np.fft.rfft(impulse, size, axis=0)
        mix = self.dry + self.beat + wet + np.fft.irfft(spectrum, size, axis=0)[: self.total]
        # Tira o grave inaudível e contém os picos sem estourar.
        f = np.fft.rfftfreq(self.total, 1 / RATE)
        cut = (f / 32) ** 2 / (1 + (f / 32) ** 2) / (1 + (f / 13000) ** 4)
        mix = np.fft.irfft(np.fft.rfft(mix, axis=0) * cut[:, None], self.total, axis=0)
        for _ in range(3):
            mix *= TARGET_RMS / np.sqrt((mix ** 2).mean())
            mix = np.tanh(mix * 1.15) / 1.15
        if fade:
            mix *= np.clip((self.total - np.arange(self.total)) / RATE / fade, 0, 1)[:, None]
        return mix * level

    def shift(self, x, samples):
        if self.loop:
            return np.roll(x, samples, axis=0)
        out = np.zeros_like(x)
        out[samples:] = x[:-samples]
        return out


LOW = {"slap": (bass, 0.17), "organ": (organ_bass, 0.17), "reese": (reese, 0.22)}
SOLO = {"lead": (lead, 0.33), "keys": (keys, 0.3), "trance": (trance, 0.225), "mono": (mono, 0.27)}
ARP = {"keys": (keys, 0.085), "pluck": (pluck, 0.3)}
COMP = {"stab": (stab, 0.28), "keys": (keys, 0.15), "brass": (brass, 0.17), "pad": (pad, 0.1), "piano": (piano, 0.19)}


def cut(pattern, size):
    """Encurta o desenho para compassos de [size] semicolcheias."""
    if isinstance(pattern, dict):
        return {name: line[:size] for name, line in pattern.items()}
    return pattern and pattern[:size]


def play_section(song, start, section, following):
    """Escreve uma seção na mesa, a partir da semicolcheia [start].
    [following] é o acorde da seção seguinte."""
    chords = section["chords"].split()
    pattern = {k: PATTERNS[k][section[k]] if k in section else None for k in ("bass", "acid", "power", "comp", "arp", "drums")}
    size = section.get("steps", 16)
    pattern = {k: cut(v, size) for k, v in pattern.items()}
    level = section.get("level", 1.0)
    low_voice, low_gain = LOW[section.get("low_voice", "slap")]
    for i, chord in enumerate(chords):
        at = start + i * size
        root, shape = chord_notes(chord)
        upcoming = chords[i + 1] if i + 1 < len(chords) else following
        low = 28 + (root - 28) % 12  # Do mi grave para cima.
        if pattern["bass"]:
            step_in = 28 + (chord_notes(upcoming)[0] - 28) % 12 - 1
            tones = {"r": low, "o": low + 12, "f": low + 7, "s": low + 10, "n": step_in + 12 * (step_in < 30)}
            for pos, symbol, steps in held(pattern["bass"]):
                soft = 0.85 if symbol in "sn" else 1.0
                song.note(low_voice, tones[symbol], steps, at + pos, low_gain * soft, solid=True)
        if section.get("sub"):
            song.note(sub, low, size, at, 0.125)
        if pattern["acid"]:
            base = low + 12
            tones = {"r": base, "o": base + 12, "f": base + 7, "s": base + 10, "t": base + shape[1]}
            for pos, symbol, steps in held(pattern["acid"]):
                song.note(acid, tones[symbol.lower()], steps, at + pos, 0.2, symbol.isupper(), pan=0.2, echo=0.12)
        if pattern["power"]:
            m = low + 12 if low < 33 else low
            for pos, symbol, steps in held(pattern["power"]):
                # Duas tomadas quase juntas, uma de cada lado.
                for late, side in ((0.0, -0.7), (0.13, 0.7)):
                    song.note(power, m, steps, at + pos + late, 0.1 * ACCENT[symbol], symbol == "x", pan=side, room=0.12)
        if pattern["comp"]:
            voice, gain = COMP[section.get("voice", "pad")]
            for pos, symbol, steps in held(pattern["comp"]):
                for k, m in enumerate(voicing(chord, 55)):
                    song.note(voice, m, steps, at + pos, gain * ACCENT[symbol], pan=(k - 1) * 0.5, room=0.35)
        if section.get("pad"):
            for k, m in enumerate(voicing(chord, 55)):
                song.note(pad, m, size, at, 0.065, pan=(1 - k) * 0.7, room=0.4)
        if section.get("strings"):
            for k, m in enumerate(voicing(chord, 55)):
                for side in (0, 1):
                    song.note(strings, m, size, at, 0.066, side, pan=1.6 * side - 0.8, room=0.3)
        if pattern["arp"]:
            arp_voice, arp_gain = ARP[section.get("arp_voice", "keys")]
            tones = voicing(chord, 60)
            tones = tones + [m + 12 for m in tones]
            for pos, symbol, steps in held(pattern["arp"]):
                song.note(arp_voice, tones[int(symbol)], steps, at + pos, arp_gain, pan=0.5 if pos % 8 < 4 else -0.5,
                          echo=0.3, room=0.2)
        if pattern["drums"]:
            last = i == len(chords) - 1 and section.get("fill", True) and section["drums"] in FILLED
            for name, line in (PATTERNS["drums"]["fill"] if last else pattern["drums"]).items():
                for pos, symbol, _ in held(line):
                    song.add(at + pos, song.kit[name], 0.5 * DRUM_LEVEL[name] * ACCENT[symbol] * level,
                             pan=STEREO.get(name, 0.0), room=0.0 if name == "kick" else 0.12, solid=True)
                    if name == "kick" and section.get("pump"):
                        song.pump(at + pos)
    if section.get("crash"):
        song.add(start, song.kit["crash"], 0.5 * DRUM_LEVEL["crash"], pan=STEREO["crash"], room=0.2)
    if section.get("riser"):
        song.add(start, riser(len(chords) * size * song.step, song.rng), 0.16, room=0.2)
    play_melody(song, start, section, chords)


def play_melody(song, start, section, chords):
    bars = [b for b in section.get("melody", "").split("|") if b.strip()]
    if not bars:
        return
    assert len(bars) == len(chords), f"{len(bars)} compassos de melodia para {len(chords)} acordes"
    voice, gain = SOLO[section.get("solo", "lead")]
    gain *= section.get("solo_level", 1.0)
    size = section.get("steps", 16)
    for i, bar in enumerate(bars):
        pos = 0
        for token in bar.split():
            name, steps = token.split("/")
            steps = int(steps)
            if name != "-":
                m = midi(name) + section.get("shift", 0)
                at = start + i * size + pos
                # Notas longas respiram antes da próxima.
                sung = steps - 0.4 if steps > 2 else steps - 0.25
                if voice is trance:
                    for side in (0, 1):
                        song.note(voice, m, sung, at, gain, side, pan=1.4 * side - 0.7, echo=0.25, room=0.22)
                else:
                    song.note(voice, m, sung, at, gain, pan=0.05, echo=0.28, room=0.22)
                if section.get("harmony"):
                    root, shape = chord_notes(chords[i])
                    under = next(m - d for d in range(3, 12) if (m - d - root) % 12 in shape)
                    extra = (2,) if voice is trance else ()
                    song.note(voice, under, sung, at, gain * 0.5, *extra, pan=-0.45, echo=0.15, room=0.25)
            pos += steps
        assert pos == size, f"compasso com {pos} semicolcheias: {bar}"


# --- Composições ------------------------------------------------------------

def title():
    """Título e menus: si menor, 128 bpm. House progressivo, que abre aos
    poucos até o tema de trance."""
    verse = "Bm G D A Bm G Em F#"
    theme = """F#5/3 D5/3 B4/2 C#5/2 D5/2 F#5/4 | G5/3 F#5/3 D5/2 B4/4 D5/4 |
               F#5/3 E5/3 D5/2 A4/2 D5/2 F#5/4 | E5/3 C#5/3 A4/2 C#5/8 |
               F#5/3 D5/3 B4/2 C#5/2 D5/2 F#5/4 | B5/3 A5/3 G5/2 D5/4 G5/4 |
               G5/3 F#5/3 E5/2 B4/4 E5/4 | F#5/3 E5/3 C#5/2 A#4/8"""
    return 128, [
        dict(chords="Bm G D A", bass="hold", arp="run", pad=True, drums="pulse"),
        dict(chords=verse, bass="house", low_voice="organ", comp="house", voice="piano", drums="house", pump=True, crash=True,
             solo="keys",
             melody="""-/4 F#4/2 B4/2 D5/4 C#5/2 B4/2 | D5/6 B4/6 G4/4 | -/4 A4/2 D5/2 F#5/4 E5/2 D5/2 | E5/6 C#5/6 A4/4 |
                       -/4 F#4/2 B4/2 D5/4 F#5/4 | G5/6 D5/6 B4/4 | E5/6 G5/6 E5/4 | C#5/12 -/4"""),
        dict(chords=verse, bass="trance", comp="pump", pad=True, arp="skip", drums="club", pump=True, crash=True,
             solo="trance", melody=theme),
        dict(chords="Em G Bm A Em G", bass="hold", pad=True, arp="wave", solo="keys",
             melody="G4/8 B4/8 | D5/12 B4/4 | F#4/16 | E4/8 A4/8 | G4/8 B4/8 | D5/8 G5/8"),
        dict(chords="A F#", bass="offbeat", pad=True, arp="run", drums="roll", riser=True),
        dict(chords=verse, bass="trance", comp="house", voice="piano", pad=True, drums="club", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
    ]


def race1():
    """Corrida 1: mi menor, 146 bpm. Trance de pista, veloz e melódico."""
    verse = "Em C G D Em C Am B"
    theme = """E5/2 B4/2 G4/2 B4/2 E5/2 G5/2 F#5/2 E5/2 | G5/3 E5/3 C5/2 E5/4 G5/4 |
               D5/2 B4/2 G4/2 B4/2 D5/2 G5/2 F#5/2 D5/2 | F#5/3 D5/3 A4/2 D5/8 |
               E5/2 B4/2 G4/2 B4/2 E5/2 G5/2 F#5/2 E5/2 | G5/3 E5/3 C5/2 E5/2 G5/2 A5/4 |
               A5/3 G5/3 E5/2 C5/4 E5/4 | D#5/3 F#5/3 B4/2 D#5/8"""
    chorus = """B5/6 G5/2 E5/4 G5/4 | A5/3 G5/3 E5/2 C5/8 | B5/6 G5/2 D5/4 G5/4 | A5/3 F#5/3 D5/2 A5/8 |
                G5/6 F#5/2 E5/4 B4/4 | C5/3 E5/3 G5/2 E5/8 | A5/6 G5/2 E5/4 C5/4 | B4/4 D#5/4 F#5/8"""
    return 146, [
        dict(chords="Em C G D", bass="offbeat", acid="low", drums="house", pump=True, crash=True),
        dict(chords=verse, bass="trance", comp="pump", drums="club", pump=True, crash=True, solo="trance",
             melody=theme),
        dict(chords=verse, bass="trance", comp="rave", voice="piano", pad=True, drums="break", pump=True, crash=True,
             solo="trance", harmony=True, melody=chorus),
        dict(chords="Em Em C C", bass="house", low_voice="organ", acid="squelch", drums="house", pump=True, crash=True),
        dict(chords="Am Em F C Am Em", bass="hold", pad=True, arp="wave", drums="hats", solo="keys",
             melody="E5/8 C5/8 | B4/12 G4/4 | A4/8 C5/8 | G4/12 -/4 | C5/8 E5/8 | G5/12 E5/4"),
        dict(chords="F B", bass="offbeat", pad=True, arp="run", drums="rush", riser=True),
        dict(chords=verse, bass="trance", comp="pump", pad=True, arp="skip", drums="club", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
        dict(chords=verse, bass="trance", comp="rave", voice="piano", pad=True, drums="break", pump=True, crash=True,
             solo="trance", harmony=True, melody=chorus),
        dict(chords=verse, bass="house", low_voice="organ", comp="house", voice="piano", acid="low", drums="house", pump=True,
             crash=True),
    ]


def race2():
    """Corrida 2: lá maior, 134 bpm. House ensolarado, com baixo e metais de funk."""
    verse = "A G D E A G F#m E"
    theme = """-/2 E4/2 A4/2 C#5/3 B4/3 A4/2 E5/2 | D5/3 B4/3 G4/2 B4/2 D5/2 -/4 |
               -/2 F#4/2 A4/2 D5/3 E5/3 D5/2 A4/2 | B4/3 E5/3 G#5/2 E5/8 |
               -/2 E4/2 A4/2 C#5/3 E5/3 C#5/2 A4/2 | B4/3 D5/3 G5/2 D5/8 |
               C#5/3 A4/3 F#4/2 A4/2 C#5/2 F#5/4 | E5/3 B4/3 G#4/2 B4/8"""
    chorus = """F#5/3 A5/3 F#5/2 D5/4 A4/4 | G#5/3 E5/3 B4/2 E5/8 | A5/3 G#5/3 E5/2 C#5/4 E5/4 | F#5/3 E5/3 C#5/2 A4/8 |
                D5/2 F#5/2 A5/2 F#5/2 D5/4 F#5/4 | E5/2 G#5/2 B5/2 G#5/2 E5/8 | A5/3 E5/3 C#5/2 E5/4 A5/4 |
                C#5/3 E5/3 A4/2 C#5/8"""
    lift = dict(chords="D E C#m F#m D E A A", bass="trance", comp="rave", voice="piano", pad=True, drums="club",
                pump=True, crash=True, solo="trance", harmony=True, melody=chorus)
    return 134, [
        dict(chords="A G D E", bass="funk", comp="house", voice="piano", drums="house", pump=True, crash=True),
        dict(chords=verse, bass="funk", comp="house", voice="piano", drums="house", pump=True, crash=True,
             melody=theme),
        lift,
        dict(chords="A G D E", bass="funk", comp="hits", voice="brass", acid="squelch", drums="break", pump=True,
             crash=True),
        dict(chords="F G A A F G", bass="hold", pad=True, arp="wave", drums="hats", solo="keys",
             melody="C5/8 A4/8 | B4/8 D5/8 | C#5/12 A4/4 | E4/12 -/4 | A4/8 C5/8 | D5/8 G5/8"),
        dict(chords="E E", bass="offbeat", pad=True, arp="run", drums="rush", riser=True),
        dict(chords=verse, bass="house", low_voice="organ", comp="hits", voice="brass", pad=True, drums="break", pump=True,
             crash=True, harmony=True, melody=theme),
        lift,
        dict(chords=verse, bass="funk", comp="house", voice="piano", arp="pulse", drums="house", pump=True, crash=True),
    ]


def race3():
    """Corrida 3: fá menor, 150 bpm. Trance ácido, noturno e tenso."""
    verse = "Fm Fm Db Eb Fm Ab Bbm C"
    theme = """F5/2 C5/2 Ab4/2 C5/2 F5/3 Eb5/3 C5/2 | F5/2 C5/2 Ab4/2 C5/2 G5/3 F5/3 C5/2 |
               F5/2 Db5/2 Ab4/2 Db5/2 F5/3 Eb5/3 Db5/2 | Eb5/3 Bb4/3 G4/2 Bb4/8 |
               F5/2 C5/2 Ab4/2 C5/2 F5/3 G5/3 Ab5/2 | Ab5/3 Eb5/3 C5/2 Eb5/8 |
               F5/3 Db5/3 Bb4/2 Db5/4 F5/4 | E5/3 G5/3 C5/2 E5/8"""
    chorus = """Ab5/6 F5/2 Db5/4 F5/4 | G5/6 Eb5/2 Bb4/8 | G5/6 Eb5/2 C5/4 Eb5/4 | F5/6 C5/2 Ab4/8 |
                F5/3 Ab5/3 F5/2 Db5/4 Ab4/4 | G5/3 Bb5/3 G5/2 Eb5/8 | G5/3 E5/3 C5/2 G5/4 E5/4 | C5/4 E5/4 G5/8"""
    lift = dict(chords="Db Eb Cm Fm Db Eb C C", bass="trance", comp="pump", pad=True, arp="skip", drums="club",
                pump=True, crash=True, solo="trance", harmony=True, melody=chorus)
    return 150, [
        dict(chords="Fm Fm Db Eb", bass="hold", acid="low", drums="pulse"),
        dict(chords="Fm Fm Db Eb", bass="offbeat", acid="squelch", drums="club", pump=True, crash=True),
        dict(chords=verse, bass="trance", acid="low", comp="pump", drums="club", pump=True, crash=True, solo="trance",
             melody=theme),
        lift,
        dict(chords="Fm Ab Bbm C", bass="house", low_voice="organ", acid="squelch", comp="off", voice="keys", drums="break",
             pump=True, crash=True),
        dict(chords="Bbm Bbm Fm Fm Db Db", bass="hold", pad=True, arp="wave", drums="hats", solo="keys",
             melody="Db5/12 Bb4/4 | F4/12 -/4 | Ab4/12 C5/4 | F4/12 -/4 | F5/8 Db5/8 | Ab4/12 -/4"),
        dict(chords="C C", bass="offbeat", pad=True, arp="run", drums="rush", riser=True),
        dict(chords=verse, bass="trance", comp="rave", voice="piano", pad=True, drums="break", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
        lift,
        dict(chords=verse, bass="trance", acid="squelch", comp="off", voice="keys", drums="house", pump=True,
             crash=True),
    ]


# --- Variações ---------------------------------------------------------------
# Rearranjos de uma música pronta: a mesma harmonia e os mesmos temas, com
# outros instrumentos, outra levada e uma seção a mais.

def with_more_bass(song):
    """Mais graves: subgrave, baixo encorpado, batida pesada e tema mais
    baixo na primeira volta. Um pouco mais lenta."""
    bpm, sections = song()
    lines = {"trance": "dub", "offbeat": "dub", "house": "deep"}
    beats = {"club": "stomp", "house": "break", "break": "stomp"}
    out = []
    themes = 0
    for section in sections:
        s = dict(section)
        s["sub"] = True
        if s["bass"] != "hold":
            s.update(bass=lines.get(s["bass"], s["bass"]), low_voice="reese")
        if "drums" in s:
            s["drums"] = beats.get(s["drums"], s["drums"])
        if s.get("pump"):
            # Menos coisa em cima, para o grave ter espaço.
            s.pop("arp", None)
            if s.get("comp") == "rave":
                s.update(comp="off")
        if s.get("solo") == "trance":
            themes += 1
            if themes == 1:
                s.update(shift=-12, harmony=False)
        out.append(s)
    first = next(s["chords"].split()[:4] for s in out if s.get("melody"))
    riff = dict(chords=" ".join(first * 2), bass="riff", low_voice="reese", sub=True, acid="low", drums="stomp",
                pump=True, crash=True)
    return round(bpm * 0.96), out[:3] + [riff] + out[3:]


def with_more_synths(song):
    """Mais sintetizadores: cordas, acordes e arpejos de serra, linha ácida e
    solo de pulso no lugar de piano, metais e sinos. Um pouco mais rápida."""
    bpm, sections = song()
    out = []
    for section in sections:
        s = dict(section, arp_voice="pluck")
        if s.pop("pad", False) or s["bass"] == "hold":
            s["strings"] = True
        if s.get("voice") in ("piano", "brass", "keys"):
            s["voice"] = "stab"
        if s.get("pump"):
            s.setdefault("arp", "skip" if s.get("melody") else "run")
            if not s.get("melody"):
                s["acid"] = "squelch"
        if s.get("melody") and s.get("solo", "lead") != "trance":
            s["solo"] = "mono"
        out.append(s)
    first = next(s["chords"].split()[:4] for s in out if s.get("melody"))
    cascade = dict(chords=" ".join(first * 2), bass="trance", arp="cascade", arp_voice="pluck", strings=True,
                   acid="low", drums="club", pump=True, crash=True)
    return round(bpm * 1.03), out[:3] + [cascade] + out[3:]


# --- Temas em outro tom -------------------------------------------------------
# Só as partes que in_mood usa: tema, refrão, trecho calmo e preparação.

def parts(bpm, verse, theme, chorus, hook, calm, song, build):
    return bpm, [
        dict(chords=verse, melody=theme, pump=True, bass="trance"),
        dict(chords=chorus, melody=hook, pump=True, bass="trance"),
        dict(chords=calm, melody=song, bass="hold"),
        dict(chords=build, bass="offbeat", pad=True, arp="run", drums="rush", riser=True),
    ]


def race1_bright():
    """Tema 1 alegre: sol maior, com o mesmo desenho de arpejos."""
    return parts(
        146, "G D Em C G D C D",
        """D5/2 B4/2 G4/2 B4/2 D5/2 G5/2 F#5/2 E5/2 | F#5/3 D5/3 A4/2 D5/4 F#5/4 |
           E5/2 B4/2 G4/2 B4/2 E5/2 G5/2 A5/2 G5/2 | G5/3 E5/3 C5/2 E5/8 |
           D5/2 B4/2 G4/2 B4/2 D5/2 G5/2 F#5/2 G5/2 | A5/3 F#5/3 D5/2 F#5/4 A5/4 |
           G5/3 E5/3 C5/2 E5/4 G5/4 | F#5/3 A5/3 D5/2 A5/8""",
        "C D G Em C D G G",
        """G5/6 E5/2 G5/4 C5/4 | A5/6 F#5/2 D5/8 | B5/6 A5/2 G5/4 D5/4 | G5/3 E5/3 B4/2 E5/8 |
           E5/3 G5/3 E5/2 C5/4 E5/4 | F#5/3 A5/3 F#5/2 D5/4 F#5/4 | G5/6 D5/2 B4/4 D5/4 | G5/4 B5/4 G5/8""",
        "C G Am D C D",
        "E5/8 G5/8 | D5/12 B4/4 | C5/8 E5/8 | D5/12 -/4 | E5/8 C5/8 | F#5/12 A5/4",
        "C D")


def race2_dark():
    """Tema 2 pesado: fá sustenido menor, o relativo do tom alegre."""
    return parts(
        134, "F#m D A E F#m D Bm C#",
        """-/2 C#5/2 F#5/2 E5/3 C#5/3 A4/2 F#4/2 | F#5/3 D5/3 A4/2 D5/4 F#5/4 |
           -/2 A4/2 C#5/2 E5/3 C#5/3 A4/2 E4/2 | G#5/3 E5/3 B4/2 E5/8 |
           -/2 C#5/2 F#5/2 E5/3 F#5/3 A5/4 | F#5/3 D5/3 A4/2 D5/8 |
           D5/3 F#5/3 B4/2 D5/4 F#5/4 | F5/3 C#5/3 G#4/2 C#5/8""",
        "D E F#m C#m D E C# C#",
        """F#5/6 D5/2 A5/8 | G#5/6 E5/2 B4/8 | A5/6 F#5/2 C#5/4 F#5/4 | G#5/6 E5/2 C#5/8 |
           F#5/3 A5/3 F#5/2 D5/4 A4/4 | G#5/3 B5/3 G#5/2 E5/8 | F5/3 G#5/3 C#5/2 F5/4 G#5/4 | C#5/4 F5/4 G#5/8""",
        "Bm F#m D A Bm C#",
        "D5/12 B4/4 | C#5/12 A4/4 | F#4/8 A4/8 | E5/12 -/4 | D5/8 F#5/8 | F5/12 C#5/4",
        "Bm C#")


def race3_bright():
    """Tema 3 alegre: lá bemol maior, o relativo do tom noturno."""
    return parts(
        150, "Ab Eb Fm Db Ab Eb Db Eb",
        """Eb5/2 C5/2 Ab4/2 C5/2 Eb5/3 F5/3 Eb5/2 | G5/3 Eb5/3 Bb4/2 Eb5/4 G5/4 |
           F5/2 C5/2 Ab4/2 C5/2 F5/3 G5/3 Ab5/2 | Ab5/3 F5/3 Db5/2 F5/8 |
           Eb5/2 C5/2 Ab4/2 C5/2 Eb5/3 F5/3 Ab5/2 | G5/3 Bb5/3 G5/2 Eb5/8 |
           F5/3 Ab5/3 F5/2 Db5/4 F5/4 | G5/3 F5/3 Eb5/2 Bb4/8""",
        "Db Eb Ab Fm Db Eb Ab Ab",
        """Ab5/6 F5/2 Db5/4 F5/4 | G5/6 Eb5/2 Bb4/4 Eb5/4 | Eb5/6 C5/2 Ab5/8 | Ab5/3 F5/3 C5/2 F5/8 |
           F5/3 Ab5/3 F5/2 Db5/4 F5/4 | G5/3 Bb5/3 G5/2 Eb5/4 G5/4 | Ab5/6 Eb5/2 C5/4 Eb5/4 | Ab5/4 C6/4 Ab5/8""",
        "Db Ab Bbm Eb Db Eb",
        "F5/8 Ab5/8 | Eb5/12 C5/4 | Db5/8 F5/8 | Eb5/12 -/4 | F5/8 Db5/8 | G5/12 Bb5/4",
        "Db Eb")


# Os temas 1 e 3 já são menores, e o 2 já é maior.
TONES = {("race1", "bright"): race1_bright, ("race3", "bright"): race3_bright, ("race2", "dark"): race2_dark}


# --- Clima e hora do dia -----------------------------------------------------
# Cada tema de corrida tem uma versão para cada momento. O dia claro usa as
# músicas acima quando está nublado. speed: andamento; key: semitons; tone:
# alegre ("bright") com tempo aberto, pesado ("dark") com chuva e noite muito
# escura; verse, chorus e calm: os instrumentos de cada parte. O jogo escolhe
# a versão (Audio.mood_for).
MOODS = {
    # Dia de sol: house alegre, com piano e metais. O tema 2 já é assim.
    "sunny": dict(
        speed=1.0, key=0, tone="bright",
        verse=dict(bass="house", low_voice="organ", drums="house", comp="house", voice="piano", arp="skip",
                   arp_voice="pluck", solo="lead"),
        chorus=dict(bass="trance", drums="club", comp="rave", voice="piano", pad=True, solo="trance", harmony=True),
        calm=dict(pad=True, arp="run", solo="keys")),
    # Manhã: leve e fresca, com dedilhados e a batida chegando aos poucos.
    "morning": dict(
        speed=0.99, key=2, tone="bright",
        verse=dict(bass="offbeat", low_voice="organ", drums="breeze", comp="off", voice="keys", arp="wave",
                   arp_voice="pluck", solo="keys"),
        chorus=dict(bass="house", low_voice="organ", drums="house", comp="house", voice="piano", pad=True, solo="lead"),
        calm=dict(pad=True, arp="run", solo="keys")),
    # Tarde: funk quente, com metais.
    "afternoon": dict(
        speed=0.97, key=0, tone="bright",
        verse=dict(bass="funk", drums="break", comp="off", voice="keys", solo="lead"),
        chorus=dict(bass="funk", drums="house", comp="hits", voice="brass", pad=True, solo="lead", harmony=True),
        calm=dict(pad=True, arp="skip", solo="lead")),
    # Noite: trance profundo, com cordas, cascatas e solo de pulso.
    "night": dict(
        speed=1.0, key=-2,
        verse=dict(bass="trance", low_voice="reese", drums="club", arp="cascade", arp_voice="pluck", strings=True,
                   solo="mono"),
        chorus=dict(bass="trance", sub=True, drums="club", comp="pump", strings=True, arp="skip", arp_voice="pluck",
                    solo="trance", harmony=True),
        calm=dict(strings=True, arp="cascade", arp_voice="pluck", sub=True, solo="mono")),
    # Noite muito escura: a mais grave, com quintas distorcidas e solo baixo.
    "deep_night": dict(
        speed=0.96, key=-3, tone="dark",
        verse=dict(bass="dub", low_voice="reese", sub=True, power="chug", drums="stomp", acid="low", strings=True,
                   solo="mono", solo_level=0.75, shift=-12),
        chorus=dict(bass="trance", low_voice="reese", sub=True, power="open", drums="stomp", strings=True,
                    solo="trance"),
        calm=dict(strings=True, sub=True, drums="heart", arp="pulse", solo="mono", solo_level=0.75, shift=-12)),
    # Chuva: gotas dedilhadas sobre baixo rasgado e batida pesada.
    "rain": dict(
        speed=0.94, key=-2, tone="dark",
        verse=dict(bass="dub", low_voice="reese", sub=True, drums="stomp", arp="drops", arp_voice="pluck",
                   strings=True, solo="mono"),
        chorus=dict(bass="dub", low_voice="reese", sub=True, power="open", drums="break", strings=True, arp="drops",
                    arp_voice="pluck", solo="trance"),
        calm=dict(strings=True, sub=True, arp="drops", arp_voice="pluck", solo="keys")),
    # Tempestade: a mais rápida e agressiva, com quintas distorcidas.
    "storm": dict(
        speed=1.05, key=-2, tone="dark",
        verse=dict(bass="riff", low_voice="reese", power="gallop", drums="stomp", acid="squelch", solo="trance"),
        chorus=dict(bass="trance", low_voice="reese", sub=True, power="chug", drums="break", strings=True,
                    acid="squelch", solo="trance", harmony=True),
        calm=dict(strings=True, sub=True, acid="low", solo="mono", shift=-12)),
    # Neve: sinos, cordas e batida espaçada, como quem desliza.
    "snow": dict(
        speed=0.93, key=3,
        verse=dict(bass="deep", low_voice="organ", drums="skate", arp="run", strings=True, solo="keys", solo_level=0.6),
        chorus=dict(bass="offbeat", low_voice="organ", drums="club", arp="run", strings=True, solo="keys", solo_level=0.6,
                    harmony=True),
        calm=dict(strings=True, arp="wave", solo="keys", solo_level=0.6)),
    # Neblina: grave, abafada e misteriosa.
    "fog": dict(
        speed=0.92, key=-2,
        verse=dict(bass="dub", low_voice="organ", sub=True, drums="breeze", arp="pulse", arp_voice="pluck",
                   strings=True, solo="mono", solo_level=0.65, shift=-12),
        chorus=dict(bass="dub", low_voice="reese", drums="skate", comp="off", voice="stab", strings=True, solo="mono", solo_level=0.65),
        calm=dict(strings=True, sub=True, arp="pulse", solo="mono", solo_level=0.65, shift=-12)),
}


def in_mood(song, mood):
    """Rearranja um tema de corrida: entrada, tema, refrão, trecho calmo,
    preparação, tema e refrão."""
    plan = MOODS[mood]
    bpm, sections = TONES.get((song.__name__, plan.get("tone")), song)()
    sung = [s for s in sections if s.get("melody")]
    verse, chorus = [s for s in sung if s.get("pump")][:2]
    calm = next(s for s in sung if s["bass"] == "hold")
    build = next(s for s in sections if s.get("riser"))

    def part(source, look, **more):
        return dict(chords=source["chords"], melody=source["melody"], **look, **more)

    entry = dict(plan["verse"], chords=" ".join(verse["chords"].split()[:4]), pump=True, crash=True)
    first = part(verse, plan["verse"], pump=True, crash=True)
    second = part(chorus, plan["chorus"], pump=True, crash=True)
    quiet = dict(dict(bass="hold", drums="hats"), **part(calm, plan["calm"]))
    return round(bpm * plan["speed"]), [entry, first, second, quiet, dict(build), first, second]


def finish():
    """Vinheta de chegada: ré maior, 135 bpm, quatro compassos."""
    return 135, [
        dict(chords="D G Bb", bass="trance", comp="rave", voice="piano", pad=True, drums="club", pump=True, fill=False,
             harmony=True, crash=True, solo="trance",
             melody="A4/2 D5/2 F#5/2 A5/2 F#5/4 A5/4 | G5/2 D5/2 B4/2 D5/2 G5/4 B5/4 | F5/3 D5/3 Bb4/2 D5/4 F5/4"),
        dict(chords="D", bass="hold", comp="hold", voice="piano", pad=True, harmony=True, crash=True, solo="trance",
             melody="F#5/12 -/4"),
    ]


def intro():
    """Abertura (IntroCutscene): lá menor, 120 bpm. Os cortes da cena, aos 2,
    6, 7,5, 9 e 11 s, caem nos começos de seção."""
    return 120, [
        dict(chords="Am", bass="hold", acid="low", drums="pulse", riser=True),
        dict(chords="Am F", bass="trance", acid="squelch", comp="rave", voice="piano", drums="break", fill=False,
             pump=True, crash=True, solo="trance",
             melody="""A4/2 C5/1 E5/1 A5/2 E5/1 C5/1 B4/2 C5/1 E5/1 G5/2 E5/2 |
                       F5/2 C5/1 A4/1 F5/2 C5/1 A4/1 E5/2 D5/1 C5/1 B4/2 C5/1 D5/1"""),
        dict(chords="G", steps=12, bass="trance", acid="squelch", drums="house", fill=False, pump=True, crash=True,
             solo="trance", melody="G4/1 B4/1 D5/1 G4/1 B4/1 D5/1 B4/1 D5/1 G5/1 B4/1 D5/1 G5/1"),
        dict(chords="E", steps=12, bass="drive", acid="squelch", drums="rush", riser=True, crash=True,
             solo="trance", melody="G#4/1 B4/1 E5/1 G#4/1 B4/1 E5/1 B4/1 E5/1 G#5/1 B5/1 B5/1 B5/1"),
        dict(chords="Am", bass="hold", pad=True, arp="run", drums="swell", riser=True),
    ]


def podium():
    """Pódio (PodiumCutscene): sol maior, 135 bpm, trance. A preparação dura
    nove tempos (4 s), e o tema entra com o clarão."""
    chords = "G D Em C G D C D"
    theme = """D5/3 G5/3 B5/2 A5/3 G5/3 D5/2 | F#5/3 A5/3 D5/2 F#5/4 E5/2 D5/2 | E5/3 G5/3 B5/2 A5/3 G5/3 E5/2 |
               G5/3 E5/3 C5/2 D5/2 E5/2 G5/4 | B5/3 A5/3 G5/2 D5/3 G5/3 B5/2 | A5/3 F#5/3 D5/2 F#5/2 G5/2 A5/4 |
               G5/2 E5/2 C5/2 E5/2 G5/4 E5/4 | F#5/2 A5/2 F#5/2 D5/2 F#5/8"""
    return 135, [
        dict(chords="G", steps=4, bass="hold", comp="hold", voice="piano", crash=True),
        dict(chords="G", bass="offbeat", arp="run", pad=True, drums="roll"),
        dict(chords="D", bass="offbeat", arp="run", pad=True, drums="rush", riser=True),
        dict(chords=chords, bass="trance", comp="pump", pad=True, drums="club", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
        dict(chords=chords, bass="house", low_voice="organ", comp="house", voice="piano", acid="squelch", drums="house",
             pump=True, crash=True),
    ]


def champion():
    """Campeão (ChampionCutscene): dó maior, trance de festa. O andamento faz
    os dois compassos de preparação durarem 3,1 s, até o clarão do título."""
    chords = "C G Am F C G F G"
    theme = """E5/2 G5/2 C5/2 E5/2 G5/4 E5/2 D5/2 | D5/2 G5/2 B4/2 D5/2 G5/6 -/2 |
               C5/2 E5/2 A5/2 E5/2 C5/4 D5/2 E5/2 | F5/3 E5/3 C5/2 A4/4 C5/4 |
               E5/2 G5/2 C5/2 E5/2 G5/4 A5/2 B5/2 | B5/3 G5/3 D5/2 G5/8 |
               A5/3 G5/3 F5/2 C5/4 F5/4 | G5/3 F5/3 D5/2 B4/4 D5/4"""
    return 8 * 60 / 3.1, [
        dict(chords="F", bass="offbeat", arp="run", pad=True, drums="roll", crash=True),
        dict(chords="G", bass="offbeat", arp="run", pad=True, drums="rush", riser=True),
        dict(chords=chords, bass="trance", comp="pump", pad=True, drums="club", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
        dict(chords=chords, bass="house", low_voice="organ", comp="rave", voice="piano", arp="skip", drums="break",
             pump=True, crash=True),
        dict(chords=chords, bass="trance", comp="house", voice="piano", acid="squelch", drums="house", pump=True,
             crash=True, solo="trance", harmony=True, melody=theme),
    ]


def new_car():
    """Carro novo (NewCarCutscene): ré menor, 126 bpm. House com baixo de funk;
    entra no clarão, já com a banda toda."""
    chords = "Dm G Dm G Bb C Dm C"
    theme = """-/2 A4/2 D5/3 F5/3 E5/2 D5/2 C5/2 | D5/3 B4/3 G4/2 -/2 B4/2 D5/4 | -/2 A4/2 D5/3 F5/3 G5/2 A5/4 |
               G5/3 F5/3 D5/2 B4/8 | D5/3 F5/3 D5/2 Bb4/4 D5/4 | E5/3 G5/3 E5/2 C5/4 E5/4 |
               F5/3 E5/3 D5/2 A4/8 | -/4 C5/2 D5/2 E5/4 G5/4"""
    return 126, [
        dict(chords=chords, bass="house", low_voice="organ", comp="house", voice="piano", drums="house", pump=True,
             crash=True, melody=theme),
        dict(chords="Dm G Dm C", bass="funk", comp="hits", voice="brass", acid="squelch", drums="house", pump=True,
             crash=True),
        dict(chords=chords, bass="funk", comp="house", voice="piano", pad=True, drums="break", pump=True, crash=True,
             solo="trance", harmony=True, melody=theme),
    ]


def campaign_end():
    """Fim de campanha (CampaignEndCutscene): lá menor, 120 bpm, 10 s. Trance
    sem batida, só ecos; o último acorde cai com o título, aos 6 s."""
    return 120, [
        dict(chords="Am F E", bass="hold", pad=True, arp="wave", drums="heart", solo="keys",
             melody="E5/6 C5/6 A4/4 | A4/6 C5/6 F4/4 | G#4/6 B4/6 E5/4"),
        dict(chords="Am Am", bass="hold", pad=True, arp="pulse", solo="keys", melody="A4/16 | -/16"),
    ]


SONGS = {f.__name__: f for f in (title, race1, race2, race3, finish, intro, podium, champion, new_car, campaign_end)}
for base in (title, race1, race2, race3):
    SONGS[base.__name__ + "_bass"] = functools.partial(with_more_bass, base)
    SONGS[base.__name__ + "_synth"] = functools.partial(with_more_synths, base)
for base in (race1, race2, race3):
    for mood in MOODS:
        if (base, mood) == (race2, "sunny"):
            continue  # O dia de sol do tema 2 usa race2 e as variações dela.
        SONGS[f"{base.__name__}_{mood}"] = functools.partial(in_mood, base, mood)


def render(name):
    bpm, sections = SONGS[name]()
    sizes = [len(s["chords"].split()) * s.get("steps", 16) for s in sections]
    tail, fade = ONE_SHOT.get(name, (None, 0.0))
    mood = name.partition("_")[2] if name.startswith("race") else ""
    key = MOODS[mood]["key"] if mood in MOODS else 0
    quality = "1.5" if mood in MOODS else "4"  # São muitas: arquivos menores.
    song = Song(bpm, sum(sizes), len(name) + ord(name[-1]), tail, key)
    start = 0
    for i, section in enumerate(sections):
        following = sections[(i + 1) % len(sections)]["chords"].split()[0]
        play_section(song, start, section, following)
        start += sizes[i]
    pcm = (np.clip(song.master(QUIET.get(name, 1.0), fade), -1, 1) * 32767).astype("<i2")
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-",
         "-c:a", "libvorbis", "-q:a", quality, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", path],
        input=pcm.tobytes(), check=True)
    peak = np.abs(pcm).max() / 32767
    return f"{name}.ogg: {len(pcm) / RATE:.1f} s, pico {peak:.2f}, {os.path.getsize(path) // 1024} KB"


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    chosen = sys.argv[1:] or list(SONGS)
    with multiprocessing.Pool(min(4, len(chosen))) as pool:
        for line in pool.imap(render, chosen):
            print(line)
