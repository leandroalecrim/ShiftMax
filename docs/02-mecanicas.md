# 02 - Mecânicas básicas

Cada mecânica traz: **o que observamos na referência** (só como inspiração de design) e **como será no nosso jogo**. Valores numéricos são iniciais e serão ajustados em playtests.

## 2.1 Câmera e estrada
- **Referência:** estrada pseudo-3D vista de trás do carro, horizonte que sobe e desce nos morros, curvas e morros simulados deslocando faixas; objetos de cenário à beira da estrada (placas, árvores, prédios) escalados com a distância.
- **Nosso jogo:**
  - Pista = lista de **segmentos** (comprimento fixo) com `curva`, `inclinação`, `largura` e listas de objetos à esquerda/direita.
  - Renderização em faixas horizontais com projeção perspectiva; distância de desenho ~200 segmentos.
  - Objetos de cenário em sprites com escala por distância; colisão lateral com alguns deles.
  - Força centrífuga empurra o carro para fora nas curvas proporcionalmente à velocidade.
  - Nos morros a câmera acompanha a estrada, a subida segura o carro (até 25%) e a descida ajuda (até 6%). Vale para os rivais.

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
  - Garrafas na pista dão +1 carga (veja 2.3.1), até 8.
  - Impulso visível: o carro salta à frente, a câmera abre o ângulo, riscos de velocidade saem do horizonte e o fogo dos escapamentos deixa rastro no asfalto (`BoostFx`).

### 2.3.1 Bônus na pista
- **Referência:** três bônus que só o jogador pega: carga de nitro (até 8 no total), dinheiro (1/10 do prêmio do 1º lugar) e velocidade (o mesmo efeito do nitro por ~3,3 s, sem gastar carga). Nitro e dinheiro somem depois de pegos; o de velocidade vale em toda volta. Menos da metade das pistas tem algum.
- **Nosso jogo** (`RoadBonus`), raros: cada pista tem 30% de chance de ter cada um, sempre igual na mesma pista:
  - **Garrafa de nitro** (no máximo 1 por pista): +1 carga, uma vez por corrida.
  - **Moedas** (uma fila de 3 ou 4, só no campeonato): $500 cada, somadas ao saldo no fim da corrida.
  - Os rivais não pegam bônus. Em dois jogadores, garrafa pega por um some para o outro.
  - Sem bônus de velocidade na pista: no lugar dele há o vácuo (2.3.2).

### 2.3.2 Vácuo
- Seguir um rival de perto (até 24 segmentos) e na mesma linha enche o vácuo em 2 s; riscos de vento azuis e o som mostram quando está cheio, sem aviso em texto (`Slipstream`, `SlipstreamFx`).
- Atrás do rival o carro já ganha até 2% de velocidade máxima. Com o vácuo cheio, sair de trás dá +7% por 2,5 s, sem gastar nitro.
- Bater perde o vácuo; sair antes da hora o esvazia. Não funciona devagar (abaixo de 55% da máxima) nem fora da pista.
- Na ventania o vácuo não se forma: o que estava enchendo se perde. Dentro dos túneis, sem vento, ele funciona.
- Só os jogadores usam. Em dois jogadores, um pode pegar o vácuo do outro.

## 2.4 Corrida
- **20 carros** na pista (jogadores + IA).
- Corridas de **2 a 6 voltas**, com quantidades diferentes dentro de cada estado: as pistas mais demoradas têm menos voltas e as rápidas têm mais (cerca de 1min15 a 4 min por corrida).
- HUD: posição, volta, tempo, velocímetro, marcha, cargas de nitro, mini-mapa do traçado, nível de combustível/dano.
- Avisos rápidos no centro da tela: volta completa (com o tempo) e posição ganha ou perdida.
- A partir da segunda corrida de cada estado, o grid é a chegada anterior invertida: o vencedor larga em 20º (`StartGrid`).
- Os rivais falam em balões quando passam o jogador ou são passados, conforme o estilo (`RivalTalk`, `data/rival_lines.json`).
- Em 2P: tela dividida horizontal; cada jogador tem HUD próprio.

