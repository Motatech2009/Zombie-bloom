class_name SectorScenery
extends RefCounted

const PACKS := ["suburb", "industrial", "trees", "farm", "military"]
const WOODLAND_OBSTACLES := ["BroadTree", "DeadTree", "Rock", "TallTree", "FallenTree", "DeadTree"]
const WOODLAND_SHOULDERS := [
	["Fern", 2.6, .73], ["SmallRock", 1.5, .55], ["WildFern", 2.1, .62], ["LowRock", 2.1, .48],
]
const WOODLAND_EDGE := [["DeadTree", 3.9, 4.7], ["TallTree", 3.6, 5.4], ["BroadTree", 4.4, 4.4]]
const NATURE_PIECES := ["Fern", "WildFern", "Rock", "SmallRock", "LowRock"]
const TREE_PIECES := ["BroadTree", "DeadTree", "TallTree", "FallenTree", "GroveTree", "GroveDeadTree"]
const LEAF_MOTION := preload("res://scripts/clay/scenery_motion.gd")

static var catalog: Dictionary = {}
var biome: int
var arena: Node3D
var data: Dictionary
var lean: bool
var rng := RandomNumberGenerator.new()
var batches: Dictionary = {}

func _init(field: Node3D, descriptor: Dictionary) -> void:
	arena = field
	data = descriptor
	biome = int(data.biome)
	lean = MobilePlatform.lightweight()
	var coord: Vector2i = data.get("coord", Vector2i.ZERO)
	rng.seed = hash([data.seed, coord, data.get("visit", 0), "scenery"])

func ground_color() -> Color:
	return Color("3d5338")

func boundary_color() -> Color:
	return Color("293d40")

func floor_decor() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_normal(Vector3.UP)
	for i in range(4):
		var axis: Vector3 = SectorGenerator.EXITS[i].normalized()
		var y := -.036 + .0015 * i
		# All curves stay inside the generator's protected cross.
		ribbon(surface, axis, 3.85, 0.0, y, Color("605b43"))
		ribbon(surface, axis, 2.85, 0.0, y + .008, Color("857252"))
		ribbon(surface, axis, .20, -1.08, y + .016, Color("776447"))
		ribbon(surface, axis, .20, 1.08, y + .016, Color("776447"))
	add_ground_surface(surface, "SectorLanes")

func add_ground_surface(surface: SurfaceTool, node_name: String) -> void:
	var mat := ClayStyle.material(Color.WHITE, "road").duplicate() as StandardMaterial3D
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	var lanes := MeshInstance3D.new()
	lanes.name = node_name
	lanes.mesh = surface.commit()
	lanes.material_override = mat
	lanes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arena.add_child(lanes)

func ribbon(surface: SurfaceTool, axis: Vector3, half: float, offset: float, y: float, color: Color) -> void:
	var previous := Vector3.ZERO
	var previous_width := half
	var perpendicular := Vector3(-axis.z, 0, axis.x)
	var phase := axis.x * .85 + axis.z * .55
	for i in range(25):
		var t := i / 24.0
		var drift := 1.75 * sin(t * TAU * 1.45 + phase) * sin(t * PI)
		var width := half * (1.0 + .15 * sin(t * TAU * 4.0 + phase) * sin(t * PI))
		var center := axis * (54.0 * t) + perpendicular * (drift + offset) + Vector3.UP * y
		if i > 0 and (is_zero_approx(offset) or i > 3):
			quad(surface, previous - perpendicular * previous_width, previous + perpendicular * previous_width,
				center + perpendicular * width, center - perpendicular * width, color)
		previous = center
		previous_width = width

func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	surface.set_color(color)
	for point in [a, c, b, a, d, c]:
		surface.add_vertex(point)

func obstacles() -> void:
	for i in range(data.blocks.size()):
		var block: Dictionary = data.blocks[i]
		arena.add_obstacle(block.pos, woodland_obstacle(block.pos, block.size, i))
	for trunk in woodland_groves():
		arena.add_obstacle(trunk, Vector3(.95, 2.2, .95))

func woodland_obstacle(pos: Vector3, bounds: Vector3, index: int) -> Vector3:
	var piece: String = WOODLAND_OBSTACLES[index % WOODLAND_OBSTACLES.size()]
	var source := mesh(piece)
	var size := source.get_aabb().size
	var rotated := (size.x > size.z) != (bounds.x > bounds.z)
	var yaw := PI * .5 if rotated else 0.0
	if index % 2:
		yaw += PI
	var target := Vector3(bounds.z, bounds.y, bounds.x) if rotated else bounds
	var collider := bounds
	if piece in ["BroadTree", "TallTree", "DeadTree"]:
		target.y = minf(6.4, bounds.y + 2.5)
		collider = Vector3(minf(1.55, bounds.x), target.y * .61, minf(1.55, bounds.z))
	else:
		target.y = minf(2.15, bounds.y)
		collider.y = target.y
	store(piece, pos + Vector3.DOWN * .04, target / size, yaw, true)
	return collider

