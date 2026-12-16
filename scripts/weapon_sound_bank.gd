extends RefCounted
class_name FRONTLINEWeaponSoundBank

## Запечённые варианты выстрела. Звук каждого ствола — отдельный сэмпл,
## обработанный tools/audio/rebuild_sfx.py: реальный транзиент + низ +
## реверберационный хвост + стерео. По три варианта на оружие, чтобы очередь
## не звучала как заевшая пластинка.

const FALLBACK: AudioStreamWAV = preload("res://assets/audio/weapons/ak47.wav")

const SHOTS := {
	"ak47": [
		preload("res://assets/audio/weapons/ak47_01.wav"),
		preload("res://assets/audio/weapons/ak47_02.wav"),
		preload("res://assets/audio/weapons/ak47_03.wav"),
	],
	"mp40": [
		preload("res://assets/audio/weapons/mp40_01.wav"),
		preload("res://assets/audio/weapons/mp40_02.wav"),
		preload("res://assets/audio/weapons/mp40_03.wav"),
	],
	"mosin": [
		preload("res://assets/audio/weapons/mosin_01.wav"),
		preload("res://assets/audio/weapons/mosin_02.wav"),
		preload("res://assets/audio/weapons/mosin_03.wav"),
	],
	"m1911": [
		preload("res://assets/audio/weapons/m1911_01.wav"),
		preload("res://assets/audio/weapons/m1911_02.wav"),
		preload("res://assets/audio/weapons/m1911_03.wav"),
	],
	"shotgun": [
		preload("res://assets/audio/weapons/shotgun_01.wav"),
		preload("res://assets/audio/weapons/shotgun_02.wav"),
		preload("res://assets/audio/weapons/shotgun_03.wav"),
	],
	"ppsh41": [
		preload("res://assets/audio/weapons/ppsh41_01.wav"),
		preload("res://assets/audio/weapons/ppsh41_02.wav"),
		preload("res://assets/audio/weapons/ppsh41_03.wav"),
	],
	"kar98k": [
		preload("res://assets/audio/weapons/kar98k_01.wav"),
		preload("res://assets/audio/weapons/kar98k_02.wav"),
		preload("res://assets/audio/weapons/kar98k_03.wav"),
	],
	"panzerfaust": [
		preload("res://assets/audio/weapons/panzerfaust_01.wav"),
		preload("res://assets/audio/weapons/panzerfaust_02.wav"),
		preload("res://assets/audio/weapons/panzerfaust_03.wav"),
	],
}


static func get_shot(weapon_id: String) -> AudioStreamWAV:
	var variants: Array = SHOTS.get(weapon_id, [])
	if variants.is_empty():
		return FALLBACK
	return variants[randi() % variants.size()]
