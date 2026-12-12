extends Node2D
## Cena inicial provisória. Será substituída pela tela de título (E8-01).


func _ready() -> void:
	print("Shift Max v%s" % ProjectSettings.get_setting("application/config/version"))
