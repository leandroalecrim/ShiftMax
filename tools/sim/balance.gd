extends SceneTree
## Simulação de balanceamento: um piloto de IA "médio" no lugar do jogador,
## com os upgrades que daria para comprar até cada região.
## Uso: godot --headless --path game -s ../tools/sim/balance.gd
## (copie para game/ se o Godot não aceitar o caminho relativo.)

const REGIONS := [0, 3, 6, 9, 12, 15]
const AVG_PRIZE := 7000  ## Prêmio médio por corrida de quem fica entre os 3-4 primeiros.


func _initialize() -> void:
	var champ := Championship.load_file()
	var catalog := Upgrades.load_file()
	for skill in [0.8, 0.95]:
		for ri in REGIONS:
			var career := CareerState.new_career(champ, 0, "vento")
			career.money = int(champ.rules.starting_money) + ri * 4 * AVG_PRIZE
			_buy_greedy(career, catalog)
			var place := _race(champ, catalog, career, ri, skill)
			print(
				(
					"skill %.2f  região %2d  upgrades %s  sobra $%d  -> %dº"
					% [skill, ri, career.upgrades, career.money, place]
				)
			)
	quit()


func _buy_greedy(career: CareerState, catalog: Upgrades) -> void:
	# Prioridade: motor, câmbio, pneus, nitro, carroceria.
	var order := ["engine", "gearbox", "dry_tires", "nitro", "body"]
	var bought := true
	while bought:
		bought = false
		for id in order:
			bought = career.buy_upgrade(catalog, id) or bought


func _race(
	champ: Championship, catalog: Upgrades, career: CareerState, ri: int, skill: float
) -> int:
	var track := champ.build_track(ri, 0)
	var race := Race.new(track, int(champ.race(ri, 0).laps))
	var me := race.add_rival("VOCE", Color.BLUE, 1.0, skill, 0.4, 99)
	career.apply_to_car(catalog, me.car)
	race._base_power[me] = me.car.power
	var info := champ.race(ri, 0)
	var weather := champ.weather_for(ri, 0)
	var period := DayTime.for_theme(champ.theme_for(ri, 0), int(info.get("seed", 0)), weather)
	var grid := Rivals.grid(String(champ.region(ri).id), Rivals.conditions(info, weather, period))
	race.add_rivals(grid, 19, 7, champ.rival_power_scale(ri))
	# O "jogador" larga no fim do grid, como no jogo.
	race.racers.erase(me)
	race.racers.append(me)
	race.setup_grid()
	race.state = Race.State.RUNNING
	for i in int(600.0 * 60.0):
		race.update(1.0 / 60.0, {})
		if me.finished:
			break
	return race.position_of(me)
