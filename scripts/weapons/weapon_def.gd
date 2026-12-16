extends Resource
class_name FRONTLINEWeaponDef

## Типизированное описание оружия. Никаких Dictionary с ключами-строками.

@export var id := ""
@export var display_name := ""
@export var magazine := 0
@export var reserve := 0
@export var damage := 0
@export var fire_interval := 0.0
@export var reload_time := 0.0
@export var spread := 0.0
@export var pellets := 1
@export var range_m := 0.0
@export var muzzle_velocity := 0.0
@export var sound_pitch := 1.0
# Множитель FOV в прицеливании: 0.38 — снайперский зум, 0.86 — пистолет.
@export var ads_fov_scale := 0.78
