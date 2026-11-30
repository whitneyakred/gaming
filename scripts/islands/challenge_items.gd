class_name ChallengeItems
extends RefCounted
## Private objective counters, never registered as voyage loot.
const TOKENS := [&"gold_coin", &"crab_meat", &"mango", &"banana", &"papaya", &"fresh_water", &"compass", &"gunpowder", &"glow_jar", &"cannonball", &"torch", &"honey"]
static var definitions: Dictionary = {}
static func definition(id: StringName) -> ItemData:
	var item: ItemData = ItemDatabase.get_item(id)
	if item != null or id not in TOKENS: return item
	if definitions.has(id): return definitions[id]
	item = ItemData.new()
	item.id = id
	item.display_name = String(id).replace("_", " ").capitalize()
	item.max_stack = 999
	if id == &"crab_meat": item.icon = MinigameArt.texture("crab_cove_island/2_crabs/icon_crab_meat_16x16.png")
	elif id in [&"mango", &"banana", &"papaya", &"fresh_water"]:
		item.icon = MinigameArt.texture("parrot_point_island/4_ui_and_icons/icon_%s_16x16.png" % id)
	elif id in [&"gunpowder", &"cannonball"]:
		var icon := AtlasTexture.new()
		icon.atlas = MinigameArt.texture("powder_keg_point/gameplay_atlas.png" if id == &"gunpowder" else "cannon_cove/gameplay_atlas.png")
		var cell := icon.atlas.get_size() / Vector2(4, 2)
		icon.region = Rect2(Vector2.ZERO if id == &"gunpowder" else Vector2(cell.x, cell.y), cell)
		item.icon = icon
	elif id == &"compass":
		var icon := AtlasTexture.new()
		icon.atlas = MinigameArt.texture("overgrown_isle/gameplay_atlas.png")
		var cell := icon.atlas.get_size() / Vector2(4, 2)
		icon.region = Rect2(Vector2(0, cell.y), cell)
		item.icon = icon
	elif id in [&"honey", &"glow_jar"]:
		var icon := AtlasTexture.new()
		icon.atlas = MinigameArt.texture("bee_hive_hill/gameplay_atlas.png" if id == &"honey" else "firefly_hollow/gameplay_atlas.png")
		var cell := icon.atlas.get_size()/Vector2(4,2)
		icon.region = Rect2(Vector2(cell.x*2,0) if id == &"honey" else Vector2(cell.x,cell.y),cell)
		item.icon = icon
	elif id == &"gold_coin": item.icon = MinigameArt.texture("treasure_island/3_gameplay/coin.png")
	definitions[id] = item
	return item
