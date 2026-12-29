class_name GarageView
extends RefCounted
## Desenho da oficina do campeonato; a navegação fica no [GarageMenu] e o
## cenário, na [Workshop]. À esquerda, o armário de ferramentas: cada gaveta é
## um serviço, com o nível e o preço da peça, e a escolhida sai para fora. À
## direita, a peça (já no próximo nível) pendurada na talha, a placa com o que
## ela melhora, o carro do jogador no elevador, com o lugar da peça marcado, e
## a mecânica, que explica cada serviço num balão. Embaixo, o botão com o que
## confirmar faz. O mouse escolhe a gaveta ou a cor com um clique e compra só
## no botão.

const PARTS_PATH := "res://assets/ui/parts.png"  ## tools/art/make_parts.py
const PARTS_META := "res://data/part_sprites.json"
const SIDE_PATH := "res://assets/sprites/car_side.png"  ## tools/art/make_car_sides.py
const SIDE_FRAME := Vector2(300, 92)
const SIDE_ANCHOR := Vector2(215, 80)  ## Eixo traseiro no chão, dentro do quadro.

const WIDE_STAGE := 210.0  ## Largura a partir da qual sobra parede ao lado da placa.
const INFO_MAX_W := 92.0

const LIST := Rect2(9, 36, 144, 15)  ## Primeira gaveta do armário.
const ROW_STEP := 17.0
const PIPS_X := 80.0  ## Onde começam os quadradinhos de nível na linha.
const PULL := 5.0  ## Quanto a gaveta escolhida sai do armário.
const DENIED_TIME := 0.6  ## Segundos do botão em vermelho.
const REFUSED_TIME := 2.0  ## Segundos do balão de quem não tem dinheiro.
const WORK_TIME := 1.6  ## Segundos da mecânica trabalhando depois da compra.
const LIFT_TIME := 0.9  ## Segundos do elevador subindo ao entrar.
const SWAP_TIME := 0.22  ## Segundos da peça descendo e da gaveta abrindo.
const SMOKE_DAMAGE := 0.3  ## Dano a partir do qual o carro solta fumaça.
const STATS := {
	"engine": "FORÇA",
	"gearbox": "ARRANCADA",
	"dry_tires": "ADERÊNCIA",
	"wet_tires": "ADERÊNCIA",
	"nitro": "CARGAS",
	"body": "DANO",
}

const HINTS := {
	"engine": "Corre e arranca mais",
	"gearbox": "Arrancada mais forte",
	"dry_tires": "Mais aderência no seco",
	"wet_tires": "Mais aderência na chuva",
	"nitro": "Mais cargas por corrida",
	"body": "Menos dano nas batidas",
	"paint": "Só muda a aparência",
	"repair": "Dano reduz a velocidade",
}

var menu: GarageMenu
var _denied := 0.0
var _refused := 0.0
var _work := 0.0
var _swap := 0.0  ## Tempo desde que a gaveta foi aberta.
var _shown := 0  ## Gaveta que está aberta.
var _time := 0.0
var _parts_meta := {}
var _row_rects: Array[Rect2] = []
var _color_rects: Array[Rect2] = []  ## Só enquanto a cartela está na tela.
var _action_rect := Rect2()


func _init(p_menu: GarageMenu) -> void:
	menu = p_menu


func tick(delta: float) -> void:
	_time += delta
	_swap += delta
	_denied = maxf(0.0, _denied - delta)
	_refused = maxf(0.0, _refused - delta)
	_work = maxf(0.0, _work - delta)
	if menu.row != _shown:
		_shown = menu.row
		_swap = 0.0
		_refused = 0.0
		_work = 0.0


## Compra recusada: o botão fica vermelho por um instante.
func deny() -> void:
	_denied = DENIED_TIME
	_refused = REFUSED_TIME
	_work = 0.0


## Compra feita: a mecânica põe a mão na massa.
func work() -> void:
	_work = WORK_TIME
	_refused = 0.0


