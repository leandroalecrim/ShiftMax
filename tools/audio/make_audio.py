#!/usr/bin/env python3
"""Gera os efeitos sonoros do Shift Max (tudo original, sintetizado).
As músicas ficam em make_music.py.

Uso: python3 tools/audio/make_audio.py   (precisa de numpy)
Saída: game/assets/audio/sfx/*.wav, 22050 Hz, mono, 16 bits.
"""
import math
import os
import wave

import numpy as np

RATE = 22050
ROOT = os.path.join(os.path.dirname(__file__), "..", "..", "game", "assets", "audio")
NOTES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
         "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}
RNG = np.random.default_rng(20261212)


def freq(note):
    name, octave = note[:-1], int(note[-1])
    midi = 12 * (octave + 1) + NOTES[name]
    return 440.0 * 2 ** ((midi - 69) / 12)


# --- Osciladores e envelopes -------------------------------------------------

def t_axis(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def square(f, seconds, duty=0.5):
    ph = (t_axis(seconds) * f) % 1.0
    return np.where(ph < duty, 1.0, -1.0)


def saw(f, seconds):
    ph = (t_axis(seconds) * f) % 1.0
    return 2.0 * ph - 1.0


def noise(seconds):
    return RNG.uniform(-1.0, 1.0, int(seconds * RATE))


def env(n, attack=0.005, decay=0.08, sustain=0.6, release=0.05):
    out = np.full(n, sustain)
    a = min(n, int(attack * RATE))
    d = min(n - a, int(decay * RATE))
    r = min(n, int(release * RATE))
    if a:
        out[:a] = np.linspace(0, 1, a)
    if d:
        out[a:a + d] = np.linspace(1, sustain, d)
    if r:
        out[n - r:] *= np.linspace(1, 0, r)
    return out


def lowpass(x, alpha):
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += alpha * (v - acc)
        y[i] = acc
    return y


def write(path, data, gain=0.9):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    peak = np.max(np.abs(data)) or 1.0
    pcm = (data / peak * gain * 32767).astype(np.int16)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(pcm.tobytes())
    print(f"{os.path.relpath(path, ROOT)}: {len(pcm) / RATE:.1f} s")


def place(buf, start, sound):
    end = min(len(buf), start + len(sound))
    buf[start:end] += sound[: end - start]


def snare():
    d = 0.16
    t = t_axis(d)
    return (noise(d) * 0.8 + np.sin(2 * math.pi * 190 * t) * 0.4) * np.exp(-t * 20)


def skip_noise(samples):
    """Avança o sorteio de ruído. As músicas eram geradas aqui, no meio dos
    efeitos; pular o que elas sorteavam mantém os efeitos iguais."""
    RNG.uniform(-1.0, 1.0, samples)


# --- Efeitos -----------------------------------------------------------------

def sfx():
    out = os.path.join(ROOT, "sfx")
    # Motor: laço curto e rico em harmônicos; o jogo muda a altura pela rotação.
    d = 0.5
    base = 70.0  # múltiplo de 1/d para o laço fechar sem clique
    t = t_axis(d)
    eng = (saw(base, d) * 0.5 + square(base * 2, d, 0.3) * 0.25 + square(base * 0.5, d, 0.5) * 0.3)
    eng *= 0.85 + 0.15 * np.sin(2 * math.pi * 14 * t)
    eng = lowpass(eng, 0.25)
    write(os.path.join(out, "engine.wav"), eng, 0.7)
    # Batida: estouro de ruído com baque grave.
    d = 0.45
    t = t_axis(d)
    crash = noise(d) * np.exp(-t * 9) * 0.8 + np.sin(2 * math.pi * 60 * t) * np.exp(-t * 12)
    write(os.path.join(out, "crash.wav"), lowpass(crash, 0.35))
    # Nitro: sopro que sobe.
    d = 0.9
    t = t_axis(d)
    n = noise(d)
    sweep = np.zeros_like(n)
    acc = 0.0
    for i, v in enumerate(n):
        a = 0.05 + 0.5 * (i / len(n))
        acc += a * (v - acc)
        sweep[i] = acc
    write(os.path.join(out, "nitro.wav"), sweep * env(len(sweep), 0.05, 0.2, 0.7, 0.3))
    # Troca de marcha: clique mecânico.
    d = 0.08
    t = t_axis(d)
    shift = (noise(d) * 0.5 + square(300, d) * 0.5) * np.exp(-t * 60)
    write(os.path.join(out, "shift.wav"), shift, 0.6)
    # Contagem regressiva e largada.
    for name, f, d in [("beep", 660, 0.18), ("go", 1320, 0.45)]:
        s = square(f, d, 0.5) * env(int(d * RATE), 0.002, 0.05, 0.6, 0.05)
        write(os.path.join(out, name + ".wav"), s, 0.6)
    # Fora da pista: ronco grave em laço.
    d = 0.5
    rough = lowpass(noise(d), 0.05) * (0.7 + 0.3 * np.sin(2 * math.pi * 16 * t_axis(d)))
    write(os.path.join(out, "offroad.wav"), rough, 0.6)
    # Chuva: chiado em laço.
    d = 2.0
    rain = noise(d)
    rain = rain - lowpass(rain, 0.3)
    write(os.path.join(out, "rain.wav"), rain, 0.5)
    # Trovão: estrondo longo e grave.
    d = 2.5
    t = t_axis(d)
    thunder = lowpass(noise(d), 0.02) * np.exp(-t * 1.6) * (1 + 0.5 * np.sin(2 * math.pi * 3 * t))
    write(os.path.join(out, "thunder.wav"), thunder)
    # Menus.
    for name, notes in [("menu_move", ["E6"]), ("menu_ok", ["C6", "G6"]), ("menu_back", ["G5", "C5"])]:
        parts = [square(freq(n), 0.05, 0.25) * env(int(0.05 * RATE), 0.002, 0.02, 0.5, 0.01) for n in notes]
        write(os.path.join(out, name + ".wav"), np.concatenate(parts), 0.5)
    # Dinheiro (prêmio e compra).
    parts = [square(freq(n), 0.06, 0.5) * env(int(0.06 * RATE), 0.002, 0.03, 0.6, 0.01) for n in ["B5", "E6"]]
    write(os.path.join(out, "coin.wav"), np.concatenate(parts + [np.zeros(int(0.05 * RATE))]), 0.5)


def celebration():
    """Fogos da cena de campeão (ChampionCutscene). Fica depois de sfx() para
    não mudar o ruído dos outros sons."""
    skip_noise(4410)
    # Fogos: assobio que sobe e estouro de ruído com estalos.
    d = 1.1
    t = t_axis(d)
    whistle_d = 0.35
    wt = t_axis(whistle_d)
    whistle = np.sin(2 * math.pi * (900 * wt + 1400 * wt * wt)) * 0.25 * (1 - wt / whistle_d)
    boom = noise(d) * np.exp(-t * 5) * 0.9 + np.sin(2 * math.pi * 55 * t) * np.exp(-t * 10) * 0.6
    crackle = noise(d) * (noise(d) > 0.93) * np.exp(-t * 2.5)
    fw = np.zeros(int((whistle_d + d) * RATE))
    place(fw, 0, whistle)
    place(fw, int(whistle_d * RATE), lowpass(boom, 0.3) + crackle * 0.5)
    write(os.path.join(ROOT, "sfx", "firework.wav"), fw, 0.7)


def opening():
    """Sons da abertura (IntroCutscene). Fica depois dos outros pelo mesmo
    motivo."""
    skip_noise(66150)
    # Carro passando: ruído que cresce e some, com o motor caindo de tom.
    d = 0.9
    t = t_axis(d)
    swell = np.exp(-(((t - 0.35) / 0.16) ** 2))
    pitch = 150 - 60 / (1 + np.exp(-(t - 0.35) * 18))
    motor = np.sign(np.sin(2 * math.pi * np.cumsum(pitch) / RATE)) * 0.35
    write(os.path.join(ROOT, "sfx", "whoosh.wav"), (lowpass(noise(d), 0.25) + motor) * swell, 0.7)
    # Farol: estalo curto do relé.
    d = 0.12
    t = t_axis(d)
    click = noise(d) * np.exp(-t * 160) + np.sin(2 * math.pi * 210 * t) * np.exp(-t * 45) * 0.8
    write(os.path.join(ROOT, "sfx", "lamp.wav"), click, 0.7)
    # Clarão do logo: prato longo, grave e acorde de lá menor.
    d = 1.8
    t = t_axis(d)
    chord = sum(square(freq(n), d, 0.25) for n in ("A3", "E4", "A4", "C5")) * np.exp(-t * 2.5) * 0.12
    boom = np.sin(2 * math.pi * np.cumsum(70 * np.exp(-t * 3) + 35) / RATE) * np.exp(-t * 4)
    crash = noise(d)
    crash = (crash - lowpass(crash, 0.4)) * np.exp(-t * 3) * 0.4
    write(os.path.join(ROOT, "sfx", "logo_hit.wav"), chord + boom + crash, 0.8)


def podium():
    """Sons do pódio da região (PodiumCutscene): degrau, rolha e torcida."""
    skip_noise(230202)
    # Degrau travando no lugar: baque grave com um estalo de metal.
    d = 0.35
    t = t_axis(d)
    thud = np.sin(2 * math.pi * np.cumsum(90 * np.exp(-t * 18) + 48) / RATE) * np.exp(-t * 12)
    clank = (square(620, d) + square(933, d)) * np.exp(-t * 38) * 0.18
    write(os.path.join(ROOT, "sfx", "podium_step.wav"), thud + clank + lowpass(noise(d), 0.3) * np.exp(-t * 30) * 0.5, 0.7)
    # Rolha: estalo que sobe de tom e o chiado da espuma.
    d = 1.1
    t = t_axis(d)
    pop = np.sin(2 * math.pi * np.cumsum(260 + 2600 * t) / RATE) * np.exp(-t * 55)
    fizz = noise(d)
    fizz = (fizz - lowpass(fizz, 0.5)) * np.minimum(1.0, t * 30) * np.exp(-t * 3.2) * 0.35
    write(os.path.join(ROOT, "sfx", "cork.wav"), pop + fizz, 0.7)
    # Torcida: ruído em faixa de voz, com ondas, que cresce e some.
    d = 2.6
    t = t_axis(d)
    voices = lowpass(noise(d), 0.28)
    voices = voices - lowpass(voices, 0.06)
    swell = np.minimum(1.0, t * 5) * np.minimum(1.0, (d - t) / 1.4)
    wave = 0.75 + 0.25 * np.sin(2 * math.pi * 6.5 * t) * np.sin(2 * math.pi * 1.3 * t)
    write(os.path.join(ROOT, "sfx", "cheer.wav"), voices * swell * wave, 0.6)


def travel():
    """Viagem entre países (TravelCutscene): o avião de carga passando e o
    carimbo no cartão-postal. Fica por último pelo mesmo motivo."""
    # Avião: ronco das hélices que chega, fica e some caindo de tom.
    d = 4.6
    t = t_axis(d)
    level = np.clip(t / 1.4, 0, 1) ** 1.5 * np.clip((d - t) / 1.4, 0, 1) ** 1.5
    pitch = 92 - 26 / (1 + np.exp(-(t - 3.6) * 5))
    ph = np.cumsum(pitch) / RATE
    motor = (2 * (ph % 1.0) - 1) * 0.5 + (2 * ((ph * 1.013) % 1.0) - 1) * 0.5
    throb = 0.75 + 0.25 * np.sin(2 * math.pi * 11 * t)
    wind = lowpass(noise(d), 0.12)
    write(os.path.join(ROOT, "sfx", "plane.wav"),
          (lowpass(motor, 0.2) * throb + wind * 0.6) * level, 0.55)
    # Carimbo: batida seca e grave na mesa.
    d = 0.22
    t = t_axis(d)
    thud = np.sin(2 * math.pi * np.cumsum(120 * np.exp(-t * 22) + 55) / RATE) * np.exp(-t * 22)
    slap = noise(d) * np.exp(-t * 90) * 0.7
    write(os.path.join(ROOT, "sfx", "stamp.wav"), thud + slap, 0.8)


def new_car():
    """Entrega do carro novo (NewCarCutscene): rufo até a cortina abrir. Fica
    por último para não mudar o ruído dos outros sons."""
    # Rufo de caixa que cresce por 2,4 s, com um grave subindo por baixo.
    d = 2.4
    t = t_axis(d)
    roll = np.zeros(len(t))
    hit = snare()
    for k in range(int(d * 20)):
        at = k / 20.0
        place(roll, int(at * RATE), hit * (0.12 + 0.6 * (at / d) ** 2) * (1.0 if k % 2 else 0.8))
    roll += np.sin(2 * math.pi * (50 * t + 14 * t**2)) * (t / d) ** 2 * 0.35
    write(os.path.join(ROOT, "sfx", "drumroll.wav"), roll, 0.7)
    skip_noise(4410)


def campaign_end():
    """Sons do fim de campanha (CampaignEndCutscene). Fica por último para não
    mudar o ruído dos outros."""
    # Chuva e motor: o carro chega, para (3,4 s) e desliga (4 s); a porta
    # fecha (4,7 s) e a chuva fica abafada até sumir.
    d = 11.0
    t = t_axis(d)
    drops = noise(d)
    bright = drops - lowpass(drops, 0.3)
    dull = lowpass(drops, 0.08) * 1.6
    shut = np.clip((t - 3.7) / 1.0, 0, 1)
    rain = (bright * (1 - shut * 0.9) * 0.5 + dull * (0.35 + 0.35 * shut)) * np.clip(t / 0.4, 0, 1)
    rpm = np.interp(t, [0, 1.8, 3.4, 3.95, 4.3], [62, 54, 34, 32, 14])
    ph = np.cumsum(rpm) / RATE
    motor = lowpass((2 * (ph % 1.0) - 1) + 0.6 * (2 * ((ph * 2.01) % 1.0) - 1), 0.12)
    motor *= np.interp(t, [0, 1.2, 3.4, 3.95, 4.3], [0.15, 0.5, 0.42, 0.38, 0])
    write(os.path.join(ROOT, "sfx", "rain_garage.wav"), (rain + motor) * np.clip((d - t) / 3.0, 0, 1), 0.6)
    # Porta de enrolar: lâminas batendo por 1 s e o baque no chão.
    d = 1.5
    t = t_axis(d)
    door = np.zeros(len(t))
    slat = noise(0.05)
    slat = (slat - lowpass(slat, 0.35)) * np.exp(-t_axis(0.05) * 90)
    for k in range(22):
        place(door, int(k / 22 * RATE), slat * (0.35 + 0.15 * (k % 2)))
    door += lowpass(noise(d), 0.06) * (t < 1.0) * 0.5
    bang_t = t_axis(0.5)
    bang = np.sin(2 * math.pi * np.cumsum(85 * np.exp(-bang_t * 14) + 42) / RATE) * np.exp(-bang_t * 11)
    bang += lowpass(noise(0.5), 0.35) * np.exp(-bang_t * 26) * 0.7
    place(door, RATE, bang)
    write(os.path.join(ROOT, "sfx", "garage_door.wav"), door, 0.7)


if __name__ == "__main__":
    skip_noise(22050)
    sfx()
    celebration()
    opening()
    podium()
    travel()
    new_car()
    campaign_end()
