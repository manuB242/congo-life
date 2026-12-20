extends Node3D
## Lightweight OSM GeoJSON importer for the Brazzaville prototype.
## Place brazzaville_osm.geojson in res://Assets/MapData/.
## Coordinates are converted to a local metric frame around central Brazzaville.

@export var source_path := "res://Assets/MapData/brazzaville_osm.geojson"
@export var origin_lat := -4.263
@export var origin_lon := 15.243
@export var road_width_scale := 1.0
@export var max_buildings := 12000

var road_material := StandardMaterial3D.new()
var building_materials: Array[StandardMaterial3D] = []

func _ready() -> void:
	road_material.albedo_color = Color("#45484b")
	road_material.roughness = 0.95
	for hex in ["#c9b69a", "#d2d0c4", "#b7a18a", "#b8c0b2", "#c6b7a5"]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex)
		mat.roughness = 0.92
		building_materials.append(mat)
	_load_map()

func _to_local(lat: float, lon: float) -> Vector3:
	var x := (lon - origin_lon) * 111320.0 * cos(deg_to_rad(origin_lat))
	var z := -(lat - origin_lat) * 110540.0
	return Vector3(x, 0.0, z)

func _load_map() -> void:
	if not FileAccess.file_exists(source_path):
		push_warning("Brazzaville OSM data not found. Run Tools/fetch_brazzaville_osm.py first.")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(source_path))
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("features"):
		push_error("Invalid Brazzaville GeoJSON file.")
		return

	var building_count := 0
	for feature in parsed["features"]:
		if typeof(feature) != TYPE_DICTIONARY:
			continue
		var properties: Dictionary = feature.get("properties", {})
		var geometry: Dictionary = feature.get("geometry", {})
		var kind := str(geometry.get("type", ""))
		if (properties.has("highway") or properties.has("aeroway")) and kind == "LineString":
			_add_road(geometry.get("coordinates", []), str(properties.get("highway", properties.get("aeroway", "residential"))))
		elif properties.has("building") and kind == "Polygon" and building_count < max_buildings:
			_add_building(geometry.get("coordinates", []), properties)
			building_count += 1
	print("CONGO LIFE OSM import: ", building_count, " buildings processed.")

func _add_road(coords: Array, highway_type: String) -> void:
	if coords.size() < 2:
		return
	var width := 3.2
	match highway_type:
		"motorway", "trunk": width = 11.0
		"primary": width = 8.0
		"secondary": width = 6.5
		"tertiary": width = 5.0
		"residential", "unclassified": width = 3.6
		"service": width = 2.5
		"runway": width = 36.0
		"taxiway": width = 16.0
	width *= road_width_scale
	for i in range(coords.size() - 1):
		var a: Array = coords[i]
		var b: Array = coords[i + 1]
		if a.size() < 2 or b.size() < 2:
			continue
		var start := _to_local(float(a[1]), float(a[0]))
		var finish := _to_local(float(b[1]), float(b[0]))
		var delta := finish - start
		var length := delta.length()
		if length < 0.5 or length > 250.0:
			continue
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width, 0.12, length)
		mesh_instance.mesh = mesh
		mesh_instance.material_override = road_material
		mesh_instance.position = (start + finish) * 0.5 + Vector3.UP * 0.03
		mesh_instance.rotation.y = atan2(delta.x, delta.z)
		add_child(mesh_instance)

func _add_building(rings: Array, properties: Dictionary) -> void:
	if rings.is_empty() or rings[0].size() < 4:
		return
	var ring: Array = rings[0]
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for point in ring:
		if point.size() < 2:
			continue
		var p := _to_local(float(point[1]), float(point[0]))
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
	var size_x := max_x - min_x
	var size_z := max_z - min_z
	if size_x < 2.0 or size_z < 2.0 or size_x > 100.0 or size_z > 100.0:
		return
	var levels := int(str(properties.get("building:levels", "1")))
	var raw_height := str(properties.get("height", str(levels * 3.0))).replace("m", "").strip_edges()
	var height := clampf(raw_height.to_float(), 3.0, 36.0)
	var body := StaticBody3D.new()
	body.name = "OSMBuilding_%s" % str(properties.get("osm_id", "unknown"))
	body.position = Vector3((min_x + max_x) * 0.5, height * 0.5, (min_z + max_z) * 0.5)
	add_child(body)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size_x, height, size_z)
	mesh_instance.mesh = mesh
	mesh_instance.material_override = building_materials[int(properties.get("osm_id", 0)) % building_materials.size()]
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
