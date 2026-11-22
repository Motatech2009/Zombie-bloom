extends "res://scripts/campaign/defense_arena.gd"

const BUILT_SCENERY := preload("res://scripts/sectors/built_sector_scenery.gd")

var descriptor: Dictionary
var world: Node3D
var scenery: SectorScenery
var scenery_bounds: Array[AABB] = []

func ground() -> void:
	scenery = SectorScenery.new(self, descriptor) if descriptor.biome == 2 else BUILT_SCENERY.new(self, descriptor)
	ClayScenery.box(self, Vector3(110, .3, 110), Vector3(0, -.2, 0), scenery.ground_color(), "grass")
	var floor_body := StaticBody3D.new()
	add_child(floor_body)
	floor_body.collision_layer = 1
	VisualFactory.collider(floor_body, Vector3(110, .3, 110), Vector3(0, -.2, 0))
	scenery.floor_decor()
	for side in [-1, 1]:
		for horizontal in [true, false]:
			var border := StaticBody3D.new()
			add_child(border)
			border.position = Vector3(0, 0, side * 54) if horizontal else Vector3(side * 54, 0, 0)
			var size := Vector3(110, 2, .6) if horizontal else Vector3(.6, 2, 110)
			VisualFactory.collider(border, size, Vector3(0, 1, 0))
			VisualFactory.box(border, size, Vector3(0, 1, 0), scenery.boundary_color())

func props() -> void:
	scenery.obstacles()
	for house_data in descriptor.get("houses", []):
		var house := Node3D.new()
		house.set_script(load("res://scripts/clay/raid_house.gd"))
		house.world = world
		house.data = house_data
		house.position = house_data.pos
		house.rotation.y = house_data.yaw
		add_child(house)
	scenery.dressing()
	scenery = null

func add_obstacle(pos: Vector3, footprint: Vector3) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	body.position = pos
	VisualFactory.collider(body, footprint, Vector3(0, footprint.y / 2, 0))
	mark_solid(pos, Vector2(footprint.x + 1.2, footprint.z + 1.2))
	if descriptor.biome != 2:
		scenery_bounds.append(AABB(pos - Vector3(footprint.x / 2, 0, footprint.z / 2), footprint))

func clear_scenery_position(point: Vector3) -> Vector3:
	# A cached position from an older layout may be inside a new prop.
	if not scenery_bounds.any(func(bounds: AABB) -> bool: return bounds.grow(.4).has_point(point)):
		return point
	var plane := Vector2(point.x, point.z)
	var cell := Vector2i(((plane - navigation.offset) / navigation.cell_size).round())
	var region := Rect2i(cell - Vector2i(5, 5), Vector2i(11, 11)).intersection(navigation.region)
	var best := point
	var best_distance := INF
	for x in range(region.position.x, region.end.x):
		for y in range(region.position.y, region.end.y):
			var candidate := Vector2i(x, y)
			if navigation.is_point_solid(candidate):
				continue
			var free := navigation.get_point_position(candidate)
			var distance := plane.distance_squared_to(free)
			if distance < best_distance:
				best_distance = distance
				best = Vector3(free.x, point.y, free.y)
	return best
