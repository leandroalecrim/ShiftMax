class_name ReplayView
extends RefCounted
## Tela REPETIR: os 16 estados na ordem da campanha. Os já vencidos podem ser
## corridos de novo; os outros ficam cinza.

const COLUMNS := 4
const CELL := Vector2(70, 20)
const STEP_Y := 25.0
const TOP := 40.0


## Seleção depois de andar em [param dir]. O índice seguinte ao do último
## estado é o botão de baixo.
static func step(selected: int, dir: Vector2i, count := 16) -> int:
	if selected >= count:
		if dir.y == 0:
			return selected
		return 0 if dir.y > 0 else count - COLUMNS
	if dir.x != 0:
		var row := selected / COLUMNS * COLUMNS
		return row + wrapi(selected - row + dir.x, 0, COLUMNS)
	var next := selected + dir.y * COLUMNS
	return next if next >= 0 and next < count else count


## No meio de uma repetição, o botão de baixo larga ela e volta à campanha
## (se ainda houver campanha a correr).
static func returns_to_campaign(career: CareerState) -> bool:
	return Replay.active(career) and not bool(career.campaign.champion)


## Desenha a tela e devolve as áreas clicáveis, na ordem da seleção.
static func draw(
	ci: CanvasItem, size: Vector2, career: CareerState, champ: Championship, selected: int
) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var done := Replay.states(career, champ)
	MenuBackdrop.title(ci, "REPETIR CAMPEONATO")
	var gap := (size.x - 18.0 - CELL.x * COLUMNS) / (COLUMNS - 1)
	for i in career.route.size():
		var at := Vector2(9 + i % COLUMNS * (CELL.x + gap), TOP + i / COLUMNS * STEP_Y)
		var rect := Rect2(at.round(), CELL)
		rects.append(rect)
		var id := career.route[i]
		UiKit.bar(ci, rect, id.to_upper(), i == selected, id in done)
		if i == selected and not id in done:
			ci.draw_rect(rect.grow(1), UiKit.YELLOW, false, 2.0)
	var box := Rect2(9, 143, size.x - 18, 46)
	if selected < career.route.size():
		var id := career.route[selected]
		_draw_state(ci, box, champ.region(champ.index_of(id)), id in done)
	var label := "VOLTAR"
	if returns_to_campaign(career):
		label = "VOLTAR À CAMPANHA"
	elif career.champion:
		label = "MENU PRINCIPAL"
	var button := Rect2(size.x / 2 - 75, 195, 150, 14)
	rects.append(button)
	UiKit.bar(ci, button, label, selected >= career.route.size())
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "↑↓ escolhe   ENTER confirma")
	return rects


## Placa do estado escolhido: nome e cidades, ou o que falta para liberar.
static func _draw_state(ci: CanvasItem, box: Rect2, state: Dictionary, done: bool) -> void:
	UiKit.board(ci, box, UiKit.Sign.GREEN if done else UiKit.Sign.ASPHALT)
	HighwayShield.draw(ci, box.position + Vector2(29, 23), String(state.id))
	var x := box.position.x + 58
	UiKit.label(ci, Vector2(x, box.position.y + 13), Championship.label_of(state), 8, UiKit.YELLOW)
	var lines: Array[String] = ["Conclua este estado na campanha", "para poder repetir."]
	if done:
		var cities: Array = state.races.map(func(r: Dictionary) -> String: return String(r.name))
		lines.assign([", ".join(cities.slice(0, 2)) + ",", ", ".join(cities.slice(2))])
	for i in lines.size():
		UiKit.label(ci, Vector2(x, box.position.y + 26 + i * 11), lines[i], 8, UiKit.ICE)
