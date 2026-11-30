class_name IslandDecor
extends Node2D
## Seeded set dressing for a generated island, using the hand-painted island packs
## (tiki ruins, crab cove, treasure island, parrot point). Presentation only:
## every client places the same props from the island seed, tall props get small
## collision circles and join the foliage depth sort, and nothing here is
## networked or saved. Props avoid trails, harvestable plants and the dock.
##
## Zones (island-local):
## - inside the minigame arena: a few low, flat props that can't be mistaken for
##   gameplay objects (the minigame's own objects are drawn on top, unchanged)
## - the band between the arena and the clearing edge, and just outside it:
##   the minigame's themed set pieces (torches round the tiki court, nets and
##   traps at crab cove, signpost and flag at treasure island...)
## - the rest of the island: the minigame's landmarks (shipwreck, claw rock,
##   ruins...), themed scatter, plus rocks in the shallows and beach debris.
const ROOT := "res://assets/minigames/"
## Base art scale (matches the minigame sprites and the player). Bigger pieces
## use whole multiples of the art pixel so they stay crisp next to the island's
## 120-170px trees: landmarks 3x, set pieces 2x, small ground bits stay 1.25x.
const SCALE := 1.25
const LANDMARK_SCALE := 3.0
const BIG_SCALE := 2.0
const LANDMARK_ART := ["shipwreck", "claw_rock", "lookout_rocks", "ruin_wall_stub_long"]
const BIG_ART := ["dead_tree", "totem_pole", "stone_pillar", "stone_head", "ruin_wall_stub_short", "tiki_torch",
	"fishing_net_poles", "crab_traps_stacked", "crab_trap", "signpost", "pirate_flag", "barrel_buried", "crate_broken",
	"hibiscus_bush", "fruit_basket", "banana_crate", "parrot_perch", "freshwater_spring", "sand_rock_1", "sand_rock_2",
	"tide_rock", "driftwood_planks", "ruin_fallen_blocks", "offering_bowl"]
const TIKI := "tiki_island/4_props/"
const CRAB := "crab_cove_island/4_props/"
const CHEST := "treasure_island/2_props/"
const PARROT := "parrot_point_island/5_props/"
const PERCH := "parrot_point_island/2_parrot/parrot_perch_driftwood_52x50.png"

## Every island: rocks in the shallows and debris on the beach.
const WATER := [CRAB+"tide_rock_1.png", CRAB+"tide_rock_2.png", CRAB+"tide_rock_3.png", CHEST+"sand_rock_3.png"]
const BEACH := [CRAB+"shell_clam.png", CRAB+"shell_spiral.png", CRAB+"starfish_pink.png", CRAB+"starfish_coral.png",
	CRAB+"seaweed_1.png", CRAB+"seaweed_2.png", CHEST+"driftwood_planks.png", CRAB+"crab_burrow_1.png", CRAB+"crab_burrow_3.png"]
const MEADOW := [TIKI+"tree_roots.png", CHEST+"sand_rock_3.png", PARROT+"feather_red.png", PARROT+"feather_blue.png"]

