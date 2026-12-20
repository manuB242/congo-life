extends Node3D

## Procedural first-district blockout for CONGO LIFE.
## All geometry is generated from primitive meshes at runtime.
## This is a lightweight visual foundation, not a photorealistic final city.

const ROAD_LENGTH := 100.0
const BUILDING_Z_POSITIONS := [-36.0, -12.0, 12.0, 36.0]

var materials: Dictionary = {}

func _ready() -> void:
	_create_materials()
	_build_street()
	_build_crosswalks()
	_build_buildings()
	_build_street_furniture()
	_build_vegetation()
	_build_palm_trees()
	_build_parked_vehicles()

func _create_materials() -> void:
	materials["asphalt"] = _material(Color("#30343a"), 0.95)
	materials["concrete"] = _material(Color("#777b78"), 0.95)
	materials["curb"] = _material(Color("#b6b1a4"), 0.9)
	materials["white"] = _material(Color("#e5dfc9"), 0.8)
	materials["yellow"] = _material(Color("#d6aa3e"), 0.8)
	materials["wall_a"] = _material(Color("#c9b69a"), 0.9)
	materials["wall_b"] = _material(Color("#d2d0c4"), 0.9)
	materials["wall_c"] = _material(Color("#b7a18a"), 0.9)
	materials["wall_d"] = _material(Color("#b8c0b2"), 0.9)
	materials["roof"] = _material(Color("#55585b"), 0.9)
	materials["glass"] = _material(Color("#31515a"), 0.25, 0.15)
	materials["dark"] = _material(Color("#25282a"), 0.8)
	materials["metal"] = _material(Color("#777d7d"), 0.55, 0.35)
	materials["shop_red"] = _material(Color("#a84d3d"), 0.8)
	materials["shop_blue"] = _material(Color("#315d78"), 0.8)
	materials["shop_green"] = _material(Color("#54724c"), 0.8)
	materials["leaf"] = _material(Color("#426b3d"), 0.95)
	materials["leaf_light"] = _material(Color("#66844a"), 0.95)
	materials["trunk"] = _material(Color("#66503a"), 1.0)
	materials["car_white"] = _material(Color("#c9c9c3"), 0.35, 0.1)
	materials["car_blue"] = _material(Color("#334d65"), 0.35, 0.1)
	materials["car_red"] = _material(Color("#8c3f34"), 0.35, 0.1)
	materials["rubber"] = _material(Color("#17191a"), 0.95)