## O que a mecânica diz sobre a gaveta aberta.
func pitch() -> String:
	var id := menu.row_id()
	if _work > 0.0:
		return "Pronto, ficou no capricho!"
	if id == GarageMenu.BACK:
		return "Boa corrida!"
	if id == GarageMenu.TIRES:
		var text := (
			"Pode parar de chover: %d%%"
			if Weather.is_wet(menu.weather())
			else "Chance de chover: %d%%"
		)
		return Lang.t(text) % roundi(menu.change_odds() * 100)
	if id != GarageMenu.PAINT and menu.price() < 0:
		return "Está tudo em ordem aqui" if id == GarageMenu.REPAIR else "Melhor que isso não tem"
	if _refused > 0.0 and menu.price() > menu.career.money:
		return "Com esse saldo não dá"
	return String(HINTS.get(id, ""))


## Clique em [param at] (coordenadas do conteúdo): na lista e na cartela só
## escolhe (VOLTAR sai); no botão, confirma.
func click(at: Vector2) -> GarageMenu.Result:
	if _action_rect.grow(2).has_point(at):
		return menu.confirm()
	for i in _color_rects.size():
		if _color_rects[i].grow(1).has_point(at):
			menu.open_colors()
			menu.color = i
			return GarageMenu.Result.NONE
	for i in _row_rects.size():
		if _row_rects[i].grow(1).has_point(at):
			menu.select(i)
			if menu.row_id() == GarageMenu.BACK:
				return GarageMenu.Result.BACK
			break
	return GarageMenu.Result.NONE


## Efeito do nível [param level] da peça [param id], como o jogador lê.
static func effect(catalog: Upgrades, id: String, level: int) -> String:
	var value := catalog.value(id, level)
	match id:
		"nitro":
			return Lang.t("%d cargas") % int(value)
		"body":
			return "-%d%%" % roundi(value * 100.0) if value > 0.0 else "0%"
	var gain := roundi((value - 1.0) * 100.0)
	return "+%d%%" % gain if gain > 0 else "0%"


# --- Desenho ---------------------------------------------------------------


func draw(ci: CanvasItem, size: Vector2) -> void:
	var left := LIST.end.x + 9
	var stage := Rect2(left, 32, size.x - 9 - left, 158)
	var wide := stage.size.x >= WIDE_STAGE
	var hook_x := stage.position.x + (42.0 if wide else 38.0)
	var info := Rect2(hook_x + 38, 37, 0, 66)
	info.size.x = minf(stage.end.x - info.position.x, INFO_MAX_W)
	_draw_objects(ci, size, info.end.x)
	_draw_car(ci, stage)
	_draw_hanging(ci, hook_x)
	_draw_list(ci)
	_color_rects.clear()
	match menu.row_id():
		GarageMenu.REPAIR:
			_draw_info(ci, info, "DANO", "%d%%" % roundi(menu.career.damage * 100), "")
		GarageMenu.TIRES:
			_draw_tires(ci, info)
		GarageMenu.PAINT:
			_draw_paint(ci, info)
		GarageMenu.BACK:
			pass
		_:
			_draw_part(ci, info)
	_draw_mechanic(ci, stage)
	_draw_action(ci, stage)
	MenuBackdrop.title(ci, "OFICINA")
	UiKit.money_sign(ci, size.x - 9, 7, CarPicker.money(menu.career.money))
	var hint := "↑↓ escolhe   ENTER confirma   ESC volta aos boxes"
	if TouchControls.shown:
		hint = "Toque na opção e depois no botão"
	elif menu.picking:
		hint = "←→↑↓ escolhe a cor   ENTER pinta   ESC volta à lista"
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 5), hint)


