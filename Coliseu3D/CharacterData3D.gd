extends RefCounted
# CharacterData3D — carrega o template universal de golpes
# (Coliseu3D/data/moves_template.json) e aplica a ficha do personagem
# (Coliseu3D/data/<char>.json). Regra da biblioteca: personagem novo
# preenche slots, nao cria sistema. Tempos em frames sao convertidos
# para segundos aqui; os frames originais ficam em "<campo>_f".

const TEMPLATE_PATH := "res://Coliseu3D/data/moves_template.json"
const CHAR_PATHS := {
	"espadachim": "res://Coliseu3D/data/espadachim.json",
	"arqueiro": "res://Coliseu3D/data/arqueiro.json",
}
const FRAME_FIELDS := ["startup", "active", "endlag", "charge_max_frames",
	"dash_duration_frames", "dash_cooldown_frames", "roll_total_frames",
	"roll_invincible_frames", "spot_dodge_total_frames",
	"spot_dodge_invincible_frames", "air_dodge_total_frames",
	"air_dodge_invincible_frames", "shield_enter_frames",
	"shield_exit_frames", "parry_window_frames", "parry_stun_frames",
	"grab_hold_base_frames", "ledge_intangible_frames",
	"ledge_getup_frames", "ledge_roll_frames", "knockdown_frames",
	"tech_window_frames", "getup_attack_frames", "taunt_frames",
	"hitstop_frames", "boss_delay_frames", "drag_frames", "active_frames"]

static var _cache := {}


static func load_character(char_id: String) -> Dictionary:
	if _cache.has(char_id):
		return _cache[char_id]
	var data := _read_json(TEMPLATE_PATH)
	var char_data := _read_json(CHAR_PATHS.get(char_id, CHAR_PATHS["espadachim"]))
	_merge(data, char_data)
	data["char_id"] = char_id
	_convert_frames(data)
	_cache[char_id] = data
	return data


static func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("CharacterData3D: nao abriu " + path)
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("CharacterData3D: JSON invalido em " + path)
		return {}
	return parsed


static func _merge(base: Dictionary, over: Dictionary) -> void:
	for key in over:
		if key.begins_with("_"):
			continue
		var v = over[key]
		if typeof(v) == TYPE_DICTIONARY and typeof(base.get(key)) == TYPE_DICTIONARY:
			_merge(base[key], v)
		else:
			base[key] = v


static func _convert_frames(data: Dictionary) -> void:
	_convert_dict(data.get("movement", {}))
	var moves: Dictionary = data.get("moves", {})
	for move_id in moves:
		_convert_dict(moves[move_id])


static func _convert_dict(d: Dictionary) -> void:
	for field in FRAME_FIELDS:
		if d.has(field):
			var frames := float(d[field])
			d[field + "_f"] = frames
			d[field] = frames / 60.0
