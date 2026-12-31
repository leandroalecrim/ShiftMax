extends CanvasLayer
## Autoload `TouchControls`: botões na tela para celulares e tablets.
##
## Aparecem no primeiro toque na tela (ou com `--touch` na linha de comando)
## e somem quando um teclado ou controle é usado. Cada botão gera as mesmas
## ações do teclado do jogador 1, então menus e corrida funcionam sem código
## extra. Há dois jogos de funções:
## - menus: direcional, OK (A) e VOLTAR (B);
## - corrida: direcional (◀ ▶ volante, ▲ ▼ marchas), ACEL (A), FREIO (B),
##   NITRO (N) e START (pausa).
## Com a tela deitada os botões ficam semitransparentes por cima da estrada;
## em pé, ficam na área livre abaixo da estrada ou do menu.

const INK := Color("101018")
const FACE := Color("2b4fa8")
const FACE_HI := Color("5f8fe8")
const FACE_DOWN := Color("ffb000")
const LABEL := Color("f4f4f4")
const ALPHA_OVER := 0.55  ## Transparência dos botões por cima da estrada.
const HIT_SLACK := 1.3  ## O toque vale um pouco fora do círculo.
const HIT_SLACK_RACE := 1.6  ## Na corrida ninguém olha para o dedo: vale mais.
## Distância até as bordas de lado, onde começam os gestos do sistema.
const EDGE := 14.0
const EDGE_MENU := 6.0  ## Nos menus toca-se com calma e falta espaço.
const MENU_WIDTH := 352.0  ## Placa das listas, com uma folga.
const RACE_SIZE := 0.085  ## Raio dos botões na corrida / altura da tela.
const MENU_SIZE := 0.065  ## Raio mínimo nos menus / altura da tela.
const MENU_SIZE_MAX := 0.075  ## Raio máximo nos menus / altura da tela.
const PAD_REACH := 2.55  ## Meia largura do direcional, em raios.
const ACT_REACH := 2.32  ## Do centro dos botões de ação até a ponta do ACEL.

const MENU_ACTIONS := {
	"left": ["ui_left"],
	"right": ["ui_right"],
	"up": ["ui_up"],
	"down": ["ui_down"],
	"a": ["ui_accept"],
	"b": ["ui_cancel"],
	"n": [],
	"start": ["ui_start"],
}
const RACE_ACTIONS := {
	"left": ["p1_left"],
	"right": ["p1_right"],
	"up": ["p1_gear_up"],
	"down": ["p1_gear_down"],
	"a": ["p1_accelerate"],
	"b": ["p1_brake"],
	"n": ["p1_nitro"],
	"start": ["ui_start"],
}
const MENU_LABELS := {"a": "OK", "b": "VOLTAR", "n": "", "start": ""}
const RACE_LABELS := {"a": "ACEL", "b": "FREIO", "n": "NITRO", "start": "PAUSA"}

## Ligado pela corrida enquanto ela roda (a pausa volta aos botões de menu).
var race_mode := false
## Área da estrada na tela, para os botões ficarem fora dela com a tela em pé.
var race_rect := Rect2()
## Ligado durante a abertura: os botões somem e um toque em qualquer lugar vale
## como START.
var tap_anywhere := false
## Ligado nas telas em que se toca direto nas opções: com a tela deitada os
## botões somem, para não cobrir a lista.
var direct_touch := false
var shown := false
var forced := false  ## `--touch`: sempre visíveis (testes no computador).
## Pixels tapados pela câmera à esquerda (x) e à direita (y) da tela.
var insets := Vector2.ZERO
## Botões: id -> {"pos": Vector2, "r": float}.
var buttons := {}
var _touches := {}  ## índice do toque -> id do botão.
var _pressed := {}  ## id do botão -> ações apertadas.
var _canvas: Control


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_buttons)
	add_child(_canvas)
	forced = "--touch" in OS.get_cmdline_user_args()
	set_shown(forced or DisplayServer.is_touchscreen_available())


