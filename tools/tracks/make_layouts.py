#!/usr/bin/env python3
"""Traçados das corridas, desenhados a partir de cada cidade.

Cada traçado é uma lista de cantos [x, y] vistos de cima, em sentido horário
na tela. O primeiro ponto é a largada e fica no meio de uma reta, com espaço
atrás para o grid. Os cantos são arredondados e gravados no campo `layout` da
corrida de mesmo nome em game/data/championship.json.

Nada de anel: cada pista precisa de reentrâncias, grampos ou zigue-zagues. O
script recusa traçado que some menos de MIN_TURNING graus de curva (um círculo
soma 360), que se cruze ou que não tenha reta para o grid.

Uso: python3 tools/tracks/make_layouts.py [--preview arquivo.png]
"""
import json
import math
import re
import sys
from pathlib import Path

DATA = Path(__file__).resolve().parents[2] / "game/data/championship.json"
ROUND = 60  # distância do canto em que a curva começa
MIN_TURNING = 700
GRID = 0.055  # parte da volta que precisa ser reta antes da largada

LAYOUTS = {
    # Península: a orla do Atlântico em diagonal, a ponta do Farol da Barra e
    # o zigue-zague entre a Cidade Baixa e a Cidade Alta.
    "Salvador": [
        (560, 429), (330, 640), (200, 600), (190, 470), (330, 440), (320, 330), (180, 310), (190, 180), (330, 130),
        (480, 190), (520, 90), (930, 90)],
    # Cânions da Chapada Diamantina: entra e sai de três vales.
    "Lençóis": [
        (420, 620), (160, 620), (120, 480), (300, 430), (290, 340), (110, 310), (150, 150), (330, 110), (400, 330),
        (560, 330), (540, 120), (700, 80), (860, 180), (800, 330), (650, 420), (700, 520), (900, 520), (880, 620)],
    # A costa reta à direita e as duas entradas da baía do Pontal.
    "Ilhéus": [
        (864, 340), (860, 520), (760, 640), (600, 600), (560, 440), (430, 420), (400, 600), (240, 640), (130, 520),
        (200, 380), (380, 300), (330, 200), (180, 160), (260, 70), (600, 90), (650, 200), (760, 190), (800, 80),
        (870, 110)],
    # Falésias e a foz do rio Buranhém, que corta a cidade ao meio.
    "Porto Seguro": [
        (520, 560), (110, 560), (90, 400), (250, 370), (270, 250), (120, 200), (160, 80), (420, 90), (460, 260),
        (590, 270), (620, 110), (900, 90), (940, 230), (760, 290), (740, 400), (910, 440), (890, 560)],
    # Beira do São Francisco: comprida, contornando as ilhas do rio.
    "Petrolina": [
        (480, 176), (760, 170), (800, 80), (950, 90), (940, 300), (820, 330), (760, 260), (640, 300), (660, 430),
        (880, 460), (870, 590), (560, 570), (480, 450), (360, 440), (330, 590), (120, 600), (80, 450), (230, 360),
        (210, 270), (90, 250), (110, 180)],
    # O fole de uma sanfona aberta.
    "Caruaru": [
        (480, 600), (100, 600), (90, 160), (220, 110), (270, 380), (360, 380), (390, 130), (490, 130), (520, 380),
        (610, 380), (640, 130), (740, 130), (770, 380), (860, 370), (890, 170), (980, 200), (970, 600)],
    # Ladeiras curtas que dobram a cada quarteirão.
    "Olinda": [
        (164, 390), (160, 250), (290, 170), (240, 70), (430, 60), (500, 200), (400, 290), (460, 370), (600, 310),
        (620, 110), (780, 80), (850, 240), (720, 330), (760, 430), (890, 470), (830, 620), (640, 600), (600, 480),
        (480, 490), (440, 620), (170, 640)],
    # Ilhas ligadas por pontes: tudo em ângulo reto.
    "Recife": [
        (120, 340), (120, 120), (330, 110), (340, 250), (470, 250), (480, 90), (820, 100), (830, 260), (650, 280),
        (660, 390), (860, 400), (850, 610), (540, 600), (530, 440), (380, 430), (370, 610), (120, 610)],
    # Sobe enrolando na colina do Horto e desce por dentro.
    "Juazeiro do Norte": [
        (480, 640), (180, 630), (100, 480), (190, 400), (110, 250), (210, 90), (560, 70), (820, 130), (880, 330),
        (780, 480), (600, 470), (560, 340), (660, 270), (600, 200), (400, 210), (350, 350), (440, 540), (780, 560),
        (860, 640)],
    # A lua e a estrela talhadas na falésia.
    "Canoa Quebrada": [
        (130, 330), (130, 200), (260, 90), (480, 50), (700, 80), (830, 180), (640, 170), (450, 260), (620, 350),
        (430, 430), (520, 540), (700, 580), (860, 550), (740, 670), (500, 700), (260, 660), (130, 580)],
    # Avenida Beira-Mar no alto, o porto do Mucuripe na ponta e a cidade atrás.
    "Fortaleza": [
        (450, 151), (700, 140), (760, 50), (930, 60), (940, 200), (830, 230), (850, 360), (960, 420), (900, 600),
        (700, 610), (680, 440), (540, 420), (500, 560), (350, 620), (310, 440), (420, 330), (340, 260), (190, 330),
        (210, 520), (90, 500), (70, 170)],
    # O arco da Pedra Furada, com as bordas gastas pelo mar.
    "Jericoacoara": [
        (93, 370), (90, 180), (230, 60), (430, 110), (600, 50), (850, 130), (900, 340), (820, 450), (900, 620),
        (690, 640), (650, 450), (700, 330), (580, 230), (430, 290), (330, 230), (270, 360), (330, 500), (280, 640),
        (100, 630)],
    # As voltas do rio Preguiças entre as dunas.
    "Barreirinhas": [
        (360, 127), (480, 130), (540, 260), (420, 350), (500, 430), (680, 390), (700, 200), (780, 90), (940, 130),
        (930, 330), (820, 420), (850, 560), (700, 640), (420, 610), (300, 500), (330, 380), (240, 300), (110, 380),
        (60, 260), (120, 120)],
    # A ilha recortada pelas baías de São Marcos e São José.
    "São Luís": [
        (560, 645), (300, 640), (250, 520), (120, 500), (90, 330), (230, 300), (250, 180), (130, 110), (310, 50),
        (430, 140), (400, 290), (520, 330), (590, 220), (560, 80), (760, 60), (800, 200), (930, 250), (900, 430),
        (740, 400), (690, 510), (880, 560), (840, 650)],
    # Retas da Belém-Brasília e os retornos na beira do Tocantins.
    "Imperatriz": [
        (520, 110), (930, 110), (960, 260), (800, 290), (780, 400), (940, 450), (900, 600), (740, 590), (640, 470),
        (180, 470), (150, 600), (50, 580), (60, 360), (540, 340), (560, 230), (100, 220), (90, 110)],
    # Degraus de uma mesa de pedra da Chapada das Mesas.
    "Carolina": [
        (500, 650), (80, 650), (90, 520), (230, 500), (240, 350), (340, 330), (350, 170), (480, 150), (500, 60),
        (650, 70), (660, 200), (560, 260), (600, 360), (730, 330), (780, 180), (890, 210), (870, 420), (700, 470),
        (740, 560), (940, 560), (930, 650)],
    # Cabeça de boi: os dois chifres no alto e o focinho embaixo.
    "Araguaína": [
        (430, 640), (330, 640), (320, 500), (200, 430), (70, 300), (80, 90), (180, 80), (220, 240), (340, 300),
        (500, 240), (640, 300), (770, 240), (800, 80), (900, 90), (920, 300), (800, 420), (670, 490), (680, 640)],
    # Subida em cotovelos até as minas de ouro da serra e volta pelo casario.
    "Natividade": [
        (115, 350), (110, 240), (240, 210), (230, 80), (380, 70), (400, 230), (530, 250), (550, 80), (720, 80),
        (740, 250), (880, 270), (870, 400), (650, 380), (630, 500), (850, 540), (840, 660), (460, 660), (440, 540),
        (520, 420), (410, 350), (290, 420), (300, 620), (120, 640)],
    # Curvas compridas entre as dunas e um laço no fervedouro.
    "Mateiros": [
        (470, 80), (790, 90), (920, 180), (850, 290), (630, 260), (560, 360), (700, 440), (900, 410), (940, 570),
        (790, 660), (560, 620), (480, 500), (360, 540), (330, 650), (150, 640), (80, 500), (210, 420), (370, 390),
        (390, 270), (210, 280), (80, 190), (160, 80)],
    # Quadras retas do plano da cidade e a ponte comprida sobre o lago.
    "Palmas": [
        (130, 340), (130, 110), (290, 110), (300, 240), (420, 230), (420, 90), (640, 100), (640, 230), (520, 320),
        (640, 420), (780, 330), (780, 100), (920, 110), (910, 610), (750, 600), (740, 500), (560, 520), (560, 640),
        (380, 630), (350, 440), (250, 430), (250, 630), (130, 640)],
    # A folha de duas pontas formada pelos rios Tocantins e Itacaiúnas.
    "Marabá": [
        (500, 650), (320, 640), (290, 520), (420, 440), (340, 330), (180, 330), (70, 200), (170, 80), (330, 150),
        (470, 280), (560, 190), (500, 70), (700, 60), (770, 180), (700, 290), (820, 350), (930, 250), (970, 420),
        (840, 510), (650, 460), (610, 550), (790, 580), (780, 650)],
    # A reta da praia do Atalaia e o vaivém dos canais do mangue.
    "Salinópolis": [
        (480, 100), (900, 100), (960, 220), (820, 290), (700, 210), (590, 290), (680, 400), (850, 390), (920, 540),
        (780, 650), (620, 590), (570, 460), (440, 430), (370, 540), (420, 640), (240, 650), (170, 530), (270, 440),
        (240, 330), (100, 320), (60, 180), (150, 100)],
    # A ponta entre a baía e o rio Guamá, com as entradas dos canais.
    "Belém": [
        (130, 330), (130, 200), (230, 80), (400, 110), (420, 250), (560, 270), (600, 90), (780, 70), (900, 180),
        (850, 320), (690, 350), (720, 460), (900, 470), (920, 610), (720, 650), (600, 540), (590, 400), (430, 400),
        (400, 520), (480, 640), (270, 660), (130, 600)],
    # A língua de areia de Alter do Chão entrando pelo Tapajós.
    "Santarém": [
        (580, 650), (370, 640), (330, 530), (480, 440), (430, 330), (270, 400), (190, 530), (60, 500), (80, 340),
        (240, 260), (370, 200), (330, 90), (480, 50), (600, 160), (560, 280), (690, 330), (800, 220), (780, 80),
        (920, 80), (960, 300), (840, 410), (700, 430), (720, 530), (900, 540), (880, 650)],
    # O coração do Garantido partido pelas pontas da estrela do Caprichoso.
    "Parintins": [
        (115, 310), (110, 220), (210, 80), (390, 90), (470, 220), (560, 90), (740, 80), (870, 200), (830, 340),
        (670, 300), (620, 400), (780, 470), (700, 600), (550, 550), (470, 670), (330, 610), (400, 480), (330, 370),
        (230, 430), (240, 570), (130, 560)],
    # Os meandros do Solimões entre os lagos da várzea.
    "Manacapuru": [
        (480, 650), (230, 650), (100, 560), (170, 440), (330, 460), (410, 360), (290, 270), (130, 290), (70, 150),
        (220, 60), (390, 120), (500, 230), (620, 110), (800, 60), (940, 170), (850, 290), (690, 280), (610, 390),
        (740, 480), (920, 450), (940, 600), (800, 650)],
    # Uma escada de quedas d'água: cada degrau acaba num poço.
    "Presidente Figueiredo": [
        (82, 350), (75, 90), (260, 70), (290, 200), (430, 190), (450, 320), (600, 300), (620, 430), (770, 410),
        (780, 260), (640, 180), (700, 70), (930, 90), (950, 560), (830, 650), (700, 550), (560, 640), (420, 560),
        (340, 420), (240, 500), (260, 640), (90, 650)],
    # Os igarapés da cidade abertos como dedos até o encontro das águas.
    "Manaus": [
        (520, 80), (880, 80), (950, 200), (840, 300), (660, 240), (590, 350), (740, 430), (930, 390), (960, 560),
        (820, 650), (660, 590), (620, 480), (490, 440), (430, 540), (500, 650), (290, 660), (270, 490), (340, 350),
        (240, 270), (170, 420), (50, 400), (60, 180), (180, 80)],
    # O vaivém da colheitadeira nos talhões de soja.
    "Sinop": [
        (420, 640), (90, 640), (80, 450), (240, 440), (250, 330), (90, 320), (80, 80), (420, 70), (430, 200),
        (560, 210), (570, 70), (920, 80), (930, 330), (700, 330), (690, 450), (920, 460), (910, 640)],
    # As pontes de madeira da Transpantaneira, desviando de uma lagoa por vez.
    "Poconé": [
        (110, 310), (110, 110), (240, 60), (300, 190), (420, 110), (480, 240), (600, 150), (660, 280), (790, 190),
        (940, 260), (900, 430), (760, 370), (700, 500), (580, 410), (520, 540), (400, 450), (340, 580), (240, 520),
        (210, 650), (110, 610)],
    # Desce o paredão do Véu de Noiva e volta por cima, beirando os mirantes.
    "Chapada dos Guimarães": [
        (520, 80), (860, 90), (930, 250), (800, 330), (890, 450), (800, 640), (620, 650), (590, 500), (690, 400),
        (620, 250), (490, 250), (450, 400), (530, 560), (430, 660), (240, 640), (180, 490), (300, 400), (270, 280),
        (110, 300), (70, 150), (190, 80)],
    # A estrela do centro geodésico da América do Sul.
    "Cuiabá": [
        (430, 640), (240, 640), (200, 560), (310, 430), (90, 370), (110, 240), (330, 250), (410, 60), (550, 60),
        (620, 240), (880, 220), (910, 350), (690, 440), (810, 560), (760, 640)],
    # As três lagoas, uma em cada ponta.
    "Três Lagoas": [
        (110, 380), (100, 200), (220, 80), (380, 110), (400, 260), (520, 280), (560, 100), (720, 60), (870, 170),
        (820, 320), (680, 360), (700, 470), (880, 480), (940, 610), (800, 670), (600, 620), (540, 480), (400, 440),
        (330, 560), (250, 660), (120, 640)],
    # A curva do rio Paraguai e as ladeiras do porto.
    "Corumbá": [
        (520, 650), (180, 650), (80, 540), (150, 420), (310, 470), (430, 390), (370, 280), (190, 270), (80, 170),
        (190, 70), (430, 80), (560, 190), (540, 330), (650, 420), (780, 330), (700, 200), (770, 80), (930, 110),
        (950, 330), (850, 480), (930, 580), (850, 650)],
    # Um peixe dos rios de Bonito: cauda aberta à esquerda e boca à direita.
    "Bonito": [
        (600, 110), (690, 110), (850, 220), (950, 330), (800, 370), (930, 450), (820, 570), (620, 640), (430, 630),
        (390, 500), (300, 480), (230, 620), (80, 660), (110, 470), (190, 380), (90, 260), (80, 90), (220, 130),
        (290, 270), (350, 110)],
    # Avenidas arborizadas e a volta do parque das araras.
    "Campo Grande": [
        (880, 345), (880, 600), (710, 640), (670, 500), (530, 500), (510, 640), (330, 630), (340, 450), (180, 430),
        (170, 580), (60, 560), (80, 320), (230, 280), (210, 120), (350, 80), (400, 250), (520, 300), (600, 190),
        (560, 80), (880, 70)],
    # As crateras do Vale da Lua: entra em uma e sai na outra.
    "Alto Paraíso": [
        (460, 90), (700, 80), (840, 160), (760, 290), (890, 360), (940, 520), (800, 640), (660, 570), (710, 430),
        (580, 350), (460, 430), (540, 560), (470, 660), (300, 640), (230, 500), (330, 390), (240, 290), (90, 330),
        (50, 190), (160, 90)],
    # Um toboágua: serpentina comprida que termina na piscina.
    "Caldas Novas": [
        (120, 320), (120, 90), (880, 80), (940, 180), (850, 270), (330, 250), (280, 340), (370, 420), (850, 390),
        (940, 500), (850, 640), (570, 640), (530, 540), (400, 530), (350, 640), (120, 640)],
    # As ladeiras de pedra, as pontes do rio das Almas e a praça da matriz.
    "Pirenópolis": [
        (580, 640), (340, 650), (320, 520), (130, 520), (110, 380), (330, 370), (340, 240), (210, 170), (280, 60),
        (470, 70), (480, 220), (640, 230), (660, 80), (850, 90), (910, 230), (770, 320), (870, 440), (840, 640)],
    # A praça central com as avenidas em raio: uma roda dentada.
    "Goiânia": [
        (90, 305), (90, 210), (230, 200), (250, 70), (420, 80), (450, 200), (570, 190), (610, 60), (790, 90),
        (790, 240), (940, 280), (940, 440), (790, 450), (770, 610), (620, 650), (570, 520), (430, 520), (400, 650),
        (230, 650), (210, 560), (90, 550)],
    # Os braços da represa entre os paredões, um para cada cânion.
    "Capitólio": [
        (500, 650), (290, 650), (270, 540), (380, 450), (330, 340), (190, 420), (70, 380), (90, 260), (250, 240),
        (240, 120), (370, 70), (440, 180), (450, 320), (560, 330), (590, 180), (700, 70), (850, 110), (800, 240),
        (690, 330), (760, 430), (920, 390), (950, 530), (790, 560), (770, 650)],
    # Um cristal lapidado, com as facetas quebradas.
    "Diamantina": [
        (440, 90), (620, 90), (660, 200), (760, 190), (790, 110), (940, 270), (830, 370), (730, 330), (680, 420),
        (750, 510), (560, 680), (460, 600), (510, 480), (420, 410), (330, 500), (220, 420), (290, 320), (190, 290),
        (70, 270), (220, 90)],
    # Ladeira acima e ladeira abaixo, de uma igreja à outra.
    "Ouro Preto": [
        (110, 320), (110, 180), (230, 90), (310, 170), (300, 310), (390, 360), (460, 270), (430, 120), (560, 70),
        (650, 170), (610, 310), (700, 380), (800, 290), (780, 130), (910, 120), (940, 330), (850, 480), (930, 600),
        (780, 660), (690, 540), (540, 500), (470, 620), (330, 650), (280, 530), (200, 650), (110, 610)],
    # As abóbadas da igrejinha no alto e o contorno da lagoa embaixo.
    "Belo Horizonte": [
        (390, 650), (150, 650), (80, 530), (190, 430), (110, 300), (140, 170), (240, 90), (340, 110), (380, 240),
        (440, 110), (560, 70), (610, 230), (690, 120), (820, 90), (860, 240), (950, 330), (880, 450), (740, 420),
        (660, 520), (790, 600), (720, 650)],
    # O cabo em gancho, as enseadas e o boqueirão entre a ilha e o pontal.
    "Arraial do Cabo": [
        (480, 80), (800, 90), (940, 200), (880, 330), (730, 310), (650, 210), (540, 270), (570, 400), (720, 450),
        (860, 560), (760, 660), (560, 640), (450, 530), (420, 390), (320, 330), (240, 420), (290, 570), (200, 660),
        (80, 560), (110, 380), (180, 250), (90, 160), (180, 80)],
    # Ruas de pedra tortas, os canais que a maré enche e o cais.
    "Paraty": [
        (880, 350), (880, 610), (700, 630), (690, 480), (560, 470), (540, 620), (380, 640), (370, 480), (250, 460),
        (230, 620), (90, 600), (90, 420), (210, 330), (110, 220), (170, 80), (330, 110), (380, 260), (500, 290), (570, 190), (680, 180), (750, 80), (880, 80)],
    # A estrada da serra: sobe e desce em cotovelos compridos.
    "Petrópolis": [
        (90, 330), (90, 200), (180, 80), (300, 120), (320, 460), (410, 490), (490, 400), (470, 190), (560, 90), (650, 180), (650, 400), (730, 460), (800, 370), (770, 150), (900, 80), (960, 220), (930, 560), (800, 650),
        (560, 610), (400, 660), (230, 610), (90, 640)],
    # A orla em curva, o morro na ponta e a volta pela lagoa.
    "Rio de Janeiro": [
        (560, 650), (330, 650), (230, 560), (90, 590), (50, 450), (190, 390), (170, 240), (270, 90), (390, 80),
        (450, 260), (560, 310), (610, 170), (740, 100), (820, 230), (770, 360), (930, 390), (960, 540), (850, 650)],
    # Uma araucária: tronco no meio e galhos em taça para os lados.
    "Campos do Jordão": [
        (480, 80), (820, 80), (960, 180), (830, 280), (650, 230), (590, 310), (720, 370), (850, 430), (730, 520),
        (590, 450), (560, 650), (430, 650), (410, 450), (270, 520), (150, 430), (280, 370), (400, 310), (340, 230),
        (170, 280), (40, 180), (170, 80)],
    # A Maria Fumaça de perfil: cabine, domo, chaminé e limpa-trilhos.
    "Campinas": [
        (440, 650), (110, 650), (70, 530), (180, 460), (90, 370), (90, 110), (330, 100), (350, 270), (480, 280), (500, 140), (610, 130), (650, 270), (750, 270), (760, 110), (880, 100), (890, 340), (960, 460), (840, 520),
        (930, 650)],
    # Um navio no cais: proa à direita, contêineres e a torre de comando.
    "Santos": [
        (520, 640), (240, 640), (110, 520), (60, 350), (190, 360), (200, 170), (330, 160), (350, 340), (450, 340),
        (440, 210), (590, 200), (600, 350), (690, 330), (680, 110), (800, 110), (830, 320), (970, 330), (900, 500),
        (780, 640)],
    # Quadras, viadutos e avenidas: quase tudo em ângulo reto.
    "São Paulo": [
        (90, 300), (90, 200), (230, 200), (250, 90), (480, 80), (490, 210), (390, 300), (480, 390), (610, 300),
        (620, 90), (910, 80), (920, 240), (770, 270), (770, 390), (910, 420), (890, 640), (730, 640), (670, 500),
        (550, 500), (490, 640), (360, 630), (320, 470), (220, 450), (190, 640), (90, 640)],
}


