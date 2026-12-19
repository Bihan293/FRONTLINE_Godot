extends CanvasLayer
class_name FRONTLINEHUDCustomizer

## Интерактивный редактор расположения мобильных кнопок HUD.
## Позволяет игроку пальцем перетаскивать любые кнопки управления,
## выбирать пресеты (Стандарт / Компакт / Разреженный / Для левши)
## и настраивать масштаб кнопок. Вёрстка живёт в scenes/HUDCustomizer.tscn.
## Позиции считаются тем же FRONTLINEHudLayout, что и в бою.

signal closed

@onready var _preset_btn: Button = %PresetButton
@onready var _scale_btn: Button = %ScaleButton
@onready var _reset_btn: Button = %ResetButton
@onready var _save_btn: Button = %SaveButton
@onready var _canvas: Control = %Canvas

var _dragged_id: String = ""
var _drag_touch: int = -1
var _drag_touch_offset := Vector2.ZERO

func _ready() -> void:
	_preset_btn.pressed.connect(_cycle_preset)
	_scale_btn.pressed.connect(_cycle_scale)
	_reset_btn.pressed.connect(_reset_layout)
	_save_btn.pressed.connect(_save_and_exit)
	_canvas.draw.connect(_draw_canvas)
	_refresh_buttons()

func _refresh_buttons() -> void:
	_preset_btn.text = "ПРЕСЕТ: " + GameSettings.hud_preset_name()
	_scale_btn.text = "РАЗМЕР: %d%%" % int(round(GameSettings.hud_scale * 100.0))

func _cycle_preset() -> void:
	GameSettings.cycle_hud_preset()
	_refresh_buttons()
	_canvas.queue_redraw()

func _cycle_scale() -> void:
	var scales := [0.85, 1.0, 1.15, 1.30]
	var current_idx := 1
	for i in range(scales.size()):
		if is_equal_approx(GameSettings.hud_scale, scales[i]):
			current_idx = i
			break
	var next_idx: int = (current_idx + 1) % scales.size()
	GameSettings.set_hud_scale(scales[next_idx])
	_refresh_buttons()
	_canvas.queue_redraw()

func _reset_layout() -> void:
	GameSettings.reset_hud_layout()
	_refresh_buttons()
	_canvas.queue_redraw()

func _save_and_exit() -> void:
	GameSettings.save_settings()
	closed.emit()
	queue_free()

func _view_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _get_button_positions() -> Dictionary:
	return FRONTLINEHudLayout.layout(
		_view_size(),
		GameSettings.hud_scale,
		GameSettings.hud_preset,
		FRONTLINEHudLayout.safe_rect(_view_size())
	)

func _get_base_position(id: String, s: Vector2, sc: float, preset: int) -> Vector2:
	var base := FRONTLINEHudLayout.base_layout(s, sc, preset)
	return base.get(id, Vector2(s.x * 0.5, s.y * 0.5))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_start_drag(event.position, event.index)
			if _drag_touch == event.index:
				get_viewport().set_input_as_handled()
		elif event.index == _drag_touch and not _dragged_id.is_empty():
			_end_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == _drag_touch and not _dragged_id.is_empty():
			_update_drag(event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		if event.pressed:
			_start_drag(event.position, 999)
			if _drag_touch == 999:
				get_viewport().set_input_as_handled()
		elif _drag_touch == 999 and not _dragged_id.is_empty():
			_end_drag()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		if _drag_touch == 999 and not _dragged_id.is_empty():
			_update_drag(event.position)
			get_viewport().set_input_as_handled()

func _start_drag(pos: Vector2, touch_id: int) -> void:
	if pos.y < 75.0:
		return # Не перехватываем клики по верхней панели управления
	var buttons := _get_button_positions()
	var sc := GameSettings.hud_scale
	for id in buttons.keys():
		var radius := FRONTLINEHudLayout.button_radius(str(id), sc)
		if pos.distance_to(buttons[id]) <= radius * 1.25:
			# Стрелки снаряжения перетаскивают всю группу вместе с иконкой.
			var drag_id := str(id)
			if drag_id == "equip_prev" or drag_id == "equip_next":
				drag_id = "equip_icon"
			_dragged_id = drag_id
			_drag_touch = touch_id
			_drag_touch_offset = buttons[drag_id] - pos
			_canvas.queue_redraw()
			return

func _update_drag(pos: Vector2) -> void:
	if _dragged_id.is_empty():
		return
	var s := _view_size()
	var sc := GameSettings.hud_scale
	var safe := FRONTLINEHudLayout.safe_rect(s)
	var r := FRONTLINEHudLayout.button_radius(_dragged_id, sc)
	var new_pos: Vector2 = pos + _drag_touch_offset
	new_pos.x = clampf(new_pos.x, safe.position.x + r + FRONTLINEHudLayout.SAFE_PADDING, safe.end.x - r - FRONTLINEHudLayout.SAFE_PADDING)
	new_pos.y = clampf(new_pos.y, safe.position.y + r + FRONTLINEHudLayout.SAFE_PADDING, safe.end.y - r - FRONTLINEHudLayout.SAFE_PADDING)
	var base_pos := _get_base_position(_dragged_id, s, sc, GameSettings.hud_preset)
	var offset := new_pos - base_pos
	GameSettings.set_hud_button_offset(_dragged_id, offset)
	_canvas.queue_redraw()

func _end_drag() -> void:
	if not _dragged_id.is_empty():
		# QA-optimization: сохранение один раз за перетаскивание, не за каждый пиксель.
		GameSettings.save_settings()
	_dragged_id = ""
	_drag_touch = -1
	_canvas.queue_redraw()

func _draw_canvas() -> void:
	var buttons := _get_button_positions()
	var font := ThemeDB.fallback_font
	var sc := GameSettings.hud_scale

	for id in buttons.keys():
		var key := str(id)
		var pos: Vector2 = buttons[id]
		var r := FRONTLINEHudLayout.button_radius(key, sc)
		var is_dragged: bool = (key == _dragged_id) or (_dragged_id == "equip_icon" and (key == "equip_prev" or key == "equip_next"))

		# Круг кнопки
		_canvas.draw_circle(pos, r, Color(0.12, 0.22, 0.16, 0.88 if is_dragged else 0.60))
		_canvas.draw_arc(pos, r, 0.0, TAU, 48, Color(0.95, 0.85, 0.35) if is_dragged else Color(0.85, 0.90, 0.85, 0.80), 2.5 if is_dragged else 1.5, true)

		# Текстовая метка названия
		var label_text: String = str(FRONTLINEHudLayout.BUTTON_LABELS.get(key, key.to_upper()))
		var text_sz := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		_canvas.draw_string(font, pos + Vector2(-text_sz.x * 0.5, -r - 6.0), label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 12, Color(1.0, 0.95, 0.60) if is_dragged else Color(0.85, 0.90, 0.85))
