class_name PowderKegPoint
extends IslandGame

## Powder Keg Point: stamp out lit fuses before the kegs blow.
## Every few seconds a fuse catches on one of the powder kegs, and fuses
## catch faster as time goes on. Run over and press E next to a burning keg
## to stamp it out; each keg you save puts 1 Gunpowder in your bag. A fuse
## that burns all the way down blows its keg. Too many blasts and it's game
## over. Last until the timer runs out, then row home.
##
## Scene setup: Marker2D children of Kegs are the kegs.

@export_group("Kegs")
@export var kegs_path: NodePath = ^"World/Kegs"
@export var reward_item_id: StringName = &"gunpowder"
## Seconds a lit fuse burns before its keg blows.
@export var fuse_seconds: float = 5.0
## Seconds between new fuses when the island starts...
@export var light_interval_start: float = 3.0
## ...and when the timer is almost out.
@export var light_interval_end: float = 1.3
@export var reach: float = 48.0
@export var max_blasts: int = 3

var blasts: int = 0
var stamped_count: int = 0
var all_clear: bool = false

var _kegs: Array[Node2D] = []
var _fuse: Array[float] = []     # seconds left on the fuse; < 0 means not lit
var _blown: Array[bool] = []
var _flash: Array[float] = []    # explosion / stamp effect timer
var _next_light: float = 1.5
var _time: float = 0.0
var _blast_sound_left := 0.0
const ART := "powder_keg_point/gameplay_atlas.png"


func _setup_game() -> void:
	var kegs := get_node_or_null(kegs_path)
	assert(kegs != null, "PowderKegPoint needs Marker2D children under Kegs.")
	for marker in kegs.get_children():
		if marker is Node2D:
			var index := _kegs.size()
			_kegs.append(marker)
			_fuse.append(-1.0)
			_blown.append(false)
			_flash.append(0.0)
			marker.draw.connect(_draw_keg.bind(index))
			marker.queue_redraw()


func _game_process(delta: float) -> void:
	_time += delta
	_blast_sound_left = maxf(0.0, _blast_sound_left - delta)
	for i in _kegs.size():
		_flash[i] = maxf(_flash[i] - delta, 0.0)
		_kegs[i].queue_redraw()
	if all_clear:
		return

	_next_light -= delta
	if _next_light <= 0.0:
		light_random_fuse()
		var progress := 1.0 - time_remaining / time_limit_seconds if has_time_limit() else 0.0
		_next_light = lerpf(light_interval_start, light_interval_end, progress)

	for i in _kegs.size():
		if _fuse[i] < 0.0:
			continue
		_fuse[i] -= delta
		if _fuse[i] <= 0.0:
			_blow(i)
			if not is_running():
				return

	set_prompt("Press E to stamp out the fuse!" if _nearest_lit_keg() >= 0 else "")


func _unhandled_input(event: InputEvent) -> void:
	if not is_running() or all_clear or not event.is_action_pressed("interact") or event.is_echo():
		return
	var keg := _nearest_lit_keg()
	if keg >= 0:
		get_viewport().set_input_as_handled()
		stamp(keg)


## Lights the fuse on a random keg that isn't already lit or blown.
## Returns the keg's index, or -1 if none could be lit.
func light_random_fuse() -> int:
	var choices: Array[int] = []
	for i in _kegs.size():
		if not _blown[i] and _fuse[i] < 0.0:
			choices.append(i)
	if choices.is_empty():
		return -1
	var keg: int = choices[randi() % choices.size()]
	_fuse[keg] = fuse_seconds
	MinigameArt.cue(self, "torch_light")
	return keg


func is_lit(keg: int) -> bool:
	return _fuse[keg] >= 0.0


func stamp(keg: int) -> void:
	if _fuse[keg] < 0.0:
		return
	_fuse[keg] = -1.0
	_flash[keg] = 0.3
	stamped_count += 1
	MinigameArt.cue(self, "fuse_stamp")
	give_item(reward_item_id, 1)
	refresh_hud()


func _blow(keg: int) -> void:
	_fuse[keg] = -1.0
	_blown[keg] = true
	_flash[keg] = 0.8
	blasts += 1
	if _blast_sound_left <= 0.0:
		MinigameArt.cue(self, "powder_blast")
		_blast_sound_left = 0.12
	refresh_hud()
	if blasts >= max_blasts:
		lose("Kaboom! Too many kegs blew up.")
	else:
		show_message("BOOM! A keg blew!", 1.0)


func _nearest_lit_keg() -> int:
	if player == null:
		return -1
	var best := -1
	var best_distance := reach
	for i in _kegs.size():
		if _fuse[i] < 0.0:
			continue
		var distance := player.global_position.distance_to(_kegs[i].global_position)
		if distance <= best_distance:
			best = i
			best_distance = distance
	return best


func _on_time_up() -> void:
	all_clear = true
	pause_timer(true)
	for i in _fuse.size():
		_fuse[i] = -1.0
	set_prompt("")
	if hud:
		hud.set_timer_visible(false)
	refresh_hud()
	show_message("The fires are out! Row back with your gunpowder.", 2.5)


func _get_objective_text() -> String:
	if all_clear:
		return "All clear! Head to the rowboat."
	return "Stamp out the fuses!   Blasts: %d / %d   Saved: %d" % [blasts, max_blasts, stamped_count]


func _is_objective_complete() -> bool:
	return all_clear


func _get_incomplete_message() -> String:
	return "Keep those kegs from blowing until time's up!"


func _draw_keg(index: int) -> void:
	var keg := _kegs[index]
	if _blown[index]:
		MinigameArt.draw_cell(keg, ART, 3, Rect2(-30, -30, 60, 60))
		if _flash[index] > 0.0:
			var t := 1.0 - _flash[index] / 0.8
			var frame := 5 if GameWindow.preferences.reduced_motion else 4 + mini(2, int(t * 3))
			MinigameArt.draw_cell(keg, ART, frame, Rect2(-60, -65, 120, 120), Color(1, 1, 1, 1.0 - t))
		return
	var lit := _fuse[index] >= 0.0
	var frame := 1 + MinigameArt.animation_frame(_time + index, 2, 8.0) if lit else 0
	MinigameArt.draw_cell(keg, ART, frame, Rect2(-26, -40, 52, 52))
	if lit:
		# Exact remaining fuse time stays readable without flashing.
		var bar := Rect2(-20, 15, 40, 4)
		keg.draw_rect(bar.grow(1), Color("44352d"))
		bar.size.x *= clampf(_fuse[index] / fuse_seconds, 0, 1)
		keg.draw_rect(bar, Color("d96647") if _fuse[index] < 2.0 else Color("e3bc64"))
	if _flash[index] > 0.0:
		MinigameArt.draw_cell(keg, ART, 7, Rect2(-20, -45, 40, 40), Color(1, 1, 1, _flash[index] / 0.3))
