# 07 - Formato de pista

As pistas ficam em `game/data/tracks/*.json` e são carregadas por `Track.load_json()` (`game/scripts/road/track.gd`).

## Conceitos
- A pista é uma sequência de **segmentos** de comprimento fixo (`Track.SEGMENT_LENGTH` = 200 unidades).
- A **meia largura** da pista é `Track.ROAD_WIDTH` = 2000 unidades. Posições laterais usam essa unidade: `0` é o centro, `±1` são as bordas, `±2` já é grama.
- O circuito **fecha sozinho**: se a altura final não for 0, o carregador adiciona uma rampa para encontrar o início.

## Estrutura

```json
{
	"name": "Circuito de Teste",
	"laps": 3,
	"lanes": 3,
	"sections": [
		{"enter": 25, "hold": 50, "leave": 25, "curve": 3, "hill": 0}
	],
	"scenery": [
		{"segment": 45, "type": "sign_right", "offset": -1.6},
		{"from": 0, "to": 900, "every": 10, "type": "post", "offset": 1.25}
	]
}
```

### `sections` (trechos)
| Campo | Tipo | Significado |
|---|---|---|
| `enter` | int | Segmentos de entrada (curva cresce de 0 até `curve`) |
| `hold` | int | Segmentos com a curva constante |
| `leave` | int | Segmentos de saída (curva volta a 0) |
| `curve` | float | Curvatura. Negativo = esquerda. Referência: 2 suave, 4 média, 6 fechada |
| `hill` | float | Variação de altura ao fim do trecho, em segmentos. Positivo = subida. Referência: 10 baixo, 20 médio, 40 alto |

A altura muda suavemente (*ease in-out*) ao longo de todo o trecho.

### `scenery` (cenário)
Cada item é **um objeto** (`segment`) ou uma **repetição** (`from`, `to`, `every`).

| Campo | Significado |
|---|---|
| `type` | Tipo do catálogo (`SceneryCatalog.TYPES`): `tree`, `pine`, `bush`, `post`, `sign_left`, `sign_right`, `rock`, `building` |
| `offset` | Posição lateral do centro do objeto (meias larguras). Use `|offset| ≥ 1.2` para ficar fora do asfalto |

Placas de curva: coloque `sign_right` do lado **esquerdo** (offset negativo) antes de uma curva à direita, e `sign_left` do lado direito antes de uma curva à esquerda.

## Dicas
- Uma volta de ~1000 segmentos dura cerca de 30–40 s em velocidade máxima.
- Teste a pista com `game/scenes/test_drive.tscn` (setas para acelerar e mover a câmera).

## Morros

- A **inclinação** é a variação de altura dividida pelo comprimento: 0,1 sobe 10%. `Track.slope_at()` devolve a média em volta de um ponto.
- **Câmera:** `RoadRenderer` inclina junto com a estrada, então o fundo desce na subida e sobe na descida, até 70% da altura do horizonte.
- **Velocidade:** `CarPhysics.hill_factor()` tira até 25% da máxima na subida e dá até 6% na descida. O efeito é total em inclinação de 0,6 e vale também para os rivais.
- **Pistas do campeonato:** `hilliness` (em `championship.json`) controla o relevo. Nas pistas com traçado desenhado (`layout`), 0,3 dá ladeiras de até ~25% e 0,8 de até ~50%, com os últimos 130 segmentos planos para o grid.
- **Traçados desenhados:** os cantos ficam em `tools/tracks/make_layouts.py`, que arredonda, confere (volta de 360°, sem cruzar, reta para o grid, nada de anel) e grava o campo `layout`. Use `--preview arquivo.png` para ver todos.
