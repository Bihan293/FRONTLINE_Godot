extends RefCounted
class_name FRONTLINEWorldSurface

## Общие материалы и UV для батчевой геометрии карт (деревня, пригород).
## Один детальный шум и один материал на все здания: раньше каждый сайт
## создавал свой плоский StandardMaterial3D без текстуры и выглядел пластиком.

static var _detail_texture: Texture2D = null
static var _batch_material: StandardMaterial3D = null

static func detail_texture() -> Texture2D:
	if _detail_texture != null:
		return _detail_texture
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.05
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.generate_mipmaps = true
	tex.noise = noise
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	ramp.colors = PackedColorArray([
		Color(0.80, 0.80, 0.80), Color(0.92, 0.92, 0.92), Color(1, 1, 1)])
	tex.color_ramp = ramp
	_detail_texture = tex
	return _detail_texture

static func vertex_batch_material() -> StandardMaterial3D:
	if _batch_material != null:
		return _batch_material
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 0.95
	# Детальный шум — одна выборка текстуры; включаем и на низком пресете,
	# иначе на мобилках дома и заборы выглядели плоскими пластиковыми кубами.
	material.albedo_texture = detail_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_batch_material = material
	return _batch_material

## Мировые UV для грани: 0.4 повтора детальной текстуры на метр.
static func quad_uv(a: Vector3, b: Vector3, d: Vector3) -> PackedVector2Array:
	var u := maxf(0.01, a.distance_to(b)) * 0.4
	var v := maxf(0.01, a.distance_to(d)) * 0.4
	return PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(u, 0.0),
		Vector2(u, v),
		Vector2(0.0, v),
	])

## Затемнение нижних вершин вертикальных граней — дешёвое контактное AO.
static func quad_colors(a: Vector3, b: Vector3, c: Vector3, d: Vector3, normal: Vector3, color: Color) -> PackedColorArray:
	var height := maxf(maxf(a.y, b.y), maxf(c.y, d.y)) - minf(minf(a.y, b.y), minf(c.y, d.y))
	if absf(normal.y) < 0.5 and height > 0.6:
		var low := color.darkened(0.26)
		return PackedColorArray([low, low, color, color])
	return PackedColorArray([color, color, color, color])
