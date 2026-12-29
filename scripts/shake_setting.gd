## How hard the screen may shake, the player's own setting, 0 to 1
## (`GAMEPLAY.md`, rule 3: shake has an off switch). At nothing the camera
## never moves; hits still freeze and still sound.
##
## Kept beside the flashes' setting in `Audio`'s settings file and set from
## the pause menu, the same way (`Flashes`).
class_name ShakeSetting
extends RefCounted

const AUDIO := preload("res://scripts/audio.gd")
const SECTION := "display"
const KEY := "shake"

static var _level := 1.0
static var _loaded := false


static func level() -> float:
	if not _loaded:
		_loaded = true
		var saved := ConfigFile.new()
		if saved.load(AUDIO.SETTINGS) == OK:
			_level = clampf(float(saved.get_value(SECTION, KEY, 1.0)), 0.0, 1.0)
	return _level


## Sets the level and keeps it for next time, leaving the file's other
## settings as they were.
static func set_level(value: float) -> void:
	_level = clampf(value, 0.0, 1.0)
	_loaded = true
	var saved := ConfigFile.new()
	saved.load(AUDIO.SETTINGS)
	saved.set_value(SECTION, KEY, _level)
	saved.save(AUDIO.SETTINGS)
