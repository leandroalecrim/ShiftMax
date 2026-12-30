class_name SlotsView
extends RefCounted
## Tela dos três jogos salvos, com o rosto do jogador em cada um.


static func draw(
	ci: CanvasItem, size: Vector2, champ: Championship, selected: int, new_game: bool
) -> void:
	UiKit.logo(ci, size.x / 2, 6, true)
	UiKit.plate(ci, Vector2(size.x / 2, 49), "CAMPEONATO", 16, UiKit.Sign.BLUE)
	for i in CareerState.SLOT_COUNT:
		var y := 68.0 + i * 37
		var sel := i == selected
		var rect := Rect2(34, y, size.x - 68, 30)
		var kind := UiKit.Sign.YELLOW if sel else UiKit.Sign.GREEN
		UiKit.board(ci, rect, kind)
		var ink := UiKit.ink_on(kind)
		var save := CareerState.load_slot(i)
		var tx := rect.position.x + 12
		if save == null:
			UiKit.label(ci, Vector2(tx, y + 19), Lang.t("SLOT %d  -  novo jogo") % (i + 1), 8, ink)
			continue
		champ.adopt_route(save)
		AvatarView.portrait(ci, tx + 10, y + 1, save.avatar)
		tx += 30
		var right := rect.end.x - 12
		var title := Lang.t("SLOT %d") % (i + 1)
		if not save.nickname.is_empty():
			title = PlayerName.of(save, save.player_name)
		UiKit.label(ci, Vector2(tx, y + 13), title, 8, ink)
		if sel:
			var action := "< NOVO JOGO >" if new_game else "< CONTINUAR >"
			UiKit.label(ci, Vector2(right, y + 13), action, 8, ink, 1)
		var money := CarPicker.money(save.money)
		UiKit.label(ci, Vector2(right, y + 24), money, 8, ink, 1)
		var room := right - tx - UiKit.text_width(money, 8) - 8
		UiKit.label(ci, Vector2(tx, y + 24), _progress(champ, save, room), 8, ink)
	var back := Rect2(size.x / 2 - 50, 184, 100, 14)
	UiKit.bar(ci, back, "VOLTAR", selected == CareerState.SLOT_COUNT)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "Salva sozinho a cada corrida")


## Estado e corrida em que a campanha está. Sem lugar para o nome do estado, em
## [param room] pixels, vai só a sigla.
static func _progress(champ: Championship, save: CareerState, room: float) -> String:
	if save.champion:
		return Lang.t("CAMPEÃO!")
	var region := champ.region(save.region_index)
	var text := ""
	for name: String in [Championship.label_of(region), String(region.id).to_upper()]:
		text = Lang.t("%s, corrida %d/4") % [name, mini(save.race_index + 1, 4)]
		if UiKit.text_width(text, 8) <= room:
			break
	return text
