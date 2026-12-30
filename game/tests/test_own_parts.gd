extends TestCase
## Peças de cada carro da garagem.


func test_cada_carro_tem_as_suas_pecas() -> void:
	var catalog := Upgrades.load_file()
	var s := CareerState.new_career(Championship.load_file(), 0)
	s.money = 1000000
	assert_true(s.buy_upgrade(catalog, "engine"))
	assert_true(s.buy_upgrade(catalog, "nitro"))
	assert_true(Dealer.take_car(s, "vento"))
	assert_eq(s.upgrade_level("engine"), 0, "o carro novo vem de fábrica")
	assert_true(s.buy_upgrade(catalog, "body"))
	assert_eq(Dealer.parts_of(s, Cars.DEFAULT_ID), 2)
	assert_eq(Dealer.parts_of(s, "vento"), 1)
	assert_eq(Dealer.parts_of(s, "trovao"), 0)
	var copy := CareerState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(Dealer.take_car(copy, Cars.DEFAULT_ID))
	assert_eq(copy.upgrades, {"engine": 1, "nitro": 1})
	assert_true(Dealer.take_car(copy, Cars.DEFAULT_ID), "escolher o carro em uso")
	assert_eq(copy.upgrades, {"engine": 1, "nitro": 1})
	assert_true(Dealer.take_car(copy, "vento"))
	assert_eq(copy.upgrades, {"body": 1})
	assert_eq(copy.checkpoint.upgrades, {}, "o checkpoint não muda com as compras")


## Nos saves antigos as peças valiam para todos os carros: cada um fica com elas.
func test_save_antigo_mantem_as_pecas_em_cada_carro() -> void:
	var s := CareerState.from_dict(
		{"car_id": "vento", "owned_cars": ["brasa", "vento"], "upgrades": {"engine": 2}}
	)
	assert_eq(s.upgrade_level("engine"), 2)
	assert_true(Dealer.take_car(s, "brasa"))
	assert_true(s.buy_upgrade(Upgrades.load_file(), "gearbox") == false, "sem dinheiro")
	s.upgrades["gearbox"] = 1
	assert_eq(s.upgrade_level("engine"), 2)
	assert_true(Dealer.take_car(s, "vento"))
	assert_eq(s.upgrades, {"engine": 2})