## Botão/gesto "voltar" do Android: pausa a corrida ou volta nos menus
## (com `quit_on_go_back` desligado, o jogo não fecha sozinho).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		tap_action("ui_start" if is_race_layout() else "ui_cancel")


## Aperta e solta [param action] de uma vez.
func tap_action(action: String) -> void:
	if not InputMap.has_action(action):
		return
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)


func set_shown(value: bool) -> void:
	shown = value
	visible = value
	if not value:
		release_all()


## Modo atual: corrida (rodando, sem pausa) ou menu.
func is_race_layout() -> bool:
	return race_mode and not get_tree().paused


func _process(_delta: float) -> void:
	visible = shown and not _is_out_of_the_way()
	if not visible:
		return
	insets = Display.side_insets()
	layout(Display.size, is_race_layout())
	_canvas.queue_redraw()


func _is_out_of_the_way() -> bool:
	return direct_touch and not Display.is_portrait()


## Posiciona os botões numa tela de [param screen] pixels.
func layout(screen: Vector2, racing: bool) -> void:
	var portrait := screen.y > screen.x
	var r: float
	var pad: Vector2
	var act: Vector2
	if portrait:
		var top := (
			race_rect.end.y
			if racing and race_rect.size.y > 0
			else Display.center_offset(screen).y + Display.BASE.y
		)
		var area := maxf(screen.y - top, 60.0)
		r = clampf(minf(screen.x * 0.085, area * 0.13), 12.0, 30.0)
		var cy := top + area * 0.55
		pad = Vector2(screen.x * 0.27, cy)
		act = Vector2(screen.x * 0.73, cy)
	else:
		var edge := EDGE if racing else EDGE_MENU
		r = screen.y * RACE_SIZE
		if not racing:
			# Nos menus o direcional cresce até encostar na lista do meio.
			var side := (screen.x - MENU_WIDTH) / 2.0 - edge - maxf(insets.x, insets.y)
			r = clampf(side / (PAD_REACH * 2.0), screen.y * MENU_SIZE, screen.y * MENU_SIZE_MAX)
		var cy := screen.y * 0.58
		pad = Vector2(insets.x + edge + r * PAD_REACH, cy)
		act = Vector2(screen.x - insets.y - edge - r * ACT_REACH, cy)
	var d := r * 1.55
	buttons = {
		"left": {"pos": pad + Vector2(-d, 0), "r": r},
		"right": {"pos": pad + Vector2(d, 0), "r": r},
		"up": {"pos": pad + Vector2(0, -d), "r": r * 0.8},
		"down": {"pos": pad + Vector2(0, d), "r": r * 0.8},
		"a": {"pos": act + Vector2(d * 0.75, 0), "r": r * 1.15},
		"b": {"pos": act + Vector2(-d * 0.75, d * 0.55), "r": r},
		"n": {"pos": act + Vector2(-d * 0.75, -d * 0.75), "r": r * 0.85},
		"start": {"pos": Vector2(screen.x / 2.0, 30.0), "r": 12.0},
	}
	if portrait:
		buttons.start.pos = Vector2(screen.x / 2.0, pad.y + d * 1.4)


## Botão sob [param pos] (ou "" se nenhum).
func button_at(pos: Vector2) -> String:
	if _is_out_of_the_way():
		return ""
	var best := ""
	var best_d := INF
	var racing := is_race_layout()
	var slack := HIT_SLACK_RACE if racing else HIT_SLACK
	for id in buttons:
		if not racing and id in ["n", "start"]:
			continue
		var b: Dictionary = buttons[id]
		var dist := pos.distance_to(b.pos)
		if dist <= b.r * slack and dist < best_d:
			best = id
			best_d = dist
	return best