## O que enche a oficina: na tela 4:3, só o que cabe entre as placas; nas
## largas, mais coisas nas sobras dos lados.
func _draw_objects(ci: CanvasItem, size: Vector2, info_end: float) -> void:
	var floor_y := Workshop.FLOOR_Y
	if size.x - info_end > 60.0:
		Workshop.prop(ci, "tools", Vector2(info_end + 5, 42))
		Workshop.standing(ci, "drum", Vector2(size.x - 13, floor_y + 11))
	Workshop.standing(ci, "tires", Vector2(-20, floor_y + 12))
	Workshop.standing(ci, "drum", Vector2(-50, floor_y + 9))
	Workshop.standing(ci, "bench", Vector2(-100, floor_y + 10))
	Workshop.prop(ci, "tools", Vector2(-130, 46))
	Workshop.prop(ci, "extinguisher", Vector2(-24, 56))
	Workshop.standing(ci, "bench", Vector2(size.x + 40, floor_y + 10))
	Workshop.prop(ci, "extinguisher", Vector2(size.x + 14, 56))
	Workshop.standing(ci, "tires", Vector2(size.x + 92, floor_y + 12))


func _draw_list(ci: CanvasItem) -> void:
	var last := (menu.rows.size() - 1) * ROW_STEP
	Workshop.cabinet(ci, LIST.grow_individual(0, 0, 0, last))
	_row_rects.clear()
	for i in menu.rows.size():
		var rect := Rect2(LIST.position + Vector2(0, i * ROW_STEP), LIST.size)
		if i == menu.row:
			rect.position.x += roundf(PULL * minf(_swap / SWAP_TIME, 1.0))
		_row_rects.append(rect)
		if i != menu.row:
			_draw_row(ci, rect, menu.rows[i], false)
	# Por último, para a borda não ficar embaixo da gaveta vizinha.
	_draw_row(ci, _row_rects[menu.row], menu.row_id(), true)


## Gaveta do armário: puxador, nome, níveis (ou dano, ou cor) e preço da próxima compra.
func _draw_row(ci: CanvasItem, rect: Rect2, id: String, selected: bool) -> void:
	var kind := UiKit.Sign.YELLOW if selected else UiKit.Sign.GREEN
	UiKit.board(ci, rect, kind, true)
	var pull := Rect2(rect.position + Vector2(4, 3), Vector2(3, 9))
	ci.draw_rect(pull.grow(1), UiKit.INK)
	ci.draw_rect(pull, MenuBackdrop.STEEL_LIGHT)
	ci.draw_rect(Rect2(pull.end.x - 1, pull.position.y, 1, 9), MenuBackdrop.STEEL)
	var ink := UiKit.ink_on(kind)
	var base := rect.position.y + 11
	UiKit.label(ci, Vector2(rect.position.x + 11, base), menu.row_name(id), 8, ink)
	var mark := Vector2(rect.position.x + PIPS_X, rect.position.y + 6)
	var right := Vector2(rect.end.x - 6, base)
	var career := menu.career
	if id == GarageMenu.PAINT:
		var body := Paints.color_of(menu.paint_id(), career.car_id)
		ci.draw_rect(Rect2(right.x - 17, rect.position.y + 3, 17, 9), UiKit.INK)
		ci.draw_rect(Rect2(right.x - 16, rect.position.y + 4, 15, 7), body)
		return
	if id == GarageMenu.BACK:
		return
	if id == GarageMenu.TIRES:
		var value := ink if selected else UiKit.YELLOW
		UiKit.label(ci, Vector2(mark.x, base), _tire_name(), 8, value)
		if not menu.tires_swapped:
			UiKit.label(ci, right, "AUTO", 8, ink, 1)
		return
	if menu.is_part(id):
		_draw_pips(ci, mark, id, selected)
	else:
		var damage := "%d%%" % roundi(career.damage * 100)
		UiKit.label(ci, Vector2(mark.x, base), damage, 8, ink if selected else UiKit.YELLOW)
	var price := menu.price(id)
	# O que o dinheiro não paga fica apagado.
	var color := ink if price <= career.money else Color(ink, 0.55)
	UiKit.label(ci, right, "✓" if price < 0 else CarPicker.money(price), 8, color, 1)


