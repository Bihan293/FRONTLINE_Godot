extends RefCounted
class_name FRONTLINETacticalGear

## Процедурная тактическая экипировка бойцов Dummy War & Bodycam.
## Добавляет нательным моделям:
## 1. Нательную бодикамеру на груди с активным светящимся красным индикатором записи (Bodycam Recording LED);
## 2. Разгрузочный жилет (Chest Rig) с тройными подсумками под автоматные магазины;
## 3. Наплечную тактическую радиостанцию с гибкой антенной и выносным микрофоном PTT;
## 4. Тактический пояс (Duty Belt) со стальной пряжкой, кобурой пистолета, двойным гранатным подсумком,
##    аптечкой первой помощи (IFAK) и флягой.
##
## Все части автоматически распределяются по костям скелета (Chest / Hips) через BLOCK_RIG_BUILDER
## и объединяются в ЕДИНЫЙ skinned-меш (1 draw call на бойца!).

const SOVIET_HELMET_PATH := "res://assets/models/equipment/Soviet_Helmet.glb"
const GERMAN_HELMET_PATH := "res://assets/models/equipment/German_Helmet.glb"
const SOVIET_VEST_PATH := "res://assets/models/equipment/Soviet_Vest.glb"
const GERMAN_VEST_PATH := "res://assets/models/equipment/German_Vest.glb"

static var _mesh_cache: Dictionary = {}

