extends SceneTree
## Headless runner: godot --headless --path . -s tests/run_tests.gd
## Every method starting with "test_" in the listed suites is executed.

const SUITES: Array[String] = [
	"res://tests/test_movegen.gd",
	"res://tests/test_afterglow.gd",
	"res://tests/test_endings.gd",
	"res://tests/test_match.gd",
]


func _initialize() -> void:
	var total := 0
	var failed := 0
	for path in SUITES:
		if not ResourceLoader.exists(path):
			continue
		var script: GDScript = load(path)
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			var suite: TestCase = script.new()
			var began := Time.get_ticks_msec()
			suite.call(method.name)
			total += suite.checks
			failed += suite.failures.size()
			print("%s %s.%s (%d checks, %d ms)" % ["ok  " if suite.failures.is_empty() else "FAIL",
				path.get_file().get_basename(), method.name, suite.checks, Time.get_ticks_msec() - began])
			for failure in suite.failures.slice(0, 5):
				print("     ", failure)
	print("\n%d checks, %d failures" % [total, failed])
	quit(1 if failed > 0 or total == 0 else 0)
