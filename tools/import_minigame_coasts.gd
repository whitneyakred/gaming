extends SceneTree
const PACKS = {"treasure_island":"treasure_island", "crab_cove":"crab_cove_island", "tiki_totems":"tiki_island", "parrot_point":"parrot_point_island"}
func _initialize() -> void:
	for island in PACKS:
		var base: String = "res://assets/minigames/" + PACKS[island] + "/1_island_layers/" + island
		var source := Image.load_from_file(base + "_walkable_mask.png")
		var bitmap := BitMap.new()
		bitmap.create(source.get_size())
		for y in source.get_height():
			for x in source.get_width():
				bitmap.set_bit(x, y, source.get_pixel(x,y).r > 0.5)
		# Join the painted dock to land before tracing (same shared dock in all packs).
		bitmap.set_bit_rect(Rect2i(376, 596, 17, 106), true)
		var outlines := bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, source.get_size()), 1.5)
		var text := '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://scripts/islands/island_terrain.gd" id="1"]\n[ext_resource type="Texture2D" path="%s_full.png" id="2"]\n\n[node name="Terrain" type="Node2D"]\nz_index = -10\ntexture_filter = 1\nscript = ExtResource("1")\nart = ExtResource("2")\n' % base
		var largest := 0
		for i in outlines.size():
			if outlines[i].size() > outlines[largest].size(): largest = i
		for i in outlines.size():
			var coords: PackedStringArray = []
			for p in outlines[i]:
				var point: Vector2 = (p - Vector2(384,384)) * 1.25
				coords.append(str(point.x)); coords.append(str(point.y))
			var polygon := "PackedVector2Array(" + ", ".join(coords) + ")"
			if i == largest: text += "walkable_outline = " + polygon + "\n"
		# Trace enclosed water separately; BitMap's opaque outlines omit holes.
		for y in source.get_height():
			for x in source.get_width(): bitmap.set_bit(x,y,not bitmap.get_bit(x,y))
		var water := bitmap.opaque_to_polygons(Rect2i(Vector2i.ZERO, source.get_size()),1.5)
		text += 'cliffs_path = NodePath("Pools")\n\n[node name="Pools" type="StaticBody2D" parent="."]\n'
		for i in water.size():
			var outside := false
			var coords: PackedStringArray = []
			for p in water[i]:
				if p.x <= 1 or p.y <= 1 or p.x >= 767 or p.y >= 767: outside = true
				var point: Vector2 = (p - Vector2(384,384)) * 1.25
				coords.append(str(point.x)); coords.append(str(point.y))
			if not outside:
				text += '\n[node name="Pool%d" type="CollisionPolygon2D" parent="Pools"]\npolygon = PackedVector2Array(%s)\n' % [i, ", ".join(coords)]
		FileAccess.open("res://scenes/islands/" + island + "_terrain.tscn", FileAccess.WRITE).store_string(text)
	quit()
