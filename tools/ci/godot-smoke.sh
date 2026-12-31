#!/usr/bin/env bash
# Importa o projeto e roda alguns frames em modo headless.
# Falha se o Godot imprimir qualquer erro de script ou de engine.
set -euo pipefail

GODOT="${GODOT:-godot}"
PROJECT_DIR="${1:-game}"
LOG="$(mktemp)"

"$GODOT" --headless --path "$PROJECT_DIR" --import 2>&1 | tee -a "$LOG"
"$GODOT" --headless --path "$PROJECT_DIR" --fixed-fps 60 --quit-after 1050 2>&1 | tee -a "$LOG"
# (1050 frames: a abertura inteira, 15,75 s, até a tela de título.)
# Cenas jogáveis além da principal.
# (480 frames: a pré-largada, 3,3 s, a contagem e o começo da corrida.)
for scene in res://scenes/race.tscn res://scenes/test_drive.tscn res://scenes/championship.tscn; do
	"$GODOT" --headless --path "$PROJECT_DIR" "$scene" --fixed-fps 60 --quit-after 480 2>&1 | tee -a "$LOG"
done

if grep -E "SCRIPT ERROR|^ERROR|Parse Error" "$LOG"; then
	echo "::error::O Godot reportou erros (veja acima)."
	exit 1
fi
echo "Smoke test OK"