## 2.5 Campeonato
- **Referência:** volta ao mundo por países e continentes, 4 corridas em cada, pontuação por posição, precisa terminar bem colocado para seguir. A referência usa senhas; nós usamos checkpoints.
- **Nosso jogo** (dados em `game/data/championship.json`):
  - **16 estados × 4 cidades = 64 corridas**. A campanha alterna as regiões do país (campo `route`): Bahia, Paraná, Pará, Minas Gerais, Mato Grosso do Sul, Ceará, Santa Catarina, Tocantins, São Paulo, Mato Grosso, Pernambuco, Amazonas, Goiás, Rio Grande do Sul, Maranhão e Rio de Janeiro. A corrida rápida lista os estados do Nordeste ao Sul.
  - Cada corrida leva o nome de uma cidade real, mas o traçado é **nosso**: gerado por semente (`TrackGenerator`) com sinuosidade, relevo, tamanho e voltas próprios. Uma pista desenhada à mão pode substituir a gerada com o campo `file`.
  - Cada região tem um tema visual (paleta e cenário).
  - Pontos por posição: 1º 25, 2º 20, 3º 16, 4º 13, 5º 11, 6º 10, 7º 9, 8º 8, 9º 7, 10º 6, 11º 5, 12º 4, 13º 3, 14º 2, 15º 1.
  - Para avançar é preciso terminar a região entre os **10 primeiros em pontos**. Os pontos zeram a cada região.
  - Os rivais ganham +0,13% de potência por corrida (`rival_power_per_race`) e, além disso, compram peças (veja 2.9).
- **Checkpoints (no lugar de senhas):**
  - O jogo salva sozinho em `user://save_N.json` (3 slots) no início de cada região e depois de cada corrida.
  - O início da região é o checkpoint. Se o jogador não se classificar, volta a ele: mesmo dinheiro, upgrades e dano de quando a região começou.
  - Repetir (opção REPETIR dos boxes): os estados já vencidos podem ser corridos de novo, com a mesma dificuldade e os mesmos prêmios. A campanha fica guardada onde parou; dinheiro, carros e upgrades são os mesmos nas duas, e não se classificar na repetição não tira nada. Ao voltar, o checkpoint da campanha passa a ter o dinheiro e as compras de agora. Com o último estado vencido, o save continua direto nessa tela. Código em `Replay` e `ReplayView`.
- **Desafio do rival** (dados em `game/data/challenges.json`, código em `Challenge` e `ChallengeView`):
  - Ao se classificar num estado, da campanha ou repetido, há 60% de chance (`chance`) de um piloto que ficou atrás do jogador na classificação desafiá-lo. Só desafiam os que vêm de fora da campanha (`rivals.json`), e a corrida é no estado deles: 10 estados e o Distrito Federal, uma pista em cada. Nenhuma se repete até o jogador correr em todas.
  - É um duelo: só os dois na pista, com o rival na pole. Vale metade do prêmio do 1º lugar (`prize_share`): $6.000 para quem vence, e o jogador perde o mesmo valor se for vencido (o saldo não fica negativo). Não vale pontos.
  - Aceitar é opcional, e recusar não custa nada. Dá para passar na oficina antes de responder. Sair no meio da corrida conta como derrota.
  - O desafiante usa peças no valor das que o carro do jogador tinha no convite, ou as que já comprou, se forem mais.
  - O resultado entra no checkpoint: não se classificar no estado seguinte não desfaz o que se ganhou ou perdeu.

## 2.6 Economia e prêmios
- Prêmio pelas posições 1º a 15º: $12.000, 9.000, 7.000, 5.500, 4.500, 3.800, 3.200, 2.700, 2.300, 2.000 (até o 10º, zona de classificação) e $1.000, 800, 600, 400, 200 do 11º ao 15º.
- Começa com $5.000.
- Reparo entre corridas: dano total custa $8.000 (proporcional). Sem dinheiro suficiente, conserta só o que der. Cada carro guarda o próprio dano: o recém-comprado vem inteiro, e o antigo fica na garagem como estava.
- Moedas na pista: $500 cada (veja 2.3.1).
- Atropelar um pedestre: multa de $2.000, descontada no resultado (o saldo não fica negativo). O carro cai para 45% da velocidade, sem dano, e na volta seguinte a ambulância socorre a pessoa ao lado da faixa. Na corrida rápida não há multa. Bichos continuam sempre escapando.

