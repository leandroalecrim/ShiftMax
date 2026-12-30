"""Elementos típicos das cidades: um atlas por estado, montado por make_scenery.py.

Cada objeto tem a própria escala (unidades de mundo por pixel) e é desenhado em
frações do tamanho. O jogo espelha o que fica à esquerda da pista, por isso nada
aqui tem letreiro.
"""
import random

import landmarks_center_north
import landmarks_northeast
import landmarks_south
import scenery_pen
import typical_bahia
import typical_coast
import typical_flora
import typical_midwest
import typical_north
import typical_northeast
import typical_south
import typical_southeast

MODULES = (typical_northeast, typical_north, typical_midwest, typical_southeast, typical_south, typical_flora)
STATES = {"ba": typical_bahia.SIZES}  # estado (ou "flora") -> {tipo: tamanho}
for _module in MODULES:
    STATES.update(_module.SIZES)
# Marcos, o que aparece uma vez por volta (veja `landmarks` em championship.json),
# e os objetos do litoral: módulos com vários estados, somados aos de cima.
LANDMARKS = (landmarks_northeast, landmarks_center_north, landmarks_south, typical_coast)
_OF_LANDMARK = {}  # tipo -> módulo que desenha
for _module in LANDMARKS:
    for _state, _sizes in _module.SIZES.items():
        STATES[_state] = {**STATES[_state], **_sizes}
        _OF_LANDMARK.update(dict.fromkeys(_sizes, _module))
# O contorno taparia os vãos entre as fitas e as sombrinhas.
NO_OUTLINE = ("ribbon_span_a", "ribbon_span_b", "umbrella_span_a", "umbrella_span_b")


def pixel_size(state, kind):
    if state == "ba" and kind not in _OF_LANDMARK:
        return typical_bahia.pixel_size(kind)
    w, h, unit = STATES[state][kind]
    return round(w / unit), round(h / unit)


def draw(c, state, kind):
    """Desenha [kind], de [state], no Canvas."""
    if state == "ba" and kind not in _OF_LANDMARK:
        typical_bahia.draw(c, kind, c.w, c.h, scenery_pen.rgb, scenery_pen.ramp, scenery_pen.shade)
        return
    module = _OF_LANDMARK.get(kind) or next(m for m in MODULES if state in m.SIZES)
    getattr(module, kind)(scenery_pen.Pen(c, random.Random(kind)))