## Per minigame theme. edge: tall pieces round the clearing ([path, radius]);
## inner: flat props allowed inside the arena; flat: themed ground scatter;
## wild: tall pieces scattered over the island; landmarks: [path, zone, radius],
## each placed once, zone "beach" or "grass".
const KITS := {
	"ruins": {
		"edge": [[TIKI+"tiki_torch_3f_16x42.png", 7.0], [TIKI+"tiki_torch_3f_16x42.png", 7.0], [TIKI+"tiki_torch_3f_16x42.png", 7.0], [TIKI+"totem_pole_wood.png", 12.0], [TIKI+"totem_pole_stone.png", 12.0],
			[TIKI+"stone_pillar.png", 10.0], [TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"stone_head.png", 13.0], [TIKI+"ruin_wall_stub_short.png", 16.0], [TIKI+"ruin_wall_stub_long.png", 22.0], [TIKI+"offering_bowl.png", 10.0]],
		"inner": [TIKI+"ruin_rubble.png", TIKI+"jungle_vines.png", TIKI+"tree_roots.png"],
		"flat": [TIKI+"ruin_rubble.png", TIKI+"ruin_fallen_blocks.png", TIKI+"tree_roots.png", TIKI+"jungle_vines.png"],
		"wild": [[TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"stone_head.png", 13.0], [TIKI+"ruin_wall_stub_short.png", 16.0], [TIKI+"totem_pole_stone.png", 12.0], [TIKI+"stone_pillar.png", 10.0]],
		"landmarks": [[TIKI+"ruin_wall_stub_long.png", "grass", 22.0], [TIKI+"ruin_fallen_blocks.png", "grass", 18.0], [TIKI+"totem_pole_wood.png", "beach", 12.0]],
		"edge_count": 16, "inner_count": 10, "flat_count": 26, "wild_count": 12,
	},
	"dark_ruins": {
		"edge": [[TIKI+"stone_pillar.png", 10.0], [TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"stone_head.png", 13.0],
			[TIKI+"ruin_wall_stub_short.png", 16.0], [TIKI+"ruin_wall_stub_long.png", 22.0], [TIKI+"totem_pole_stone.png", 12.0]],
		"inner": [TIKI+"ruin_rubble.png", CHEST+"skull_bones.png", TIKI+"tree_roots.png"],
		"flat": [TIKI+"ruin_rubble.png", TIKI+"ruin_fallen_blocks.png", CHEST+"skull_bones.png", TIKI+"tree_roots.png", TIKI+"jungle_vines.png"],
		"wild": [[TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"ruin_wall_stub_short.png", 16.0], [CHEST+"dead_tree.png", 14.0], [CHEST+"sand_rock_2.png", 10.0]],
		"landmarks": [[CHEST+"lookout_rocks.png", "beach", 26.0], [TIKI+"stone_head.png", "grass", 13.0], [CHEST+"dead_tree.png", "grass", 14.0]],
		"edge_count": 14, "inner_count": 10, "flat_count": 24, "wild_count": 10,
	},
	"wet_rock": {
		"edge": [[TIKI+"stone_pillar_broken.png", 10.0], [CHEST+"lookout_rocks.png", 26.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"sand_rock_1.png", 9.0]],
		"inner": [CRAB+"seaweed_1.png", CRAB+"shell_spiral.png", CRAB+"tide_rock_3.png"],
		"flat": [CRAB+"seaweed_1.png", CRAB+"seaweed_2.png", CRAB+"tide_rock_1.png", CRAB+"tide_rock_2.png", CRAB+"shell_spiral.png", CRAB+"starfish_pink.png", TIKI+"ruin_rubble.png"],
		"wild": [[CHEST+"sand_rock_2.png", 10.0], [CHEST+"sand_rock_1.png", 9.0], [TIKI+"stone_pillar_broken.png", 10.0]],
		"landmarks": [[CHEST+"lookout_rocks.png", "beach", 26.0], [CHEST+"lookout_rocks.png", "grass", 26.0]],
		"edge_count": 10, "inner_count": 10, "flat_count": 26, "wild_count": 10,
	},
	"cove": {
		"edge": [[CRAB+"fishing_net_poles.png", 14.0], [CRAB+"crab_traps_stacked.png", 15.0], [CRAB+"crab_trap.png", 10.0], [CRAB+"crab_trap.png", 10.0], [CRAB+"crab_bucket.png", 7.0], [CHEST+"sand_rock_2.png", 10.0]],
		"inner": [CRAB+"shell_clam.png", CRAB+"shell_spiral.png", CRAB+"starfish_pink.png", CRAB+"starfish_coral.png", CRAB+"seaweed_1.png", CRAB+"crab_burrow_1.png", CRAB+"crab_burrow_2.png", CRAB+"crab_burrow_3.png"],
		"flat": [CRAB+"starfish_pink.png", CRAB+"starfish_coral.png", CRAB+"shell_clam.png", CRAB+"shell_spiral.png", CRAB+"seaweed_1.png", CRAB+"seaweed_2.png",
			CRAB+"crab_burrow_1.png", CRAB+"crab_burrow_2.png", CRAB+"crab_burrow_3.png", CRAB+"sea_urchin.png", CRAB+"tide_rock_1.png"],
		"wild": [[CRAB+"crab_trap.png", 10.0], [CHEST+"sand_rock_2.png", 10.0], [CRAB+"crab_traps_stacked.png", 15.0]],
		"landmarks": [[CRAB+"claw_rock.png", "beach", 30.0], [CRAB+"fishing_net_poles.png", "beach", 14.0], [CRAB+"crab_traps_stacked.png", "beach", 15.0]],
		"edge_count": 12, "inner_count": 16, "flat_count": 30, "wild_count": 8,
	},
	"beach": {
		"edge": [[CHEST+"sand_rock_1.png", 9.0], [CHEST+"sand_rock_2.png", 10.0], [CRAB+"fishing_net_poles.png", 14.0], [CHEST+"driftwood_planks.png", 10.0], [PERCH, 12.0]],
		"inner": [CRAB+"shell_clam.png", CRAB+"shell_spiral.png", CRAB+"starfish_pink.png", CRAB+"seaweed_1.png", CHEST+"sand_rock_3.png"],
		"flat": [CRAB+"starfish_pink.png", CRAB+"starfish_coral.png", CRAB+"shell_clam.png", CRAB+"shell_spiral.png", CRAB+"seaweed_1.png", CRAB+"seaweed_2.png",
			CHEST+"driftwood_planks.png", CHEST+"sand_rock_3.png", CRAB+"tide_rock_2.png"],
		"wild": [[CHEST+"sand_rock_1.png", 9.0], [CHEST+"sand_rock_2.png", 10.0], [PERCH, 12.0]],
		"landmarks": [[CHEST+"lookout_rocks.png", "beach", 26.0], [CRAB+"fishing_net_poles.png", "beach", 14.0], [CHEST+"driftwood_planks.png", "beach", 10.0]],
		"edge_count": 10, "inner_count": 12, "flat_count": 30, "wild_count": 8,
	},
	"treasure": {
		"edge": [[CHEST+"signpost.png", 8.0], [CHEST+"pirate_flag.png", 7.0], [CHEST+"barrel_buried.png", 9.0], [CHEST+"crate_broken.png", 12.0],
			[CHEST+"sand_rock_1.png", 9.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"shovel.png", 6.0]],
		"inner": [CRAB+"shell_spiral.png", CRAB+"seaweed_2.png", CHEST+"sand_rock_3.png"],
		"flat": [CHEST+"skull_bones.png", CHEST+"driftwood_planks.png", CHEST+"sand_rock_3.png", CRAB+"shell_spiral.png", CRAB+"starfish_pink.png"],
		"wild": [[CHEST+"barrel_buried.png", 9.0], [CHEST+"crate_broken.png", 12.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"dead_tree.png", 14.0]],
		"landmarks": [[CHEST+"shipwreck.png", "beach", 0.0], [CHEST+"dead_tree.png", "grass", 14.0], [CHEST+"lookout_rocks.png", "beach", 26.0],
			[CHEST+"pirate_flag.png", "beach", 7.0], [CHEST+"skull_bones.png", "grass", 0.0], [CHEST+"signpost.png", "beach", 8.0]],
		"edge_count": 12, "inner_count": 8, "flat_count": 24, "wild_count": 10,
	},
	"hideout": {
		"edge": [[CHEST+"signpost.png", 8.0], [CHEST+"pirate_flag.png", 7.0], [CHEST+"barrel_buried.png", 9.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"dead_tree.png", 14.0]],
		"inner": [CHEST+"skull_bones.png", CHEST+"sand_rock_3.png", TIKI+"ruin_rubble.png"],
		"flat": [CHEST+"skull_bones.png", CHEST+"driftwood_planks.png", CHEST+"sand_rock_3.png", TIKI+"ruin_rubble.png"],
		"wild": [[CHEST+"barrel_buried.png", 9.0], [CHEST+"pirate_flag.png", 7.0], [CHEST+"sand_rock_2.png", 10.0]],
		"landmarks": [[CHEST+"shipwreck.png", "beach", 0.0], [CHEST+"lookout_rocks.png", "grass", 26.0]],
		"edge_count": 12, "inner_count": 8, "flat_count": 22, "wild_count": 8,
	},
	"powder": {
		"edge": [[CHEST+"signpost.png", 8.0], [CHEST+"crate_broken.png", 12.0], [CHEST+"sand_rock_1.png", 9.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"pirate_flag.png", 7.0]],
		"inner": [CHEST+"sand_rock_3.png", TIKI+"ruin_rubble.png"],
		"flat": [CHEST+"skull_bones.png", CHEST+"driftwood_planks.png", CHEST+"sand_rock_3.png", TIKI+"ruin_rubble.png"],
		"wild": [[CHEST+"crate_broken.png", 12.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"dead_tree.png", 14.0]],
		"landmarks": [[CHEST+"lookout_rocks.png", "beach", 26.0], [CHEST+"dead_tree.png", "grass", 14.0], [CHEST+"signpost.png", "beach", 8.0]],
		"edge_count": 12, "inner_count": 8, "flat_count": 22, "wild_count": 8,
	},
	"orchard": {
		"edge": [[PARROT+"hibiscus_bush.png", 13.0], [PARROT+"hibiscus_bush.png", 13.0], [PARROT+"fruit_basket.png", 10.0], [PARROT+"banana_crate.png", 11.0], [PERCH, 12.0]],
		"inner": [PARROT+"feather_red.png", PARROT+"feather_blue.png", PARROT+"mango_dropped.png", PARROT+"banana_peel.png"],
		"flat": [PARROT+"feather_red.png", PARROT+"feather_blue.png", PARROT+"mango_dropped.png", PARROT+"banana_peel.png", TIKI+"tree_roots.png"],
		"wild": [[PARROT+"hibiscus_bush.png", 13.0], [PARROT+"hibiscus_bush.png", 13.0], [PARROT+"fruit_basket.png", 10.0], [PERCH, 12.0]],
		"landmarks": [[PERCH, "beach", 12.0], [PARROT+"banana_crate.png", "grass", 11.0], [PARROT+"freshwater_spring.png", "grass", 0.0]],
		"edge_count": 14, "inner_count": 12, "flat_count": 26, "wild_count": 14,
	},
	"grove": {
		"edge": [[PARROT+"hibiscus_bush.png", 13.0], [PARROT+"hibiscus_bush.png", 13.0], [CHEST+"sand_rock_2.png", 10.0], [TIKI+"stone_pillar_broken.png", 10.0]],
		"inner": [TIKI+"tree_roots.png", PARROT+"feather_red.png", CHEST+"sand_rock_3.png"],
		"flat": [TIKI+"tree_roots.png", TIKI+"jungle_vines.png", PARROT+"feather_red.png", PARROT+"feather_blue.png", CHEST+"sand_rock_3.png"],
		"wild": [[PARROT+"hibiscus_bush.png", 13.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"sand_rock_1.png", 9.0]],
		"landmarks": [[CHEST+"lookout_rocks.png", "grass", 26.0], [PERCH, "beach", 12.0]],
		"edge_count": 10, "inner_count": 8, "flat_count": 22, "wild_count": 12,
	},
	"jungle": {
		"edge": [[TIKI+"stone_pillar_broken.png", 10.0], [TIKI+"ruin_wall_stub_short.png", 16.0], [PARROT+"hibiscus_bush.png", 13.0], [CHEST+"dead_tree.png", 14.0]],
		"inner": [TIKI+"tree_roots.png", TIKI+"jungle_vines.png"],
		"flat": [TIKI+"tree_roots.png", TIKI+"jungle_vines.png", TIKI+"ruin_rubble.png"],
		"wild": [[PARROT+"hibiscus_bush.png", 13.0], [TIKI+"stone_pillar_broken.png", 10.0], [CHEST+"dead_tree.png", 14.0]],
		"landmarks": [[TIKI+"ruin_wall_stub_long.png", "grass", 22.0], [TIKI+"stone_head.png", "grass", 13.0]],
		"edge_count": 10, "inner_count": 8, "flat_count": 26, "wild_count": 12,
	},
	"marsh": {
		"edge": [[CHEST+"dead_tree.png", 14.0], [CHEST+"sand_rock_2.png", 10.0], [CHEST+"dead_tree.png", 14.0]],
		"inner": [TIKI+"tree_roots.png", CRAB+"seaweed_1.png", CRAB+"seaweed_2.png"],
		"flat": [TIKI+"tree_roots.png", TIKI+"jungle_vines.png", CRAB+"seaweed_1.png", CRAB+"seaweed_2.png", CRAB+"tide_rock_3.png"],
		"wild": [[CHEST+"dead_tree.png", 14.0], [CHEST+"sand_rock_2.png", 10.0]],
		"landmarks": [[CHEST+"dead_tree.png", "grass", 14.0], [CHEST+"lookout_rocks.png", "grass", 26.0]],
		"edge_count": 8, "inner_count": 10, "flat_count": 28, "wild_count": 10,
	},
}
const SCENE_KITS := {
	"tiki_totems": "ruins", "skull_rock": "dark_ruins", "slippery_rocks": "wet_rock", "crab_cove": "cove",
	"turtle_beach": "beach", "seagull_roost": "beach", "coconut_squall": "beach", "cannon_cove": "beach",
	"quicksand_flats": "beach", "treasure_island": "treasure", "smugglers_den": "hideout",
	"powder_keg_point": "powder", "parrot_point": "orchard", "island": "orchard", "bee_hive_hill": "grove",
	"timber_isle": "grove", "firefly_hollow": "jungle", "overgrown_isle": "jungle", "mosquito_marsh": "marsh",
}

