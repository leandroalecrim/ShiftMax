extends TestCase
## Sistema de partículas do carro (fumaça, faíscas, spray, chama).


func test_particulas_morrem_no_fim_da_vida() -> void:
	var fx := CarParticles.new()
	fx.emit(Vector2.ZERO, Vector2(0, -10), 0.5, 1.0, 3.0, CarParticles.SMOKE)
	fx.emit(Vector2.ZERO, Vector2.ZERO, 2.0, 1.0, 1.0, CarParticles.SPARK, true, 50.0)
	assert_eq(fx.count(), 2)
	fx.step(0.6)
	assert_eq(fx.count(), 1, "a fumaça curta deve sumir")
	fx.step(2.0)
	assert_eq(fx.count(), 0)


func test_limite_de_particulas() -> void:
	var fx := CarParticles.new()
	for i in CarParticles.MAX_PARTICLES + 50:
		fx.emit(Vector2(i, 0), Vector2.ZERO, 1.0, 1.0, 1.0, CarParticles.SPRAY)
	assert_eq(fx.count(), CarParticles.MAX_PARTICLES)


func test_carro_solta_fumaca_ao_frear_e_faiscas_ao_bater() -> void:
	var view := CarView.new()
	var car := CarPhysics.new()
	car.speed = CarPhysics.MAX_SPEED * 0.8
	for i in 20:
		view.update_from(car, true, 1.0 / 60.0)
	assert_true(view.particles.count() > 0, "frear forte deve soltar fumaça")
	var before := view.particles.count()
	car.crashed = true
	view.update_from(car, false, 1.0 / 60.0)
	assert_true(view.particles.count() >= before + 10, "batida deve soltar faíscas")
	view.free()