## Добавляет полную тактическую выкладку к корневому узлу солдата перед риггингом.
static func add_tactical_loadout(root: Node3D, is_red: bool, include_helmet_and_vest: bool = true) -> void:
	# Цветовая палитра фракций (Красные / Железный легион)
	var camo_color := Color(0.24, 0.28, 0.18) if is_red else Color(0.25, 0.26, 0.24)
	var pouch_color := Color(0.22, 0.26, 0.16) if is_red else Color(0.23, 0.24, 0.22)
	var dark_poly := Color(0.11, 0.11, 0.12)
	var steel_color := Color(0.28, 0.30, 0.32)
	var mag_top_color := Color(0.32, 0.16, 0.10) if is_red else Color(0.16, 0.17, 0.18) # Бакелит АК / Сталь MP-40
	var ifak_color := Color(0.35, 0.31, 0.24)
	var led_red := Color(1.0, 0.08, 0.05) # Активный яркий индикатор записи Bodycam

	# 1. Базовый шлем и бронежилет (если ещё не добавлены)
	if include_helmet_and_vest:
		var helmet_path := SOVIET_HELMET_PATH if is_red else GERMAN_HELMET_PATH
		var vest_path := SOVIET_VEST_PATH if is_red else GERMAN_VEST_PATH
		var helmet_res = load(helmet_path)
		if helmet_res != null:
			var h: Node3D = helmet_res.instantiate()
			h.name = "Helmet"
			# Адаптированная посадка шлема на кубическую голову бойца (ширина головы 0.245 м, диагональ 0.173 м):
			# Увеличенный масштаб полностью закрывает углы квадратной головы без клиппинга,
			# а смещение по Y и Z сажает каску плотно на надбровные дуги.
			h.position = Vector3(0.0, 1.745, -0.012)
			h.scale = Vector3(1.22, 1.15, 1.25)
			root.add_child(h)

			# Тактический подшлемник/обод и подбородочный ремешок каски
			var strap_color := Color(0.18, 0.16, 0.14)
			_add_box(root, "Helmet_Liner_Rim", Vector3(0.0, 1.742, -0.010), Vector3(0.255, 0.030, 0.255), strap_color)
			_add_box(root, "Helmet_Strap_L", Vector3(-0.126, 1.695, 0.0), Vector3(0.010, 0.095, 0.018), strap_color)
			_add_box(root, "Helmet_Strap_R", Vector3(0.126, 1.695, 0.0), Vector3(0.010, 0.095, 0.018), strap_color)
		var vest_res = load(vest_path)
		if vest_res != null:
			var v: Node3D = vest_res.instantiate()
			v.name = "Body_Armor_Vest"
			v.position = Vector3(0.0, 1.345, 0.0)
			v.scale = Vector3(1.12, 1.03, 1.18)
			root.add_child(v)

	# ==========================================================================
	# 2. НАТЕЛЬНАЯ БОДИКАМЕРА (BODYCAM С КРАСНЫМ ИНДИКАТОРОМ ЗАПИСИ)
	# ==========================================================================
	# Крепится на правый верхний угол грудной пластины (высота 1.48 м, Z ~ 0.22 м)
	_add_box(root, "Body_Camera_Mount", Vector3(0.095, 1.485, 0.210), Vector3(0.060, 0.070, 0.012), dark_poly)
	_add_box(root, "Body_Camera_Body", Vector3(0.095, 1.485, 0.224), Vector3(0.056, 0.068, 0.024), dark_poly)
	# Объектив камеры
	_add_cylinder(root, "Body_Camera_Lens", Vector3(0.095, 1.490, 0.238), 0.016, 0.016, 0.012, Color(0.05, 0.06, 0.07), Vector3(PI * 0.5, 0.0, 0.0))
	# Яркий красный светодиодный индикатор активной видеозаписи (Bodycam Rec LED)
	_add_box(root, "Body_Camera_LED", Vector3(0.114, 1.508, 0.238), Vector3(0.009, 0.009, 0.006), led_red)

	# ==========================================================================
	# 3. ТАКТИЧЕСКИЙ CHEST RIG С ПОДСУМКАМИ ДЛЯ МАГАЗИНОВ
	# ==========================================================================
	# Панель разгрузки по нижней части груди (MOLLE-основание)
	_add_box(root, "Chest_Rig_Backing", Vector3(0.0, 1.25, 0.208), Vector3(0.34, 0.16, 0.014), camo_color)

	# Три автоматных подсумка по центру груди
	var pouch_xs := [-0.11, 0.0, 0.11]
	for i in range(3):
		var px: float = pouch_xs[i]
		var idx_str := str(i + 1)
		# Тело подсумка
		_add_box(root, "Chest_Mag_Pouch_" + idx_str, Vector3(px, 1.25, 0.226), Vector3(0.068, 0.145, 0.042), pouch_color)
		# Верхний клапан/стяжка
		_add_box(root, "Chest_Mag_Tab_" + idx_str, Vector3(px, 1.33, 0.228), Vector3(0.064, 0.022, 0.044), dark_poly)
		# Выступающая верхняя часть магазина
		_add_box(root, "Chest_Mag_Top_" + idx_str, Vector3(px, 1.35, 0.226), Vector3(0.048, 0.035, 0.028), mag_top_color)

	# ==========================================================================
	# 4. НАПЛЕЧНАЯ ТАКТИЧЕСКАЯ РАДИОСТАНЦИЯ С АНТЕННОЙ
	# ==========================================================================
	# Корпус рации на левой плечевой лямке
	_add_box(root, "Tactical_Radio_Base", Vector3(-0.145, 1.52, 0.160), Vector3(0.052, 0.110, 0.038), dark_poly)
	# Гибкая штыревая антенна
	_add_cylinder(root, "Tactical_Radio_Antenna", Vector3(-0.145, 1.66, 0.160), 0.004, 0.004, 0.18, Color(0.09, 0.09, 0.10), Vector3.ZERO)
	# Выносной микрофон / тангента PTT на груди
	_add_box(root, "Tactical_Radio_PTT", Vector3(-0.065, 1.48, 0.210), Vector3(0.030, 0.030, 0.018), dark_poly)

	# ==========================================================================
	# 5. ТАКТИЧЕСКИЙ РЕМЕНЬ И ПОЯСНАЯ ВЫКЛАДКА (HIPS)
	# ==========================================================================
	# Тактический ремень вокруг талии (высота 0.90 м)
	_add_box(root, "Duty_Belt_Front", Vector3(0.0, 0.90, 0.145), Vector3(0.38, 0.055, 0.016), dark_poly)
	_add_box(root, "Duty_Belt_Back", Vector3(0.0, 0.90, -0.145), Vector3(0.38, 0.055, 0.016), dark_poly)
	_add_box(root, "Duty_Belt_L", Vector3(-0.19, 0.90, 0.0), Vector3(0.016, 0.055, 0.29), dark_poly)
	_add_box(root, "Duty_Belt_R", Vector3(0.19, 0.90, 0.0), Vector3(0.016, 0.055, 0.29), dark_poly)
	# Быстроразъёмная пряжка типа Cobra
	_add_box(root, "Duty_Belt_Buckle", Vector3(0.0, 0.90, 0.155), Vector3(0.065, 0.060, 0.020), steel_color)

	# Кобура с пистолетом на правом бедре
	_add_box(root, "Side_Holster_Body", Vector3(0.215, 0.82, 0.025), Vector3(0.060, 0.155, 0.070), dark_poly)
	_add_box(root, "Side_Holster_Grip", Vector3(0.215, 0.91, -0.010), Vector3(0.030, 0.050, 0.075), Color(0.15, 0.15, 0.16))

	# Двойной подсумок для гранат на левом переднем боку
	_add_box(root, "Grenade_Pouch_Body", Vector3(-0.175, 0.88, 0.135), Vector3(0.072, 0.095, 0.060), pouch_color)
	_add_box(root, "Grenade_Pouch_Flap", Vector3(-0.175, 0.93, 0.138), Vector3(0.070, 0.020, 0.062), dark_poly)

	# Индивидуальная аптечка IFAK на пояснице сзади
	_add_box(root, "Tactical_IFAK_Body", Vector3(0.0, 0.90, -0.165), Vector3(0.145, 0.105, 0.060), ifak_color)
	_add_box(root, "Tactical_IFAK_CrossH", Vector3(0.0, 0.90, -0.196), Vector3(0.050, 0.014, 0.004), Color(0.85, 0.85, 0.82))
	_add_box(root, "Tactical_IFAK_CrossV", Vector3(0.0, 0.90, -0.196), Vector3(0.014, 0.050, 0.004), Color(0.85, 0.85, 0.82))

	# Армейская фляга на правом заднем боку
	_add_box(root, "Canteen_Flask", Vector3(0.165, 0.88, -0.135), Vector3(0.080, 0.115, 0.055), camo_color)
	_add_cylinder(root, "Canteen_Cap", Vector3(0.165, 0.945, -0.135), 0.014, 0.014, 0.020, steel_color, Vector3.ZERO)

	# ==========================================================================
	# 6. КОМАНДНАЯ ПОВЯЗКА НА ЛЕВОМ ПЛЕЧЕ (ЧИТАЕМОСТЬ ФРАКЦИЙ)
	# ==========================================================================
	# Красные — красная повязка, Железный легион — синяя. Видна с любой стороны
	# и не зависит от освещения/камуфляжа модели.
	var band_color := Color(0.62, 0.10, 0.08) if is_red else Color(0.16, 0.36, 0.62)
	_add_box(root, "TeamBand_L", Vector3(-0.305, 1.35, 0.0), Vector3(0.160, 0.075, 0.200), band_color)

