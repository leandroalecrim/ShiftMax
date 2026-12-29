# 05 - Referência e originalidade

A referência de design (*Top Gear 2*, Mega Drive) é usada **apenas para estudar mecânicas e sensação de jogo**.

## Pode
- Estudar mecânicas: estrutura de campeonato, nitro limitado, upgrades, clima, tela dividida.
- Medir sensação: velocidade percebida, duração de corrida, curva de dificuldade.
- Usar o gênero e convenções comuns (pseudo-3D, HUD de corrida, mapa da pista).

## Não pode
- Incluir no repositório a ROM, trechos dela, sprites, paletas, músicas, sons ou dados extraídos.
- Reproduzir traçados de pistas, layout de telas, logotipos, nomes de carros/pilotos ou o nome do jogo.
- Usar "Top Gear" ou marcas relacionadas no nome, na loja ou no material de divulgação.

## Na prática
- ROMs e material extraído ficam **fora** do repositório. O `.gitignore` ignora `*.bin`, `*.gen`, `*.smd`, `*.zip` e a pasta `referencia/` como proteção extra.
- Toda arte/áudio novo entra com autor e licença registrados em `CREDITS.md`.
- Paletas e pistas são desenhadas pela equipe a partir dos temas de cada cidade do nosso jogo.

## Identidade visual dos menus
Os menus não seguem a referência: usam a linguagem das placas de rodovia brasileiras.
- **Verde** informa, **amarelo** marca o que está escolhido, **azul** mostra o dinheiro, **vermelho** avisa e **cinza** é o que não dá para usar.
- Texto liso nas placas, sem contorno; o contorno preto fica para o que é escrito direto sobre o cenário.
- Quatro fundos: a rodovia ao entardecer (título, opções, resultado), a garagem de concreto (boxes), a oficina (elevador, talha, armário de ferramentas e mecânica) e o salão da concessionária (compra e escolha de carro), com vitrine para a rua, bandeirinhas, palco giratório e vendedor.
- Telas novas usam `UiKit.board`, `bar`, `panel` e `plate`, com o fundo de `MenuBackdrop` e, quando há um estado, o `HighwayShield` dele.
