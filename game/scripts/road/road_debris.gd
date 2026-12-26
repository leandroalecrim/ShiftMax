class_name RoadDebris
extends RefCounted
## O que fica largado nas ruas e rodovias do Brasil: banda de pneu recapado de
## caminhão, galho caído, cone, caixote de feira e o sofá velho jogado fora.
##
## São obstáculos de [RoadHazard]. O que é leve sai voando na batida e some até o
## fim da corrida (`gone`); nada disso capota o carro.

## `half` é a meia largura da batida, `keep` a velocidade que sobra, `power` o
## pulo (0 = bate, em vez de passar por cima) e `light` o que sai do lugar.
const KINDS := {
	"tire_scrap": {"half": 0.09, "keep": 0.9, "damage": 0.015, "power": 1.0, "light": true},
	"fallen_branch": {"half": 0.19, "keep": 0.8, "damage": 0.02, "power": 1.3, "light": false},
	"traffic_cone": {"half": 0.05, "keep": 0.95, "damage": 0.005, "power": 0.3, "light": true},
	"market_crate": {"half": 0.08, "keep": 0.9, "damage": 0.012, "power": 0.5, "light": true},
	"old_sofa": {"half": 0.15, "keep": 0.6, "damage": 0.05, "power": 0.0, "light": false},
}
## Só em asfalto ou calçamento, não numa estrada de terra.
const PAVED := ["traffic_cone", "market_crate", "old_sofa", "tire_scrap"]
const URBAN := ["traffic_cone", "market_crate", "old_sofa"]
## Pedaços que voam na batida.
const CHIPS := {
	"tire_scrap": [Color("4a4a4e"), Color("2b2b2f"), Color("17171a")],
	"fallen_branch": [Color("6fb04a"), Color("3f7d33"), Color("6b4a2b")],
	"traffic_cone": [Color("ff9a4a"), Color("ee6a1e"), Color("f4f2ea")],
	"market_crate": [Color("e0b67a"), Color("b98748"), Color("d8402f")],
	"old_sofa": [Color("d8c8a8"), Color("9a5a4a"), Color("6b3a30")],
}
const PUSH := 0.12  ## Quanto o sofá joga o carro para o lado.


static func hit(item: Dictionary, car: CarPhysics) -> void:
	var info: Dictionary = KINDS[item.kind]
	car.speed *= info.keep
	car.add_damage(info.damage)
	if info.power > 0.0:
		car.jolted = true
		car.jolt_power = info.power
	else:
		car.crashed = true
		car.push_sideways(PUSH if car.x >= item.x else -PUSH)
	if info.light:
		item["gone"] = true