## Ролевая экипировка бойца (медик, снайпер, радист, гранатомётчик, пулемётчик).
## Все элементы процедурные, с vertex colors и вливаются в общий skinned-меш
## бойца — 0 дополнительных draw call.
static func add_role_gear(root: Node3D, role: String, is_red: bool) -> void:
	var camo_color := Color(0.24, 0.28, 0.18) if is_red else Color(0.25, 0.26, 0.24)
	var pouch_color := Color(0.22, 0.26, 0.16) if is_red else Color(0.23, 0.24, 0.22)
	var dark_poly := Color(0.11, 0.11, 0.12)
	var steel_color := Color(0.28, 0.30, 0.32)
	var strap_color := Color(0.16, 0.15, 0.13)
	var olive := Color(0.28, 0.33, 0.20)
	var brass := Color(0.72, 0.60, 0.24)

	match role:
		"MEDIC":
			# Санитарный ранец с белой нашивкой и красным крестом
			_add_box(root, "Medic_Pack", Vector3(0.0, 1.24, -0.215), Vector3(0.280, 0.300, 0.130), pouch_color.lightened(0.10))
			_add_box(root, "Medic_PackFlap", Vector3(0.0, 1.365, -0.218), Vector3(0.290, 0.055, 0.140), dark_poly)
			_add_box(root, "Medic_Patch", Vector3(0.0, 1.22, -0.284), Vector3(0.140, 0.140, 0.012), Color(0.86, 0.86, 0.82))
			_add_box(root, "Medic_CrossH", Vector3(0.0, 1.22, -0.292), Vector3(0.100, 0.032, 0.008), Color(0.72, 0.08, 0.06))
			_add_box(root, "Medic_CrossV", Vector3(0.0, 1.22, -0.292), Vector3(0.032, 0.100, 0.008), Color(0.72, 0.08, 0.06))
			_add_box(root, "Medic_StrapL", Vector3(-0.115, 1.42, 0.205), Vector3(0.032, 0.220, 0.014), strap_color)
			_add_box(root, "Medic_StrapR", Vector3(0.115, 1.42, 0.205), Vector3(0.032, 0.220, 0.014), strap_color)
		"SNIPER":
			# Маскировочный капюшон и рваная накидка на плечах
			var leaf_a := Color(0.19, 0.25, 0.14)
			var leaf_b := Color(0.28, 0.25, 0.15)
			var leaf_c := Color(0.13, 0.17, 0.10)
			_add_box(root, "Sniper_Hood_Crown", Vector3(0.0, 1.865, 0.0), Vector3(0.310, 0.060, 0.310), leaf_a)
			_add_box(root, "Sniper_Hood_Top", Vector3(-0.055, 1.900, 0.045), Vector3(0.120, 0.022, 0.140), leaf_b)
			_add_box(root, "Sniper_Hood_Top2", Vector3(0.060, 1.895, -0.050), Vector3(0.130, 0.020, 0.110), leaf_c)
			_add_box(root, "Sniper_Hood_Back", Vector3(0.0, 1.700, -0.155), Vector3(0.300, 0.240, 0.036), leaf_a)
			_add_box(root, "Sniper_Hood_L", Vector3(-0.160, 1.715, 0.0), Vector3(0.038, 0.200, 0.280), leaf_b)
			_add_box(root, "Sniper_Hood_R", Vector3(0.160, 1.715, 0.0), Vector3(0.038, 0.200, 0.280), leaf_c)
			_add_box(root, "Sniper_Mantle_Back", Vector3(0.0, 1.400, -0.165), Vector3(0.400, 0.300, 0.050), leaf_a)
			_add_box(root, "Sniper_Mantle_L", Vector3(-0.275, 1.505, 0.0), Vector3(0.160, 0.055, 0.300), leaf_b)
			_add_box(root, "Sniper_Mantle_R", Vector3(0.275, 1.505, 0.0), Vector3(0.160, 0.055, 0.300), leaf_c)
			_add_box(root, "Sniper_Mantle_L2", Vector3(-0.200, 1.430, 0.195), Vector3(0.150, 0.170, 0.030), leaf_c)
			_add_box(root, "Sniper_Mantle_R2", Vector3(0.200, 1.430, 0.195), Vector3(0.150, 0.170, 0.030), leaf_a)
		"RADIO_OPERATOR":
			# Ранец радиостанции с длинным штырем и гарнитурой на груди
			_add_box(root, "Radio_Pack", Vector3(0.0, 1.27, -0.220), Vector3(0.250, 0.330, 0.130), olive)
			_add_box(root, "Radio_Unit", Vector3(0.0, 1.450, -0.220), Vector3(0.200, 0.055, 0.110), dark_poly)
			_add_cylinder(root, "Radio_Whip", Vector3(0.085, 1.820, -0.235), 0.006, 0.006, 0.740, dark_poly, Vector3.ZERO)
			_add_box(root, "Radio_StrapL", Vector3(-0.110, 1.40, 0.205), Vector3(0.034, 0.260, 0.014), camo_color)
			_add_box(root, "Radio_StrapR", Vector3(0.110, 1.40, 0.205), Vector3(0.034, 0.260, 0.014), camo_color)
			_add_box(root, "Radio_Handset", Vector3(-0.105, 1.41, 0.222), Vector3(0.045, 0.100, 0.024), dark_poly)
		"ANTI_ARMOR", "ANTI_TANK":
			# Запасная пусковая труба за спиной по диагонали + ремни
			var tilt := Vector3(0.12, 0.0, 0.52)
			var dir := Basis.from_euler(tilt) * Vector3.UP
			var tube_center := Vector3(0.04, 1.17, -0.215)
			_add_cylinder(root, "AT_Tube", tube_center, 0.030, 0.030, 0.860, olive, tilt)
			_add_cylinder(root, "AT_Warhead", tube_center + dir * 0.470, 0.066, 0.028, 0.120, Color(0.24, 0.29, 0.17), tilt)
			_add_box(root, "AT_StrapUpper", Vector3(0.0, 1.445, 0.205), Vector3(0.300, 0.032, 0.014), strap_color)
			_add_box(root, "AT_StrapLower", Vector3(0.0, 1.20, 0.205), Vector3(0.300, 0.032, 0.014), strap_color)
		"GUNNER":
			# Пулемётная лента через грудь и короб под патроны на правом бедре
			var count := 10
			for i in range(count):
				var t := float(i) / float(count - 1)
				var px := lerpf(-0.155, 0.170, t)
				var py := lerpf(1.500, 1.130, t)
				var pz := lerpf(0.208, 0.196, t)
				var col := brass if i % 2 == 0 else dark_poly
				_add_box(root, "AmmoStrap_" + str(i), Vector3(px, py, pz), Vector3(0.038, 0.030, 0.014), col)
			_add_box(root, "AmmoBox_Body", Vector3(0.215, 0.865, 0.070), Vector3(0.110, 0.150, 0.100), olive)
			_add_box(root, "AmmoBox_Lid", Vector3(0.215, 0.945, 0.070), Vector3(0.116, 0.024, 0.106), dark_poly)
		_:
			pass

