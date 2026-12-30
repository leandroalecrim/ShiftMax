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

## Ladeiras, túneis e pontes

Dois campos da corrida em `championship.json`, só para pistas com `layout` (`RoadWorks`):

```json
"steep": [3, 0.9],
"works": [["tunnel", "hill", 180], ["bridge", "cable", 200, "river_dark"]]
```

- **`steep`**: `[quantas, inclinação]`. Cada ladeira tem de 84 a 120 segmentos, sobe e desce (uma em cada três é um vale) e fica onde há menos curva. 0,9 = 90%, contra os ~50% do `hilliness` mais alto. A velocidade segue a regra dos morros.
- **`works`**: `[tipo, estilo, segmentos]` e, nas pontes, a cor da água. O lugar é o trecho livre mais reto, fora de ruas, pisos especiais, monumentos e grid; a obra encolhe até 60% para fugir de curva fechada. O relevo fica plano nela, e o que se aplainou é devolvido no resto da volta.
  - `tunnel` (`TunnelArt`): `hill` (morro com boca de concreto), `rock` (aberto na pedra) ou `city` (passagem sob uma avenida).
  - `bridge` (`BridgeArt`): `beam` (concreto), `cable` (estaiada) ou `steel` (treliça por cima da pista). Água: `river`, `river_muddy`, `river_dark` ou `sea`.
- Dentro delas não há obstáculo, cenário nem poste de energia, e o carro não sai da pista: encostar na parede ou na mureta raspa, com 25% de queda por segundo até 60% da máxima. Quem chega fora da pista bate de frente na boca do túnel ou na cabeceira da ponte.
- O túnel não tem chuva nem sol, acende os faróis e dá eco aos sons (`Audio.set_shelter`).

## Pisos e obstáculos do lugar

Cada corrida de `championship.json` pode ter dois campos com o que é típico da cidade. A mesma semente dá sempre os mesmos lugares.

```json
"surfaces": [["dirt"], ["wood", 7, 16]],
"hazards": [["caiman", 3], ["mud", 4]]
```

- **`surfaces`** (`RoadSurface`): `[piso]` cobre a volta inteira; `[piso, trechos, segmentos de cada um]` cobre só trechos, com asfalto na largada e no grid. O seguinte cobre o anterior (pontes numa estrada de terra). Pisos: `dirt`, `red_dirt`, `sand`, `cobble` e `wood`. Cada um tem aderência e velocidade máxima próprias, que valem também para os rivais.
- A passagem de um piso para outro é irregular (`SurfaceEdge`): só no desenho, a aderência muda no mesmo segmento. Pontes de madeira e túneis terminam retos.
- **`hazards`** (`RoadHazard`): `[tipo, quantos]`.
  - `pothole` (`Pothole`): formato e tamanho sorteados; tira de 8% a 20% da velocidade e dá um pouco de dano, conforme o tamanho.
  - Manchas: `mud` e `sand_drift` seguram o carro; `puddle` e `grain` tiram a aderência.
  - `speed_bump` (lombada, `SpeedBump`): pega a pista toda. São cinco tipos, em rodízio na pista: tachões, lombada baixa, lombada padrão, travessia elevada (só nas ruas) e quebra-molas alto sem pintura. Quanto mais alta e mais rápido o carro, maior o pulo; acima de 55% da máxima tira de 4% a 20% da velocidade e dá um pouco de dano.
  - `manhole` (bueiro com a tampa fora do lugar): tira 20% da velocidade de quem passa em cima. Tem um galho com pano vermelho de aviso.
  - `manhole_closed` (bueiro fechado): não tira velocidade nem dá dano; o carro só treme e a tampa bate. Os rivais não desviam.
  - `roadwork` (cavalete de obra): fecha uma faixa; a batida tira 40% da velocidade, sem capotar, e destrói o cavalete até o fim da corrida.
  - Largados na pista (`RoadDebris`): `tire_scrap` (recapagem de pneu), `fallen_branch` (galho), `traffic_cone`, `market_crate` (caixote de feira) e `old_sofa`. Cone, caixote e pneu voam na batida, galho e sofá se despedaçam, e nenhum volta até o fim da corrida; o sofá é o único que para o carro (tira 40% da velocidade). Cone, caixote e sofá procuram as ruas de cidade.
  - `landslide` (barreira caída): terra do barranco numa das beiras, escorregadia e lenta, com placa antes.
  - `washboard` (costela de vaca): ondas atravessadas que só saem em estrada de terra e fazem o carro tremer e perder aderência.
  - Bichos (`donkey`, `zebu`, `hereford`, `caiman`, `capybara`, `anteater`, `maned_wolf`, `coati`, `stray_dog`, `goat`, `armadillo`, `tapir`, `buffalo`, `rhea`, `seriema`, `sheep`, `horse`): têm o tamanho proporcional ao carro, atravessam devagar e correm para o acostamento quando um carro chega perto (0,6 s antes), voltando depois. Nenhum é atropelado: com um carro em cima, aceleram ou voltam; no último instante, saltam para longe e o carro perde 30% da velocidade no susto, sem dano. Os do cenário, na beira, também correm de quem sai da pista (`ShyAnimals`). Os oito últimos são desenhados por `tools/art/make_animals.py`, em atlas próprio.
  - Onde vivem: bode e tatu na caatinga; búfalo e anta no Norte; ema, seriema, anta e tatu no cerrado e no Pantanal; seriema, tatu e cavalo no Sudeste; ovelha e cavalo no Sul.