## Tall sprites, base at the node position; IslandFoliage depth sorts them.
var tall: Array[Sprite2D] = []
## Island-local collision circles: {point, radius}.
var solids: Array[Dictionary] = []
var kit_name := ""
var counts := {}
var _placed: Array[Dictionary] = []
var _ground: IslandGround
var _plants: Array[Dictionary] = []
var _dock := Vector2.INF
var _arena := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _reduced := false
static var _textures: Dictionary = {}


static func kit_for(scene: String) -> String:
	return SCENE_KITS.get(scene.get_file().get_basename(), "grove")


func build(ground: IslandGround, plants: Array[Dictionary], dock: Vector2) -> void:
	_ground = ground
	_plants = plants
	_dock = dock
	_arena = ground.arena_half
	kit_name = kit_for(ground.scene_path)
	var kit: Dictionary = KITS[kit_name]
	_rng.seed = ground.terrain_seed * 31 + 70913
	_reduced = GameWindow.preferences.get("reduced_motion", false)
	# Big, rare pieces first so they get the best spots.
	for entry in kit.landmarks: _scatter("landmark", [entry[0]], 1, entry[1], entry[2])
	_scatter("edge", kit.edge, kit.edge_count, "edge")
	_scatter("band", kit.edge, int(kit.edge_count * 0.6), "band")
	_scatter("inner", kit.inner, kit.inner_count, "inner")
	_scatter("flat", kit.flat, kit.flat_count, "near")
	_scatter("wild", kit.wild, kit.wild_count * 2, "grass")
	_scatter("meadow", MEADOW + kit.flat, 50, "grass")
	_scatter("beach", BEACH + kit.flat.slice(0, 2), 70, "beach")
	_scatter("water", WATER, 28, "water")


