extends SceneTree

var passed := 0
var failed := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
		print("PASS: " + label)
	else:
		failed += 1
		printerr("FAIL: " + label)

func _run() -> void:
	var game := Control.new()
	game.set_script(load("res://scripts/game.gd"))
	root.add_child(game)
	await process_frame
	var zero: Vector4 = game.call("_safe_insets_to_godot", Vector4.ZERO, Vector2(390, 844), Vector2(390, 844))
	_check(zero == Vector4.ZERO, "desktop and browser modes without CSS insets receive no fabricated safe padding")
	var css_safe := Vector4(0, 59, 0, 34)
	var godot_safe: Vector4 = game.call("_safe_insets_to_godot", css_safe, Vector2(390, 845), Vector2(430, 932))
	_check(is_equal_approx(godot_safe.y * 932.0 / 845.0, 59.0), "CSS top inset converts using the actual canvas rectangle scale")
	_check(is_equal_approx(godot_safe.w * 932.0 / 845.0, 34.0), "CSS bottom inset converts independently using actual canvas height")
	var safe_larger_canvas: Vector4 = game.call("_safe_insets_to_godot", Vector4(12, 59, 9, 34), Vector2(800, 600), Vector2(400, 300))
	_check(safe_larger_canvas == Vector4(24, 118, 18, 68), "non-unity canvas scaling is applied to both horizontal and vertical safe areas")
	game.queue_free()
	await process_frame
	print("SAFE AREA METRICS RESULT: %d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