- O que é sólido e os bichos só aparecem onde dá para ver de longe e desviar, com uma placa amarela antes. Sempre sobra pelo menos uma faixa livre, e os rivais também desviam.
- Há pelo menos 44 segmentos entre um obstáculo e outro quando a pista tem espaço. Bueiro, lombada, obra e o que é largado na rua não saem em terra nem areia. Na terra, `pothole` vira panela ou vala de barro, e com chuva se enche de água barrenta.
- **Pombas** (`Pigeons`): não têm campo. Bandos de 5 a 10 nas ruas de cidade, que levantam voo quando um carro chega perto. Só mudam o visual e o som.
- **`dryness`** (`RoadCracks`): de 0 (úmido) a 1 (sertão), quanto o clima do lugar racha o asfalto; sem o campo, 0,25. As rachaduras são sorteadas pela semente, os remendos as cobrem e só mudam o visual.
- **Blocos**: `cobble` sai com hexágonos ou octógonos, sempre o mesmo em cada pista, e faz o carro tremer de leve. As peças que faltam (`BlockGaps`) são sorteadas pelo nome da pista e só mudam o visual.
- **Lama** (`RoadSurface.soak`): com chuva, `dirt` e `red_dirt` viram `wet_dirt` e `wet_red_dirt`, mais lentos e escorregadios, e ganham atoleiros (`bog`), com 40% de chance de prender o carro por até 1,7 s. Não se escrevem na corrida.
- **Alagamento** (`RoadFlood`): também não tem campo. Com a chuva acima de 62% da intensidade, o ponto mais baixo de cada trecho de rua enche das sarjetas para o meio. A cada volta a água fica mais larga, funda e comprida (de 35% na primeira ao máximo no fim da corrida); com a chuva mais fraca ela fica como está, e só esvazia quando para de chover. Durante o alagamento, bueiros e bocas de lobo das ruas transbordam (`DrainSpill`): os destampados jorram desde o começo, os outros só vazam com a água alta. A água em volta também segura o carro.
- **Montes de areia** (`SandDune`): o `dune` do cenário não para o carro; tira de 15% a 50% da velocidade, conforme quanto pegou, e fica desfeito até o fim da corrida.
- **Aquaplanagem**: acima de 60% da máxima, a `puddle` faz o carro escorregar de leve para o lado e tira parte do volante por cerca de 0,7 s. Os pneus de chuva cortam um quarto do efeito.
- **Pintura das faixas** (`RoadPaint`): também não tem campo. Cada linha é sorteada em trechos de 18 a 60 segmentos: boa, desbotada, falhada, torta ou repintada fora do lugar, com os pesos de `STATES`. Em cima dos remendos não há pintura. Só muda o visual.
- **Remendos** (`RoadPatches`): não têm campo. São sorteados pela semente em todo trecho de asfalto, muitos nas ruas de cidade (`street`), poucos fora delas, e mais nas corridas com mais `pothole`. Só mudam o visual.

## Ruas de cidade

`"streets": [3, 280]` na corrida cria 3 trechos de 280 segmentos com calçada e prédios colados dos dois lados (`CityStreets`). Neles o cenário solto do tema dá lugar aos prédios e ao que fica na calçada; as placas continuam e os balizadores saem. O tema pode trocar as listas `[[tipo, peso], ...]` com `street_buildings` e `street_props`. Lombada, bueiro, obra e vira-lata procuram esses trechos. Os desenhos estão em `tools/art/scenery_city.py`; os prédios mostram a fachada da rua à esquerda e são espelhados do outro lado, por isso não têm letreiros.

