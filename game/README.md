# Projeto Godot

Abra esta pasta (`game/`) no **Godot 4.6+** (Project Manager → Import → `project.godot`).

- `scenes/race.tscn` (principal): corrida rápida contra 19 rivais.
- `scenes/test_drive.tscn`: treino livre, sem rivais.

- Resolução interna 320×224, escala inteira, filtro *nearest* (pixel art).
- Renderizador *Compatibility* (roda em máquinas modestas e na Web).
- Física a 60 Hz.

Estrutura descrita em [`docs/06-arquitetura.md`](../docs/06-arquitetura.md).

## Controles (jogador 1)

| Ação | Teclado | Controle |
|---|---|---|
| Acelerar | ↑ ou X | A / gatilho direito |
| Frear | ↓ ou Z | X / gatilho esquerdo |
| Virar | ← → | analógico esquerdo / direcional |
| Nitro | Espaço ou C | B |
| Marcha +/− (modo manual) | S / A | RB / LB |
| Alternar automático/manual (teste) | T | — |
| Correr de novo (tela de resultado) | Enter | — |

As ações são registradas em código por `scripts/input/input_setup.gd` (autoload `InputSetup`).
