class_name QuestIsland
extends WorldIsland
## Replaceable sanctuary encounter. Quest progress belongs to the voyage.
@export_enum("bronze", "silver", "gold") var key_id: String = "bronze"
@export var paradise: bool = false
@export var radius: Vector2 = Vector2(760, 620)
@export var interaction_distance: float = 80.0
const SEALS := [Vector2(-320, 120), Vector2(0, -280), Vector2(320, 120)]
const GATE := Vector2(0, 210)
const BEACON := Vector2(0, -100)
const COURT := Rect2(-220, -300, 440, 510)
var generated_ground := false
var coast_points := PackedVector2Array()
const PEDESTAL_BODY := Rect2(-50,-32,100,76)
var caption: Label
const ART := "quest_islands/gameplay_atlas.png"
var _foundation: Node2D
var _art_time := 0.0
var _last_art_frame := -1
var _last_art_state := -1


func _ready() -> void:
	var land := StaticBody2D.new()
	land.name = "Land"
	var coast := CollisionPolygon2D.new()
	coast.name = "Coast"
	var outline := PackedVector2Array()
	for i in 48:
		var angle := TAU * i / 48.0
		outline.append(Vector2(cos(angle), sin(angle)) * radius * (1.0 + sin(angle * 5) * 0.035))
	coast_points = outline
	coast.polygon = outline
	land.add_child(coast)
	add_child(land)
	super._ready()
	if generated_ground:
		var ground := IslandGround.new()
		ground.z_index = -1
		add_child(ground)
		ground.build(outline,abs(hash(key_id)),false)
	_foundation = Node2D.new()
	_foundation.name = "SanctuaryFoundation"
	_foundation.z_index = -1
	add_child(_foundation)
	_foundation.draw.connect(_draw_foundation)
	caption = Label.new()
	caption.position = Vector2(-310, 270) if paradise else Vector2(-310, 210)
	caption.size = Vector2(620, 120)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 20)
	caption.add_theme_color_override("font_outline_color", Color("102531"))
	caption.add_theme_constant_override("outline_size", 6)
	add_child(caption)
	VoyageState.quest_changed.connect(refresh)
	refresh()

func refresh() -> void:
	var art_state := (int(VoyageState.paradise_quest.get("gate_open", false)) + 2 * int(VoyageState.paradise_quest.get("complete", false))) if paradise else seal_count() + 4 * int(VoyageState.has_key(key_id))
	if _last_art_state >= 0 and art_state > _last_art_state and _near_local_crew():
		MinigameArt.cue(self, "shrine_open" if paradise and art_state == 1 else "compass_found")
	_last_art_state = art_state
	set_process(paradise and VoyageState.paradise_quest.get("complete", false))
	if paradise:
		caption.text = "PARADISE ISLAND\n" + ("Gate open. Space at the beacon to finish your voyage." if VoyageState.paradise_quest.get("gate_open", false) else "Space at gate · Insert carried keys")
		if VoyageState.paradise_quest.get("complete", false): caption.text = "PARADISE REACHED\nYour beacon welcomes future sailors. Keep exploring!"
	else:
		caption.text = display_name + "\n" + ("Key is away from its pedestal" if VoyageState.has_key(key_id) else "Space at each seal: 1, 2, 3\nThen Space at the central key pedestal")
	queue_redraw()

func seal_count() -> int:
	return int(VoyageState.paradise_quest.get(key_id + "_seals", 0))

func interact(crew: CharacterBody2D) -> bool:
	if not crew.on_land or crew.health <= 0 or crew.inventory_open or crew.fishing_active or crew.island_challenge: return false
	var point := to_local(crew.global_position)
	if paradise:
		if point.distance_to(GATE) <= interaction_distance:
			VoyageState.open_paradise(crew.player_inventory)
			return true
		if point.distance_to(BEACON) <= interaction_distance and VoyageState.paradise_quest.get("gate_open", false):
			VoyageState.complete_voyage()
			return true
		return false
	for index in SEALS.size():
		if point.distance_to(SEALS[index]) <= interaction_distance:
			if not VoyageState.has_key(key_id):
				var count := seal_count()
				if index == count: count += 1
				elif index >= count: count = 0
				VoyageState.paradise_quest[key_id + "_seals"] = count
				VoyageState.quest_changed.emit()
			return true
	if point.length() <= interaction_distance:
		if seal_count() == 3: VoyageState.grant_key(key_id, crew.player_inventory)
		return true
	return false

