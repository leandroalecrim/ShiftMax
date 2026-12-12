# Projeto Godot

Abra esta pasta (`game/`) no **Godot 4.6+** (Project Manager → Import → `project.godot`).

- `scenes/mode_select.tscn` (principal): escolha de 1 ou 2 jogadores.
- `scenes/race.tscn`: corrida rápida contra rivais, com tela dividida em 2 jogadores.
- `scenes/test_drive.tscn`: treino livre, sem rivais.

- Resolução interna 320×224, escala inteira, filtro *nearest* (pixel art).
- Renderizador *Compatibility* (roda em máquinas modestas e na Web).
- Física a 60 Hz.

Estrutura descrita em [`docs/06-arquitetura.md`](../docs/06-arquitetura.md).

## Controles

Controles de **Xbox**, **PlayStation** e outros compatíveis funcionam sem configuração (mapeamento padrão do Godot/SDL). Com 2 jogadores, cada um usa um controle, na ordem de conexão; se houver só um controle, ele fica com o jogador 2 e o jogador 1 usa as setas. Os controles vibram nas batidas.

| Ação | Jogador 1 (teclado) | Jogador 2 (teclado) | Xbox | PlayStation |
|---|---|---|---|---|
| Acelerar | ↑ | W | A / RT | ✕ / R2 |
| Frear | ↓ | S | X / LT | □ / L2 |
| Virar | ← → | A D | analógico esquerdo / direcional | analógico esquerdo / direcional |
| Nitro | Espaço / Shift direito | Shift esquerdo | B | ○ |
| Marcha + / − (manual) | . / , | E / Q | RB / LB | R1 / L1 |
| Confirmar / correr de novo | Enter | Enter | Menu | Options |
| Voltar à seleção | Esc | Esc | — | — |

Atalhos de teste: **T** alterna câmbio automático/manual do jogador 1; **F3** mostra FPS e custo por quadro.

As ações são registradas em código por `scripts/input/input_setup.gd` (autoload `InputSetup`).