## entries: [path, radius] pairs for tall props, or plain paths for flat ones.
func _scatter(label: String, entries: Array, count: int, zone: String, radius_override := -1.0) -> void:
	var made := 0
	for attempt in count * 40:
		if made >= count: break
		var entry = entries[_rng.randi() % entries.size()]
		var path: String = entry[0] if entry is Array else entry
		var is_tall: bool = entry is Array or radius_override > 0.0 or label == "landmark"
		var radius: float = radius_override if radius_override >= 0.0 else (float(entry[1]) if entry is Array else 0.0)
		var point := _candidate(zone)
		if point == Vector2.INF or not _clear_spot(point, path, is_tall, zone): continue
		_add(path, point, is_tall, radius, zone)
		made += 1
	counts[label] = made


func _candidate(zone: String) -> Vector2:
	var angle := _rng.randf_range(0, TAU)
	match zone:
		"edge":
			return _ground.clearing_edge(angle) * _rng.randf_range(0.97, 1.25)
		"near":
			return _ground.clearing_edge(angle) * _rng.randf_range(0.9, 1.6)
		"band":
			return _ground.clearing_edge(angle) * _rng.randf_range(0.55, 0.92)
		"inner":
			return Vector2(_rng.randf_range(-1.0, 1.0) * _arena.x, _rng.randf_range(-1.0, 1.0) * _arena.y)
		"grass", "beach", "water":
			var coast := _coast_radius(angle)
			var inland: float
			if zone == "water": inland = _rng.randf_range(-170.0, -45.0)
			elif zone == "beach": inland = _rng.randf_range(28.0, maxf(40.0, _ground.beach_width - 45.0))
			else: inland = _rng.randf_range(_ground.beach_width + 60.0, coast * 0.8)
			return Vector2.from_angle(angle) * (coast - inland)
	return Vector2.INF


