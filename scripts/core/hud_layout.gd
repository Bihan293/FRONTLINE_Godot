extends RefCounted
class_name FRONTLINEHudLayout

## Общая раскладка мобильного HUD для mobile_controls.gd и hud_customizer.gd.
## Один источник базовых позиций, радиусов и зажима в безопасную зону,
## чтобы редактор кнопок показывал ровно те же кнопки, что и бой.

const JOY_RADIUS := 92.0
const FIRE_RADIUS := 76.0
const SMALL_RADIUS := 42.0
const EQUIP_RADIUS_FACTOR := 0.80
const VEHICLE_RADIUS_FACTOR := 0.92
const SAFE_PADDING := 8.0

const BUTTON_LABELS: Dictionary = {
	"joy": "ДЖОЙСТИК",
	"fire": "ОГОНЬ",
	"reload": "ПЕРЕЗАРЯДКА",
	"aim": "ПРИЦЕЛ",
	"crouch": "ПРИСЕД",
	"jump": "ПРЫЖОК",
	"grenade": "ГРАНАТА",
	"smoke": "ДЫМ",
	"heal": "БИНТ",
	"peek_left": "НАКЛОН Л.",
	"peek_right": "НАКЛОН П.",
	"weapon": "ОРУЖИЕ",
	"interact": "ВЗЯТЬ",
	"drone": "ДРОН",
	"equip_icon": "СНАРЯЖЕНИЕ",
	"equip_prev": "◀",
	"equip_next": "▶",
	"veh_up": "ВПЕРЁД",
	"veh_down": "НАЗАД",
	"veh_left": "ВЛЕВО",
	"veh_right": "ВПРАВО",
	"veh_exit": "ВЫХОД",
	"veh_fire": "ОГОНЬ ТЕХ.",
}

## Прямоугольник, свободный от выреза и системных жестов.
static func safe_rect(view_size: Vector2) -> Rect2:
	var screen := Vector2(DisplayServer.screen_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 1.0 or screen.y <= 1.0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, view_size)
	var k := Vector2(view_size.x / screen.x, view_size.y / screen.y)
	return Rect2(Vector2(safe.position) * k, Vector2(safe.size) * k)

static func button_radius(id: String, sc: float) -> float:
	if id == "joy":
		return JOY_RADIUS * sc
	if id == "fire" or id == "veh_fire":
		return FIRE_RADIUS * sc
	if id.begins_with("veh_"):
		return FIRE_RADIUS * sc * VEHICLE_RADIUS_FACTOR
	if id == "equip_icon":
		return SMALL_RADIUS * sc * EQUIP_RADIUS_FACTOR
	return SMALL_RADIUS * sc

