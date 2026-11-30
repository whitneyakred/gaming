class_name IslandGroundCover
extends MultiMeshInstance2D
## One instanced draw per island, no per-blade nodes, physics, or network updates.
const ATLAS := preload("res://assets/terrain/ground_cover.png")
const WIND := preload("res://shaders/ground_cover.gdshader")
var locations := PackedVector2Array()
var motes: MultiMeshInstance2D
func _ready() -> void:
	GameWindow.preferences_changed.connect(update_motion)
func update_motion() -> void:
	var amount := 0.0 if GameWindow.preferences.get("reduced_motion",false) else 1.0
	if material: material.set_shader_parameter("wind_strength",amount)
	if is_instance_valid(motes):
		motes.visible = amount > 0

func build(coast: PackedVector2Array, court: PackedVector2Array, trails: Array[PackedVector2Array], seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 381703
	var habitat := IslandHabitat.biome(seed_value)
	var target_count: int = [650,480,290,570,420][habitat]
	locations.clear()
	# Jittered cells cover the entire shore instead of concentrating around clusters.
	var candidates: Array[Vector2] = []
	for y in range(-2400,2401,105):
		for x in range(-2400,2401,105):
			candidates.append(Vector2(x,y)+Vector2(rng.randf_range(-20,20),rng.randf_range(-20,20)))
	for i in range(candidates.size()-1,0,-1):
		var j := rng.randi_range(0,i)
		var swap := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = swap
	var sprites: Array[Dictionary] = []
	for candidate in candidates:
		if sprites.size() >= target_count: break
		var point := candidate.snapped(Vector2(3,3))
		if not Geometry2D.is_point_in_polygon(point+point.normalized()*145,coast): continue
		if Geometry2D.is_point_in_polygon(point,court): continue
		if IslandHabitat.trail_distance(point,trails)<62: continue
		var kind: int = IslandHabitat.COVER[habitat][rng.randi_range(0,4)]
		sprites.append({"point":point,"kind":kind,"size":rng.randf_range(44,94),"phase":rng.randf(),"tone":rng.randf_range(0.88,1.08)})
		locations.append(point)
	sprites.sort_custom(func(a: Dictionary,b: Dictionary)->bool: return a.point.y<b.point.y)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_2D
	instances.use_colors = true
	instances.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	instances.mesh = quad
	instances.instance_count = sprites.size()
	for i in sprites.size():
		var entry: Dictionary = sprites[i]
		var size: float = entry.size
		instances.set_instance_transform_2d(i,Transform2D(Vector2(size,0),Vector2(0,size),entry.point-Vector2(0,size*0.3)))
		instances.set_instance_color(i,Color(entry.tone,entry.tone,entry.tone,1))
		instances.set_instance_custom_data(i,Color(entry.kind,entry.phase,0,0))
	multimesh = instances
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var paint := ShaderMaterial.new()
	paint.shader = WIND
	paint.set_shader_parameter("cover_atlas",ATLAS)
	material = paint
	# A few local pollen/firefly pixels give the understory movement without particles.
	motes = MultiMeshInstance2D.new()
	var sparks := MultiMesh.new()
	sparks.transform_format = MultiMesh.TRANSFORM_2D
	sparks.use_colors = true
	sparks.use_custom_data = true
	sparks.mesh = quad
	sparks.instance_count = mini(18,locations.size())
	for i in sparks.instance_count:
		var point := locations[i*locations.size()/sparks.instance_count]
		sparks.set_instance_transform_2d(i,Transform2D(Vector2(3,0),Vector2(0,3),point-Vector2(0,20)))
		var color := Color("c6d995") if habitat in [0,3] else Color("e8cba7")
		color.a = 0.6
		sparks.set_instance_color(i,color)
		sparks.set_instance_custom_data(i,Color(rng.randf(),0,0,0))
	motes.multimesh = sparks
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://shaders/island_motes.gdshader")
	motes.material = glow
	add_child(motes)
	update_motion()