def soften(corners):
    """Troca cada canto por dois pontos nas retas vizinhas e o próprio canto."""
    out = [corners[0]]
    n = len(corners)
    for i in range(1, n):
        x, y = corners[i]
        for side in (corners[i - 1], None, corners[(i + 1) % n]):
            if side is None:
                out.append((x, y))
                continue
            size = math.dist(side, (x, y))
            t = min(ROUND, size * 0.4) / size
            out.append((round(x + (side[0] - x) * t), round(y + (side[1] - y) * t)))
    return out


def turning(corners):
    """(soma com sinal, soma absoluta) das curvas, em graus."""
    n = len(corners)
    heads = [math.atan2(corners[(i + 1) % n][1] - y, corners[(i + 1) % n][0] - x) for i, (x, y) in enumerate(corners)]
    steps = [(heads[i] - heads[i - 1] + math.pi) % math.tau - math.pi for i in range(n)]
    return math.degrees(sum(steps)), math.degrees(sum(map(abs, steps)))


def crosses(corners):
    n = len(corners)

    def side(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])

    for i in range(n):
        a, b = corners[i], corners[(i + 1) % n]
        for j in range(i + 2, n - (i == 0)):
            c, d = corners[j], corners[(j + 1) % n]
            if side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0:
                return True
    return False


