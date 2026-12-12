# Projeto Godot

Abra esta pasta (`game/`) no **Godot 4.6+** (Project Manager → Import → `project.godot`).

- `scenes/main_menu.tscn` (principal): título, campeonato, corrida rápida (pista, clima, 1 ou 2 jogadores, carro e câmbio) e opções.
- `scenes/championship.tscn`: telas do campeonato entre as corridas.
- `scenes/race.tscn`: corrida contra rivais, com tela dividida em 2 jogadores.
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
| Confirmar / correr de novo | Enter | Enter | A / Menu | ✕ / Options |
| Voltar (menus) | Esc | Esc | B | ○ |
| Pausar a corrida | Esc / Enter | Esc / Enter | Menu | Options |

Atalhos de teste: **T** alterna câmbio automático/manual do jogador 1; **F3** mostra FPS e custo por quadro; **F4** troca o clima na corrida rápida.

As opções (volume, câmbio de cada jogador, vibração, tela cheia e **troca de teclas e botões** por jogador, em Opções → Controles) ficam em `user://settings.json` (autoload `Settings`).

As ações são registradas em código por `scripts/input/input_setup.gd` (autoload `InputSetup`).
