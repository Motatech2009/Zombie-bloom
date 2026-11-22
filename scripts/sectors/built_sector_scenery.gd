extends "res://scripts/sectors/sector_scenery.gd"

enum Placement { SOLID, DETAIL, EXTRA }

const PLOTS := [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
const GROUND := {0: Color("536543"), 1: Color("534f48"), 3: Color("676946"), 4: Color("575f4d")}
const BOUNDARY := {0: Color("3d4b3a"), 1: Color("414947"), 3: Color("50543a"), 4: Color("42493f")}
const INSIDE := Rect2(-52.7, -52.7, 105.4, 105.4)
const CLEAR_CROSS := 8.0
const LOT := -.044
const PAVING := -.036
const DETAIL := -.028
const MARK := -.019

var ground_mesh := SurfaceTool.new()
var occupied: Array[Rect2] = []
var reserved: Array[Rect2] = []

func _init(field: Node3D, descriptor: Dictionary) -> void:
	super(field, descriptor)

func ground_color() -> Color:
	return GROUND[biome]

func boundary_color() -> Color:
	return BOUNDARY[biome]

func floor_decor() -> void:
	ground_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	ground_mesh.set_normal(Vector3.UP)
	match biome:
		0: suburb_streets()
		1: road_cross(5.25, Color("515758"), PAVING)
		3: farm_tracks()
		4: road_cross(4.6, Color("414940"), PAVING)

func obstacles() -> void:
	for house in data.get("houses", []):
		var home: Vector2 = Vector2(house.pos.x, house.pos.z)
		reserved.append(Rect2(home - Vector2(5.8, 5.9), Vector2(11.6, 11.8)))
		var end := signf(home.y) * 6.5
		reserved.append(Rect2(home.x - 2.3, minf(end, home.y), 4.6, absf(home.y - end)))
	# The central airdrop and convoy use the lanes. The nest sits on their shoulder.
	reserved.append(Rect2(8.0, -11.0, 8.0, 6.0))
	if data.get("special16", "") == "post":
		reserved.append(Rect2(-14.0, -14.0, 28.0, 28.0))
	match biome:
		0: suburb()
		1: industrial()
		3: farm()
		4: military()

func dressing() -> void:
	add_ground_surface(ground_mesh, "SectorLanes")
	flush_batches()

func suburb_streets() -> void:
	road_cross(6.35, Color("96907e"), LOT)
	road_cross(4.45, Color("60645d"), PAVING)
	road_cross(4.2, Color("364249"), DETAIL)
	for direction in SectorGenerator.DIRECTIONS:
		var axis := Vector2(direction)
		var across := perpendicular(axis)
		for distance in range(10, 52, 4):
			for side: float in [-1.0, 1.0]:
				var slab := axis * float(distance) + across * (side * 5.37)
				line(slab - across * .84, slab + across * .84, .045, Color("6d7064"), MARK)
			if distance > 14:
				line(axis * (distance - .56), axis * (distance + .6), .09, Color("a49f79"), MARK)
		for stripe: float in [-2.8, -1.4, 0.0, 1.4, 2.8]:
			var crossing := axis * 7.5 + across * stripe
			line(crossing - axis * .84, crossing + axis * .84, .53, Color("aaa992"), MARK)

func suburb() -> void:
	for house in data.get("houses", []):
		var home: Vector2 = Vector2(house.pos.x, house.pos.z)
		var front := -signf(home.y)
		var side := signf(home.x)
		patch(home + Vector2(0, 1.5 * front), Vector2(20.0, 20.0), Color("66704b"), LOT)
		line(home + Vector2(0, 6.0 * front), Vector2(home.x, -front * 6.15), 2.65, Color("8d8979"), PAVING)
		line(home + Vector2(7.2 * side, 3.0 * front), Vector2(home.x + 7.2 * side, -front * 6.15), 3.0, Color("797d72"), PAVING)
		var fence_line := home.y + 9.0 * front
		for offset in [-5.85, -3.55, 3.55, 5.85]:
			place("PicketFence", Vector2(home.x + offset, fence_line), 2.26, PI * .5)
		place("Clothesline", home + Vector2(-3.4 * side, -8.3 * front), 2.9, PI / 2.0, Placement.DETAIL)
		var tree := home + Vector2(7.9 * side, -5.9 * front)
		place("GroveTree", tree, 3.6, PI / 2.0, Placement.SOLID, Vector2(0.0, -front))
		patch(home + Vector2(-3.7 * side, 5.9 * front), Vector2(2.7, 1.3), Color("4f5940"), DETAIL)
		place("WildFern", home + Vector2(-3.7 * side, 6.4 * front), 1.4, 0.0, Placement.EXTRA)

	for side: float in [-1.0, 1.0]:
		var bus_stop := Vector2(side * 9.75, side * 31.0)
		rectangle(bus_stop, Vector2(7.0, 7.8), Color("848577"), LOT)
		place("BusShelter", bus_stop, 3.65, PI if side > 0 else 0.0, Placement.SOLID, Vector2.DOWN)
		var sign_position := bus_stop + Vector2(-side * 2.6, 2.9)
		place("StreetSign", sign_position, 1.95, PI * .5, Placement.DETAIL)
		line(bus_stop + Vector2(-5.0 * side, -3.1), bus_stop + Vector2(-5.0 * side, 3.1), .14, Color("a49864"), MARK)

		var playground := Vector2(-side * 12.0, side * 39.0)
		patch(playground, Vector2(9.0, 7.6), Color("807457"), LOT)
		place("Swing", playground, 2.45, PI * .5, Placement.DETAIL, Vector2.DOWN)
		place("GroveTree", playground + Vector2(-3.7 * side, 1.8), 3.0, 0.0, Placement.EXTRA)
		place("Fern", playground + Vector2(3.5 * side, -.75), 1.2, 0.0, Placement.EXTRA)
		for distance in [-41.0, -18.0, 19.0, 41.0]:
			place("StreetLight", Vector2(side * 5.9, distance), 3.05, 0.0 if side > 0 else PI, Placement.EXTRA)
			place("StreetLight", Vector2(distance, side * 5.9), 3.05, PI * .5 if side > 0 else -PI * .5, Placement.EXTRA)

func industrial() -> void:
	for plot: Vector2 in PLOTS:
		var yard := plot * Vector2(29.8, 29.1)
		rectangle(yard, Vector2(39.6, 39.0), Color("716e65"), LOT)
		rectangle(yard, Vector2(37.7, 37.1), Color("696b65"), PAVING)
		var entry := plot * Vector2(30.0, 10.0)
		rectangle(entry, Vector2(11.6, 11.7), Color("635f58"), LOT)
		for offset in [18.0, 29.0, 40.0]:
			line(plot * Vector2(offset, 11.5), plot * Vector2(offset, 46.8), .055, Color("484e4b"), DETAIL)
		for offset in [20.0, 33.0, 44.6]:
			line(plot * Vector2(11.4, offset), plot * Vector2(48.1, offset), .055, Color("484e4b"), DETAIL)

		# Keep the open apron in front of the row for pedestrians and loading.
		for bay in range(3):
			var berth := plot * Vector2(17.6 + bay * 7.15, 40.7)
			var yaw := PI if (bay + (1 if plot.x < 0 else 0)) % 2 else 0.0
			place("Container", berth, 5.6, yaw, Placement.SOLID, Vector2.DOWN)
			var bay_line := berth + Vector2(0, -plot.y * 3.25)
			line(bay_line - Vector2(3.15, 0), bay_line + Vector2(3.15, 0), .13, Color("9f905b"), MARK)
			line(bay_line + Vector2(3.15, 0), bay_line + Vector2(3.15, plot.y * 5.5), .13, Color("9f905b"), MARK)
		var loading := plot * Vector2(15.8, 22.0)
		rectangle(loading, Vector2(8.6, 13.0), Color("565b57"), DETAIL)
		place("Container", loading + Vector2(.4 * plot.x, -3.0 * plot.y), 5.5, plot.y * PI * .5,
			Placement.SOLID, Vector2.DOWN)
		place("Crate", loading + Vector2(1.9 * plot.x, 2.6 * plot.y), 1.48, 0.0,
			Placement.SOLID, Vector2.DOWN)
		place("Pallet", loading + Vector2(-.8 * plot.x, 3.9 * plot.y), 1.65, 0.0, Placement.DETAIL)
		line(loading + Vector2(-3.9, -5.8), loading + Vector2(-3.9, 5.8), .19, Color("9e8954"), MARK)
		line(loading + Vector2(3.9, -5.8), loading + Vector2(3.9, 5.8), .19, Color("9e8954"), MARK)
		patch(loading + Vector2(1.9 * plot.x, 4.55 * plot.y), Vector2(2.6, 2.2), Color("4b4e47"), MARK)
		var pipe_rack := plot * Vector2(44.3, 18.8)
		rectangle(pipe_rack, Vector2(5.0, 8.0), Color("545957"), DETAIL)
		place("LongPipe", pipe_rack + Vector2(-plot.x * 1.1, .4), 3.5, 0.0, Placement.SOLID, Vector2.DOWN)
		place("LongPipe", pipe_rack + Vector2(plot.x * 1.1, .3), 3.25, 0.0, Placement.DETAIL)
		place("PipeElbow", pipe_rack + Vector2(0, 3.3 * plot.y), 1.6, 0.0, Placement.EXTRA)
		place("Puddle", plot * Vector2(20.8, 12.7), 3.3, 0.0, Placement.DETAIL)
		for i in range(5):
			var start := plot * Vector2(25.4 + 2.0 * i, 12.2)
			line(start, start + plot * Vector2(1.0, -1.2), .26, Color("b29a62"), MARK)
	for house in data.get("houses", []):
		var home := Vector2(house.pos.x, house.pos.z)
		var outer := signf(home.x)
		var dock := home + Vector2(7.9 * outer, 0)
		rectangle(dock, Vector2(5.8, 8.7), Color("7b7163"), DETAIL)
		var crate := place("Crate", dock + Vector2(1.5 * outer, 1.65), 1.45, 0.0, Placement.SOLID, Vector2.DOWN)
		if crate.is_finite():
			place("SmallCrate", crate + Vector2(0, 1.6), .90, PI * .5, Placement.EXTRA)
		place("Pallet", dock + Vector2(.6 * outer, -1.7), 1.6, 0.0, Placement.DETAIL)
		# The rolling door sits against the existing side wall. The front entry stays clear.
		var door_size := mesh("Rollup").get_aabb().size
		var door_scale := 2.8 / door_size.z
		store("Rollup", on_floor(home + Vector2(5.32 * outer, .60), -.044),
			Vector3(door_scale * .51, door_scale, door_scale), 0.0 if outer > 0 else PI, true)

func farm_tracks() -> void:
	road_cross(3.3, Color("73684c"), LOT)
	road_cross(2.65, Color("937954"), PAVING)
	for direction in SectorGenerator.DIRECTIONS:
		var axis := Vector2(direction)
		var across := perpendicular(axis)
		for side: float in [-1.0, 1.0]:
			for distance in range(8, 52, 6):
				var start := axis * distance + across * (side * 1.01)
				var end := start + axis * 5.6 + across * (.10 * sin(float(distance)))
				line(start, end, .30, Color("796448"), DETAIL)

func farm() -> void:
	for plot: Vector2 in PLOTS:
		var field := plot * Vector2(29.7, 39.7)
		patch(field, Vector2(34.8, 14.9), Color("6e553a"), LOT)
		for row in range(5):
			var z := (34.35 + 2.75 * row) * plot.y
			var row_color := Color("886a46") if row % 2 == 0 else Color("806040")
			line(Vector2(13.4 * plot.x, z), Vector2(45.8 * plot.x, z), 1.76, row_color, PAVING)
			if row in [1, 3]:
				for column in range(7):
					var x := (15.5 + 4.8 * column) * plot.x
					var crop := "CropBed" if row == 1 else "YoungCrops"
					var mode := Placement.EXTRA if column % 3 == 1 else Placement.DETAIL
					place(crop, Vector2(x, z), 4.55, -PI * .5 if plot.x < 0 else PI * .5, mode)
		# Break the rail along the headland so the tractor has room to turn.
		for x in [17.1, 20.2, 34.8, 37.9, 41.0]:
			place("RailFence", Vector2(x * plot.x, 47.9 * plot.y), 3.0, PI * .5)
		var path := field + Vector2(-18.0 * plot.x, 0)
		line(Vector2(0, path.y), Vector2(13.1 * plot.x, path.y), 2.75, Color("8a714d"), LOT + .001)
		place("Sprinkler", field + Vector2(1.45 * plot.x, .15), .9, 0.0, Placement.EXTRA)
		if plot.x == plot.y:
			place("Tractor", path, 3.4, 0.0 if plot.y > 0 else PI, Placement.SOLID, Vector2.DOWN)
		else:
			place("Silo", Vector2(plot.x * 37.2, plot.y * 19.0), 4.6, 0.0, Placement.SOLID, Vector2.DOWN)
			patch(plot * Vector2(37.2, 19.0), Vector2(8.5, 8.6), Color("857659"), LOT)
		var kitchen_garden := plot * Vector2(13.05, 20.1)
		patch(kitchen_garden, Vector2(8.4, 15.7), Color("725b40"), LOT)
		for x in [10.65, 13.05, 15.45]:
			line(plot * Vector2(x, 13.3), plot * Vector2(x, 27.0), 1.55, Color("826447"), PAVING)
		for z in [15.25, 19.9, 24.55]:
			place("YoungCrops", plot * Vector2(13.05, z), 4.45, 0.0, Placement.DETAIL)
	for house in data.get("houses", []):
		var home := Vector2(house.pos.x, house.pos.z)
		var front := -signf(home.y)
		var side := signf(home.x)
		patch(home, Vector2(16.0, 15.3), Color("857958"), LOT)
		line(home + Vector2(0, 5.9 * front), Vector2(home.x, -front * 2.55), 2.5, Color("847252"), LOT + .002)
		var harvest := home + Vector2(side * 6.4, front * 6.8)
		place("HarvestCrate", harvest, 1.45, 0.0, Placement.DETAIL)
		place("EmptyCrate", harvest + Vector2(-side * 1.8, .3), 1.1, 0.0, Placement.EXTRA)

func military() -> void:
	for direction in SectorGenerator.DIRECTIONS:
		var axis := Vector2(direction)
		var across := perpendicular(axis)
		var along_lane := absf(axis.y) > .5
		var parallel := 0.0 if along_lane else PI * .5
		rectangle(axis * 34.5, Vector2(30.0, 18.0) if along_lane else Vector2(18.0, 30.0), Color("6a6960"), LOT)
		rectangle(axis * 34.5, Vector2(11.5, 18.0) if along_lane else Vector2(18.0, 11.5), Color("575b51"), DETAIL)
		var booth := axis * 34.5 + across * 10.95
		place("Guardhouse", booth, 3.4, parallel if along_lane else parallel + PI, Placement.SOLID, axis)
		place("FieldBunker", booth - axis * 2.6, .82, parallel, Placement.DETAIL)
		var barrier := axis * 32.2 - across * 11.4
		place("Sandbags", barrier, 2.6, parallel, Placement.SOLID, axis)
		place("Sandbags", barrier + axis * 2.77, 2.6, parallel, Placement.SOLID, axis)
		place("BrokenGate", barrier + axis * 6.1, 2.1, parallel, Placement.DETAIL)
		place("Gate", barrier + axis * 8.2, 2.1, parallel, Placement.SOLID)
		place("LowRock", booth + axis * 3.6, 1.9, parallel, Placement.EXTRA)
		patch(axis * 37.25 + across * 3.1, Vector2(4.1, 3.1), Color("494e45"), DETAIL + .003)
		var arrow := axis * 40.0
		line(arrow - axis * 1.2, arrow + axis * .8, .28, Color("a28c57"), MARK)
		for side in [-1.0, 1.0]:
			line(arrow + axis * .8, arrow + across * side * .72, .25, Color("a28c57"), MARK + .001)
		for side: float in [-1.0, 1.0]:
			var line_position: Vector2 = across * (side * 4.7)
			line(axis * 24.8 + line_position, axis * 44.1 + line_position, .14, Color("98865b"), MARK)
			for i in range(5):
				var mark: Vector2 = axis * 29.5 + across * (side * (1.3 + .65 * i))
				line(mark - axis * .68, mark + axis * .68, .33, Color("88856d"), MARK)
	for plot: Vector2 in PLOTS:
		var camp := plot * Vector2(16.4, 21.6)
		patch(camp, Vector2(13.9, 17.3), Color("777057"), LOT)
		line(camp + Vector2(-7.4 * plot.x, -2.6 * plot.y), camp + Vector2(5.6 * plot.x, -2.6 * plot.y),
			2.2, Color("706a54"), PAVING)
		place("Tent", camp + Vector2(-.7 * plot.x, 1.5 * plot.y), 4.5, PI * .5, Placement.SOLID, Vector2.RIGHT)
		place("Tent", camp + Vector2(1.7 * plot.x, -6.1 * plot.y), 4.4, PI * .5, Placement.SOLID, Vector2.RIGHT)
		for index in range(4):
			var fence := camp + Vector2(-5.4 * plot.x, (index - 1.5) * 2.18 + 2.1 * plot.y)
			var piece := "BrokenGate" if index == 1 else "Gate"
			place(piece, fence, 2.24, 0.0, Placement.DETAIL if index == 1 else Placement.SOLID)
		place("Radio", camp + Vector2(.1, -3.4 * plot.y), .76, PI / 2.0, Placement.EXTRA)
		place("Sandbags", camp + Vector2(-4.4 * plot.x, -6.5 * plot.y), 2.5, PI / 2.0,
			Placement.SOLID, Vector2.RIGHT)
		place("LowRock", camp + Vector2(-6.1 * plot.x, 5.8 * plot.y), 1.6, .5, Placement.EXTRA)
	for house in data.get("houses", []):
		var home := Vector2(house.pos.x, house.pos.z)
		var front := -signf(home.y)
		rectangle(home, Vector2(15.5, 14.6), Color("676b5b"), LOT)
		line(home + Vector2(0, 5.8 * front), Vector2(home.x, -4.6 * front), 2.65, Color("777769"), LOT)
		place("Sandbags", home + Vector2(4.0 * signf(home.x), 7.7 * front), 2.55, PI / 2.0,
			Placement.SOLID, Vector2.RIGHT)

func place(piece: String, point: Vector2, length: float, yaw: float = 0.0,
	mode: Placement = Placement.SOLID, along: Vector2 = Vector2.ZERO) -> Vector2:
	var size := mesh(piece).get_aabb().size
	var scale := length / maxf(size.x, maxf(size.y, size.z))
	size *= scale
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	var width := Vector2(c * size.x + s * size.z, s * size.x + c * size.z)
	var solid := mode == Placement.SOLID
	var offsets := [0.0] if along == Vector2.ZERO else [0.0, 1.4, -1.4, 2.8, -2.8]
	for offset in offsets:
		var anchor: Vector2 = point + along * offset
		var area := Rect2(anchor - width * .5, width)
		if not placement_clear(area, solid):
			continue
		occupied.append(area)
		if solid:
			arena.add_obstacle(on_floor(anchor, 0.0), Vector3(width.x, size.y, width.y))
		if not (lean and mode == Placement.EXTRA):
			var quadrant := "_%d%d" % [int(anchor.x > 0.0), int(anchor.y > 0.0)]
			store(piece, on_floor(anchor, -.044), Vector3.ONE * scale, yaw, solid, quadrant)
		return anchor
	return Vector2.INF

func placement_clear(area: Rect2, solid: bool) -> bool:
	if not INSIDE.encloses(area):
		return false
	for region in reserved:
		if area.intersects(region):
			return false
	for prior in occupied:
		if area.intersects(prior):
			return false
	if not solid:
		return true
	# Size checks include the entire object's footprint, not just its pivot.
	var near_x := area.position.x < CLEAR_CROSS and area.end.x > -CLEAR_CROSS
	var near_z := area.position.y < CLEAR_CROSS and area.end.y > -CLEAR_CROSS
	if near_x or near_z:
		return false
	var clearance := area.grow(1.74)
	for spawn in data.get("spawns", []):
		if clearance.has_point(Vector2(spawn.x, spawn.z)):
			return false
	return true

func road_cross(half_width: float, color: Color, height: float) -> void:
	rectangle(Vector2.ZERO, Vector2(108, half_width * 2), color, height)
	for side: float in [-1.0, 1.0]:
		rectangle(Vector2(0, side * (54.0 + half_width) * .5), Vector2(half_width * 2, 54.0 - half_width),
			color, height)

func rectangle(center: Vector2, size: Vector2, color: Color, height: float) -> void:
	var start := center - size * .5
	var end := center + size * .5
	quad(ground_mesh, on_floor(start, height), Vector3(start.x, height, end.y), on_floor(end, height),
		Vector3(end.x, height, start.y), color)

func line(from: Vector2, to: Vector2, width: float, color: Color, height: float) -> void:
	var offset := perpendicular((to - from).normalized()) * (width * .5)
	quad(ground_mesh, on_floor(from - offset, height), on_floor(from + offset, height),
		on_floor(to + offset, height), on_floor(to - offset, height), color)

func patch(center: Vector2, size: Vector2, color: Color, height: float) -> void:
	var half := size * .5
	var rims := PackedVector2Array()
	for index in range(8):
		var turn := (index + .5) * TAU / 8.0
		var direction := Vector2(cos(turn), sin(turn)).sign()
		var offset := Vector2(cos(turn), sin(turn)).abs()
		var corner_scale := Vector2(1.0, .74) if offset.x > offset.y else Vector2(.82, 1.0)
		rims.append(center + direction * half * corner_scale * rng.randf_range(.90, 1.06))
	for index in range(rims.size()):
		ground_mesh.set_color(color.lightened(.03))
		ground_mesh.add_vertex(on_floor(center, height))
		ground_mesh.set_color(color)
		ground_mesh.add_vertex(on_floor(rims[index], height))
		ground_mesh.add_vertex(on_floor(rims[(index + 1) % rims.size()], height))

func perpendicular(axis: Vector2) -> Vector2:
	return Vector2(-axis.y, axis.x)

func on_floor(point: Vector2, height: float) -> Vector3:
	return Vector3(point.x, height, point.y)