# ==============================================================================
# ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ГЕНЕРАЦИИ ГЕОМЕТРИИ С ВЕРТЕКСНЫМИ ЦВЕТАМИ
# ==============================================================================

static func _add_box(parent: Node3D, node_name: String, pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.position = pos
	inst.mesh = _get_or_create_box_mesh(dimensions, color)
	parent.add_child(inst)

static func _add_cylinder(parent: Node3D, node_name: String, pos: Vector3, top_r: float, btm_r: float, height: float, color: Color, rot: Vector3) -> void:
	var inst := MeshInstance3D.new()
	inst.name = node_name
	inst.position = pos
	inst.mesh = _get_or_create_cylinder_mesh(top_r, btm_r, height, color, rot)
	parent.add_child(inst)

static func _get_or_create_box_mesh(dim: Vector3, col: Color) -> ArrayMesh:
	var key := "box_%0.3f_%0.3f_%0.3f_%0.2f_%0.2f_%0.2f" % [dim.x, dim.y, dim.z, col.r, col.g, col.b]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var h := dim * 0.5
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	var faces := [
		[Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3.BACK],
		[Vector3(h.x, -h.y, -h.z), Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3.FORWARD],
		[Vector3(-h.x, -h.y, -h.z), Vector3(-h.x, -h.y, h.z), Vector3(-h.x, h.y, h.z), Vector3(-h.x, h.y, -h.z), Vector3.LEFT],
		[Vector3(h.x, -h.y, h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(h.x, h.y, h.z), Vector3.RIGHT],
		[Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), Vector3.UP],
		[Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z), Vector3.DOWN],
	]
	for f in faces:
		var base := verts.size()
		verts.append_array([f[0], f[1], f[2], f[3]])
		var norm: Vector3 = f[4]
		norms.append_array([norm, norm, norm, norm])
		colors.append_array([col, col, col, col])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mesh_cache[key] = am
	return am

