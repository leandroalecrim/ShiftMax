class_name Racer
extends RefCounted
## Um competidor: física do carro, voltas e resultado.
##
## Para o jogador, [member CarPhysics.position] é a posição da câmera e o carro
## fica [member offset] à frente; para a IA, [member offset] é 0.

var name := ""  ## Chave do piloto na classificação.
var title := ""  ## Nome mostrado na tela, quando não é o mesmo.
var color := Color.WHITE
## Modelo do carro no desenho (linha da folha de sprites).
var model := 0
var is_player := false
var car := CarPhysics.new()
var ai: RivalAI  ## null para jogadores.
var offset := 0.0
var lap := 0  ## 0 = ainda atrás da linha de largada; 1 = primeira volta.
var finished := false
var finish_time := 0.0
var braking := false  ## Último comando de freio (luz de freio).
var throttle := 0.0  ## Último comando de acelerador (som do motor).
var lean := 0.0  ## Inclinação do desenho: segue o volante com suavidade.
var lap_start_time := 0.0
var last_lap_time := 0.0
var best_lap_time := 0.0  ## 0 = ainda sem volta completa.
var money := 0  ## Dinheiro das moedas pegas na pista.
var people_hit := 0  ## Pedestres atropelados na corrida (veja [RoadCrossing]).
var last_bonus := RoadBonus.Kind.NITRO  ## Último bônus pego (veja [member bonus_count]).
var bonus_count := 0  ## Bônus pegos na corrida.
var slipstream := Slipstream.new()  ## Vácuo atrás dos rivais (só jogadores).
var _last_z := 0.0
## Estado no tique de física anterior, para o desenho interpolar entre tiques.
var _prev_position := 0.0
var _prev_x := 0.0


## Posição do carro na pista (0 a comprimento).
func z(track_length: float) -> float:
	return fposmod(car.position + offset, track_length)


## Distância total percorrida desde a linha de largada (negativa no grid).
func distance(track_length: float) -> float:
	return (lap - 1) * track_length + z(track_length)


## Quanto [param other] está à frente na pista (negativo = atrás), pelo caminho
## mais curto e sem contar voltas: quem leva uma volta continua na frente dos
## olhos (e do para-choque) de quem chega. Para a classificação, use
## [method distance].
func gap_to(other: Racer, track_length: float) -> float:
	return wrapf(other.z(track_length) - z(track_length), -track_length / 2.0, track_length / 2.0)


## Coloca o carro numa distância do grid (negativa = atrás da linha).
func place(dist: float, x: float, track_length: float) -> void:
	lap = 0 if dist < 0.0 else 1
	car.position = fposmod(dist - offset, track_length)
	car.x = x
	car.speed = 0.0
	_last_z = z(track_length)
	save_previous()


## Guarda a posição atual antes de um tique de física (veja [method render_position]).
func save_previous() -> void:
	_prev_position = car.position
	_prev_x = car.x


## [member CarPhysics.position] interpolada entre o tique anterior e o atual
## ([param alpha] de 0 a 1), sem dar a volta errada na linha de chegada.
func render_position(alpha: float, track_length: float) -> float:
	var d := car.position - _prev_position
	if d > track_length / 2.0:
		d -= track_length
	elif d < -track_length / 2.0:
		d += track_length
	return fposmod(_prev_position + d * alpha, track_length)


## Posição lateral interpolada (veja [method render_position]).
func render_x(alpha: float) -> float:
	return lerpf(_prev_x, car.x, alpha)


## Posição na pista interpolada (veja [method z]).
func render_z(alpha: float, track_length: float) -> float:
	return fposmod(render_position(alpha, track_length) + offset, track_length)


## Atualiza a contagem de voltas depois que o carro se moveu.
## Retorna verdadeiro se cruzou a linha de chegada para a frente.
func track_laps(track_length: float) -> bool:
	var now := z(track_length)
	var crossed := false
	if _last_z - now > track_length / 2.0:
		lap += 1
		crossed = true
	elif now - _last_z > track_length / 2.0:
		lap -= 1  # Recuou sobre a linha (ex.: batida logo depois dela).
	_last_z = now
	return crossed


## Registra a passagem pela linha no instante [param clock]. A primeira
## passagem (saindo do grid) só marca o início da volta 1.
func record_lap(clock: float) -> void:
	if lap >= 2:
		last_lap_time = clock - lap_start_time
		if best_lap_time == 0.0 or last_lap_time < best_lap_time:
			best_lap_time = last_lap_time
	lap_start_time = clock


## Tempo da volta atual.
func current_lap_time(clock: float) -> float:
	return maxf(clock - lap_start_time, 0.0)
