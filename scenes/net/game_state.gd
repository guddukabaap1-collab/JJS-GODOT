extends Node

enum Mode { DUEL_1V1, PUBLIC_FFA, CURSED_CAVE }

var selected_character := "yuji"
var selected_mode: Mode = Mode.DUEL_1V1
var coins := 500
var room_code := "JJS482"
var camera_sensitivity := 0.0045
var shift_lock := false
var gfx_quality := "HIGH"