static func _get_or_create_cylinder_mesh(top_r: float, btm_r: float, height: float, col: Color, rot: Vector3) -> ArrayMesh:
	var key := "cyl_%0.3f_%0.3f_%0.3f_%0.2f_%0.2f_%0.2f_%0.2f" % [top_r, btm_r, height, col.r, col.g, col.b, rot.x]
	if _mesh_cache.has(key):
		return _mesh_cache[key]

	var segs := 8
	var hh := height * 0.5
	var b := Basis.from_euler(rot) if rot != Vector3.ZERO else Basis.IDENTITY

	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	for i in range(segs):
		var a0 := float(i) * TAU / float(segs)
		var a1 := float(i + 1) * TAU / float(segs)
		var c0 := cos(a0)
		var s0 := sin(a0)
		var c1 := cos(a1)
		var s1 := sin(a1)

		var v_btm0 := b * Vector3(c0 * btm_r, -hh, s0 * btm_r)
		var v_btm1 := b * Vector3(c1 * btm_r, -hh, s1 * btm_r)
		var v_top0 := b * Vector3(c0 * top_r, hh, s0 * top_r)
		var v_top1 := b * Vector3(c1 * top_r, hh, s1 * top_r)

		var n0 := (b * Vector3(c0, 0, s0)).normalized()
		var n1 := (b * Vector3(c1, 0, s1)).normalized()

		# Side quad
		var base := verts.size()
		verts.append_array([v_btm0, v_btm1, v_top1, v_top0])
		norms.append_array([n0, n1, n1, n0])
		colors.append_array([col, col, col, col])
		indices.append_array([base, base + 1, base + 2, base, base + 2, base + 3])

		# Top cap
		var top_base := verts.size()
		var v_top_c := b * Vector3(0, hh, 0)
		var n_up := b * Vector3.UP
		verts.append_array([v_top_c, v_top0, v_top1])
		norms.append_array([n_up, n_up, n_up])
		colors.append_array([col, col, col])
		indices.append_array([top_base, top_base + 1, top_base + 2])

		# Bottom cap
		var btm_base := verts.size()
		var v_btm_c := b * Vector3(0, -hh, 0)
		var n_down := b * Vector3.DOWN
		verts.append_array([v_btm_c, v_btm1, v_btm0])
		norms.append_array([n_down, n_down, n_down])
		colors.append_array([col, col, col])
		indices.append_array([btm_base, btm_base + 1, btm_base + 2])

	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = colors
	arr[Mesh.ARRAY_INDEX] = indices

	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_mesh_cache[key] = am
	return am
