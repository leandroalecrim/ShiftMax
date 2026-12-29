extends TestCase
## Salão da concessionária: o palco, o vendedor e a arte.


func _press(action: String) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func test_setas_trocam_o_carro_no_palco() -> void:
	var picker := CarPicker.new(1, Cars.DEFAULT_ID)
	picker.dealer = true
	picker.tick(3.0)
	var stopped := picker.car_frame()
	assert_eq(picker.handle(_press("ui_right")), "")
	assert_eq(picker.car_id(), Cars.ids()[1])
	assert_true(picker.car_frame() != stopped, "o carro novo chega girando")
	picker.handle(_press("ui_left"))
	picker.handle(_press("ui_left"))
	assert_eq(picker.car_id(), Cars.ids()[-1], "a fila dá a volta")
	assert_eq(picker.handle(_press("ui_accept")), "done")
	assert_eq(picker.handle(_press("ui_cancel")), "back")


func test_vendedor_apresenta_o_carro_e_avisa_quando_nao_da() -> void:
	var picker := CarPicker.new(1, "trovao")
	picker.dealer = true
	picker.owned = [Cars.DEFAULT_ID]
	picker.dealer_money = Cars.price_of("trovao") - 8000
	assert_eq(picker.pitch(), String(Cars.get_car("trovao").description))
	picker.deny()
	assert_eq(picker.pitch(), "Saldo insuficiente: faltam $8.000")
	picker.show_car(0)
	assert_eq(picker.pitch(), String(Cars.get_car(Cars.ids()[0]).description))


func test_carro_bloqueado_so_se_escolhe_na_concessionaria() -> void:
	var picker := CarPicker.new(1, "faisca")
	picker.owned = [Cars.DEFAULT_ID]
	assert_eq(picker.handle(_press("ui_accept")), "")
	assert_eq(picker.pitch(), "Compre este carro na concessionária do campeonato")
	picker.tick(CarPicker.DENIED_TIME)
	assert_eq(picker.pitch(), String(Cars.get_car("faisca").description))


func test_falas_cabem_no_balao_em_todos_os_idiomas() -> void:
	for code: String in Lang.NAMES:
		Lang.code = code
		for id in Cars.ids():
			var picker := CarPicker.new(1, id)
			picker.owned = ["nenhum"]
			_assert_fits(picker, code)
			picker.deny()
			_assert_fits(picker, code)
			picker.dealer = true
			_assert_fits(picker, code)
	Lang.code = Lang.DEFAULT


func _assert_fits(picker: CarPicker, code: String) -> void:
	var width := UiKit.text_width(picker.pitch(), 8) + 14
	assert_true(width <= Display.BASE.x - 8, "%s: %s" % [code, picker.pitch()])


func test_arte_do_salao_bate_com_as_medidas() -> void:
	var cars := load(Showroom.PARKED_PATH) as Texture2D
	var rows := CarSprite.model_count()
	assert_eq(cars.get_size(), Showroom.PARKED_SIZE * Vector2(2, rows))
	var seller := load(Showroom.SELLER_PATH) as Texture2D
	assert_eq(seller.get_size(), Showroom.SELLER_SIZE * Vector2(3, 1))
