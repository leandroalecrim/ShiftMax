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