def check(name, corners):
    total, absolute = turning(corners)
    size = sum(math.dist(corners[i - 1], p) for i, p in enumerate(corners))
    grid = math.dist(corners[-1], corners[0]) - ROUND
    problems = []
    if abs(total - 360) > 1:
        problems.append(f"a volta soma {total:.0f} graus, não 360")
    if absolute < MIN_TURNING:
        problems.append(f"simples demais: {absolute:.0f} graus de curva")
    if crosses(corners):
        problems.append("o traçado se cruza")
    if grid < size * GRID:
        problems.append(f"grid curto: {grid / size:.1%} da volta")
    if problems:
        raise SystemExit(f"{name}: " + "; ".join(problems))
    print(f"{name}: {absolute:.0f} graus de curva")


def preview(path):
    from PIL import Image, ImageDraw

    cell, cols = 260, 4
    rows = math.ceil(len(LAYOUTS) / cols)
    img = Image.new("RGB", (cell * cols, cell * rows), (30, 40, 50))
    draw = ImageDraw.Draw(img)
    for i, (name, corners) in enumerate(LAYOUTS.items()):
        pts = soften(corners)
        for _ in range(3):
            pts = [
                (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
                for a, b in zip(pts, pts[1:] + pts[:1]) for t in (0.25, 0.75)
            ]
        ox, oy = i % cols * cell + 5, i // cols * cell + 30
        pts = [(ox + x * 0.25, oy + y * 0.3) for x, y in pts]
        draw.line(pts + pts[:1], fill=(255, 220, 60), width=4)
        x, y = pts[0]
        draw.ellipse((x - 5, y - 5, x + 5, y + 5), fill=(255, 40, 40))
        draw.text((ox + 4, oy - 24), name.encode("latin-1", "replace").decode("latin-1"), fill="white")
    img.save(path)


def main():
    for name, corners in LAYOUTS.items():
        check(name, corners)
    if "--preview" in sys.argv:
        preview(sys.argv[sys.argv.index("--preview") + 1])
    text = DATA.read_text()
    for name, corners in LAYOUTS.items():
        points = json.dumps([list(p) for p in soften(corners)])
        text, count = re.subn(
            r'("name": "%s",[^{}]*?"layout": )\[\[.*?\]\]' % re.escape(name), lambda m: m[1] + points, text, count=1)
        if count != 1:
            raise SystemExit(f"{name}: corrida sem campo layout em {DATA.name}")
    DATA.write_text(text)


if __name__ == "__main__":
    main()
