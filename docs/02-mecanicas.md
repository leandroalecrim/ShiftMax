# 02 - Mecânicas básicas

Cada mecânica traz: **o que observamos na referência** (só como inspiração de design) e **como será no nosso jogo**. Valores numéricos são iniciais e serão ajustados em playtests.

## 2.1 Câmera e estrada
- **Referência:** estrada pseudo-3D vista de trás do carro, horizonte fixo, curvas e morros simulados deslocando faixas; objetos de cenário à beira da estrada (placas, árvores, prédios) escalados com a distância.
- **Nosso jogo:**
  - Pista = lista de **segmentos** (comprimento fixo) com `curva`, `inclinação`, `largura` e listas de objetos à esquerda/direita.
  - Renderização em faixas horizontais com projeção perspectiva; distância de desenho ~200 segmentos.
  - Objetos de cenário em sprites com escala por distância; colisão lateral com alguns deles.
  - Força centrífuga empurra o carro para fora nas curvas proporcionalmente à velocidade.

## 2.2 Controle do carro
- Acelerar, frear, esquerda/direita, **nitro**, trocar marcha (modo manual).
- **Câmbio automático ou manual**, escolhido antes da corrida. Manual tem vantagem de aceleração se bem usado.
- Sair da pista (grama/terra) reduz a velocidade máxima e a aderência.
- Colisão com rivais e objetos: perda de velocidade + **dano**.

## 2.3 Nitro
- **Referência:** quantidade limitada de cargas por corrida, impulso forte e curto; mais cargas compráveis/coletáveis.
- **Nosso jogo:**
  - Começa com **3 cargas** (upgrade até 6).
  - Cada carga: +30% de velocidade máxima e aceleração por 3 s.
  - Usar nitro em curva fechada aumenta muito a derrapagem (risco/recompensa).
  - Itens na pista podem dar +1 carga.

## 2.4 Corrida
- **20 carros** na pista (jogadores + IA).
- Corridas de **3 a 5 voltas** conforme o tamanho da pista.
- HUD: posição, volta, tempo, velocímetro, marcha, cargas de nitro, mini-mapa do traçado, nível de combustível/dano.
- Em 2P: tela dividida horizontal; cada jogador tem HUD próprio.

## 2.5 Campeonato
- **Referência:** volta ao mundo por países, várias corridas por país, pontuação por posição, precisa terminar bem colocado para seguir.
- **Nosso jogo:**
  - 8 países, 4 pistas cada.
  - Pontos por posição: 1º 20, 2º 15, 3º 12, 4º 10, 5º 8, 6º 6, 7º 4, 8º 3, 9º 2, 10º 1.
  - Para avançar de país é preciso estar entre os **5 primeiros no total de pontos** do país (ajustável por dificuldade).
  - Classificação geral acumulada ao longo do campeonato.
  - Progresso salvo automaticamente por slot.

## 2.6 Economia e prêmios
- Prêmio em dinheiro pelas posições 1º a 10º (ex.: 1º $10.000 caindo progressivamente).
- Bônus coletáveis na pista (sacos de dinheiro / itens).
- Custo de reparo do dano entre corridas.

## 2.7 Upgrades (oficina)
Entre corridas, na oficina:

| Categoria | Efeito | Níveis |
|---|---|---|
| Motor | Velocidade máxima | 4 |
| Câmbio | Aceleração / troca de marcha | 4 |
| Pneus de pista seca | Aderência no seco | 3 |
| Pneus de chuva | Aderência em chuva/neve | 3 |
| Nitro | Cargas por corrida (3→6) | 3 |
| Carroceria | Reduz dano por colisão | 3 |

- Antes de cada corrida o jogo mostra a **previsão do tempo**, para escolher o pneu.

## 2.8 Clima e horário
- Sol, chuva, neblina, noite e neve; cada um altera aderência e/ou visibilidade.
- Chuva/neve: aderência menor sem pneu adequado.
- Neblina e noite: distância de desenho visível reduzida.

## 2.9 IA dos rivais
- Cada rival tem perfil (velocidade, agressividade, consistência).
- *Rubber band* leve e configurável por dificuldade.
- Rivais desviam do jogador e de outros carros, mas podem bater.

## 2.10 Modos
- **Campeonato** (1P/2P cooperativo-competitivo: os dois correm o mesmo campeonato).
- **Corrida rápida** (escolher país/pista/clima).
- **Treino** (sem rivais, mostra tempo de volta).

## 2.11 Questões em aberto
- Combustível como mecânica (pit stop) ou não? Proposta: não na v1.0.
- Dano visual no carro ou só indicador? Proposta: indicador + fumaça.
- Câmbio manual com 4, 5 ou 6 marchas? Proposta: 5.