Cada 95 segmentos de rua, mais ou menos, ganham uma faixa de pedestres (`RoadCrossing`), longe dos obstáculos e com placa antes. De uma a três pessoas esperam na calçada e correm para o outro lado quando o primeiro carro está a 1,2 a 1,8 s. É difícil atropelá-las: com um carro em cima, aceleram ou voltam; se ele desviar para cima delas, saltam para longe e o carro perde 30% da velocidade, sem dano. Só o jogador que pega uma em cheio (`HIT_CORE`) e acima de 60% da máxima a atropela (veja 2.6 em `02-mecanicas.md`); os rivais, nunca. Uma em cada quatro travessias é de alguém distraído, que decide a fuga uma vez só. A ambulância (`Ambulance`) para no primeiro trecho de calçada livre depois da faixa. Com chuva, usam guarda-chuva (`Umbrella`), que abre e fecha conforme `SkyChange.rain`; se também venta (`WindGusts`), ele se inclina e, nas rajadas, vira do avesso ou sai voando.

Nesses trechos a zebra dá lugar a sarjeta, meio-fio e calçada com altura (`CityCurb`), irregulares e sem pintura. O piso muda de um lote para o outro, com os pesos de `PAVINGS`. O degrau vale também para os rivais:

- **Encostar** no meio-fio raspa o pneu: o degrau segura o carro e ele perde 22% da máxima por segundo, até 60%. Se chegar de lado com força, há uma batida leve (6% da velocidade e 1% de dano).
- **Subir** na calçada tira 20% da velocidade e dá 3% de dano. Em cima dela o carro cai até 42% da máxima e pode bater no que está lá. Descer não pune.
- **Bueiros da calçada** (`drains` no segmento), sorteados pela semente dos dois lados: boca de lobo simples ou dupla, com o vão no meio-fio e tampão retangular de concreto, e grelha de ferro na sarjeta com tampão de ferro. A água corre pela sarjeta até eles. Um quarto das bocas de lobo está sem tampão. Fora do alagamento, são só visuais.

### Elementos típicos do lugar

O que é próprio de uma cidade entra nas listas `scenery`, `street_props` ou `street_buildings` do tema. Três campos cobrem o que não cabe num sorteio (`LocalScenery`):

- `"passage": ["ribbons", 48]` na corrida: desenhos que atravessam a pista por 48 segmentos, no trecho mais reto (de rua, se houver ruas). Com `every` 40 em `LocalScenery.PASSAGES` e 40 segmentos aqui, é um só. O carro bate no que ladeia o vão (`gap` em `SceneryCatalog.TYPES`, em meias larguras).
- `"landmarks": [["discovery_mark", 0.9]]` na corrida: um monumento por volta, à direita, na fração da volta indicada, sem nada na frente dele. Toda cidade tem um marco ou uma passagem (um teste confere). Escolha a fração num trecho reto e fora das obras (`works`), que se afastam do marco. Os desenhos dos marcos ficam em `tools/art/landmarks_<região>.py`.
- `"surface_scenery": {"cobble": [["townhouse_ochre", 3], ...]}` no tema: nos trechos com aquele piso, o cenário solto dá lugar a esta lista, dos dois lados.

Os desenhos ficam em `tools/art/typical_<região>.py`, sem marcas nem letreiros, e saem num atlas por estado (`game/assets/sprites/typical/<uf>.png`). `SceneryCatalog.prepare` carrega só os atlas que a pista usa e solta os outros. Para um elemento novo: a função e o tamanho no arquivo da região, `python3 tools/art/make_scenery.py` e uma linha em `SceneryCatalog.TYPES`.

O atlas "flora" (`tools/art/typical_flora.py`) guarda as plantas de cada bioma, que se repetem entre cidades vizinhas: buriti e árvore do cerrado, umbuzeiro na caatinga, samaúma e embaúba na Amazônia, manacá, bananeira e jerivá na Mata Atlântica, figueira no Sul.

### Postes de energia

A linha de chegada vem do estado da corrida (`Track.state`), sem campo próprio: o pórtico é `game/assets/sprites/gates/<uf>.png` (`FinishGate`) e a faixa no chão, uma linha em `FinishLine.STATES`. Para mudar um pórtico: a função com a sigla em `tools/art/finish_gates.py` e `python3 tools/art/make_finish_gates.py <uf>`. O vão sobre a pista tem de ficar livre (um teste confere).

`"power_line"` na corrida diz se há rede aérea de dia (`PowerLine`): `"street"` põe postes de concreto nos trechos de rua e `"road"`, postes de madeira na beira da estrada, sempre à direita. Sem o campo não há rede, como nas vilas de areia, nos parques e nos centros históricos. A rede para nas passagens e nos pisos de pedra, areia e madeira. À noite valem os postes com luz, em qualquer corrida. À noite, uns quatro postes por volta têm a luz falhando (`PowerLine.FAULTS`).
