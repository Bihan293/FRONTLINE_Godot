extends Node

## Общие настройки игры: качество графики и громкость.
## Сохраняются в user://frontline_settings.cfg и применяются сразу.

const COMBAT_AUDIO = preload("res://scripts/combat_audio.gd")

const CONFIG_PATH := "user://frontline_settings.cfg"
const QUALITY_LOW := 0
const QUALITY_MEDIUM := 1
const QUALITY_HIGH := 2
const QUALITY_NAMES := ["НИЗКАЯ", "СРЕДНЯЯ", "ВЫСОКАЯ"]
const HUD_PRESET_NAMES := ["СТАНДАРТ", "КОМПАКТНЫЙ", "РАЗРЕЖЕННЫЙ", "ДЛЯ ЛЕВШИ"]

const MIN_LOOK_SENSITIVITY := 0.30
const MAX_LOOK_SENSITIVITY := 2.50
const MIN_AIM_SENSITIVITY := 0.20
const MAX_AIM_SENSITIVITY := 1.50
const MIN_FOV := 60.0
const MAX_FOV := 100.0

var quality := 1
# QA-optimization: версия раскладки HUD для кэша в mobile_controls.
var hud_layout_version := 0
var master_volume := 0.8
var sfx_volume := 0.90
var ambience_volume := 0.75
var look_sensitivity := 1.0
# 1.0 по умолчанию: зум уже снижает чувствительность через FOV,
# раньше 0.70 умножалось вторым слоем и снайперка становилась вязкой.
var aim_sensitivity := 1.0
var invert_y := false
var fov := 78.0

# Настройки расположения и масштаба мобильных кнопок HUD
var hud_preset: int = 0
var hud_scale: float = 1.0
var hud_button_offsets: Dictionary = {}

func _ready() -> void:
	COMBAT_AUDIO.ensure_audio_buses()
	load_settings()
	apply_all()

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) == OK:
		quality = clampi(int(cfg.get_value("video", "quality", 1)), 0, 2)
		master_volume = clampf(float(cfg.get_value("audio", "master", 0.8)), 0.0, 1.0)
		sfx_volume = clampf(float(cfg.get_value("audio", "sfx", 0.90)), 0.0, 1.0)
		ambience_volume = clampf(float(cfg.get_value("audio", "ambience", 0.75)), 0.0, 1.0)
		look_sensitivity = clampf(float(cfg.get_value("controls", "look_sensitivity", 1.0)), MIN_LOOK_SENSITIVITY, MAX_LOOK_SENSITIVITY)
		aim_sensitivity = clampf(float(cfg.get_value("controls", "aim_sensitivity", 1.0)), MIN_AIM_SENSITIVITY, MAX_AIM_SENSITIVITY)
		invert_y = bool(cfg.get_value("controls", "invert_y", false))
		fov = clampf(float(cfg.get_value("video", "fov", 78.0)), MIN_FOV, MAX_FOV)
		hud_preset = clampi(int(cfg.get_value("hud", "preset", 0)), 0, 3)
		hud_scale = clampf(float(cfg.get_value("hud", "scale", 1.0)), 0.70, 1.40)
		hud_button_offsets = cfg.get_value("hud", "offsets", {})
	else:
		# На мобилках по умолчанию средний пресет: заметно быстрее High,
		# но без «мыла» низкого разрешения.
		quality = 1
		master_volume = 0.8
		sfx_volume = 0.90
		ambience_volume = 0.75
		hud_preset = 0
		hud_scale = 1.0
		hud_button_offsets = {}

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "quality", quality)
	cfg.set_value("video", "fov", fov)
	cfg.set_value("audio", "master", master_volume)
	cfg.set_value("audio", "sfx", sfx_volume)
	cfg.set_value("audio", "ambience", ambience_volume)
	cfg.set_value("controls", "look_sensitivity", look_sensitivity)
	cfg.set_value("controls", "aim_sensitivity", aim_sensitivity)
	cfg.set_value("controls", "invert_y", invert_y)
	cfg.set_value("hud", "preset", hud_preset)
	cfg.set_value("hud", "scale", hud_scale)
	cfg.set_value("hud", "offsets", hud_button_offsets)
	cfg.save(CONFIG_PATH)

func hud_preset_name() -> String:
	return HUD_PRESET_NAMES[clampi(hud_preset, 0, HUD_PRESET_NAMES.size() - 1)]

func cycle_hud_preset() -> void:
	hud_preset = (hud_preset + 1) % HUD_PRESET_NAMES.size()
	hud_button_offsets.clear()
	save_settings()

func set_hud_preset(preset_idx: int) -> void:
	hud_preset = clampi(preset_idx, 0, HUD_PRESET_NAMES.size() - 1)
	hud_button_offsets.clear()
	save_settings()

func set_hud_scale(val: float) -> void:
	hud_scale = clampf(val, 0.70, 1.40)
	save_settings()

func get_hud_button_offset(btn_name: String) -> Vector2:
	if hud_button_offsets.has(btn_name):
		var v = hud_button_offsets[btn_name]
		if v is Vector2:
			return v
	return Vector2.ZERO

