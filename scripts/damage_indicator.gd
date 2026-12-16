extends Control
class_name FRONTLINEDamageIndicator

## Дуговые указатели направления урона вокруг прицела.
## На телефоне без них непонятно, откуда стреляют в спину.

const LIFETIME := 1.25
const MAX_ENTRIES := 6

var _entries: Array[Dictionary] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)

## local_dir — направление на стрелка в системе координат камеры.
func add_direction(local_dir: Vector3) -> void:
	if local_dir.length_squared() < 0.0001:
		return
	var angle := atan2(local_dir.x, -local_dir.z)
	_entries.append({"angle": angle, "time": LIFETIME})
	while _entries.size() > MAX_ENTRIES:
		_entries.pop_front()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	for index in range(_entries.size() - 1, -1, -1):
		var entry := _entries[index]
		entry.time = float(entry.time) - delta
		if float(entry.time) <= 0.0:
			_entries.remove_at(index)
	queue_redraw()
	if _entries.is_empty():
		set_process(false)

func _draw() -> void:
	if _entries.is_empty():
		return
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.27
	for entry in _entries:
		var a: float = float(entry.angle)
		var life: float = clampf(float(entry.time) / LIFETIME, 0.0, 1.0)
		var screen_angle := a - PI * 0.5
		var color := Color(0.95, 0.16, 0.12, 0.85 * life)
		draw_arc(center, radius, screen_angle - 0.20, screen_angle + 0.20, 10, color, 6.0, true)
		# Маленький треугольный наконечник, указывающий на источник.
		var dir := Vector2(sin(a), -cos(a))
		var tangent := Vector2(-dir.y, dir.x)
		var tip := center + dir * (radius + 20.0)
		var base := center + dir * (radius + 6.0)
		var poly := PackedVector2Array([tip, base + tangent * 9.0, base - tangent * 9.0])
		draw_colored_polygon(poly, color)