func _clear_spot(point: Vector2, path: String, is_tall: bool, zone: String) -> bool:
	var core := _ground.clearing_norm(point)
	var in_arena := absf(point.x) < _arena.x + 30.0 and absf(point.y) < _arena.y + 30.0
	match zone:
		"inner":
			if absf(point.x) > _arena.x - 40.0 or absf(point.y) > _arena.y - 40.0: return false
			# Keep the totem and the crew's arrival spot readable.
			if point.distance_to(Vector2(0, -220)) < 110.0 or point.distance_to(Vector2(0, _arena.y - 80.0)) < 120.0: return false
		"band":
			if in_arena or core > 0.94: return false
		"edge", "near":
			if in_arena or core < 0.96: return false
		_:
			if core < 1.25: return false
	if zone in ["grass", "beach"] and _inland(point) < (_ground.beach_width + 40.0 if zone == "grass" else 20.0): return false
	if zone == "water" and _inland(point) > -35.0: return false
	var frames := 3.0 if path.contains("_3f_") else 1.0
	var size := _texture(path).get_size() * Vector2(1.0 / frames, 1.0) * art_scale(path, zone)
	var reach := maxf(size.x * 0.5, 20.0) if is_tall else maxf(size.x * 0.45, 18.0)
	if _dock != Vector2.INF and point.distance_to(_dock) < 260.0 + reach: return false
	# Outside the arena the whole sprite (it grows upward from its base) must stay clear of it.
	if zone != "inner" and Rect2(point - Vector2(size.x * 0.5, size.y), size).intersects(Rect2(-_arena, _arena * 2.0)): return false
	if zone != "inner" and IslandHabitat.trail_distance(point, _ground.trails) < reach + 30.0: return false
	for plant in _plants:
		if point.distance_to(plant.local) < (reach + 70.0 if is_tall else 46.0): return false
	for other in _placed:
		var gap: float = (reach + other.reach + 24.0) if is_tall and other.tall else (reach + other.reach) * 0.7 + 10.0
		if point.distance_to(other.point) < gap: return false
	return true


