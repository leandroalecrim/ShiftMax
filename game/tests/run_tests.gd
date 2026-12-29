extends SceneTree
## Executor mínimo de testes: roda todo método `test_*` dos arquivos
## `res://tests/test_*.gd` e sai com código 1 se algum falhar.
##
## Uso: godot --headless --path game -s res://tests/run_tests.gd

const TEST_DIR := "res://tests"


func _initialize() -> void:
	# Os textos esperados estão em português, seja qual for o idioma da máquina.
	root.get_node("Settings").language = Lang.DEFAULT
	Lang.code = Lang.DEFAULT
	var failures := 0
	var total := 0
	for file in DirAccess.get_files_at(TEST_DIR):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var suite: Object = load("%s/%s" % [TEST_DIR, file]).new()
		for method in suite.get_method_list():
			var name: String = method.name
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.set("failures", [])
			suite.call(name)
			var errors: Array = suite.get("failures")
			if errors.is_empty():
				print("  ok   %s::%s" % [file, name])
			else:
				failures += 1
				print("  FAIL %s::%s" % [file, name])
				for e in errors:
					print("       %s" % e)
	print("%d testes, %d falhas" % [total, failures])
	quit(1 if failures > 0 else 0)