## 2.7 Upgrades (oficina)
Entre corridas, na oficina. Tudo fica numa lista só (reparo, peças, pintura e voltar): cima/baixo escolhe e confirmar conserta ou compra o próximo nível, sempre um de cada vez.

As peças são de cada carro: o recém-comprado sai de fábrica sem nenhuma e o antigo guarda as dele. A concessionária mostra quantas cada um tem.

Valores em `game/data/upgrades.json` (nível 0 = de fábrica):

| Categoria | Efeito | Níveis e preços |
|---|---|---|
| Motor | Potência (vel. máxima e aceleração) ×1,08 / ×1,16 / ×1,24 | $20k, $40k, $70k |
| Câmbio | Aceleração ×1,1 / ×1,2 / ×1,3 | $15k, $30k, $50k |
| Pneus de seco | Aderência no seco ×1,1 / ×1,2 | $12k, $25k |
| Pneus de chuva | Aderência em chuva/neve ×1,15 / ×1,3 | $10k, $20k |
| Nitro | Cargas por corrida 4 / 5 / 6 | $10k, $20k, $35k |
| Carroceria | Reduz o dano em 30% / 55% | $15k, $35k |

### 2.7.1 Pintura
A linha PINTURA da oficina abre a cartela de cores e troca a cor do carro em uso: 15 cores a $2.000 cada, e voltar à cor de fábrica é de graça. É só aparência, não muda o desempenho. Cada carro guarda a sua pintura; voltar ao checkpoint desfaz a pintura e devolve o dinheiro, como nos upgrades. Valores em `game/data/paints.json`.

- Antes de cada corrida o jogo mostra a **previsão do tempo** e já monta o pneu certo; o jogador pode trocar.

## 2.8 Clima e horário
Dados em `game/data/weather.json`; o clima de cada corrida sai dos pesos do tema da região (pela semente) ou do campo `weather` da corrida.

| Clima | Aderência com pneu de seco / de chuva | Visual |
|---|---|---|
| Sol | 100% / 88% | Névoa leve no horizonte |
| Sol forte | 93% / 70% | Sol grande no céu, brilho quando a pista aponta para ele, cores quentes, miragens e ar tremendo ao longe |
| Nublado | 100% / 88% | Céu cinza, cores um pouco apagadas |
| Ventania | 100% / 88% | Céu empoeirado, folhas e poeira na tela; rajadas de lado, de frente ou pelas costas; não há vácuo |
| Combinados | A do clima principal | Chuva, tempestade, neve ou sol forte com vento, e chuva com neblina |
| Chuva | 62% / 95% | De garoa a chuva forte, céu escuro, neblina média; trovoada em metade das corridas |
| Tempestade | 55% / 90% | De chuva forte a aguaceiro, raios e trovões, faróis acesos |
| Neve | 55% / 82% | Flocos, campo branco, neblina clara |
| Neblina | 95% / 88% | Visibilidade bem curta |
| Noite | 100% / 88% | Céu estrelado, escuridão pela distância, faróis |

- No campeonato, a tela da região mostra a **previsão** e o jogo monta sozinho o **pneu** certo para o clima: chuva em chuva, tempestade e neve; seco nos demais. Na OFICINA, na gaveta PNEUS, o jogador pode trocar, de graça; a troca vale só para aquela corrida e a seguinte volta ao automático. Os níveis de upgrade de cada pneu multiplicam a aderência.
- A chuva muda de intensidade durante a corrida (campo `storm` do clima: faixa de 0 a 1 e chance de raios). Muda o que se vê e se ouve, não a aderência.
- O sol forte (campo `heat` do clima) some se a corrida anoitece, mas o asfalto continua quente: a aderência não muda. Fora da pista o carro levanta mais poeira.
- A escuridão da noite varia de corrida para corrida (campo `darkness` da noite em `game/data/time_of_day.json`): noite clara, noite e noite escura. Quanto mais escura, mais postes de energia iluminam a pista (`PowerLine`); a partir da noite escura, dos dois lados. Se o período muda durante a corrida, os postes acendem ao anoitecer e apagam ao amanhecer.
- **Climas combinados** (campo `mix`: os climas que se somam, o principal primeiro): juntam as partículas, o vento e o sol, com a aderência do principal e a neblina mais densa. O que estiver escrito na própria entrada vale no lugar da soma. Sete corridas do campeonato largam com um deles: Recife e Santos (chuva e vento), São Luís e Joinville (tempestade e vento), Canoa Quebrada e Jericoacoara (sol forte e vento) e Morretes (chuva e neblina). No clima aleatório da corrida rápida, `mix_chance` diz a chance de o sorteado virar um combinado.
- A ventania (campo `wind` do clima) sopra para um ponto fixo do mapa, sorteado a cada corrida. Como a pista vira, ela pega o carro de lado, de frente, por trás ou na diagonal conforme o trecho, e as folhas e a poeira mostram de onde vem. De lado, uma rajada forte leva o carro, em alta, até 0,28 meia largura de pista por segundo, e o volante corrige com folga. De frente, tira até 8% da velocidade máxima; pelas costas, dá até 5%. Vale para todos, menos dentro dos túneis.
- Pouca aderência aumenta a força que empurra o carro para fora nas curvas e alonga a frenagem.
- Os rivais sempre usam o pneu certo. Na corrida rápida, F4 troca o clima, F5 o horário e F6 força uma mudança de céu (atalhos de teste).