static func base_layout(s: Vector2, sc: float, preset: int) -> Dictionary:
	var base: Dictionary
	if preset == 3:
		# Левша: джойстик справа, кнопки действий слева (безопасные зоны без наложений)
		base = {
			"joy": Vector2(s.x - 170.0 * sc, s.y - 160.0 * sc),
			"fire": Vector2(130.0 * sc, s.y - 135.0 * sc),
			"reload": Vector2(120.0 * sc, s.y - 275.0 * sc),
			"aim": Vector2(120.0 * sc, s.y - 395.0 * sc),
			"crouch": Vector2(275.0 * sc, s.y - 125.0 * sc),
			"jump": Vector2(275.0 * sc, s.y - 235.0 * sc),
			"grenade": Vector2(310.0 * sc, s.y - 355.0 * sc),
			"smoke": Vector2(415.0 * sc, s.y - 355.0 * sc),
			"heal": Vector2(205.0 * sc, s.y - 340.0 * sc),
			"peek_left": Vector2(305.0 * sc, s.y - 475.0 * sc),
			"peek_right": Vector2(410.0 * sc, s.y - 475.0 * sc),
			"weapon": Vector2(115.0 * sc, s.y - 515.0 * sc),
			"interact": Vector2(235.0 * sc, s.y - 580.0 * sc),
			"drone": Vector2(520.0 * sc, s.y - 355.0 * sc),
		}
	elif preset == 1:
		# Компактный: кнопки сгруппированы плотнее к углам
		base = {
			"joy": Vector2(125.0 * sc, s.y - 130.0 * sc),
			"fire": Vector2(s.x - 95.0 * sc, s.y - 95.0 * sc),
			"reload": Vector2(s.x - 95.0 * sc, s.y - 230.0 * sc),
			"aim": Vector2(s.x - 95.0 * sc, s.y - 325.0 * sc),
			"crouch": Vector2(s.x - 225.0 * sc, s.y - 95.0 * sc),
			"jump": Vector2(s.x - 225.0 * sc, s.y - 190.0 * sc),
			"grenade": Vector2(s.x - 225.0 * sc, s.y - 285.0 * sc),
			"smoke": Vector2(s.x - 305.0 * sc, s.y - 285.0 * sc),
			"heal": Vector2(s.x - 160.0 * sc, s.y - 285.0 * sc),
			"peek_left": Vector2(s.x - 310.0 * sc, s.y - 380.0 * sc),
			"peek_right": Vector2(s.x - 230.0 * sc, s.y - 380.0 * sc),
			"weapon": Vector2(s.x - 95.0 * sc, s.y - 415.0 * sc),
			"interact": Vector2(s.x - 160.0 * sc, s.y - 430.0 * sc),
			"drone": Vector2(s.x - 385.0 * sc, s.y - 285.0 * sc),
		}
	elif preset == 2:
		# Разреженный: для больших планшетов
		base = {
			"joy": Vector2(175.0 * sc, s.y - 175.0 * sc),
			"fire": Vector2(s.x - 135.0 * sc, s.y - 135.0 * sc),
			"reload": Vector2(s.x - 135.0 * sc, s.y - 330.0 * sc),
			"aim": Vector2(s.x - 135.0 * sc, s.y - 450.0 * sc),
			"crouch": Vector2(s.x - 330.0 * sc, s.y - 135.0 * sc),
			"jump": Vector2(s.x - 330.0 * sc, s.y - 270.0 * sc),
			"grenade": Vector2(s.x - 330.0 * sc, s.y - 400.0 * sc),
			"smoke": Vector2(s.x - 435.0 * sc, s.y - 400.0 * sc),
			"heal": Vector2(s.x - 225.0 * sc, s.y - 400.0 * sc),
			"peek_left": Vector2(s.x - 440.0 * sc, s.y - 520.0 * sc),
			"peek_right": Vector2(s.x - 335.0 * sc, s.y - 520.0 * sc),
			"weapon": Vector2(s.x - 135.0 * sc, s.y - 570.0 * sc),
			"interact": Vector2(s.x - 225.0 * sc, s.y - 590.0 * sc),
			"drone": Vector2(s.x - 540.0 * sc, s.y - 400.0 * sc),
		}
	else:
		# Стандартный (проверенные безопасные зоны без перекрытия кнопок)
		base = {
			"joy": Vector2(170.0 * sc, s.y - 160.0 * sc),
			"fire": Vector2(s.x - 130.0 * sc, s.y - 135.0 * sc),
			"reload": Vector2(s.x - 120.0 * sc, s.y - 275.0 * sc),
			"aim": Vector2(s.x - 120.0 * sc, s.y - 395.0 * sc),
			"crouch": Vector2(s.x - 275.0 * sc, s.y - 125.0 * sc),
			"jump": Vector2(s.x - 275.0 * sc, s.y - 235.0 * sc),
			"grenade": Vector2(s.x - 310.0 * sc, s.y - 355.0 * sc),
			"smoke": Vector2(s.x - 415.0 * sc, s.y - 355.0 * sc),
			"heal": Vector2(s.x - 205.0 * sc, s.y - 340.0 * sc),
			"peek_left": Vector2(s.x - 410.0 * sc, s.y - 475.0 * sc),
			"peek_right": Vector2(s.x - 305.0 * sc, s.y - 475.0 * sc),
			"weapon": Vector2(s.x - 115.0 * sc, s.y - 515.0 * sc),
			"interact": Vector2(s.x - 235.0 * sc, s.y - 580.0 * sc),
			"drone": Vector2(s.x - 520.0 * sc, s.y - 355.0 * sc),
		}

	# Переключатель снаряжения: иконка в руке + стрелки влево/вправо.
	var er := SMALL_RADIUS * sc * EQUIP_RADIUS_FACTOR
	var icon := Vector2(170.0 * sc, s.y - 330.0 * sc)
	base["equip_icon"] = icon
	base["equip_prev"] = icon + Vector2(-er * 2.15, 0.0)
	base["equip_next"] = icon + Vector2(er * 2.15, 0.0)

	# Крестовина управления техникой (появляется только внутри джипа).
	var vp := Vector2(s.x - 210.0 * sc, s.y - 190.0 * sc)
	var vr := FIRE_RADIUS * sc * VEHICLE_RADIUS_FACTOR
	base["veh_up"] = vp + Vector2(0.0, -vr * 1.28)
	base["veh_down"] = vp + Vector2(0.0, vr * 1.28)
	base["veh_left"] = vp + Vector2(-vr * 1.28, 0.0)
	base["veh_right"] = vp + Vector2(vr * 1.28, 0.0)
	base["veh_exit"] = vp
	base["veh_fire"] = Vector2(s.x - 95.0 * sc, s.y - 95.0 * sc)
	return base

## Полная раскладка: базовые позиции, пользовательские смещения и зажим
## в безопасную зону. Стрелки смены снаряжения привязаны к иконке.
static func layout(s: Vector2, sc: float, preset: int, safe: Rect2) -> Dictionary:
	var base := base_layout(s, sc, preset)
	var result: Dictionary = {}
	var icon_center := Vector2.ZERO
	for k in base.keys():
		var key := str(k)
		if key == "equip_prev" or key == "equip_next":
			continue
		var r: float = button_radius(key, sc)
		var target: Vector2 = base[k] + GameSettings.get_hud_button_offset(key)
		target.x = clampf(target.x, safe.position.x + r + SAFE_PADDING, safe.end.x - r - SAFE_PADDING)
		target.y = clampf(target.y, safe.position.y + r + SAFE_PADDING, safe.end.y - r - SAFE_PADDING)
		result[key] = target
		if key == "equip_icon":
			icon_center = target

	var er := SMALL_RADIUS * sc * EQUIP_RADIUS_FACTOR
	var arrow_r := SMALL_RADIUS * sc
	var left_pos := icon_center + Vector2(-er * 2.15, 0.0)
	var right_pos := icon_center + Vector2(er * 2.15, 0.0)
	left_pos.x = clampf(left_pos.x, safe.position.x + arrow_r + SAFE_PADDING, safe.end.x - arrow_r - SAFE_PADDING)
	right_pos.x = clampf(right_pos.x, safe.position.x + arrow_r + SAFE_PADDING, safe.end.x - arrow_r - SAFE_PADDING)
	result["equip_prev"] = left_pos
	result["equip_next"] = right_pos
	return result
