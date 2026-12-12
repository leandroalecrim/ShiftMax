# 04 - Marcos (roadmap)

Cada marco termina com uma **release** na `main` (tag SemVer) e uma build jogável quando houver código.

| Marco | Nome | Objetivo / critério de pronto | Versão |
|---|---|---|---|
| **M0** | Fundação | Repositório, GitFlow, docs, projeto Godot vazio, CI básica | `v0.1.0` |
| **M1** | Estrada que anda | Pista de teste com curvas e morros; carro controlável com nitro; 60 FPS | `v0.2.0` |
| **M2** | Primeira corrida | 1 pista completa com rivais de IA, voltas, chegada, HUD | `v0.3.0` |
| **M3** | Duelo no sofá | Tela dividida 2P estável | `v0.4.0` |
| **M4** | Volta ao mundo | Campeonato com 16 regiões × 4 pistas, pontos, prêmios, oficina, checkpoints | `v0.5.0` |
| **M5** | Ambientação | Clima e pneus, temas por região, música e efeitos originais, título, menus, opções e escolha de carro | `v0.8.0` |
| **M6** | Lançamento | Balanceamento, polimento, builds Windows/Linux/Web | `v1.0.0` |

## Ordem e dependências
```
M0 → M1 → M2 → M3
            ↘ M4 → M5 → M6
```
M3 e M4 podem andar em paralelo depois do M2.

## Ritmo sugerido
Sprints de 2 semanas; cada marco de M1 a M4 cabe em 1–2 sprints para uma pessoa em meio período.
