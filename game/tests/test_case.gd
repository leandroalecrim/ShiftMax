class_name TestCase
extends RefCounted
## Base dos testes: guarda as falhas em vez de interromper a execução.

var failures: Array = []


func assert_true(value: bool, message := "") -> void:
	if not value:
		failures.append("esperado verdadeiro. %s" % message)


func assert_eq(actual: Variant, expected: Variant, message := "") -> void:
	if actual != expected:
		failures.append("esperado %s, obtido %s. %s" % [expected, actual, message])


func assert_near(actual: float, expected: float, tolerance := 0.001, message := "") -> void:
	if absf(actual - expected) > tolerance:
		failures.append("esperado %s ± %s, obtido %s. %s" % [expected, tolerance, actual, message])
