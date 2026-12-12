# Shift Max

Jogo de corrida arcade **original**, em pseudo-3D, com campeonato por países, tela dividida para 2 jogadores, prêmios em dinheiro, upgrades e nitro.

As mecânicas são inspiradas nos clássicos de corrida dos consoles 16-bit (referência principal: *Top Gear 2*, Mega Drive). **Nome, arte, música, sons, pistas e código são criados do zero.** Veja [docs/05-referencia-e-originalidade.md](docs/05-referencia-e-originalidade.md).

## Documentação

| Documento | Conteúdo |
|---|---|
| [01 - Visão](docs/01-visao.md) | Conceito, público, pilares e escopo |
| [02 - Mecânicas](docs/02-mecanicas.md) | Regras de corrida, campeonato, economia, upgrades |
| [03 - Backlog](docs/03-backlog.md) | Épicos e histórias iniciais priorizadas |
| [04 - Marcos](docs/04-marcos.md) | Roadmap por marcos (M0 a M6) |
| [05 - Referência e originalidade](docs/05-referencia-e-originalidade.md) | O que pode e o que não pode vir da referência |
| [06 - Arquitetura](docs/06-arquitetura.md) | Engine, estrutura de pastas e decisões técnicas |
| [CONTRIBUTING](CONTRIBUTING.md) | GitFlow, commits, PRs e versionamento |

## Stack (proposta)

- **Engine:** Godot 4.6+ (GDScript) — gratuita, exporta para Windows/Linux/macOS/Web, suporte nativo a múltiplos viewports (tela dividida) e controles locais.
- **Renderização da estrada:** pseudo-3D por segmentos (projeção de faixas horizontais), desenhada em 2D.
- **Resolução interna:** 320×224 escalada (pixel art), estética 16-bit.

## Status

Fase **M0 – Fundação** (documentação e estrutura). Nenhum código de jogo ainda.
