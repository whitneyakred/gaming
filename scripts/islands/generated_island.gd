class_name GeneratedIsland
extends WorldIsland
## Geometry is built once from a per-island seed. All clients use the same layout.
const VERTICES := 96
const CLEARING := Rect2(-560, -460, 1120, 920)
var terrain_seed := 1
var coast_points := PackedVector2Array()
var footprint := 0.0
var terrain: Node2D

static func outline(seed_value: int, version: int = WorldLayout.VERSION) -> PackedVector2Array:
	if version >= 3: return rough_outline(seed_value)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var size := Vector2(rng.randf_range(1550,2150),rng.randf_range(1250,1850))
	var phase := Vector3(rng.randf_range(0,TAU),rng.randf_range(0,TAU),rng.randf_range(0,TAU))
	var turn := rng.randf_range(0,TAU)
	var lobes := rng.randi_range(2,4)
	var points := PackedVector2Array()
	for i in VERTICES:
		var angle := TAU*i/VERTICES
		var direction := Vector2.from_angle(angle)
		var ellipse := (direction*size).length()
		var shape := 1.0 + sin(angle*lobes+phase.x)*0.16 + sin(angle*5.0+phase.y)*0.085 + sin(angle*9.0+phase.z)*0.025
		# A guaranteed wide interior keeps the clearing and its approaches playable.
		points.append((direction*maxf(ellipse*shape,1030.0)).rotated(turn).snapped(Vector2(3,3)))
	return points

## Layout v3: craggier coast with coves, headlands and a rough, broken edge.
## Still one radial (star-shaped) outline, so collision, swimming and map
## outlines keep working unchanged.
const ROUGH_VERTICES := 168
static func rough_outline(seed_value: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var size := Vector2(rng.randf_range(1550,2150),rng.randf_range(1250,1850))
	var phase := Vector3(rng.randf_range(0,TAU),rng.randf_range(0,TAU),rng.randf_range(0,TAU))
	var turn := rng.randf_range(0,TAU)
	var lobes := rng.randi_range(2,4)
	# Coves bite into the land, headlands push out; widths are in radians.
	var features: Array[Vector3] = []
	for i in rng.randi_range(1,3): features.append(Vector3(rng.randf_range(0,TAU),rng.randf_range(0.14,0.32),-rng.randf_range(0.12,0.24)))
	for i in rng.randi_range(1,3): features.append(Vector3(rng.randf_range(0,TAU),rng.randf_range(0.08,0.2),rng.randf_range(0.1,0.22)))
	# Smoothed random jitter gives a natural broken edge (no visible sine rhythm).
	var jitter := PackedFloat32Array()
	for i in ROUGH_VERTICES: jitter.append(rng.randf_range(-1.0,1.0))
	var points := PackedVector2Array()
	for i in ROUGH_VERTICES:
		var angle := TAU*i/ROUGH_VERTICES
		var direction := Vector2.from_angle(angle)
		var ellipse := (direction*size).length()
		var shape := 1.0 + sin(angle*lobes+phase.x)*0.14 + sin(angle*5.0+phase.y)*0.06 + sin(angle*11.0+phase.z)*0.02
		for feature in features:
			var gap := absf(wrapf(angle-feature.x,-PI,PI))
			shape += feature.z*exp(-gap*gap/(2.0*feature.y*feature.y))
		var rough := jitter[i]*0.5 + (jitter[(i+1)%ROUGH_VERTICES]+jitter[(i+ROUGH_VERTICES-1)%ROUGH_VERTICES])*0.25
		shape += rough*0.035
		points.append((direction*maxf(ellipse*shape,1030.0)).rotated(turn).snapped(Vector2(3,3)))
	return points

func configure(seed_value: int, version: int = WorldLayout.VERSION) -> void:
	terrain_seed = seed_value
	coast_points = outline(seed_value,version)
	for point in coast_points: footprint = maxf(footprint,point.length())
	# Choose a real shoreline landing; never inherit the old picture's dock.
	var landing := coast_points[coast_points.size()/4]
	dock_offset = landing.normalized()*(landing.length()+100.0)
	var land := StaticBody2D.new()
	land.name = "Land"
	var coast := CollisionPolygon2D.new()
	coast.name = "Coast"
	coast.polygon = coast_points
	land.add_child(coast)
	add_child(land)

func _ready() -> void:
	super._ready()
	terrain = IslandGround.new()
	terrain.name = "Terrain"
	add_child(terrain)
	terrain.build(coast_points,terrain_seed,true,IslandHabitat.clearing_half(scene),scene)

func challenge_position() -> Vector2:
	return to_global(Vector2(0,-220))