func _material(color: Color, roughness: float = 0.8, metallic: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = roughness
	mat.metallic = metallic
	return mat

func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, name: String = "Detail") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, mat: Material, name: String = "Cylinder") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _sphere(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	instance.mesh = mesh
	instance.position = pos
	instance.scale = scale
	instance.material_override = mat
	parent.add_child(instance)
	return instance

func _build_street() -> void:
	_box(self, Vector3(12.0, 0.12, ROAD_LENGTH), Vector3(0, 0.02, 0), materials["asphalt"], "MainAsphaltRoad")
	_box(self, Vector3(0.12, 0.025, ROAD_LENGTH), Vector3(-5.35, 0.095, 0), materials["yellow"], "RoadEdgeLine")
	_box(self, Vector3(0.12, 0.025, ROAD_LENGTH), Vector3(5.35, 0.095, 0), materials["yellow"], "RoadEdgeLine")
	for z in range(-46, 47, 10):
		_box(self, Vector3(0.13, 0.025, 4.0), Vector3(0, 0.105, float(z)), materials["white"], "CenterLaneDash")
	for side in [-1.0, 1.0]:
		_box(self, Vector3(0.35, 0.28, ROAD_LENGTH), Vector3(side * 6.15, 0.14, 0), materials["curb"], "RaisedCurb")
		_box(self, Vector3(4.0, 0.22, ROAD_LENGTH), Vector3(side * 8.3, 0.11, 0), materials["concrete"], "Sidewalk")
		_box(self, Vector3(0.12, 0.018, ROAD_LENGTH), Vector3(side * 10.35, 0.23, 0), materials["curb"], "SidewalkEdge")


func _build_crosswalks() -> void:
	# Two pedestrian crossings at the ends of the small commercial block.
	for crossing_z in [-30.0, 30.0]:
		for stripe in range(7):
			var x := -4.5 + float(stripe) * 1.5
			_box(self, Vector3(0.85, 0.025, 3.2), Vector3(x, 0.105, crossing_z), materials["white"], "PedestrianCrossingStripe")

func _build_buildings() -> void:
	var wall_mats: Array[Material] = [materials["wall_a"], materials["wall_b"], materials["wall_c"], materials["wall_d"]]
	var shop_mats: Array[Material] = [materials["shop_red"], materials["shop_blue"], materials["shop_green"]]
	for side in [-1.0, 1.0]:
		for i in range(BUILDING_Z_POSITIONS.size()):
			var z := BUILDING_Z_POSITIONS[i]
			var height := 6.0 + float((i + (1 if side > 0 else 0)) % 3) * 1.4
			var depth := 11.0
			var width := 16.0
			var x := side * 16.2
			var building := StaticBody3D.new()
			building.name = "Building_%s_%02d" % ["East" if side > 0 else "West", i + 1]
			building.position = Vector3(x, 0, z)
			add_child(building)
			_box(building, Vector3(depth, height, width), Vector3(0, height / 2.0, 0), wall_mats[(i + (1 if side > 0 else 0)) % wall_mats.size()], "BuildingShell")
			var collision := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(depth, height, width)
			collision.shape = shape
			collision.position = Vector3(0, height / 2.0, 0)
			building.add_child(collision)
			_box(building, Vector3(depth + 0.25, 0.35, width + 0.25), Vector3(0, height + 0.16, 0), materials["roof"], "RoofParapet")
			var front := -side
			for floor_index in range(1, int(height / 3.0)):
				for window_index in range(3):
					var wz := -5.0 + float(window_index) * 5.0
					_box(building, Vector3(0.14, 1.15, 1.65), Vector3(front * (depth / 2.0 + 0.08), 1.9 + float(floor_index - 1) * 2.8, wz), materials["glass"], "FrontWindow")
					_box(building, Vector3(0.2, 0.12, 1.85), Vector3(front * (depth / 2.0 + 0.17), 1.32 + float(floor_index - 1) * 2.8, wz), materials["metal"], "WindowSill")
			# Street-level shopfronts and simple signboards.
			_box(building, Vector3(0.18, 2.2, 3.6), Vector3(front * (depth / 2.0 + 0.1), 1.25, -2.4), materials["glass"], "ShopfrontGlass")
			_box(building, Vector3(0.24, 0.65, 4.5), Vector3(front * (depth / 2.0 + 0.18), 2.75, -2.4), shop_mats[i % shop_mats.size()], "ShopSignPanel")
			_box(building, Vector3(1.15, 0.12, 4.2), Vector3(front * (depth / 2.0 + 0.72), 2.05, -2.4), materials["shop_red"] if i % 2 == 0 else materials["shop_blue"], "ShopAwning")
			_box(building, Vector3(0.22, 2.25, 1.15), Vector3(front * (depth / 2.0 + 0.12), 1.2, 3.6), materials["dark"], "ShopDoor")
			# External air-conditioning units add small-scale facade detail.
			if i % 2 == 0:
				_box(building, Vector3(0.65, 0.45, 0.9), Vector3(front * (depth / 2.0 + 0.38), height - 1.4, 4.8), materials["metal"], "ACUnit")

func _build_street_furniture() -> void:
	for side in [-1.0, 1.0]:
		for z in range(-38, 40, 19):
			var lamp := Node3D.new()
			lamp.position = Vector3(side * 7.5, 0, float(z))
			add_child(lamp)
			_cylinder(lamp, 0.09, 5.5, Vector3(0, 2.75, 0), materials["dark"], "LampPost")
			_box(lamp, Vector3(0.9, 0.12, 0.16), Vector3(-side * 0.35, 5.35, 0), materials["dark"], "LampArm")
			_box(lamp, Vector3(0.42, 0.16, 0.32), Vector3(-side * 0.72, 5.25, 0), materials["white"], "LampHead")
		for z in [-28.0, 8.0, 28.0]:
			_box(self, Vector3(0.85, 0.9, 0.85), Vector3(side * 9.7, 0.68, z), materials["shop_green"], "StreetBin")
	# A modest bus-stop shelter.
	_box(self, Vector3(0.18, 2.4, 5.0), Vector3(10.1, 1.2, -3.0), materials["metal"], "BusStopBack")
	_box(self, Vector3(2.2, 0.14, 5.2), Vector3(9.0, 2.45, -3.0), materials["roof"], "BusStopRoof")
	_box(self, Vector3(0.25, 0.55, 4.0), Vector3(8.9, 0.65, -3.0), materials["metal"], "BusStopBench")

func _build_vegetation() -> void:
	for side in [-1.0, 1.0]:
		for z in [-42.0, -18.0, 18.0, 42.0]:
			var tree := Node3D.new()
			tree.position = Vector3(side * 11.2, 0, z)
			add_child(tree)
			_cylinder(tree, 0.22, 3.2, Vector3(0, 1.6, 0), materials["trunk"], "TreeTrunk")
			_sphere(tree, 1.45, Vector3(0, 3.5, 0), materials["leaf"], Vector3(1.0, 0.9, 1.0))
			_sphere(tree, 1.05, Vector3(0.65, 3.8, 0.25), materials["leaf_light"], Vector3(1.0, 0.85, 1.0))


func _build_palm_trees() -> void:
	# Stylized palms help establish a Central African streetscape silhouette.
	for side in [-1.0, 1.0]:
		for z in [-30.0, 6.0, 30.0]:
			var palm := Node3D.new()
			palm.position = Vector3(side * 12.0, 0, z)
			add_child(palm)
			_cylinder(palm, 0.18, 5.2, Vector3(0, 2.6, 0), materials["trunk"], "PalmTrunk")
			for frond in range(7):
				var angle := TAU * float(frond) / 7.0
				var leaf := _box(palm, Vector3(0.16, 0.10, 2.7), Vector3(sin(angle) * 0.85, 5.05, cos(angle) * 0.85), materials["leaf_light"], "PalmFrond")
				leaf.rotation.y = angle
				leaf.rotation.x = -0.22

func _build_parked_vehicles() -> void:
	_make_car(Vector3(-4.4, 0, -20), materials["car_white"], "TaxiSedan")
	_make_car(Vector3(4.4, 0, 18), materials["car_blue"], "ParkedSedan")
	_make_car(Vector3(-4.4, 0, 34), materials["car_red"], "CompactCar")

func _make_car(pos: Vector3, body_material: Material, car_name: String) -> void:
	var car := Node3D.new()
	car.name = car_name
	car.position = pos
	add_child(car)
	_box(car, Vector3(2.0, 0.75, 4.0), Vector3(0, 0.85, 0), body_material, "CarBody")
	_box(car, Vector3(1.65, 0.65, 2.0), Vector3(0, 1.48, -0.15), materials["glass"], "Cabin")
	for side in [-1.0, 1.0]:
		for z in [-1.25, 1.25]:
			_cylinder(car, 0.38, 0.22, Vector3(side * 1.0, 0.42, z), materials["rubber"], "Wheel")