## Um traço por nível à venda, como a faixa da pista; os comprados acendem.
func _draw_pips(ci: CanvasItem, at: Vector2, id: String, selected: bool) -> void:
	var on := UiKit.INK if selected else UiKit.YELLOW
	var off := UiKit.YELLOW_DARK if selected else UiKit.GREEN_DARK
	for k in menu.catalog.max_level(id):
		var bought := k < menu.career.upgrade_level(id)
		ci.draw_rect(Rect2(at + Vector2(k * 6, 0), Vector2(4, 3)), on if bought else off)


## O carro do jogador no elevador, que sobe ao entrar na oficina, com o lugar
## da peça marcado e o efeito do último serviço.
func _draw_car(ci: CanvasItem, stage: Rect2) -> void:
	var id := menu.row_id()
	var car_id := menu.career.car_id
	var x := _car_x(stage)
	Workshop.light(ci, x, 84, Workshop.GROUND_Y)
	var up := smoothstep(0.0, 1.0, minf(_time / LIFT_TIME, 1.0))
	var rise := roundf(lerpf(9.0, Workshop.LIFT_HEIGHT, up))
	var ground := Workshop.lift(ci, Vector2(x, Workshop.GROUND_Y), rise)
	var body := Paints.color_of(menu.paint_id(), car_id)
	Workshop.car(ci, ground, car_id, body)
	if menu.career.damage >= SMOKE_DAMAGE:
		var motor := Workshop.spots(car_id, "engine")[0]
		Workshop.smoke(ci, ground + Vector2(motor.get_center().x, motor.position.y + 5), _time)
	var spots := Workshop.spots(car_id, id)
	var done := 1.0 - _work / WORK_TIME
	if _work > 0.0 and id == GarageMenu.PAINT:
		Workshop.spray(ci, ground, body, done)
	for spot in spots:
		spot.position += ground
		if _work > 0.0:
			Workshop.sparks(ci, spot.get_center(), done)
		elif fmod(_time, 1.0) < 0.75:
			Workshop.brackets(ci, spot)


## Meio do carro: na tela 4:3, encostado à direita.
func _car_x(stage: Rect2) -> float:
	return roundf(minf((stage.position.x + 26 + stage.end.x) / 2.0, stage.end.x - 71))


## A mecânica na frente do carro e o balão com a explicação.
func _draw_mechanic(ci: CanvasItem, stage: Rect2) -> void:
	var feet := Vector2(maxf(stage.position.x + 13, _car_x(stage) - 80), Workshop.GROUND_Y + 2)
	var pose := Workshop.Pose.QUIET
	if _work > 0.0:
		pose = Workshop.Pose.WORK_UP if fmod(_time, 0.24) < 0.12 else Workshop.Pose.WORK_DOWN
	elif _swap < 1.6 and fmod(_time, 0.3) < 0.15:
		pose = Workshop.Pose.TALKING
	Workshop.mechanic(ci, feet, pose)
	var text := pitch()
	var center := Vector2(stage.position.x + UiKit.text_width(text, 8) / 2.0 + 7, 114)
	Showroom.speech(ci, center, text, feet.x + 2, UiKit.INK, true)


## Botão com o que confirmar faz agora, ou por que não dá.
func _draw_action(ci: CanvasItem, stage: Rect2) -> void:
	var action := menu.action()
	var width := minf(stage.size.x - 6, 180.0)
	_action_rect = Rect2(
		Vector2(stage.get_center().x - width / 2.0, stage.end.y).round(), Vector2(width, 19)
	)
	if _denied > 0.0:
		UiKit.board(ci, _action_rect, UiKit.Sign.RED)
		var at := Vector2(_action_rect.get_center().x, _action_rect.position.y + 14)
		UiKit.label(ci, at, action[0], 16, UiKit.ICE, 0)
	else:
		UiKit.bar(ci, _action_rect, action[0], action[1], action[1])


