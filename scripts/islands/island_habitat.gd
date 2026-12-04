class_name IslandHabitat
extends RefCounted
## Presentation-only variation. Never consumes the world/harvest RNG streams.
const NAMES := ["Fern jungle", "Flowering grove", "Sunwashed coast", "Moss woodland", "Coastal heath"]
const TINTS := [Color(0.79,0.94,0.87), Color(1.03,1.03,0.94), Color(1.12,1.04,0.84), Color(0.85,0.96,1.02), Color(0.98,0.97,1.06)]
const COVER := [[0,1,1,4,5], [0,3,3,4,6], [0,2,2,7,7], [0,1,4,5,0], [0,2,3,6,6]]
const MAX_COVER := 650
const MAX_TRAILS := 3
const GRID_STEP := 96.0
## Covers the largest rough (v3) coastline, headlands included.
const GRID_CELLS := 35
static func biome(seed_value: int) -> int:
	return posmod(seed_value * 17 + 31, NAMES.size())
static func tint(seed_value: int) -> Color:
	return TINTS[biome(seed_value)]
const DISPLAY_COURT_HALF := Vector2(400,340)

static func clearing_half(scene: String) -> Vector2:
	if scene == "res://scenes/island.tscn": return Vector2(340,300)
	match scene.get_file().get_basename():
		"treasure_island": return Vector2(450,410)
		"crab_cove", "parrot_point": return Vector2(380,350)
		"tiki_totems": return Vector2(230,350)
	return Vector2(560,460)
## Painted floor for each minigame's clearing (palette from the island art).
## mode: 0 mottled ground, 1 paved stone, 2 marsh with puddles.
const FLOORS := {
	"sand": {mode = 0, base = "f1dbcb", patch = "e4c7b2", dark = "d9bca6", speck = "ffffff"},
	"meadow": {mode = 0, base = "6f8f72", patch = "4f6b5e", dark = "e4c7b2", speck = "566c5d", light = "94ae88", flowers = 0.12},
	"blossom": {mode = 0, base = "6f8f72", patch = "94ae88", dark = "4f6b5e", speck = "566c5d", light = "94ae88", flowers = 0.32},
	"forest": {mode = 0, base = "566c5d", patch = "4f6b5e", dark = "3e5a55", speck = "3e5a55", light = "6f8f72", flowers = 0.03},
	"dirt": {mode = 0, base = "c9a386", patch = "b48b6a", dark = "8c6652", speck = "e4c7b2"},
	"ruins": {mode = 1, base = "c2b8c0", patch = "a89ca8", dark = "8a7e8e", line = "6b5f73", moss = "6f8f72", moss_amount = 0.3},
	"dark_ruins": {mode = 1, base = "a89ca8", patch = "8a7e8e", dark = "6b5f73", line = "5a5064", moss = "566c5d", moss_amount = 0.35},
	"wet_rock": {mode = 1, base = "a89ca8", patch = "8a7e8e", dark = "6b5f73", line = "5a5064", moss = "749ebe", moss_amount = 0.08},
	"marsh": {mode = 2, base = "566c5d", patch = "4f6b5e", dark = "6f8f72", speck = "3e5a55", line = "d9e4ed", flowers = 0.02},
}
const SCENE_FLOORS := {
	"island": "meadow", "treasure_island": "sand", "crab_cove": "sand", "turtle_beach": "sand",
	"seagull_roost": "sand", "cannon_cove": "sand", "coconut_squall": "sand", "quicksand_flats": "sand",
	"tiki_totems": "ruins", "skull_rock": "dark_ruins", "slippery_rocks": "wet_rock",
	"smugglers_den": "dirt", "powder_keg_point": "dirt", "parrot_point": "meadow",
	"bee_hive_hill": "blossom", "timber_isle": "meadow", "firefly_hollow": "forest",
	"overgrown_isle": "forest", "mosquito_marsh": "marsh",
}
static func floor_style(scene: String) -> Dictionary:
	var style: String = SCENE_FLOORS.get(scene.get_file().get_basename(), "meadow")
	# A distinct dirt court stays readable in grassy biomes.
	return FLOORS["dirt" if style in ["meadow","blossom","forest"] else style]

static func trail_distance(point: Vector2, trails: Array[PackedVector2Array]) -> float:
	var result := INF
	for trail in trails:
		for i in range(1,trail.size()):
			result = minf(result,point.distance_to(Geometry2D.get_closest_point_to_segment(point,trail[i-1],trail[i])))
	return result

static func trails(coast: PackedVector2Array, plants: Array[Dictionary], seed_value: int) -> Array[PackedVector2Array]:
	# Coarse one-time routing preserves saved tree/ore positions, leaving room for feet.
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-GRID_CELLS,-GRID_CELLS,GRID_CELLS*2+1,GRID_CELLS*2+1)
	grid.cell_size = Vector2.ONE * GRID_STEP
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in range(-GRID_CELLS,GRID_CELLS+1):
		for x in range(-GRID_CELLS,GRID_CELLS+1):
			var point := Vector2(x,y)*GRID_STEP
			grid.set_point_solid(Vector2i(x,y), not Geometry2D.is_point_in_polygon(point+point.normalized()*80,coast))
	for plant in plants:
		if plant.kind in [4,5]: continue
		var cell := Vector2i((plant.local/GRID_STEP).round())
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				if grid.is_in_boundsv(Vector2i(x,y)) and (Vector2(x,y)*GRID_STEP).distance_to(plant.local)<100:
					grid.set_point_solid(Vector2i(x,y))
	var result: Array[PackedVector2Array] = []
	for branch in MAX_TRAILS:
		var index := posmod(seed_value + branch*32, coast.size())
		var target := Vector2i((coast[index]*0.87/GRID_STEP).round())
		var best := Vector2i.ZERO
		var distance := INF
		for y in range(target.y-2,target.y+3):
			for x in range(target.x-2,target.x+3):
				var cell := Vector2i(x,y)
				if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell) and cell.distance_squared_to(target)<distance:
					best = cell
					distance = cell.distance_squared_to(target)
		# Rough (v3) coasts take the closest reachable route when trees wall one off;
		# v2 islands keep their original routes, since berry bushes sit at route ends.
		var path := grid.get_point_path(Vector2i.ZERO,best,coast.size()!=GeneratedIsland.VERTICES)
		if path.size()>2:
			for pass_index in 2:
				var rounded := PackedVector2Array([path[0]])
				for i in range(1,path.size()-1):
					var before := path[i].lerp(path[i-1],0.25)
					var after := path[i].lerp(path[i+1],0.25)
					var safe := true
					for plant in plants:
						if plant.kind in [4,5]: continue
						if plant.local.distance_to(Geometry2D.get_closest_point_to_segment(plant.local,before,after))<60:
							safe = false
							break
					if safe:
						rounded.append(before)
						rounded.append(after)
					else: rounded.append(path[i])
				rounded.append(path[-1])
				path = rounded
			result.append(path)
	return result