func set_hud_button_offset(btn_name: String, offset: Vector2) -> void:
	hud_button_offsets[btn_name] = offset
	hud_layout_version += 1
	# QA-optimization: не пишем файл на каждый touch-drag — сохранение делает
	# редактор HUD по завершении перетаскивания/выходу.

func reset_hud_layout() -> void:
	hud_layout_version += 1
	hud_preset = 0
	hud_scale = 1.0
	hud_button_offsets.clear()
	save_settings()

func quality_name() -> String:
	return QUALITY_NAMES[clampi(quality, 0, 2)]

func cycle_quality() -> void:
	quality = (quality + 1) % 3
	apply_all()
	save_settings()

func set_quality(value: int) -> void:
	quality = clampi(value, 0, 2)
	apply_all()
	save_settings()

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_settings()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_settings()

func set_ambience_volume(value: float) -> void:
	ambience_volume = clampf(value, 0.0, 1.0)
	apply_audio()
	save_settings()

func set_look_sensitivity(value: float) -> void:
	look_sensitivity = clampf(value, MIN_LOOK_SENSITIVITY, MAX_LOOK_SENSITIVITY)
	save_settings()

func set_aim_sensitivity(value: float) -> void:
	aim_sensitivity = clampf(value, MIN_AIM_SENSITIVITY, MAX_AIM_SENSITIVITY)
	save_settings()

func set_invert_y(value: bool) -> void:
	invert_y = value
	save_settings()

func set_fov(value: float) -> void:
	fov = clampf(value, MIN_FOV, MAX_FOV)
	save_settings()

## Множитель чувствительности: при прицеливании используется отдельная настройка.
func sensitivity_scale(is_aiming: bool) -> float:
	return aim_sensitivity if is_aiming else look_sensitivity

func reset_controls() -> void:
	look_sensitivity = 1.0
	aim_sensitivity = 1.0
	invert_y = false
	fov = 78.0
	save_settings()

func apply_all() -> void:
	apply_audio()
	apply_video()
	apply_frame_limit()

func apply_audio() -> void:
	COMBAT_AUDIO.ensure_audio_buses()
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("SFX", sfx_volume)
	_apply_bus_volume("Ambience", ambience_volume)

	# На слабом мобильном пресете отключаем тяжелый реверб для 60 FPS
	var rev_bus := AudioServer.get_bus_index("IndoorReverb")
	if rev_bus >= 0 and AudioServer.get_bus_effect_count(rev_bus) > 0:
		AudioServer.set_bus_effect_enabled(rev_bus, 0, quality > 0)

func _apply_bus_volume(bus_name: StringName, linear_val: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		return
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(linear_val, 0.001)))
	AudioServer.set_bus_mute(bus, linear_val <= 0.001)

func apply_video() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	match quality:
		0:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			# Низкий пресет: 0.7 вместо 0.55 — картинка остаётся читаемой,
			# а не «мыльной».
			vp.scaling_3d_scale = 0.70
		1:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			# Средний пресет рендерит почти в натив: 0.9 размывал прицел и HUD.
			vp.scaling_3d_scale = 0.95
		_:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.scaling_3d_scale = 1.0

func apply_frame_limit() -> void:
	# Физика и прицел всегда 60 Гц: на 30 Гц обзор отставал от пальца, а
	# автоматический огонь квантовался по 33 мс. Низкий пресет экономит
	# на разрешении 3D, тенях и эффектах, а не на плавности управления.
	Engine.max_fps = 60
	Engine.physics_ticks_per_second = 60

## Интервал пересчёта скелета на дистанции. 0 — каждый кадр, -1 — не анимировать.
func bot_animation_interval(distance: float) -> float:
	match quality:
		0:
			if distance < 18.0:
				return 0.0
			if distance < 45.0:
				return 1.0 / 15.0
			if distance < 80.0:
				return 1.0 / 8.0
			return -1.0
		1:
			if distance < 28.0:
				return 0.0
			if distance < 65.0:
				return 1.0 / 20.0
			if distance < 110.0:
				return 1.0 / 10.0
			return -1.0
		_:
			if distance < 35.0:
				return 0.0
			if distance < 90.0:
				return 1.0 / 30.0
			if distance < 160.0:
				return 1.0 / 15.0
			return -1.0

func shadows_enabled() -> bool:
	return quality > 0

func shadow_distance() -> float:
	return 45.0 if quality == 1 else 90.0

## Дистанция прорисовки: на low обрезаем дальний план, чтобы не тратить
## fillrate на геометрию, которую всё равно скрывает туман.
func view_distance() -> float:
	if quality == 0:
		return 170.0
	if quality == 1:
		return 260.0
	return 400.0

func bot_lod_near() -> float:
	return 22.0 if quality == 0 else 40.0

func bot_lod_far() -> float:
	return 45.0 if quality == 0 else 75.0

func fog_enabled() -> bool:
	return quality > 0
