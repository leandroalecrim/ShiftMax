# Changelog

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e versionamento [SemVer](https://semver.org/lang/pt-BR/).

## [Não lançado]

### Adicionado
- Montes de areia que se desfazem: quem sai da pista e bate num monte não para, mas perde até metade da velocidade; a areia voa, o monte desaba na frente do carro, com som próprio, e fica baixo até o fim da corrida. Sem dano. Código em `SandDune`.
- Lama nas pistas de terra com chuva: o piso fica mais escuro e escorregadio, com máxima menor, e aparecem atoleiros onde o carro pode ficar preso por até 1,7 s. Balançar o volante solta mais rápido.
- Princípio de alagamento nas ruas de cidade com chuva muito forte: a água sobe das sarjetas nos pontos mais baixos, segura o carro e tira aderência, e baixa quando a chuva alivia. O meio da pista é o caminho mais raso, e os rivais vão para ele. Código em `RoadFlood`.
- Faixas de pedestres nas ruas das cidades, com placa de aviso e gente que atravessa correndo na frente dos carros. Ninguém é atropelado: as pessoas aceleram, voltam ou saltam para longe, e quem quase encosta nelas freia no susto e perde velocidade. Código em `RoadCrossing`; desenhos em `tools/art/scenery_people.py`.
- Aquaplanagem leve ao passar rápido numa poça: o carro flutua por um instante, escorrega para o lado e o volante responde menos, com lençóis de água e som próprio.
- Rachaduras no asfalto (riscos, trincas atravessadas e "couro de jacaré"), mais frequentes onde o clima é seco, pelo campo `dryness` da corrida. São só visuais. Código em `RoadCracks`.
- O bueiro aberto trepida mais: pulo maior, tremor do carro e da tela por meio segundo e vibração mais longa no controle.
- Faixas mal pintadas em alguns trechos do asfalto: desbotadas, falhadas, tortas ou repintadas ao lado da linha antiga. Cada linha muda de estado por conta própria ao longo da pista, e quase metade continua bem pintada. Onde o asfalto foi remendado não há pintura. É só visual. Código em `RoadPaint`.
- Calçadas com altura, meio-fio e sarjeta nas ruas de cidade, no lugar da zebra e dos balizadores. São irregulares e sem pintura: cada lote tem o seu piso (placas de concreto, cimentado, ladrilho, mosaico de pedra ou terra), com desníveis, rachaduras, pedaços faltando, pedras do meio-fio lascadas e mato nas emendas. Encostar no meio-fio raspa o pneu, com fumaça e faíscas, e tira velocidade; subir na calçada dá um tranco, um pouco de dano e segura o carro em 42% da máxima. Cada contato tem o seu som: batida, raspão, rodar nas placas e descer. A calçada tem bocas de lobo com tampão retangular de concreto, grelhas de ferro e água correndo na sarjeta. Código em `CityCurb`; sons em `tools/audio/make_car_audio.py`; veja `docs/07-formato-de-pista.md`.
- Remendos no asfalto, como nas ruas e estradas brasileiras: retângulos mais escuros ou mais claros que o original, com emenda de piche em volta (tapa-buraco, faixa refeita, recapeamento e valas de água ou luz). Aparecem em todas as corridas com asfalto, em mais quantidade nas ruas de cidade e onde há mais buracos. São só visuais. Código em `RoadPatches`; textura em `tools/art/make_ground.py`.
- Capotagem e rodopio mais fluidos, na definição normal e na alta: a cambalhota passa de 16 para 32 quadros e a volta no chão, de 24 para 48, com a mesma duração. Os quadros são recortados e ficam em grade, então nenhuma folha de batida passa de 4096 pixels. Arte em `tools/art/make_car_spin.py`.
- Pintura do carro na oficina: página PINTURA com a cor de fábrica (de graça) e 15 cores a $2.000 cada. O carro já aparece com a cor sob o cursor antes de pagar. Cada carro guarda a sua pintura, que vale na corrida, na concessionária, no pódio e nas cenas de campeão e de fim de campanha, e fica no save. Os rivais trocam de cor quando a deles se confunde com a pintura escolhida. Cores e preço em `data/paints.json`.
- Ruas de cidade grande nas 16 capitais, em Santos e em Balneário Camboriú: trechos com calçada e prédios colados dos dois lados (prédio de apartamentos, torre de vidro, sobrado com loja e prédio com mural), ponto de ônibus, orelhão, banca de jornal, caçamba de entulho, carrinho de comida, muro grafitado e semáforo. Na pista, lombadas (quem passa acima de 55% da máxima pula, perde velocidade e leva um pouco de dano), bueiros com a tampa fora do lugar e um galho com pano vermelho avisando, bueiros fechados que só fazem o carro tremer, cada um com o próprio som, obras fechando uma faixa e o vira-lata caramelo, que anda com as pernas e foge dos carros. Caruaru, Petrolina, Imperatriz, Joinville, Londrina e Campinas também ganham lombadas. Campo `streets` em `championship.json`; veja `docs/07-formato-de-pista.md`.
- Animações mais fluidas: os 8 bichos da pista mexem as pernas ao andar e ao fugir, em 8 quadros de passo (o jacaré se ergue e ondula o rabo), em vez de deslizar parados. Param quando chegam à beira. Na entrega do carro novo, o carro gira em 120 ângulos em vez de 60. Arte em `tools/art/make_scenery.py` e `tools/art/make_showroom.py`.
- Corrida em definição alta, ainda em pixel art: a pista, os carros, os objetos e o céu são desenhados com o dobro de linhas e colunas (o triplo em telas 720p) e o painel continua em pixels grandes. Os carros, o rodopio e a capotagem ganham arte em dobro, os fundos das cidades têm diagonais mais finas e o chão ganha textura: asfalto com marcas de pneu, remendos e rachaduras, grama, areia, terra, pedra e tábuas. Vale para todas as corridas, com 1 ou 2 jogadores. Em Opções > Definição dá para voltar à "CLÁSSICA", igual à de antes e mais leve em celulares fracos. A neblina e a noite sobre os carros não precisam mais de uma cópia das folhas: a definição clássica usa cerca de um terço a menos de memória de vídeo. Código em `PixelDetail` e `GroundTexture`; arte em `tools/art/make_ground.py`, `make_cars.py` e `make_car_spin.py`.
- Pneu automático no campeonato: cada corrida já começa com o pneu certo para o clima previsto. O jogador ainda pode trocar em PNEUS, nos boxes, e a troca vale só para aquela corrida.
- Pisos e obstáculos típicos de cada estado, nas 64 corridas. Pisos: terra (Pantanal, Jalapão, chapadas), terra vermelha (Pará, norte de Mato Grosso, Londrina), areia (Jericoacoara, Mateiros), calçamento de pedra (Olinda, Ouro Preto, Diamantina, Paraty, Morretes) e pontes de madeira (Poconé e Corumbá), cada um com aderência, velocidade máxima, poeira e som próprios. Obstáculos: buracos, lama, água empoçada, areia das dunas, grãos derramados, pedras caídas e bichos atravessando (jegue, boi, jacaré, capivara, tamanduá, lobo-guará e quati), com placas de aviso. Os bichos têm tamanho proporcional ao carro e correm para o acostamento quando um carro se aproxima; numa batida, o carro perde velocidade e o bicho sai ileso. Os rivais desviam e sempre sobra uma faixa livre. Campos `surfaces` e `hazards` em `championship.json`; veja `docs/07-formato-de-pista.md`.
- Clima "Sol forte", nas cidades quentes do Nordeste (Petrolina, Juazeiro do Norte, Canoa Quebrada, Jericoacoara, Barreirinhas e Carolina), do Norte (Natividade, Mateiros e Santarém) e do Centro-Oeste (Sinop, Corumbá e Goiânia) e na corrida rápida: sol grande no céu, brilho e reflexos de lente que crescem quando a pista aponta para ele, cores mais quentes e secas, miragens no asfalto que somem quando o carro chega perto, ar tremendo no horizonte e mais poeira fora da pista. O asfalto quente segura menos: 93% de aderência com pneu de seco e 70% com pneu de chuva, para o jogador e os rivais. Toca a versão de sol da trilha. Ajustes em `hot_sun`, em `data/weather.json`; desenho em `HotSun` e `HeatShimmer`.
- Campeonato brasileiro no lugar da volta ao mundo: 16 estados com 4 cidades cada, do Nordeste ao Sul (Bahia, Pernambuco, Ceará, Maranhão, Tocantins, Pará, Amazonas, Mato Grosso, Mato Grosso do Sul, Goiás, Minas Gerais, Rio de Janeiro, São Paulo, Paraná, Santa Catarina e Rio Grande do Sul). Continuam 64 corridas, com os mesmos prêmios, pontos e dificuldade. Jogos salvos abrem na mesma posição, já no estado novo.
- Nordeste completo: 16 pistas com traçado novo inspirado em cada cidade (a lua de Canoa Quebrada, a sanfona de Caruaru, as pontes do Recife), sempre com reentrâncias, grampos ou zigue-zagues; 11 fundos novos (Cidade Alta de Salvador, chapadas, dunas com lagoas, falésias, casario, serrotes, São Francisco, mata de babaçu) e 11 objetos de beira de pista (coqueiro, mandacaru, carnaúba, casas coloniais, jangada, guarda-sol, bandeirinhas de São João). O clima segue as médias reais de cada cidade. Traçados em `tools/tracks/make_layouts.py`; fundos em `BackdropNordeste`.
- Norte completo (Tocantins, Pará e Amazonas): 12 pistas com traçado novo inspirado em cada cidade (a cabeça de boi de Araguaína, as quadras de Palmas, a escada de cachoeiras de Presidente Figueiredo), 12 fundos novos (ruínas de Natividade, dunas do Jalapão, ponte de Palmas, castanhal, Ver-o-Peso, Alter do Chão, Bumbódromo, mata alagada, Teatro Amazonas e o encontro das águas) e 9 objetos de beira de pista (castanheira, açaizeiro, boi, capim dourado, palafita, cabana de palha, vitória-régia e as alegorias dos dois bois). Os três estados ganham marcos próprios no pódio e no cartão-postal, e o clima segue as médias de cada cidade. Fundos em `BackdropNorte`; o que as regiões têm em comum fica em `BackdropRegion`.
- Centro-Oeste completo (Mato Grosso, Mato Grosso do Sul e Goiás): 12 pistas com traçado novo inspirado em cada cidade (o vaivém da colheitadeira em Sinop, as pontes da Transpantaneira em Poconé, o peixe de Bonito, o toboágua de Caldas Novas), 12 fundos novos (lavoura com silos, Pantanal, Véu de Noiva, arena de Cuiabá, eucaliptos, porto de Corumbá, rio de Bonito, ipês, morro da Baleia, parque de águas quentes, matriz de Pirenópolis e o relógio de Goiânia) e 13 objetos de beira de pista (silo, soja, colheitadeira, cupinzeiro, tuiuiú, jacaré, capivara, ipês, eucalipto, toboágua, casa branca e lobo-guará). Marcos próprios no pódio e no cartão-postal, e clima pelas médias de cada cidade. Fundos em `BackdropCentroOeste`.
- Sudeste completo (Minas Gerais, Rio de Janeiro e São Paulo): 12 pistas com traçado novo inspirado em cada cidade (o cristal lapidado de Diamantina, as ladeiras de Ouro Preto, a araucária de Campos do Jordão, a Maria Fumaça de Campinas, o navio de Santos), 12 fundos novos (cânions de Capitólio, serra dos Cristais, igrejas de Ouro Preto, Pampulha, Arraial do Cabo, casario de Paraty, serra de Petrópolis, orla do Rio, Pedra do Baú, ponte da Maria Fumaça, porto de Santos e a Paulista à noite) e 11 objetos de beira de pista (araucária, chalé, hortênsia, pé de café, contêineres, guindaste, barco de pesca, quiosque, lampião e pedra de granito). Marcos próprios de Minas e de São Paulo no pódio e no cartão-postal, e clima pelas médias de cada cidade. Fundos em `BackdropSudeste`.
- Sul completo (Paraná, Santa Catarina e Rio Grande do Sul), o que fecha as 64 corridas do campeonato: 12 pistas com traçado novo inspirado em cada cidade (a ferradura das Cataratas, a xícara de café de Londrina, a maçã de São Joaquim, o moinho de Joinville, o pinheiro do Natal Luz de Gramado), 12 fundos novos (Cataratas, lago Igapó, Marumbi, Jardim Botânico, Balneário Camboriú, serra catarinense, enxaimel, ponte Hercílio Luz, falésias e balões de Torres, casarões do pampa, igreja de pedra e o Gasômetro no pôr do sol) e 9 objetos de beira de pista (quati, macieira, balão, moinho, gado Hereford, pedra de basalto, cipreste podado, pinheiro de Natal, e canteiro de flores). São Joaquim corre numa manhã de geada, sem neve nem gelo na pista, que são raros no Brasil. Marcos próprios dos três estados no pódio e no cartão-postal. Fundos em `BackdropSul`; os cenários dos países antigos saíram de `Backdrop`.
- Mapa do Brasil no lugar do globo: no fim de cada estado e na viagem, o avião da equipe voa de uma capital à outra, os estados vencidos ficam dourados e o cartão-postal é o do próximo estado. Arte em `tools/art/make_brazil_map.py`.
- Bônus na pista, em todas as corridas: garrafas que dão +1 carga de nitro (até 8), filas de moedas de $500 que entram no saldo no fim da corrida (só no campeonato) e uma faixa de turbo que dá 3,3 s de impulso em toda volta, sem gastar nitro. Ficam sempre nos mesmos lugares de cada pista, só os jogadores pegam, e um letreiro ao lado do carro mostra o que foi pego. Arte em `tools/art/make_bonus.py`; sons em `tools/audio/make_bonus_audio.py`.
- Animação de impulso no nitro e no turbo: o carro salta à frente com um anel de choque, a câmera abre o ângulo, riscos de velocidade saem do horizonte e o fogo dos escapamentos (azul no nitro, laranja no turbo) deixa rastro no asfalto e falha no fim. O fogo também aparece nos rivais que usam nitro.
- Capotagem com a parte de baixo dos carros detalhada: assoalho escuro, longarinas e travessas, cárter do motor e câmbio, cardã, diferencial e semieixos, braços de suspensão, tanque de combustível e escapamento com catalisador e abafador (`add_underbody` em `tools/art/make_cars.py`, usado só nos quadros da capotagem). A sombra da capotagem e do rodopio passa a ter a forma do carro em cada quadro (contorno medido nos modelos 3D), com borda suave e miolo mais escuro, ficando mais clara e espalhada quanto mais alto o carro está.
- Avisos rápidos no centro da tela durante a corrida, logo acima do horizonte: ao completar uma volta aparece "VOLTA 1 COMPLETA" (ou "ÚLTIMA VOLTA") com o tempo dela, e ao ganhar ou perder posição aparece a nova posição com uma seta verde para cima ou vermelha para baixo. Somem sozinhos em 1 a 2 segundos, um por vez, e a troca de posição só é avisada quando dura 0,3 s, para não piscar com dois carros lado a lado. Na tela dividida, cada jogador vê os seus.
- Morros que se veem e se sentem. A câmera acompanha a inclinação da estrada: na subida o fundo desce até sumir atrás da crista, na descida ele sobe e aparece mais chão. A subida segura o carro (até 25% da velocidade máxima, perdida aos poucos) e a descida ajuda até 6%, para o jogador e para os rivais. As nove primeiras pistas, que eram quase planas, ganharam subidas e descidas, mais fortes em Banff e no Chile; o grid de largada continua no plano.
- Noites com escuridão diferente: cada corrida que passa pela noite sorteia (fixo pela semente no campeonato) de "Noite clara", com céu azulado e fundo à vista, a "Noite escura", com céu quase preto e pista que some mais perto; o nome aparece na tela da região e no letreiro da pré-largada. Postes de energia acompanham a escuridão: poucos e só à direita nas noites claras, cada vez mais próximos e dos dois lados nas escuras. Têm cruzeta, transformador e fios que seguem a pista, e a luminária acende com a noite, clareando asfalto, gramado e carros embaixo dela, com trechos escuros entre um poste e outro. Quem sai da pista pode bater neles. Ajustes em `darkness`, em `data/time_of_day.json`, e em `PowerLine`.
- Chuva que muda durante a corrida: passa de garoa a aguaceiro e volta, aos poucos, com mais ou menos pingos, respingos, neblina, água levantada pelos pneus e som. A tempestade varia entre forte e muito forte e sempre tem relâmpagos; na chuva comum, metade das corridas tem trovoada, só nos momentos mais fortes. O raio risca o céu atrás do fundo da pista e clareia a cena; quanto mais longe cai, mais fraco o clarão e mais o trovão demora (estalo de perto, ronco de longe). Há sempre pelo menos 3,5 s entre raios. A aderência não muda com a intensidade. Faixas em `storm`, em `data/weather.json`; sons em `tools/audio/make_weather.py`.
- Cena de fim de campanha (7 s), quando o jogador não se classifica na região: noite de chuva, o carro dele (no modelo e na cor certos, com vapor no capô se estiver muito batido) volta pela rua molhada e entra na garagem, vista em corte; a porta de enrolar desce, motor e faróis desligam e a luz pisca e se apaga. Um relâmpago pela janela mostra o carro parado e o título "FIM DE CAMPANHA" aparece com a região e a posição. START/ENTER ou um toque pula; depois vem a tela "Não classificou" de sempre. Música própria (`campaign_end`) e sons de chuva, motor e porta (`tools/audio/make_audio.py`); arte em `tools/art/make_garage.py`.
- Pódio da região: ao se classificar no fim de um país, os três primeiros da classificação sobem ao pódio antes da troca de região (cerca de 6 s). Os degraus saem do piso um a um (3º, 2º e 1º) com cada carro girando, na cor e no modelo da corrida, e o piloto na frente; no fim, clarão, espumante, confete e o nome da região. Ao fundo, dois marcos de cada um dos 16 países, torcida e bandeirinhas nas cores locais. START, ENTER ou um toque pula. Arte em `tools/art/make_landmarks.py` e `tools/art/make_podium.py`; música `podium` e sons em `tools/audio/make_audio.py`.
- Cena de pré-largada (3,3 s) antes da contagem de cada corrida: a câmera começa alta junto às primeiras filas, com o céu e o fundo da cidade e um letreiro com o lugar, a corrida, o horário e o clima; depois recua por cima do grid enquanto desce e para exatamente na câmera de corrida, atrás do carro do jogador. À noite e na tempestade, os faróis acendem no fim. Em pistas que largam numa ladeira, a câmera começa algumas filas mais atrás para os carros aparecerem. Vale para o campeonato e a corrida rápida; na tela dividida, cada metade recua até o seu jogador. START/ENTER, ESC ou um toque na tela pula, e recomeçar a corrida vai direto à contagem.
- Viagem entre países no campeonato: depois da tela "CLASSIFICADO!", o globo começa a girar, o avião de carga da equipe cruza o céu enquanto a rota no alto da tela se completa e solta um cartão-postal do próximo país, que vem girando até a câmera e recebe o carimbo com o número da região. São 16 cartões, um por região, com dois marcos de cada país e a cidade da primeira corrida. A cena dura menos de 6 segundos; START/ENTER (ou um toque na tela) pula para o cartão e, de novo, vai para os boxes. Arte em `tools/art/make_travel.py` e `tools/art/make_landmarks.py`; sons `plane` e `stamp` em `tools/audio/make_audio.py`.
- Entrega do carro novo: ao comprar um carro na concessionária, dois canhões de luz passeiam pela cortina de veludo, ela sobe e o carro aparece em silhueta no palco giratório; os holofotes acendem um a um e, num clarão, os faróis piscam e surgem o nome e as qualidades do carro, que segue girando (cerca de 5,5 s). START, ENTER ou um toque pula; depois volta à concessionária. Trocar para um carro que já é seu não mostra a cena. Arte em `tools/art/make_showroom.py`; música `new_car` e rufo `drumroll` em `tools/audio/make_audio.py`.
- Cena de abertura ao ligar o jogo (11 s): chamada do campeonato em tela preta, rodovia à noite com o Brasa RS ultrapassando os rivais, close na roda, conta-giros no vermelho com a troca de marcha e os faróis acendendo de frente até um clarão que revela o logo na tela de título. Linhas finas de mira travam no alvo de cada tomada. Qualquer tecla, botão ou toque na tela pula; a cena passa uma vez por execução. Trilha própria (`intro`), com as viradas nos cortes, e sons de passagem, farol e impacto (`tools/audio/make_audio.py`); arte em `tools/art/make_intro.py`.
- Rivais nunca correm com a cor de um jogador: se a cor de um rival se confunde com a do carro de um jogador (inclusive a cor alternativa do jogador 2), ele troca para uma cor reserva (`spare_colors` em `data/rivals.json`), sem repetir reservas na mesma corrida. A semelhança é medida pela percepção humana (espaço de cores Oklab). Vale para o campeonato e para a corrida rápida, com 1 ou 2 jogadores.
- Cena de vitória do campeonato: ao vencer a última região, uma noite de festa substitui o antigo painel de campeão. Holofotes varrem o céu estrelado, a arquibancada vibra com flashes de câmera, o carro do jogador (na sua cor) entra pela direita e freia no palco, um clarão abre o título "CAMPEÃO MUNDIAL" letra por letra, a taça dourada sobe de um alçapão ao lado do carro com raios girando, os fogos estouram no céu, cai confete e aparece o resumo (carro, regiões vencidas e saldo final). Música própria (`champion`) e som de fogos, gerados por `tools/audio/make_audio.py`; taça em `tools/art/make_ui.py`. START/ENTER pula a cena e, no fim, volta ao menu.
- Capotagem refeita: o carro dá 3 cambalhotas **para a frente** (a traseira sobe por cima do bico), cada uma com o giro inclinado 45 graus, alternando o sentido (anti-horário, horário e anti-horário), e quica até assentar (2,25 s ao todo). Os quadros saem dos modelos 3D dos carros girados de verdade (`car_flip.png`, gerado por `tools/art/make_car_spin.py`).
- Batidas em obstáculos do cenário agora têm desfechos conforme a velocidade no impacto, como na referência: abaixo de 59% da máxima só o tranco; de 59% a 79% o carro **rodopia** uma volta (~1 s); de 79% a 87% rodopia duas voltas (~2 s); a partir de 87%, batendo de frente, **capota** (~1,9 s: vira de lado, dá 3 cambalhotas baixas, soltando faíscas e poeira a cada queda, e gira no chão até ficar de costas de novo, sempre no centro da tela). Batida de raspão nunca passa do rodopio de uma volta e encostar em rival nunca anima. Durante a animação o piloto perde volante e acelerador e a velocidade cai até ~30% (rodopio), ~10% (duas voltas) ou ~37% (capotagem) da velocidade do impacto. O dano cresce com o desfecho (capotagem: 3x o do tranco). Vale para o jogador e os rivais. Os quadros do giro saem dos mesmos modelos 3D dos carros (`tools/art/make_car_spin.py`).
- Nomes das regiões e cidades do campeonato revistos pelo Leandro: a Oceania passa a se chamar Australásia e as corridas ganham novas cidades (por exemplo São Francisco, Banff, Cataratas do Niágara, Chile, Loch Ness, Mônaco, Pisa, Grunwald, Reykjavik, Meteora, Abu Simbel, Taj Mahal, Hiroshima e Ayers Rock). As pistas que já têm cenário próprio ficam na mesma posição.
- Cenário e traçado novos na nona pista do campeonato (América do Sul, corrida 1): inverno claro sob céu azul muito pálido, asfalto cinza-claro, faixas brancas, zebras vermelho-salmão e cinza-claro, solo nevado em faixas, pedras nevadas e marcadores claros à esquerda. Ao fundo, colina verde-escura à esquerda, picos nevados escarpados, árvores escuras na base e uma pequena construção vermelha. O traçado segue o desenho (largada na reta da esquerda) e a pista fica com 1600 segmentos.
- Pórtico na linha de chegada de todas as pistas: dois pilares estreitos cinza-escuro junto às margens e uma travessa vermelho-escura lisa por cima da estrada, com contorno e base mais escuros.
- Cenário e traçado novos na oitava pista do campeonato (Canadá, corrida 4): dia claro sob céu azul uniforme, asfalto cinza-médio, zebras azuis e cinza-claro, gramado verde em faixas, arbustos dos dois lados e marcadores brancos com centro vermelho à direita. Ao fundo, colinas suaves verdes, verde-oliva e verde-acinzentadas e uma faixa contínua de árvores densas. O traçado segue o desenho (largada no alto à direita) e a pista fica mais longa (1600 segmentos).
- Cenário e traçado novos na sétima pista do campeonato (Canadá, corrida 3): dia claro, asfalto cinza-escuro, zebras azuis e cinza-claro, gramado verde-escuro em faixas e arbustos escuros espalhados à esquerda. Ao fundo, céu azul-aço, cidade densa com arranha-céus de ponta a ponta (cinza, castanho, bege, laranja e lilás) e colinas verde-acinzentadas atrás. O traçado segue o desenho e se cruza num viaduto; o minimapa mostra o oito. A corrida passa a ter 3 voltas.
- Cenário novo na sexta pista do campeonato (Canadá, corrida 2): dia claro, asfalto cinza, faixas tracejadas claras, zebras azuis e cinza-claro, gramado verde em faixas claras e escuras e marcadores pretos duplos à esquerda. Ao fundo, céu azul-aço, uma fileira contínua de prédios baixos e médios (cinza, laranja-bege, castanho e preto, com janelas) e uma faixa estreita azul-clara e lilás entre a cidade e o gramado. A pista segue um traçado desenhado (largada logo depois do grampo, no ponto vermelho), e o minimapa mostra o mesmo desenho.
- A quarta (EUA, Nova York) e a quinta (Canadá, Vancouver) pistas seguem traçados desenhados; o minimapa mostra cada desenho. Curvas muito fechadas do desenho ficam com um teto suave de curva no jogo (o minimapa continua fiel ao desenho). A quarta pista passa a ter 3 voltas (a volta ficou mais longa).
- Cenário novo na quinta pista do campeonato (Canadá, corrida 1): rodovia reta num dia encoberto, asfalto cinza, faixas tracejadas claras, zebras vermelhas e cinza-claro, laterais de areia bege-acinzentada, postes altos com braço curvo e luz amarelada à direita e vegetação baixa à esquerda; horizonte limpo e céu cinza uniforme. Entradas de `scenery` podem ter um terceiro valor com o lado (-1 ou 1) e o fundo `plain` deixa o horizonte limpo.
- Cenário novo na quarta pista do campeonato (EUA, corrida 4): rodovia sempre na chuva (pingos azul-acinzentados caindo para a esquerda), asfalto cinza, faixas tracejadas cinza-claro, zebras vermelhas e cinza-claro, gramado verde-escuro e oliva em faixas com tufos e arbustos escuros só à direita. Ao fundo, céu cinza fechado, prédios baixos e médios cinza e pretos agrupados à direita e esparsos à esquerda, e uma ponte metálica em arco. Temas podem manter o próprio céu com o clima (`keep_sky`) e trocar a cor da chuva (`rain_color`).
- A primeira pista do campeonato (EUA, corrida 1) segue um traçado desenhado: largada subindo pela esquerda, curva para a esquerda até o canto de cima, reta comprida no alto, descida pela direita com uma dobra para dentro e volta pela parte de baixo. O minimapa mostra o mesmo desenho.
- A terceira pista do campeonato (EUA, corrida 3, noturna) segue um traçado desenhado: reta de largada, diagonal subindo, curva larga no alto à direita, descida pela direita, reta comprida embaixo e subida pela esquerda. O minimapa mostra o mesmo desenho.
- A segunda pista do campeonato (EUA, corrida 2) segue um traçado desenhado (visto de cima): reta de largada, curva à esquerda do mapa, reta de volta, subida em diagonal, curva larga no alto e descida pela direita. O minimapa mostra o mesmo desenho. Corridas podem definir o traçado com `layout` (pontos [x, y] em sentido horário, começando na largada).
- Cenário novo na terceira pista do campeonato (EUA, corrida 3): rodovia à noite quase reta, asfalto cinza, faixas tracejadas cinza-claro que vão se apagando ao longe, zebras alternando azul e cinza-claro e laterais quase pretas. Pilhas de pneus com faixas claras e escuras só à direita, perto da margem. Ao fundo, céu azul-marinho quase preto, uma encosta escura com textura e pontos índigo à direita e pequenas silhuetas verticais à esquerda no horizonte. A corrida é sempre à noite (sem troca de período). Temas podem fixar o período (`period`), ajustar a noite (`night_look`), escolher os lados da decoração (`scenery_sides`) e tirar os balizadores (`post_type: "none"`).
- Versão para **Android**: APK gerado a cada merge na develop (pré-lançamento dev-latest, `ShiftMax-dev-android.apk`) e anexado aos releases. Tela cheia, gira entre deitado e em pé, usa os botões de toque e o "voltar" do Android pausa a corrida ou volta nos menus (em vez de fechar o jogo).
- Cenário novo na segunda pista do campeonato (EUA, corrida 2): traçado mais sinuoso, zebras roxas e cinza-claro, laterais de terra liso perto e em faixas marrom e bege ao fundo, com pedrinhas; pilhas de pneus, pedras, arbustos secos e marcadores escuros espaçados. Ao fundo, céu lavanda, um grande monólito de rocha em ferrugem e ocre com sulcos, árvores de copa achatada, arbustos baixos e uma faixa de terra detalhada no horizonte.
- Cenário novo na primeira pista do campeonato (EUA, corrida 1): zebras alternando cinza-claro e azul, faixas cinza-claro e balizadores azuis; gramado liso perto da câmera e em faixas claras e escuras ao fundo, com tufos e manchas de terra; pilhas de 4 pneus escuras, arbusto grande em cúpula (verde e marrom, contorno preto) e arbustos menores, espalhados de forma espaçada e aleatória, com sombra; barra preta contínua embaixo da cena. Ao fundo, céu claro azul-lavanda, colinas arredondadas verde-azuladas, cidade densa à esquerda e ao centro (prédios cinza, bege, pretos e verde-azulados, com janelas em pontos e faixas) que fica baixa e espaçada à direita, e uma ponte comprida sobre um rio com ondulações brancas e barcos com mastros. À noite as janelas acendem e refletem na água.
- Temas podem valer só para uma corrida (campo `theme` da corrida) e definir fundo (`backdrop`), detalhe do gramado (`grass_detail`, `solid_near_grass`), barra inferior (`bottom_bar`), balizador (`post_type`), espaçamento (`scenery_gap`) e distância da pista (`scenery_offset`) da decoração.
- Concessionária no campeonato (opção CARROS do menu da região): só o carro inicial vem liberado; os outros são comprados com o dinheiro dos prêmios (Vento GT $45.000, Trovão V8 $70.000, Faísca R $110.000) e dá para trocar entre os carros comprados. Na escolha de carro, os bloqueados aparecem escuros, com cadeado e preço. Na corrida rápida valem os carros comprados em qualquer campeonato. Saves antigos mantêm o carro já escolhido.
- Carro inicial novo: **Brasa RS**, cupê esportivo vermelho-alaranjado de traseira larga e sombreado escuro, com aileron alto sobre a tampa e o vidro traseiro escuro, lanternas retangulares com contorno escuro ladeando a placa branca lisa, um escapamento de cada lado e rodas escuras com aros cinza (desenho original).
- Mais animação nos carros: 13 ângulos de curva (antes 7) e 4 fases de roda; a banda de rodagem e os raios das rodas giram conforme a velocidade. Na vitrine o piso corre como uma esteira.
- Opções > Efeitos de tela ganha os modos **16 BITS** e **16 BITS + CRT**: a imagem final fica limitada às 512 cores de um console de 16 bits (8 níveis por canal, com os degraus não lineares do hardware), como as paletas de 9 bits estudadas na referência. As cores do jogo continuam originais; só a saída é reduzida.

### Alterado
- Buracos irregulares: cada um tem formato e tamanho próprios, com borda quebrada, parede e fundo, e a perda de velocidade (8% a 20%) e o dano acompanham o tamanho. Código em `Pothole`.
- Calçamento de pedra com blocos hexagonais ou octogonais, conforme a cidade, com mais contraste entre eles e uma leve trepidação do carro, com som.
- Oficina refeita, com navegação mais simples: em vez de oito páginas trocadas de lado, uma lista só mostra o reparo, as seis peças (com o nível e o preço do próximo) e a pintura. Cima/baixo escolhe e confirmar já compra; um botão diz o que vai acontecer ("COMPRAR $20.000") ou quanto falta, e ao lado aparece o que a peça melhora, de quanto para quanto. Só a pintura abre um segundo passo, a cartela de cores. Agora também funciona com WASD, com o mouse e tocando direto nas opções (com o celular deitado, o direcional some para não cobrir a lista). A navegação ficou em `garage_menu.gd`, separada do desenho (`garage_view.gd`).
- Aerofólios mais baixos nos quatro carros: o do Brasa RS desce para a base do vidro traseiro e os do Vento GT, do Trovão V8 e do Faísca R ficam mais perto da tampa. Vale para a corrida, o rodopio, a capotagem, a oficina, a concessionária e as cenas.
- Indicadores de dano e de velocidade do HUD redesenhados no mesmo estilo. O carro visto de cima agora é só o contorno, com as linhas do para-brisa, do teto e do capô sobre um fundo escuro translúcido, e cada parte (bico, capô, portas, teto, tampa e traseira) passa por quatro estados: inteira (verde), riscada (amarelo), amassada (laranja, com o traço torto) e destruída (vermelho, com o traço quebrado). Ele pisca a cada batida e pulsa quando o dano passa de 85%. A barra de rotação ganhou volume, uma faixa laranja antes da vermelha e as cores das faixas visíveis mesmo apagadas; a velocidade usa algarismos próprios, inclinados e cromados, de largura fixa. Todos os elementos do HUD (barra, velocidade, marchas, carro, nitros, volta, posição e tempos) ficaram um pouco mais espaçados. Arte em `tools/art/make_damage_car.py` e `tools/art/make_speedometer.py`.
- Sons do carro refeitos, todos originais. Cada um dos quatro carros tem o próprio motor (quatro cilindros rouco no Brasa RS, seis em linha no Vento GT, V8 borbulhante no Trovão V8 e V8 de corrida no Faísca R), que sobe e cai com a rotação, muda quando se solta o acelerador e corta na troca de marcha; na contagem da largada dá para acelerar parado. Os pneus cantam no asfalto na arrancada, na freada forte, na curva fechada e no rodopio, chiam no molhado e raspam na terra e na neve; numa curva longa o som vai baixando. A capotagem ganha a pancada inicial com lataria e vidro, uma queda diferente por cambalhota e a lataria arrastando no fim. Gerados por `tools/audio/make_car_audio.py`.
- A música da corrida acompanha o clima e a hora do dia, com versões de cada um dos três temas. Com o céu aberto o tom é alegre, em tonalidade maior: dia de sol (dançante), manhã (leve, com flauta) e tarde (baixo de funk). Na chuva, na tempestade e na noite muito escura o tom é pesado, em menor: mais grave, com subgrave, quintas distorcidas e, na chuva, andamento mais lento e muito eco. A noite comum tem sintetizadores e eco, a neve tem sinos e a neblina é quase só baixo e flauta; nublado de dia, os três temas se revezam com as versões de mais graves e de mais sintetizadores. O clima manda sobre a hora, e a escuridão sorteada da noite escolhe entre as duas versões noturnas. Quando o período muda na última volta, a música passa para a do período novo aos poucos. Geradas por `tools/audio/make_music.py` (`MOODS`).
- Variações da trilha: o tema do título e os três das corridas ganham, cada um, uma versão com mais graves (subgrave, baixo encorpado e batida pesada, um pouco mais lenta) e uma com mais sintetizadores (cordas, arpejos e solos, um pouco mais rápida). As nove músicas de corrida se revezam sem repetir o tema em corridas seguidas, e o título muda de versão cada vez que volta a tocar.
- Trilha sonora toda refeita, em cinco estilos. Corridas e vinheta de chegada: síntese FM de console de 16 bits, com acordes graves parados por dois compassos, uma figura curta que se repete e melodia espaçada. Título e pódio: house francesa com filtro e voz de robô. Boxes, oficina, concessionária, resultado e carro novo: funk sujo, com riff distorcido. Abertura e campeão: cinema, com cordas graves, metais e tambores. Fim de região, viagem e fim de campanha: fita lenta com muito eco. As músicas são originais, em estéreo; as de menu e corrida só recomeçam depois de 72 a 98 segundos, e a música muda a cada corrida. As viradas das cenas caem nos cortes e nos clarões. Geradas por `tools/audio/make_music.py` (numpy e ffmpeg) em OGG.
- Rodas encaixadas na carroceria nos quatro carros, na corrida (retas, curvas, rodopio e capotagem), na oficina e em todas as cutscenes. A lataria desce até perto do chão, os para-lamas cobrem o topo dos pneus e cada roda fica recuada dentro de uma caixa recortada, com só um vão fino nos lados. No close da abertura, a roda passa por trás da lataria e recebe a sombra do para-lama. As rodas ficaram um pouco menores e com aros mais discretos, e o para-choque traseiro ganhou um difusor escuro com os escapamentos embutidos (`cut_wheel_wells` em `tools/art/make_cars.py`).
- Oficina do campeonato redesenhada: uma página por peça, com o nome numa faixa azul no alto à esquerda (esquerda/direita troca a peça), um quadro de destaque azul com borda vermelha mostrando a peça escolhida em tamanho grande, uma grade 2x2 com os níveis (o de fábrica sem preço; preços em branco embaixo, "EM USO" no nível instalado) e, ao fundo, o carro do jogador visto de lado sobre um piso com linhas, numa área com borda vermelha fina. O saldo fica no canto inferior esquerdo e o reparo virou a última página. Cada nível tem ilustração própria (motor ganha filtro, turbo e compressor; câmbio mostra mais engrenagens; rodas melhores; mais cilindros de nitro; reforços na carroceria), geradas por `tools/art/make_parts.py`; o carro de lado vem dos mesmos modelos 3D (`tools/art/make_car_sides.py`).
- Pistas do campeonato 30% mais longas, para as corridas durarem mais.
- Rivais mais espaçados: o grid tem 12 segmentos entre filas (antes 8), e a potência dos rivais vai de 1,02 (pole) a 0,84 (último), em degraus de 0,01. Quem larga na frente é um pouco mais rápido, e o pelotão se espalha ao longo da corrida, com bem menos batidas entre rivais.
- Rivais inclinam bem menos: correções leves de volante da IA deixam o carro reto, o desenho acompanha o volante mais devagar e inclina no máximo 60% do que o jogador inclina; a inclinação de perspectiva nos lados da tela caiu de 35% para 20%.
- Carros com a carroceria 12 cm mais baixa em relação às rodas (antes 9) e sem o bloco preto do difusor entre os escapamentos. Inclinação nas curvas menor e mais suave: até 20° (antes 30°), em 17 ângulos, e o carro (inclusive os rivais) acompanha o volante mais devagar.
- HUD da corrida reorganizado. Canto superior esquerdo: barra de rotação em segmentos inclinados que crescem como uma rampa (verde, amarelo e vermelho), velocidade logo abaixo da ponta da barra, linha do câmbio (seta de troca, que acende na troca automática e pisca pedindo a troca no manual; AUTO/MAN; marchas 1 a 5 com a atual destacada) e, embaixo, o carro visto de cima em partes que passam de verde a amarelo e vermelho com o dano, ao lado das garrafas de nitro. Canto superior direito: minimapa e, centralizados embaixo, "VOLTA 2/3", a posição ("1º", "2º"...) e os tempos. Pausa: "PAUSA" grande em amarelo com contorno preto sobre o horizonte, com a corrida visível atrás e as opções numa placa menor.
- Minimapa: cada jogador é um ponto preto com o rótulo "J1"/"J2" logo abaixo (vermelho/azul com contorno claro) e o líder é um ponto preto com "1º" em branco com contorno preto, no lugar das etiquetas em balão. A primeira pista ficou com um traçado mais irregular (mais curvas).
- Pneus de tamanho padrão (menores e mais estreitos, banda de rodagem discreta) e aerofólio em todos os carros: de fibra sobre pedestais no Brasa RS, baixo na cor do carro no Vento GT, asa alta com placas laterais no Trovão V8 e a asa grande do Faísca R.
- Carros redesenhados com visual moderno: carroceria arredondada com para-lamas largos, lanternas de LED (faixa de ponta a ponta no Vento GT, três barras por lado no Trovão V8, lanternas em C no Faísca R), difusor com aletas, retrovisores, pneus de perfil baixo e rodas raiadas. Atributos rebalanceados: os carros comprados são melhores que o inicial.
- Mipmaps dos carros vêm prontos do gerador (`car_rear_mips.png`), em vez de calculados ao abrir o jogo.
- Menus com fundo escuro (grafite quase preto), texto em branco gelo e destaques em vermelho-alaranjado: botões, molduras, placas, seleção e tela de título. O logotipo SHIFT MAX passa a ser todo vermelho-alaranjado (MAX num tom mais fundo). Textos brancos do HUD também usam o branco gelo.
- Pista com quatro faixas; a IA escolhe entre os quatro centros de faixa.
- Batidas punem menos: depois de bater num obstáculo o carro mantém até 45% da velocidade máxima (antes 20%); encostar na traseira de outro carro deixa 97% da velocidade dele (antes 90%).
- Curvas mais suaves: o volante gira até o comando em vez de saltar, e o desenho do carro acompanha com mais suavidade.
- Campeonato: rivais começam em 90% da potência e ganham 0,5% a cada corrida (chegam a ~121% na última, como antes).
- Largada com mais espaço: o dobro da distância entre filas e colunas mais afastadas.
- Desvios mais suaves: o volante leva ~1/3 s para ir do centro ao fim e para voltar (antes ~0,14 s), em rampa como na referência; empurrões de batida entre carros deslizam o carro para o lado em vez de teleportar.
- IA dos rivais refeita: em vez de saltar entre faixas, cada rival desliza devagar de um lado para o outro (velocidade lateral própria, viradas suaves perto da borda e às vezes no meio da pista, mais para o lado do jogador que vem atrás quanto mais agressivo o piloto). Ao alcançar um carro mais lento, vai para a faixa mais livre ou tira o pé. Compensa a curva olhando um pouco à frente.
- Batidas iguais às da referência (medido no dump da RAM): bater num obstáculo ou na traseira de outro carro deixa 5/8 (62,5%) da própria velocidade. Antes: obstáculo limitava a 45% da máxima e encostar deixava 97% da velocidade do carro da frente. O obstáculo pune uma vez por batida (antes podia somar dano a cada quadro) e o carro escorrega para o lado da pista.
- Dano: +9% por batida em obstáculo e +6% por encostada (referência: ~11 batidas até o máximo), sem depender da velocidade. Dano total tira 10% da velocidade máxima (antes 25%); na referência o dano é quase só aviso. Conserto completo custa 5.000 (antes 8.000).
- Limites de velocidade iguais aos da referência (medidos no dump da RAM): carro de fábrica a 212 km/h (132 mph; antes 240), nitro até +24% (165 mph; antes +30%), fora da pista o carro cai devagar até 56% da máxima (~75 mph; antes 25%, e caía bem mais rápido).
- Aceleração como na referência: forte no começo e cada vez menor perto da máxima (0 a 76% em ~4,5 s, máxima em ~10,5 s; antes chegava em ~6 s). Sem acelerar o carro perde ~7% da máxima por segundo (antes 20%) e o freio leva de 212 a 0 em ~1,6 s (antes ~1 s). Nitro acelera de forma constante (212 a 263 km/h em ~1,7 s).
- Curvas seguram a velocidade: quanto mais fechada, menor a máxima (até 75% na mais fechada), como na referência (92%, 87% e 75%).
- Volante e inclinação do carro levam ~0,53 s (32 quadros) para ir do centro ao fim e para voltar, como na referência (antes ~0,33 s).

### Corrigido
- Corrida mais lisa, sem engasgos: a estrada e os carros agora são desenhados a cada quadro da tela, na posição interpolada entre os dois últimos passos da simulação (que continua a 60 por segundo). Antes o desenho só mudava no passo da simulação, então em monitores de 75, 120 ou 144 Hz, ou quando um quadro tinha dois passos e o seguinte nenhum, o movimento dava trancos que pareciam quedas de quadros. F3 mostra o custo da simulação e do desenho separados.
- Chão da pista (asfalto, zebras, faixas, gramado e tufos) desenhado numa única chamada por quadro, em vez de centenas de polígonos, e projeção da pista sem cálculos repetidos (imagem idêntica, menos trabalho por quadro).
- No celular, os botões de toque não funcionavam no menu principal (o jogo ficava parado em "Pressione Start"): o menu só aceitava teclado e controle.

## [1.2.0] - 2026-12-12 — M7 Visual moderno

### Adicionado
- Tela responsiva (M7): o jogo se adapta à janela, de 4:3 até ultrawide 21:9, sempre com pixels grandes em escala inteira (ex.: 1080p = 480x270, 2560x1080 = 640x270). A estrada mostra mais dos lados em telas largas; menus ficam centrados.
  - Opções > Formato de tela: AUTOMÁTICO, 4:3 CLÁSSICO ou 16:9.
  - Celular e tablet (versão web): botões de toque aparecem no primeiro toque. Deitado, ficam por cima da estrada, semitransparentes; em pé, a estrada fica no alto e os botões embaixo. Na corrida: volante, ACEL, FREIO, NITRO, marchas e PAUSA; nos menus: direcional, OK e VOLTAR.
- Partículas na corrida (M7): fumaça de pneu na arrancada, na freada forte e nas curvas fechadas; poeira fora da pista na cor do chão; spray de água na chuva e de neve na neve; faíscas nas batidas; chama do nitro em bolas de fogo nos escapamentos.
- Carros novos (M7): três modelos originais, um por carro (Vento GT cupê fastback, Trovão V8 muscle com faixa de lanterna e para-choque cromado, Faísca R em cunha com aerofólio), vistos de trás e um pouco de cima, com pneus largos.
  - Nas curvas e trocas de faixa o carro gira em perspectiva (7 ângulos), mostrando a lateral e a roda; rivais nos lados da tela também aparecem um pouco de lado.
  - Rivais usam os três modelos; a cor é trocada na placa de vídeo, sem atraso ao começar a corrida.
- Hora do dia (M7): cada corrida larga de manhã, de dia, à tarde ou à noite, com céu, neblina e luz próprios. Em cerca de 40% das corridas a luz muda bem devagar ao longo da última volta para o período seguinte (manhã → dia → tarde → noite → manhã).
  - À noite os postes acendem um cone de luz, as lanternas dos carros brilham e os faróis acendem aos poucos no fim da tarde.
  - Chuva, neblina e neve continuam com o céu do clima, só com a luz do período.
  - A tela pré-corrida do campeonato mostra o horário (ex.: "Tarde → Noite").
- Efeitos de tela opcionais em Opções > Efeitos de tela (M7):
  - SUAVE: brilho nas luzes (faróis, nitro, lanternas) e vinheta.
  - CRT: linhas de varredura finas, máscara de fósforo, brilho e vinheta.
  - Desligado por padrão; a escala inteira e a nitidez continuam iguais.
- Pré-lançamento "dev-latest" no GitHub, atualizado a cada mudança na develop, com executáveis para Windows, Linux e web.

### Alterado
- Fonte de destaque nova nos botões, placas e títulos: letras de 9 px com hastes de 2 px, 2 px entre letras e acentos e cedilha que cabem no botão. O negrito falso antigo, que colava as letras, saiu.
- Menus modernizados (M7):
  - Tela "pressione start" com logotipo animado e linhas de velocidade.
  - Logotipo SHIFT MAX em pixel art, fundo com padrão próprio e botões em barra com moldura.
  - Corrida rápida, opções e controles em painéis.
  - Tela pré-corrida do campeonato com panorama da região (céu, serras e cenário do tema e do clima previsto), placas de região e pista, mapa animado do traçado, extensão, voltas, progresso, pontos e caixas de clima e pneus.
  - Oficina com lista de peças em barras e cartão da peça com ícone, nível e um cartão por melhoria com preço.
  - Seleção de carro em vitrine com medidores segmentados.

## [1.1.0] - 2026-12-12 — Visual 16-bit

### Alterado
- Visual 16-bit mais nítido em telas grandes:
  - Fonte pixelada própria, sem suavização ao ampliar, no lugar da fonte padrão do Godot.
  - HUD novo com conta-giros em arco, velocidade grande com contorno, caixa de marcha, garrafas de nitro e barra de dano.
  - Carros em pixel art com sombreamento, lanternas de freio e 5 quadros de inclinação nas curvas.
  - Objetos de cenário em pixel art.
  - Céu em degradê pontilhado, serras em camadas com paralaxe e linha de bordo contínua na estrada.
- Mini-mapa com etiquetas: J1/J2 nos jogadores e 1º no líder (quando não é um jogador); na tela dividida ele fica no canto esquerdo.

## [1.0.1] - 2026-12-12 — Correção

### Corrigido
- O jogo fechava ao escolher Campeonato ou Corrida Rápida no menu: a tela saía da árvore de cenas e o tratamento de entrada acessava um viewport nulo.
- Os executáveis exportados não levavam os dados em JSON (carros, campeonato, rivais, clima, upgrades e pista de teste). Agora os presets de exportação incluem `data/*.json`, e um teste garante isso.

## [1.0.0] - 2026-12-12 — M6 Lançamento

### Adicionado
- Builds de Windows, Linux e Web; o Actions anexa os `.zip` ao publicar um release (#63).
- Ícone original do jogo (#63).
- Troca de teclas e botões por jogador em Opções → Controles (#64).
- Pausa na corrida: continuar, recomeçar e sair (#65).
- Simulação de balanceamento em `tools/sim/balance.gd` (#65).

### Alterado
- Rivais ficam +1,4% mais fortes por região (era +1,2%) (#65).
- No navegador, o menu não mostra "Sair" (#63).

### Corrigido
- Encostar seguidamente no carro da frente acumulava dano a cada quadro (#65).
- No campeonato, Esc depois da chegada descartava o resultado (#65).

## [0.8.0] - 2026-12-12 — M5 Ambientação

### Adicionado
- Sete climas: sol, nublado, chuva, tempestade, neve, neblina e noite, com neblina pela distância, partículas, raios, estrelas e faróis (#57).
- Pneus de seco e de chuva; a aderência depende do pneu e do clima (#57).
- Previsão do tempo e escolha de pneu antes de cada corrida do campeonato (#57).
- Tela de título com estrada animada, menu principal e opções (música, efeitos, câmbio por jogador, vibração, tela cheia) (#58).
- Corrida rápida com escolha de jogadores, pista (as 64 do campeonato ou o circuito de teste) e clima (#58).
- Três carros com perfis diferentes e escolha de câmbio automático ou manual (#58).
- Música e efeitos sonoros originais, sintetizados por `tools/audio/make_audio.py` (#59).
- Objetos de cenário por região: celeiro, moinho, pirâmide, pagode e letreiros de neon (#60).

### Alterado
- A IA leva a aderência em conta nas curvas e nas frenagens (#57).
- A seleção provisória de modo virou o menu principal (#58).

## [0.5.0] - 2026-12-12 — M4 Volta ao mundo

### Adicionado
- Campeonato com 16 regiões e 4 corridas em cada, com tema visual próprio por região (#53).
- Traçados gerados por semente: sempre a mesma pista para a mesma corrida (#53).
- Pontos e prêmios por posição; classificação para a próxima região no top 5 (#53).
- Oficina com 6 upgrades (motor, câmbio, pneus de seco, pneus de chuva, nitro e carroceria) e reparo pago do dano (#53, #54).
- Checkpoints no lugar de senhas: salvamento automático em 3 slots no início de cada região e após cada corrida; quem não se classifica volta ao início da região (#53).
- Telas do campeonato: slots, região, oficina, resultado, classificação, fim de região e campeão (#54).
- Novos cenários: palmeira, cacto, pinheiro com neve e poste de luz (#53).

### Alterado
- Rivais ficam mais fortes a cada região (#53).
- HUD mostra as cargas de nitro conforme o upgrade (#54).
- A CI reprova testes com erro de script e abre a cena do campeonato no smoke test (#53, #54).

### Corrigido
- No menu, a seta para cima confirmava a opção; agora confirma com Enter, Start ou A (#54).

## [0.4.0] - 2026-12-12 — M3 Duelo no sofá

### Adicionado
- Tela dividida para 2 jogadores, com câmera, HUD, resultado e mini-mapa por jogador (#50).
- Controles de Xbox, PlayStation e Nintendo, um por jogador, com redistribuição ao conectar ou desconectar (#50).
- Nomes dos botões conforme o controle conectado e vibração nas batidas (#50).
- Teclado para dois jogadores (setas e WASD) (#50).
- Tela provisória de seleção de 1 ou 2 jogadores (#50).
- F3 mostra FPS e custo por quadro (#50).

### Alterado
- Teclas do jogador 1: nitro em Espaço/Shift direito, marchas em `,` e `.` (#50).
- O smoke test da CI também roda as cenas de corrida (#50).

## [0.3.0] - 2026-12-12 — M2 Primeira corrida

### Adicionado
- Corrida rápida contra 19 rivais de IA com pilotos fictícios (`data/rivals.json`) (#46).
- IA que compensa a centrífuga, freia antes de curvas fechadas, ultrapassa e usa nitro (#46).
- Grid escalonado, contagem regressiva, voltas, chegada, classificação e tela de resultado (#46).
- Colisão entre carros e rubber band leve (±3%) (#46).
- HUD com posição, volta, tempo da volta, melhor volta, tempo total e mini-mapa (#46, #47).
- Dano por batidas, com perda de até 25% da velocidade máxima e fumaça (#47).

### Alterado
- `race.tscn` é a cena principal; `test_drive.tscn` virou treino livre (#46).
- Largura de colisão do carro ajustada ao desenho (#46).

## [0.2.0] - 2026-12-12 — M1 Estrada que anda

### Adicionado
- Estrada pseudo-3D com curvas, morros, céu em degradê e morros com paralaxe (#41).
- Formato JSON de pista (`docs/07-formato-de-pista.md`) e circuito de teste original (#41).
- Objetos de cenário provisórios: árvores, pinheiros, arbustos, balizas, placas, pedras e prédios (#41).
- Carro controlável por teclado e controle: aceleração, freio, força centrífuga, perda de velocidade na grama e colisão com o cenário (#42).
- Nitro com 3 cargas (+30% de velocidade máxima por 3 s) (#42).
- Câmbio de 5 marchas automático ou manual, com conta-giros no HUD (#43).
- HUD mínimo: velocidade, marcha, conta-giros, nitro e aviso de fora da pista (#42, #43).
- Executor de testes unitários na CI (24 testes) (#41).

## [0.1.0] - 2026-12-12 — M0 Fundação

### Adicionado
- Documentação inicial: visão, mecânicas, backlog, marcos, regras de originalidade e arquitetura (`docs/`).
- Fluxo GitFlow, Conventional Commits e templates de issue e PR (`CONTRIBUTING.md`, `.github/`).
- Projeto Godot 4.6 vazio em `game/` (320×224, escala inteira, renderizador Compatibility) (#37).
- CI no GitHub Actions: lint de GDScript e smoke test headless do Godot (#38).

[0.4.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.4.0
[0.3.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.3.0
[0.2.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.2.0
[0.1.0]: https://github.com/tjsp-lalecrim/ShiftMax/releases/tag/v0.1.0