func _add(path: String, point: Vector2, is_tall: bool, radius: float, zone: String) -> void:
	var scale_factor := art_scale(path, zone)
	point = point.snapped(Vector2(scale_factor, scale_factor))
	var sprite := Sprite2D.new()
	sprite.texture = _texture(path)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * scale_factor
	sprite.position = point
	var frames := 3 if path.contains("_3f_") else 1
	sprite.hframes = frames
	var size := sprite.texture.get_size() * Vector2(1.0 / frames, 1.0)
	# Base of the art on the node position, so depth sorting and collision line up.
	sprite.offset = Vector2(0, -size.y / 2.0 + 2.0)
	sprite.flip_h = _rng.randf() < 0.5 and not path.contains("signpost") and not path.contains("flag")
	sprite.z_index = 0 if is_tall else 1
	add_child(sprite)
	if frames > 1:
		sprite.frame = _rng.randi() % frames
		if not _reduced:
			var tween := sprite.create_tween().set_loops()
			for frame in frames:
				tween.tween_callback(sprite.set_frame.bind((sprite.frame + frame + 1) % frames))
				tween.tween_interval(0.12 + _rng.randf() * 0.04)
	var reach := maxf(size.x * scale_factor * 0.5, 20.0) if is_tall else maxf(size.x * scale_factor * 0.45, 18.0)
	_placed.append({"point": point, "tall": is_tall, "reach": reach})
	if not is_tall: return
	tall.append(sprite)
	var width := size.x * scale_factor
	if radius <= 0.0 and width < 60.0: return
	# Radii are authored at the 1.25 base scale. Wide pieces (shipwreck, wall
	# stubs, lookout rocks) get a row of circles along their base.
	var circle := minf(radius * scale_factor / SCALE if radius > 0.0 else size.y * scale_factor * 0.28, 36.0)
	var spans := maxi(1, int(ceil(width / (circle * 2.2))))
	for i in spans:
		var x := (i - (spans - 1) / 2.0) * (width - circle * 2.0) / maxf(1.0, spans - 1.0) if spans > 1 else 0.0
		solids.append({"point": point + Vector2(x, -circle * 0.5), "radius": circle})


## Distance inland from the coastline (negative in the water). Coastlines are
## radial: one vertex per equal angle step, rotated.
func _coast_radius(angle: float) -> float:
	var coast := _ground.coast_points
	var count := coast.size()
	var start := coast[0].angle()
	var f := wrapf(angle - start, 0.0, TAU) / TAU * count
	var i := int(f) % count
	return lerpf(coast[i].length(), coast[(i + 1) % count].length(), f - floorf(f))


func _inland(point: Vector2) -> float:
	return _coast_radius(point.angle()) - point.length()


## Inside the minigame arena everything stays at the minigame sprite scale.
static func art_scale(path: String, zone: String) -> float:
	if zone == "inner": return SCALE
	var file := path.get_file()
	for key in LANDMARK_ART:
		if file.begins_with(key): return LANDMARK_SCALE
	for key in BIG_ART:
		if file.begins_with(key): return BIG_SCALE
	return SCALE


static func _texture(path: String) -> Texture2D:
	if not _textures.has(path): _textures[path] = load(ROOT + path)
	return _textures[path]
