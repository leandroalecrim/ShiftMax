class_name NameView
extends RefCounted
## Tela em que o jogador informa o próprio nome. As letras ficam numa grade, que
## serve ao controle, ao mouse e ao toque (o celular não abre o teclado do sistema);
## no computador também dá para digitar direto. O nome sai com iniciais maiúsculas,
## como o dos rivais. Vazio, o jogador continua sendo "VOCÊ".

const COLUMNS := 10
const ACTIONS: Array[String] = ["VOLTAR", "ESPAÇO", "APAGAR", "OK"]
## Teclas de baixo, na sequência das letras.
const BACK := 50
const SPACE := 51
const ERASE := 52
const OK := 53

const FIELD := Rect2(0, 36, 150, 23)  ## Centrado na tela.
const TOP := 67.0
const STEP_Y := 23.0
const KEY_H := 18.0
const ACTIONS_Y := 184.0


## Seleção depois de andar em [param dir], dando a volta nas bordas.
static func step(selected: int, dir: Vector2i) -> int:
	var rows := PlayerName.LETTERS.length() / COLUMNS
	var row := mini(selected / COLUMNS, rows)
	if row == rows:
		var action := selected - BACK
		if dir.x != 0:
			return BACK + posmod(action + dir.x, ACTIONS.size())
		var column := int((action + 0.5) * COLUMNS / ACTIONS.size())
		return (rows - 1 if dir.y < 0 else 0) * COLUMNS + column
	var col := selected % COLUMNS
	if dir.x != 0:
		return row * COLUMNS + posmod(col + dir.x, COLUMNS)
	row = posmod(row + dir.y, rows + 1)
	if row == rows:
		return BACK + col * ACTIONS.size() / COLUMNS
	return row * COLUMNS + col


## Nome depois de apertar a tecla [param key] da grade (letra, espaço ou apagar).
static func press(text: String, key: int) -> String:
	if key == ERASE:
		return text.left(-1)
	if key == SPACE:
		return PlayerName.append(text, " ")
	return (
		PlayerName.append(text, PlayerName.LETTERS[key])
		if key < PlayerName.LETTERS.length()
		else text
	)


## O evento é uma letra, espaço ou apagar do teclado do computador.
static func is_typing(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return false
	return key.keycode == KEY_BACKSPACE or (key.unicode >= 32 and key.unicode != 127)


static func typed(text: String, event: InputEventKey) -> String:
	if event.keycode == KEY_BACKSPACE:
		return press(text, ERASE)
	return PlayerName.append(text, String.chr(event.unicode))


## Desenha a tela e devolve as áreas clicáveis, na ordem das teclas.
static func draw(
	ci: CanvasItem, size: Vector2, text: String, selected: int, time: float
) -> Array[Rect2]:
	MenuBackdrop.title(ci, "SEU NOME")
	var field := FIELD
	field.position.x = floorf((size.x - field.size.x) / 2.0)
	UiKit.board(ci, field, UiKit.Sign.BLUE)
	var center := field.get_center() + Vector2(0, 5)
	var shown := Lang.proper(text)
	var width := UiKit.text_width(shown, 16) if not text.is_empty() else 0.0
	if text.is_empty():
		UiKit.label(ci, center, "VOCÊ", 16, Color(UiKit.ICE, 0.45), 0)
	else:
		UiKit.label(ci, center, shown, 16, UiKit.ICE, 0)
	if fmod(time, 0.8) < 0.5 and not text.is_empty():
		ci.draw_rect(Rect2(floorf(center.x + width / 2.0) + 1, center.y + 1, 7, 2), UiKit.YELLOW)
	var rects := _key_rects(size)
	for i in rects.size():
		var label := PlayerName.LETTERS[i] if i < PlayerName.LETTERS.length() else ACTIONS[i - BACK]
		if i < BACK and label.unicode_at(0) > 127:
			_accented_key(ci, rects[i], label, i == selected)
		else:
			UiKit.bar(ci, rects[i], label, i == selected)
	var hint := "Digite ou escolha as letras   ENTER confirma"
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), hint)
	return rects


## Letra acentuada, na fonte pequena: na grande os acentos são baixos e se confundem.
static func _accented_key(ci: CanvasItem, rect: Rect2, letter: String, selected: bool) -> void:
	var kind := UiKit.Sign.YELLOW if selected else UiKit.Sign.GREEN
	UiKit.board(ci, rect, kind)
	var at := rect.get_center() + Vector2(1, 5)
	UiKit.label(ci, at, letter, 8, UiKit.ink_on(kind), 0)


static func _key_rects(size: Vector2) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var room := minf(size.x, 340.0) - 18.0
	var left := (size.x - room) / 2.0
	var pitch := (room + 5.0) / COLUMNS
	for i in PlayerName.LETTERS.length():
		var at := Vector2(left + i % COLUMNS * pitch, TOP + i / COLUMNS * STEP_Y)
		rects.append(Rect2(at.round(), Vector2(floorf(pitch - 5.0), KEY_H)))
	pitch = (room + 5.0) / ACTIONS.size()
	for i in ACTIONS.size():
		var at := Vector2(left + i * pitch, ACTIONS_Y)
		rects.append(Rect2(at.round(), Vector2(floorf(pitch - 5.0), KEY_H)))
	return rects
