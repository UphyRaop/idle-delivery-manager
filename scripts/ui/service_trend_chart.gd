extends Control
class_name IDMServiceTrendChart

## Compact sparkline based only on actual completed service transactions.
var records: Array[Dictionary] = []

func set_records(values: Array[Dictionary]) -> void:
	records = values.duplicate(true)
	queue_redraw()

func _ready() -> void:
	custom_minimum_size.y = 48.0
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	queue_redraw()

func _draw() -> void:
	var bounds := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	if bounds.size.x < 8.0 or bounds.size.y < 8.0: return
	for fraction in [0.25, 0.5, 0.75]:
		draw_line(Vector2(bounds.position.x, bounds.position.y + bounds.size.y * fraction), Vector2(bounds.end.x, bounds.position.y + bounds.size.y * fraction), Color(0.22, 0.34, 0.42, 0.35), 1.0)
	var samples: Array[float] = []
	for record in records: samples.append(float(record.get("recognized_revenue_sen", 0)))
	if samples.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(bounds.position.x, bounds.position.y + 24.0), "No completed transaction history", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#91a8ba"))
		return
	var start := maxi(0, samples.size() - 16)
	var visible := samples.slice(start)
	var maximum := 1.0
	for sample in visible: maximum = maxf(maximum, sample)
	var points := PackedVector2Array()
	for index in range(visible.size()):
		var x := bounds.position.x + bounds.size.x * (float(index) / float(maxi(1, visible.size() - 1)))
		var y := bounds.end.y - bounds.size.y * clampf(visible[index] / maximum, 0.0, 1.0)
		points.append(Vector2(x, y))
	if points.size() == 1:
		draw_circle(points[0], 3.0, Color("#40D4E5"))
	else:
		draw_polyline(points, Color("#40D4E5"), 2.0, true)