func _input(event: InputEvent) -> void:
	if tap_anywhere and event is InputEventScreenTouch:
		if event.pressed:
			set_shown(true)
			tap_action("ui_start")
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if not shown:
			set_shown(true)
			layout(Display.size, is_race_layout())
		_touch(event.index, event.position, event is InputEventScreenDrag or event.pressed)
		get_viewport().set_input_as_handled()
	elif shown and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		# Toque emulado pelo mouse (testes no computador).
		if not event.device == InputEvent.DEVICE_ID_EMULATION:
			_touch(-1, event.position, event.pressed)
	elif shown and not forced and (event is InputEventKey or event is InputEventJoypadButton):
		if event.is_pressed() and not event.is_echo():
			set_shown(false)


func _touch(index: int, pos: Vector2, down: bool) -> void:
	var old: String = _touches.get(index, "")
	var now := button_at(pos) if down else ""
	if now == old:
		return
	if old != "":
		_touches.erase(index)
		if not old in _touches.values():
			press(old, false)
	if now != "":
		_touches[index] = now
		press(now, true)


## Aperta ou solta as ações do botão [param id].
func press(id: String, down: bool) -> void:
	var actions: Array
	if down:
		actions = (RACE_ACTIONS if is_race_layout() else MENU_ACTIONS).get(id, [])
		_pressed[id] = actions
	else:
		actions = _pressed.get(id, [])
		_pressed.erase(id)
	for action in actions:
		if not InputMap.has_action(action):
			continue
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		ev.strength = 1.0 if down else 0.0
		Input.parse_input_event(ev)


func release_all() -> void:
	for id in _pressed.keys():
		press(id, false)
	_touches.clear()


func _draw_buttons() -> void:
	if tap_anywhere:
		return
	var racing := is_race_layout()
	var over := racing and not Display.is_portrait()
	var alpha := ALPHA_OVER if over else 1.0
	var labels := RACE_LABELS if racing else MENU_LABELS
	for id in buttons:
		if not racing and id in ["n", "start"]:
			continue
		var b: Dictionary = buttons[id]
		var pos: Vector2 = b.pos.round()
		var r: float = roundf(b.r)
		var down := _pressed.has(id)
		if id == "start":
			_draw_start(pos, labels.start, down, alpha)
			continue
		_canvas.draw_circle(pos + Vector2(0, 2), r + 1, Color(INK, alpha * 0.8))
		_canvas.draw_circle(pos, r + 1, Color(INK, alpha))
		_canvas.draw_circle(pos, r, Color(FACE_DOWN if down else FACE, alpha))
		if not down:
			_canvas.draw_circle(pos + Vector2(0, -r * 0.25), r * 0.7, Color(FACE_HI, alpha * 0.35))
		match id:
			"left", "right", "up", "down":
				_arrow(pos, id, r * 0.45, Color(LABEL, alpha))
			_:
				var text: String = labels.get(id, "")
				PixelFont.draw_outlined(
					_canvas, pos + Vector2(0, 3), text, 8, Color(LABEL, alpha), 0
				)


## START é uma barrinha, como nos controles de verdade.
func _draw_start(pos: Vector2, text: String, down: bool, alpha: float) -> void:
	var rect := Rect2(pos - Vector2(20, 6), Vector2(40, 12))
	_canvas.draw_rect(rect.grow(1), Color(INK, alpha))
	_canvas.draw_rect(rect, Color(FACE_DOWN if down else FACE, alpha))
	PixelFont.draw_outlined(_canvas, pos + Vector2(0, 3), text, 8, Color(LABEL, alpha), 0)


func _arrow(c: Vector2, dir: String, s: float, color: Color) -> void:
	var v := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}
	var f: Vector2 = v[dir]
	var side := Vector2(-f.y, f.x)
	var pts := PackedVector2Array(
		[c + f * s, c - f * s * 0.6 + side * s, c - f * s * 0.6 - side * s]
	)
	_canvas.draw_colored_polygon(pts, color)