## A linha escolhida pendurada na talha, descendo a cada troca.
func _draw_hanging(ci: CanvasItem, x: float) -> void:
	var drop := 1.0 - minf(_swap / SWAP_TIME, 1.0)
	x += roundf(sin(_time * 1.6) * 1.4)
	var y := 38.0 - roundf(drop * drop * 10.0)
	Workshop.hoist(ci, x, y)
	var id := menu.row_id()
	match id:
		GarageMenu.BACK:
			pass
		GarageMenu.REPAIR:
			UiKit.icon(ci, "repair", Vector2(x - 24, y + 13), 2)
		GarageMenu.TIRES:
			var kind := "wet_tires" if menu.rain_tires() else "dry_tires"
			_part(ci, kind, menu.career.upgrade_level(kind), Vector2(x, y + 38), 2)
		GarageMenu.PAINT:
			var at := Vector2(x - 13, y + 14)
			Workshop.prop(ci, "bucket", at)
			var color := Paints.color_of(menu.paint_id(), menu.career.car_id)
			Workshop.prop(ci, "paint", at, color)
		_:
			var next := mini(menu.career.upgrade_level(id) + 1, menu.catalog.max_level(id))
			_part(ci, id, next, Vector2(x, y + 38), 2)


## Placa ao lado da talha: nome, valor grande e quanto a peça melhora.
func _draw_info(
	ci: CanvasItem, rect: Rect2, title: String, value: String, gain: String, stat := ""
) -> void:
	UiKit.board(ci, rect)
	var x := rect.position.x + 7
	var right := rect.end.x - 5
	var room := right - x
	var y := rect.position.y
	var name := menu.row_name(menu.row_id())
	var big := UiKit.text_width(name, 16) <= room
	var names := _wrap(name, INF if big else room)
	for i in names.size():
		# Nome comprido na placa estreita: duas linhas miúdas.
		var at := Vector2(x, y + (17 if names.size() == 1 else 11 + i * 9))
		UiKit.label(ci, at, names[i], 16 if big else 8, UiKit.ICE)
	ci.draw_rect(Rect2(x, y + 22, room, 1), UiKit.ICE)
	UiKit.label(ci, Vector2(x, y + 36), title, 8, UiKit.ICE)
	# Na tela 4:3 a placa é estreita: o valor pode não caber ao lado.
	var beside := UiKit.text_width(title, 8) + UiKit.text_width(value, 16) + 2 <= room
	if not beside and gain.is_empty():
		UiKit.label(ci, Vector2(right, y + 54), value, 16, UiKit.YELLOW, 1)
	else:
		var size := 16 if beside else 8
		UiKit.label(ci, Vector2(right, y + 37), value, size, UiKit.YELLOW, 1)
	if gain.is_empty():
		return
	if UiKit.text_width(gain, 8) > room:
		gain = gain.replace(" → ", "→")
	UiKit.label(ci, Vector2(x, y + 48), stat, 8, UiKit.MIST)
	UiKit.label(ci, Vector2(right, y + 59), gain, 8, UiKit.YELLOW, 1)


func _tire_name() -> String:
	return "CHUVA" if menu.rain_tires() else "SECO"


## Pneu montado para a próxima corrida, e se foi o jogo ou o jogador que escolheu.
func _draw_tires(ci: CanvasItem, rect: Rect2) -> void:
	UiKit.board(ci, rect)
	var at := rect.position + Vector2(7, 0)
	var room := rect.size.x - 12
	UiKit.label(ci, at + Vector2(0, 17), menu.row_name(GarageMenu.TIRES), 8, UiKit.ICE)
	ci.draw_rect(Rect2(at + Vector2(0, 22), Vector2(room, 1)), UiKit.ICE)
	UiKit.label(ci, at + Vector2(0, 39), _tire_name(), 16, UiKit.YELLOW)
	var note := Lang.t("Só nesta corrida" if menu.tires_swapped else "Automático")
	var lines := _wrap(note, room)
	for i in lines.size():
		UiKit.label(ci, at + Vector2(0, 50 + i * 9), lines[i], 8, UiKit.MIST)