## World swimmers bypass physics, so their movement explicitly checks these walls.
func blocks_path(start: Vector2, end: Vector2) -> bool:
	if not paradise:
		var from := to_local(start)
		var to := to_local(end)
		var solid := PEDESTAL_BODY.grow(8)
		# Let an old save/teleport escape an overlap, but never walk further in.
		if solid.has_point(from): return solid.has_point(to) and to.distance_squared_to(solid.get_center()) < from.distance_squared_to(solid.get_center())
		if not solid.intersects(Rect2(from,Vector2.ZERO).expand(to).grow(0.1)): return false
		var boundary := PackedVector2Array([solid.position,Vector2(solid.end.x,solid.position.y),solid.end,Vector2(solid.position.x,solid.end.y)])
		return not Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([from,to]),boundary).is_empty()
	var walls: Array[Rect2] = [Rect2(-236, -316, 472, 24), Rect2(-236, -316, 24, 542), Rect2(212, -316, 24, 542), Rect2(-236, 198, 156, 28), Rect2(80, 198, 156, 28)]
	if not VoyageState.paradise_quest.get("gate_open", false): walls.append(Rect2(-80, 198, 160, 28))
	var path := PackedVector2Array([to_local(start), to_local(end)])
	for wall in walls:
		wall = wall.grow(8)
		var polygon := PackedVector2Array([wall.position, Vector2(wall.end.x, wall.position.y), wall.end, Vector2(wall.position.x, wall.end.y)])
		if not Geometry2D.intersect_polyline_with_polygon(path, polygon).is_empty(): return true
	return false

static func key_color(key: String) -> Color:
	return {"bronze": Color("d89355"), "silver": Color("c6d9e8"), "gold": Color("ffcf55")}.get(key, Color.WHITE)

func _draw() -> void:
	if paradise:
		var open := bool(VoyageState.paradise_quest.get("gate_open", false))
		if not open:
			MinigameArt.draw_cell(self, ART, 3, Rect2(-90, 158, 180, 90))
		for i in 3:
			var key: String = VoyageState.KEY_IDS[i]
			var at := GATE + Vector2((i - 1) * 44, 32)
			var inserted := bool(VoyageState.paradise_quest.get(key + "_inserted", false))
			MinigameArt.draw_cell(self, ART, 1 if inserted else 0, Rect2(at - Vector2(18, 18), Vector2(36, 36)), key_color(key).lightened(0.35))
		var complete := bool(VoyageState.paradise_quest.get("complete", false))
		var frame := 5 + MinigameArt.animation_frame(_art_time, 2, 4.0) if complete else 4
		MinigameArt.draw_cell(self, ART, frame, Rect2(BEACON - Vector2(65, 80), Vector2(130, 130)))
	else:
		for i in SEALS.size():
			MinigameArt.draw_cell(self, ART, 1 if i < seal_count() else 0, Rect2(SEALS[i] - Vector2(48, 48), Vector2(96, 96)), key_color(key_id).lightened(0.4))
			draw_string_outline(HarborTheme.UI_FONT, SEALS[i] + Vector2(-16, 63), ["I", "II", "III"][i], HORIZONTAL_ALIGNMENT_CENTER, 32, 20, 4, Color("263831"))
			draw_string(HarborTheme.UI_FONT, SEALS[i] + Vector2(-16, 63), ["I", "II", "III"][i], HORIZONTAL_ALIGNMENT_CENTER, 32, 20, Color("ffedc6"))
		MinigameArt.draw_cell(self, ART, 2, Rect2(-65, -55, 130, 110))
		if not VoyageState.has_key(key_id):
			var item := ItemDatabase.get_item(StringName(key_id + "_key"))
			if item != null and item.icon != null:
				draw_texture_rect(item.icon, Rect2(-24, -37, 48, 48), false, Color.WHITE if seal_count() == 3 else Color(0.45, 0.45, 0.45))


func _draw_foundation() -> void:
	var beach := PackedVector2Array()
	var grass := PackedVector2Array()
	for i in 48:
		var angle := TAU * i / 48.0
		var point := Vector2(cos(angle), sin(angle)) * radius * (1.0 + sin(angle * 5) * 0.035)
		beach.append(point)
		grass.append(point * 0.84)
	if not generated_ground:
		_foundation.draw_colored_polygon(beach, Color("dcca8b"))
		_foundation.draw_colored_polygon(grass, Color("4e9866") if paradise else Color("527b64"))
	if paradise:
		MinigameArt.draw_tiled_cell(_foundation, ART, 7, COURT, Vector2(64, 64))
		# Exactly the rectangles used by blocks_path; the entrance stays clear.
		for wall in [Rect2(-236, -316, 472, 24), Rect2(-236, -316, 24, 542), Rect2(212, -316, 24, 542), Rect2(-236, 198, 156, 28), Rect2(80, 198, 156, 28)]:
			MinigameArt.draw_tiled_cell(_foundation, "skull_rock/gameplay_atlas.png", 7, wall, Vector2(32, 32))
	else:
		MinigameArt.draw_tiled_cell(_foundation, ART, 7, Rect2(-85, -75, 170, 150), Vector2(64, 64))


func _near_local_crew() -> bool:
	# Quest signals can arrive while an island is leaving the scene tree.
	if not is_inside_tree(): return false
	var scene := get_tree().current_scene
	var ship := scene as Ship
	if ship == null and scene != null: ship = scene.get_node_or_null("Ship") as Ship
	return ship != null and is_instance_valid(ship.player) and not ship.player.island_challenge and ship.player.global_position.distance_to(global_position) < 1200.0


func _process(delta: float) -> void:
	# Only the completed beacon animates, and only near the local crew.
	if not _near_local_crew(): return
	_art_time += delta
	var frame := MinigameArt.animation_frame(_art_time, 2, 4.0)
	if frame != _last_art_frame:
		_last_art_frame = frame
		queue_redraw()
