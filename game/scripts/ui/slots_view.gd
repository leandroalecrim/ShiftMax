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
		var region := Championship.label_of(champ.region(save.region_index))
		var info := (
			Lang.t("CAMPEÃO!")
			if save.champion
			else Lang.t("%s, corrida %d/4") % [region, mini(save.race_index + 1, 4)]
		)
		UiKit.label(ci, Vector2(tx, y + 13), Lang.t("SLOT %d  %s") % [i + 1, info], 8, ink)
		UiKit.label(ci, Vector2(tx, y + 24), CarPicker.money(save.money), 8, ink)
		if sel:
			var action := "< NOVO JOGO >" if new_game else "< CONTINUAR >"
			UiKit.label(ci, Vector2(rect.end.x - 12, y + 24), action, 8, ink, 1)
	var back := Rect2(size.x / 2 - 50, 184, 100, 14)
	UiKit.bar(ci, back, "VOLTAR", selected == CareerState.SLOT_COUNT)
	UiKit.hint(ci, Vector2(size.x / 2, size.y - 6), "Salva sozinho a cada corrida")