- Nuvens (`SkyClouds`, campo `clouds` de `weather.json`): cobrem parte do céu quando está nublado, chovendo, em tempestade ou nevando, e se formam ou se desfazem na mudança de tempo.

### Mudança durante a corrida
Regras em `change`, em `game/data/weather.json`; código em `SkyChange`.

- Em 60% das corridas o céu muda **uma vez**, num ponto sorteado a cada largada, ao longo de 0,6 a 0,9 volta. O jogador mais adiantado comanda a mudança, que é igual para todos.
- O que pode acontecer depende da largada: com sol, nublar, chover, ventar ou chover com vento; nublado, isso ou abrir; com chuva, abrir ou começar a ventar; com ventania, abrir ou começar a chover, com o vento soprando; nos climas com vento, ele também pode parar sozinho; na tempestade, ela passar. O horário avança um período: de manhã o sol sobe, de dia entardece, à tarde anoitece e à noite amanhece.
- O peso da chuva acompanha a parte de `rain` e `storm` nos climas do tema: onde nunca chove, não começa a chover. Na OFICINA, a mecânica diz a chance na gaveta PNEUS.
- Ninguém troca de pneu no meio da prova. Por isso, quando a chuva começa na corrida, só vale 70% da perda de aderência: o pneu de seco fica com 73% (e não 62%).
- Quando a chuva para, o contrário: o pneu de chuva mantém a aderência que tinha no molhado (95%, e não os 88% do seco), a lama e os atoleiros voltam a ser terra fora da vista dos jogadores e a névoa se desfaz antes de o céu clarear de todo.
- A terra vira lama fora da vista dos jogadores, e a chuva forte também alaga as ruas: a água sobe mais a cada volta e baixa se a chuva parar.

## 2.9 IA dos rivais
- Cada rival tem perfil (velocidade, agressividade, consistência).
- O grid de cada estado tem seis pilotos da casa (`data/state_rivals.json`) e 13 do campeonato inteiro (`data/rivals.json`). A potência vem do lugar no grid, não do piloto: a dificuldade é a mesma em todo estado.
- Estilos dos pilotos da casa: ataque (nitro e porta fechada), técnica (curvas), constância (linha limpa), reta (mais velocidade, pior nas curvas) e bloqueio (fecha a porta). Cada um ganha 3% de potência na sua condição forte.
- **Evolução na campanha** (`RivalGarage`): os dez primeiros de cada estado seguem para o seguinte com as peças que têm; quem não se classifica perde as dele. Todos gastam em upgrades o prêmio de cada corrida, mais uma verba por estado (`rival_money_per_state`), na ordem de preferência do estilo.
- *Rubber band* leve e configurável por dificuldade.
- Rivais desviam do jogador e de outros carros, mas podem bater.

## 2.10 Modos
- **Campeonato** (1P/2P cooperativo-competitivo: os dois correm o mesmo campeonato).
- **Corrida rápida** (escolher estado/cidade/clima).
- **Treino** (sem rivais, mostra tempo de volta).

## 2.11 Questões em aberto
- Combustível como mecânica (pit stop) ou não? Proposta: não na v1.0.
- Dano visual no carro ou só indicador? Proposta: indicador + fumaça.
- Câmbio manual com 4, 5 ou 6 marchas? Proposta: 5.
