class_name StartGrid
extends RefCounted
## Ordem de largada das corridas do campeonato.


## Nomes na ordem do grid da próxima corrida, da pole ao último: a chegada da
## corrida anterior ao contrário, então quem venceu larga em último. Vazio na
## primeira corrida do estado, em que os rivais largam do mais forte ao mais fraco
## e o jogador, atrás; também no desafio de um rival, que larga na pole.
static func order_for(career: CareerState) -> Array:
	var first := career.race_index == 0 or Challenge.active(career)
	var order := [] if first else career.last_results.duplicate()
	order.reverse()
	return order


## Lugar do jogador no grid da próxima corrida (1 = pole).
static func player_place(career: CareerState) -> int:
	var place := order_for(career).find(career.player_name) + 1
	return place if place > 0 else Rivals.FIELD + 1