func woodland_groves() -> Array[Vector3]:
	var trunks: Array[Vector3] = []
	for direction in range(4):
		var axis: Vector3 = SectorGenerator.EXITS[direction].normalized()
		var across := Vector3(-axis.z, 0, axis.x)
		for side in [-1, 1]:
			for i in range(2):
				var pos: Vector3 = axis * (15.0 + i * 20.0 + rng.randf_range(-1.4, 1.4)) + across * side * (11.0 + rng.randf() * 2.0)
				if not free_for_dressing(pos) or near_spawn(pos):
					continue
				var piece := "GroveTree" if (i + direction) % 3 else "GroveDeadTree"
				var size := mesh(piece).get_aabb().size
				var stretch := rng.randf_range(3.8, 5.2) / size.y
				store(piece, pos + Vector3.DOWN * .04, Vector3.ONE * stretch, rng.randf_range(0.0, TAU), true)
				trunks.append(pos)
	return trunks

func near_spawn(pos: Vector3) -> bool:
	for point in data.get("spawns", []):
		if pos.distance_squared_to(point) < 9.0:
			return true
	return false

func dressing() -> void:
	for direction in range(4):
		var axis: Vector3 = SectorGenerator.EXITS[direction].normalized()
		var across := Vector3(-axis.z, 0, axis.x)
		# Low pieces on the shoulders leave the central lanes and all four exits clear.
		for side in [-1, 1]:
			for i in range(3 if lean else 4):
				var distance := 17.0 + i * (10.2 if lean else 8.3) + rng.randf_range(-1.2, 1.2)
				var offset := 7.75 + rng.randf_range(0.0, 1.25)
				var pos: Vector3 = axis * distance + across * side * offset + Vector3.DOWN * .035
				var item: Array = WOODLAND_SHOULDERS[(i + direction + (1 if side > 0 else 0)) % WOODLAND_SHOULDERS.size()]
				if free_for_dressing(pos):
					var yaw := rng.randf_range(0.0, TAU)
					detail(item, pos, yaw, not lean and i == 1 and side == 1)
	for side in [-1, 1]:
		for i in range(4 if lean else 5):
			var d := -37.0 + i * 18.5
			if absf(d) < 11.0:
				continue
			var item: Array = WOODLAND_EDGE[(i + (1 if side > 0 else 0)) % WOODLAND_EDGE.size()]
			detail(item, Vector3(side * 51.2, -.04, d), 0.0, false)
			detail(item, Vector3(d, -.04, side * 51.2), PI * .5, false)
	flush_batches()

func free_for_dressing(pos: Vector3) -> bool:
	for block in data.blocks:
		var half: Vector3 = block.size * .5 + Vector3(2.0, 0, 2.0)
		if absf(pos.x - block.pos.x) < half.x and absf(pos.z - block.pos.z) < half.z:
			return false
	for house in data.get("houses", []):
		if absf(pos.x - house.pos.x) < 9.0 and absf(pos.z - house.pos.z) < 10.0:
			return false
	return true

func detail(item: Array, pos: Vector3, yaw: float, moving: bool) -> void:
	var piece: String = item[0]
	var size := mesh(piece).get_aabb().size
	var stretch := float(item[1]) / maxf(size.x, size.z)
	var ratio := Vector3(stretch, float(item[2]) / size.y, stretch)
	if moving and piece in ["Fern", "WildFern"]:
		var root := Node3D.new()
		root.set_script(LEAF_MOTION)
		root.phase = rng.randf_range(0, TAU)
		root.speed = 1.2
		root.amplitude = .09
		arena.add_child(root)
		root.position = pos
		var fern := MeshInstance3D.new()
		fern.mesh = mesh(piece)
		fern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fern)
		fern.transform = Transform3D(Basis(Vector3.UP, yaw).scaled_local(ratio), Vector3.ZERO)
	else:
		store(piece, pos, ratio, yaw, false)

func store(piece: String, pos: Vector3, ratio: Vector3, yaw: float, shadow: bool, partition: String = "") -> void:
	var key := piece + ("_solid" if shadow else "_detail") + partition
	if not batches.has(key):
		batches[key] = {"piece": piece, "shadow": shadow, "transforms": []}
	batches[key].transforms.append(Transform3D(Basis(Vector3.UP, yaw).scaled_local(ratio), pos))

func flush_batches() -> void:
	var parent := Node3D.new()
	parent.name = "BiomeProps"
	arena.add_child(parent)
	for key in batches:
		var batch: Dictionary = batches[key]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh(batch.piece)
		multimesh.instance_count = batch.transforms.size()
		for i in range(multimesh.instance_count):
			multimesh.set_instance_transform(i, batch.transforms[i])
		var node := MultiMeshInstance3D.new()
		node.name = key
		node.multimesh = multimesh
		if not batch.shadow or lean:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	batches.clear()

func mesh(piece: String) -> Mesh:
	var family: String = PACKS[biome]
	if piece in NATURE_PIECES:
		family = "nature"
	elif piece in TREE_PIECES:
		family = "trees"
	if not catalog.has(family):
		var pack: PackedScene = load("res://assets/scenery/biomes/%s.glb" % family)
		var root := pack.instantiate()
		var meshes := {}
		for node in root.get_children():
			if node is MeshInstance3D:
				meshes[String(node.name)] = node.mesh
		root.free()
		catalog[family] = meshes
	return catalog[family][piece]
