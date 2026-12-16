extends RefCounted
class_name FRONTLINEWorldEnvironment

## Единая настройка окружения для всех карт.
##
## Держим один источник правды для неба, тонмаппинга, SSAO, Glow и тумана,
## чтобы полигон, деревня и тактическая карта не расходились по цвету и
## «плоскости» картинки.
##
## Compatibility-рендерер поддерживает SSAO и Glow, поэтому контактные тени
## и вспышки выстрелов получают объём без перехода на Vulkan.

const QUALITY_LOW := 0
const QUALITY_MEDIUM := 1
const QUALITY_HIGH := 2


static func make(
	quality: int,
	sky_top: Color = Color(0.30, 0.53, 0.80),
	sky_horizon: Color = Color(0.74, 0.82, 0.90),
	ground_bottom: Color = Color(0.50, 0.58, 0.66),
	ground_horizon: Color = Color(0.72, 0.80, 0.86),
	exposure: float = 1.0
) -> Environment:
	var environment := Environment.new()

	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = sky_top
	sky_material.sky_horizon_color = sky_horizon
	sky_material.sky_curve = 0.12
	sky_material.sky_energy_multiplier = 1.0
	# Чёткий диск солнца вместо размазанного пятна: даёт направление света
	# и блик, на который реагирует Glow.
	sky_material.sun_angle_max = 9.0
	sky_material.sun_curve = 0.08
	sky_material.ground_bottom_color = ground_bottom
	sky_material.ground_horizon_color = ground_horizon
	sky_material.ground_curve = 0.04

	var sky := Sky.new()
	sky.sky_material = sky_material

	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_sky_contribution = 1.0
	environment.ambient_light_energy = 0.62 if quality > QUALITY_LOW else 0.72

	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = exposure
	environment.tonemap_white = 6.0

	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.10
	environment.adjustment_saturation = 1.06

	# Контактные тени: именно они «приземляют» ящики, мешки и технику.
	# На слабом пресете выключены, чтобы не тратить fillrate.
	environment.ssao_enabled = quality > QUALITY_LOW
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 1.45 if quality == QUALITY_HIGH else 1.05
	environment.ssao_power = 1.6
	environment.ssao_detail = 0.5
	environment.ssao_horizon = 0.06
	environment.ssao_sharpness = 0.98
	environment.ssao_light_affect = 0.15

	# Glow: вспышки выстрелов, взрывы и диск солнца получают «дорогой» ореол.
	environment.glow_enabled = true
	environment.glow_intensity = 0.60
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.05
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	environment.glow_hdr_threshold = 0.90
	environment.glow_hdr_scale = 2.0
	environment.glow_hdr_luminance_cap = 12.0
	# Только средние уровни: широкий дешёвый ореол без «мыла» по всему экрану.
	environment.set("glow_levels/1", false)
	environment.set("glow_levels/2", true)
	environment.set("glow_levels/3", true)
	environment.set("glow_levels/4", true)
	environment.set("glow_levels/5", false)
	environment.set("glow_levels/6", false)
	environment.set("glow_levels/7", false)

	environment.fog_enabled = GameSettings.fog_enabled()
	environment.fog_light_color = Color(0.62, 0.70, 0.78)
	environment.fog_light_energy = 0.9
	environment.fog_sun_scatter = 0.15
	environment.fog_density = 0.0022 if quality == QUALITY_HIGH else 0.0035
	environment.fog_sky_affect = 0.2
	environment.fog_aerial_perspective = 0.4

	return environment
