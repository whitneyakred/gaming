class_name MinigameArt
extends RefCounted
## Shared pixel-art drawing; strips are sampled without creating per-frame textures.
const ROOT := "res://assets/minigames/"
const GAMES := ["treasure_island", "crab_cove", "tiki_totems", "parrot_point", "bee_hive_hill", "mosquito_marsh", "turtle_beach", "firefly_hollow", "seagull_roost", "quicksand_flats", "slippery_rocks", "timber_isle", "coconut_squall", "skull_rock", "overgrown_isle", "smugglers_den", "powder_keg_point", "cannon_cove", "island"]
static var textures: Dictionary = {}
static func has_art(scene: String) -> bool:
	return scene.get_file().get_basename() in GAMES
static func texture(path: String) -> Texture2D:
	if not textures.has(path): textures[path] = load(ROOT + path)
	return textures[path]
static func draw(node: CanvasItem, path: String, at: Vector2, scale_factor: float = 1.25, frames: int = 1, frame: int = 0) -> void:
	var art := texture(path)
	var size := Vector2(art.get_width() / float(frames), art.get_height())
	node.draw_texture_rect_region(art, Rect2(at, size * scale_factor), Rect2(Vector2((frame % frames) * size.x, 0), size))
static func sprite(parent: Node, path: String, at: Vector2, frames: int = 1, loop: bool = false) -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = texture(path)
	result.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	result.position = at
	result.scale = Vector2.ONE * 1.25
	result.hframes = frames
	parent.add_child(result)
	if frames > 1:
		var tween := result.create_tween()
		if loop: tween.set_loops()
		for frame in frames:
			tween.tween_callback(result.set_frame.bind(frame))
			tween.tween_interval(0.1)
	return result

# Equal-cell atlases keep frame alignment and avoid per-frame resource allocation.
static func draw_cell(node: CanvasItem, path: String, index: int, rect: Rect2, tint := Color.WHITE) -> void:
	var art := texture(path)
	var cell := art.get_size()/Vector2(4,2)
	node.draw_texture_rect_region(art,rect,Rect2(Vector2(index%4,index/4)*cell,cell),tint)

static func animation_frame(time: float, count: int, rate := 10.0) -> int:
	return 0 if GameWindow.preferences.get("reduced_motion",false) else posmod(int(time*rate),count)

static var sounds: Dictionary = {}
static func cue(parent: Node, kind: String) -> void:
	if not sounds.has(kind): sounds[kind] = ActionAudio.make(kind)
	var voice := AudioStreamPlayer.new()
	voice.stream = sounds[kind]
	voice.bus = "Effects"
	voice.volume_db = -10.0
	parent.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()

# Tile only within the existing collision rectangles; crop the final partial tile.
static func draw_tiled_cell(node: CanvasItem, path: String, index: int, rect: Rect2, tile_size := Vector2(32, 32), tint := Color.WHITE) -> void:
	var art := texture(path)
	var cell := art.get_size() / Vector2(4, 2)
	var inset := cell * 0.04 # Sample inside the painted tile, excluding atlas padding.
	var origin := Vector2(index % 4, index / 4) * cell + inset
	cell -= inset * 2.0
	for y in ceili(rect.size.y / tile_size.y):
		for x in ceili(rect.size.x / tile_size.x):
			var offset := Vector2(x, y) * tile_size
			var part := (rect.size - offset).min(tile_size)
			node.draw_texture_rect_region(art, Rect2(rect.position + offset, part), Rect2(origin, cell * part / tile_size), tint)