## Quebra [param text] em linhas de até [param width] pixels.
func _wrap(text: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var line := ""
	for word in text.split(" ", false):
		var longer := word if line.is_empty() else line + " " + word
		if UiKit.text_width(longer, 8) > width and not line.is_empty():
			lines.append(line)
			longer = word
		line = longer
	lines.append(line)
	return lines


func _draw_part(ci: CanvasItem, info: Rect2) -> void:
	var id := menu.row_id()
	var level := menu.career.upgrade_level(id)
	var next := mini(level + 1, menu.catalog.max_level(id))
	var levels := str(level) if next == level else "%d→%d" % [level, next]
	var gain := effect(menu.catalog, id, level)
	if next != level:
		var unit := Lang.t("%d cargas").trim_prefix("%d")
		gain = "%s → %s" % [gain.trim_suffix(unit), effect(menu.catalog, id, next)]
		gain = gain.trim_suffix(unit)
	_draw_info(ci, info, "NÍVEL", levels, gain, Lang.t(String(STATS.get(id, ""))))


## Pintura: a cartela de cores na placa ao lado; a lata na talha e o carro no
## elevador já aparecem com a cor escolhida.
func _draw_paint(ci: CanvasItem, info: Rect2) -> void:
	UiKit.board(ci, info)
	var inner := info.grow_individual(-7, -6, -7, -15)
	var ids := Paints.ids()
	var cols := GarageMenu.PAINT_COLS
	var lines := ceilf(ids.size() / float(cols))
	var gap := 2.0
	var cell := Vector2(
		floorf((inner.size.x - gap * (cols - 1)) / cols),
		floorf((inner.size.y - gap * (lines - 1)) / lines)
	)
	for i in ids.size():
		var at := Vector2(i % cols, i / cols) * (cell + Vector2(gap, gap))
		var rect := Rect2(inner.position + at, cell)
		_color_rects.append(rect)
		var used := ids[i] == Dealer.paint_of(menu.career)
		_swatch(ci, rect, ids[i], menu.picking and i == menu.color, used)
	var name_at := Vector2(info.get_center().x, info.end.y - 5)
	UiKit.label(ci, name_at, Paints.name_of(menu.paint_id()), 8, UiKit.ICE, 0)


## Uma cor da cartela, com brilho em cima, sombra embaixo e ✓ na atual.
func _swatch(ci: CanvasItem, rect: Rect2, paint: String, selected: bool, used: bool) -> void:
	var body := Paints.color_of(paint, menu.career.car_id)
	var edge := UiKit.YELLOW if fmod(_time, 0.5) < 0.35 else UiKit.ICE
	if selected:
		ci.draw_rect(rect.grow(1), edge)
	ci.draw_rect(rect, body)
	ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), body.lerp(Color.WHITE, 0.3))
	ci.draw_rect(
		Rect2(rect.position.x, rect.end.y - 2, rect.size.x, 2), body * Color(0.7, 0.7, 0.7)
	)
	if used:
		var mark := Vector2(rect.get_center().x, rect.position.y + 10)
		PixelFont.draw_outlined(ci, mark, "✓", 8, UiKit.ICE, 0)


## Ilustração da peça [param id] no nível [param level], centrada.
func _part(ci: CanvasItem, id: String, level: int, center: Vector2, scale: int) -> void:
	if _parts_meta.is_empty():
		_parts_meta = JSON.parse_string(FileAccess.get_file_as_string(PARTS_META))
	var rows: Dictionary = _parts_meta.get("rows", {})
	if not rows.has(id):
		UiKit.icon(ci, id, center - Vector2(12, 12) * scale, scale)
		return
	var frame := Vector2(_parts_meta.frame[0], _parts_meta.frame[1])
	var col := mini(level, int(_parts_meta.levels) - 1)
	var src := Rect2(Vector2(col, int(rows[id])) * frame, frame)
	var dest := Rect2((center - frame * scale / 2.0).round(), frame * scale)
	ci.draw_texture_rect_region(UiKit.texture(PARTS_PATH), dest, src)
