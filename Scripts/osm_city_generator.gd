extends Node3D
## Lightweight OSM GeoJSON importer for the Brazzaville prototype.
## Place brazzaville_osm.geojson in res://Assets/MapData/.
## Coordinates are converted to a local metric frame around central Brazzaville.

@export var source_path := "res://Assets/MapData/brazzaville_osm.geojson"
@export var origin_lat := -4.263
@export var origin_lon := 15.243
@export var road_width_scale := 1.0
@export var city_radius_m := 2800.0
@export var airport_radius_m := 7000.0
# Conservative defaults for low-memory Android devices. Increase only after profiling.
@export var max_buildings := 600
@export var max_areas := 180
@export var max_points_of_interest := 120
@export var max_linear_features := 650

var road_material := StandardMaterial3D.new()
var water_material := StandardMaterial3D.new()
var rail_material := StandardMaterial3D.new()
var area_materials: Dictionary = {}
var building_materials: Array[StandardMaterial3D] = []
var poi_material := StandardMaterial3D.new()
var roof_material := StandardMaterial3D.new()

func _ready() -> void:
	road_material.albedo_color = Color("#45484b")
	road_material.roughness = 0.95
	water_material.albedo_color = Color("#397f9d")
	water_material.roughness = 0.7
	rail_material.albedo_color = Color("#77716b")
	rail_material.roughness = 0.9
	poi_material.albedo_color = Color("#e5a63b")
	roof_material.albedo_color = Color("#55585b")
	roof_material.roughness = 0.95
	for hex in ["#c9b69a", "#d2d0c4", "#b7a18a", "#b8c0b2", "#c6b7a5"]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex)
		mat.roughness = 0.92
		building_materials.append(mat)
	area_materials = {
		"water": _make_material("#397f9d"),
		"park": _make_material("#548653"),
		"forest": _make_material("#426b45"),
		"residential": _make_material("#a79b83"),
		"commercial": _make_material("#9d866d"),
		"industrial": _make_material("#85878a"),
		"airport": _make_material("#777b80"),
		"other": _make_material("#a2a08d")
	}
	_load_map()

func _make_material(hex: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.roughness = 1.0
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

func _to_local(lat: float, lon: float) -> Vector3:
	var x := (lon - origin_lon) * 111320.0 * cos(deg_to_rad(origin_lat))
	var z := -(lat - origin_lat) * 110540.0
	return Vector3(x, 0.0, z)

func _load_map() -> void:
	if not FileAccess.file_exists(source_path):
		push_warning("Brazzaville OSM data not found. Using the handcrafted fallback city.")
		return

	var file := FileAccess.open(source_path, FileAccess.READ)
	if file == null:
		push_error("Could not open Brazzaville GeoJSON: " + source_path)
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		push_error("Invalid Brazzaville GeoJSON: root must be an object.")
		return
	var raw_features: Variant = parsed.get("features", null)
	if not (raw_features is Array):
		push_error("Invalid Brazzaville GeoJSON: 'features' must be an array.")
		return

	# Keep only valid feature dictionaries before sorting to avoid malformed-source crashes.
	var features: Array[Dictionary] = []
	for item in raw_features:
		if item is Dictionary and item.get("geometry") is Dictionary and item.get("properties", {}) is Dictionary:
			features.append(item)
	if features.is_empty():
		push_warning("Brazzaville GeoJSON contains no usable features.")
		return

	# Airport geometry and major roads are prioritized before nearby city details.
	features.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _feature_priority_distance(a) < _feature_priority_distance(b)
	)

	var building_count: int = 0
	var area_count: int = 0
	var poi_count: int = 0
	var road_count: int = 0
	for feature: Dictionary in features:
		var properties_variant: Variant = feature.get("properties", {})
		var geometry_variant: Variant = feature.get("geometry", {})
		if not (properties_variant is Dictionary) or not (geometry_variant is Dictionary):
			continue
		var properties: Dictionary = properties_variant
		var geometry: Dictionary = geometry_variant
		var kind: String = str(geometry.get("type", ""))
		var coords: Variant = geometry.get("coordinates", [])
		if not (coords is Array):
			continue

		var feature_distance: float = _feature_distance_m(coords, kind)
		var feature_radius: float = airport_radius_m if properties.has("aeroway") else city_radius_m
		if feature_distance > feature_radius:
			continue

		if (properties.has("building") or properties.has("building:part")) and building_count < max_buildings:
			if kind == "Polygon":
				_add_building(coords, properties)
				building_count += 1
			elif kind == "MultiPolygon":
				for polygon in coords:
					if building_count >= max_buildings:
						break
					if polygon is Array:
						_add_building(polygon, properties)
						building_count += 1
		elif _is_area_feature(properties) and area_count < max_areas:
			if kind == "Polygon":
				_add_area(coords, properties)
				area_count += 1
			elif kind == "MultiPolygon":
				for polygon in coords:
					if area_count >= max_areas:
						break
					if polygon is Array:
						_add_area(polygon, properties)
						area_count += 1
		elif kind == "LineString" and road_count < max_linear_features and (properties.has("highway") or properties.has("aeroway") or properties.has("waterway") or properties.has("railway")):
			_add_linear_feature(coords, properties)
			road_count += 1
		elif kind == "Point" and _is_poi(properties) and poi_count < max_points_of_interest:
			_add_poi(coords, properties)
			poi_count += 1

	print("CONGO LIFE OSM import: ", building_count, " buildings, ", area_count, " areas, ", road_count, " line features, ", poi_count, " POIs.")

func _feature_distance_m(coords: Variant, kind: String) -> float:
	var point: Array = []
	match kind:
		"Point":
			if coords is Array:
				point = coords
		"LineString":
			if coords is Array and not coords.is_empty():
				point = coords[int(coords.size() / 2)]
		"Polygon":
			if coords is Array and not coords.is_empty() and coords[0] is Array:
				var polygon_ring: Array = coords[0]
				if not polygon_ring.is_empty() and polygon_ring[polygon_ring.size() / 2] is Array:
					point = polygon_ring[int(polygon_ring.size() / 2)]
		"MultiPolygon":
			if coords is Array and not coords.is_empty() and coords[0] is Array and not coords[0].is_empty() and coords[0][0] is Array:
				var multi_ring: Array = coords[0][0]
				if not multi_ring.is_empty() and multi_ring[multi_ring.size() / 2] is Array:
					point = multi_ring[int(multi_ring.size() / 2)]
	if point.size() < 2:
		return INF
	var local := _to_local(float(point[1]), float(point[0]))
	return Vector2(local.x, local.z).length()


func _feature_priority_distance(feature: Dictionary) -> float:
	var properties: Dictionary = feature.get("properties", {})
	var priority := 2.0
	if properties.has("aeroway"):
		priority = 0.0
	elif str(properties.get("highway", "")) in ["motorway", "trunk", "primary", "secondary"]:
		priority = 1.0
	var coordinate := _find_first_coordinate(feature.get("geometry", {}).get("coordinates", []))
	var distance_squared := 1.0e12
	if coordinate.x > -900.0:
		distance_squared = _to_local(coordinate.y, coordinate.x).length_squared()
	return priority * 1.0e12 + distance_squared

func _find_first_coordinate(value: Variant) -> Vector2:
	if value is Array:
		if value.size() >= 2 and (value[0] is float or value[0] is int) and (value[1] is float or value[1] is int):
			return Vector2(float(value[0]), float(value[1]))
		for child in value:
			var found := _find_first_coordinate(child)
			if found.x > -900.0:
				return found
	return Vector2(-999.0, -999.0)

func _is_area_feature(properties: Dictionary) -> bool:
	return properties.has("landuse") or properties.has("natural") or properties.has("leisure") or properties.has("water") or properties.get("aeroway", "") in ["apron", "runway", "taxiway", "terminal", "hangar"]

func _is_poi(properties: Dictionary) -> bool:
	return properties.has("amenity") or properties.has("shop") or properties.has("tourism") or properties.has("place") or properties.has("healthcare") or properties.has("historic") or properties.get("aeroway", "") in ["aerodrome", "terminal"]

func _area_material(properties: Dictionary) -> StandardMaterial3D:
	if properties.has("water") or properties.get("natural", "") == "water":
		return area_materials["water"]
	if properties.get("leisure", "") in ["park", "garden", "nature_reserve", "playground"] or properties.get("landuse", "") == "grass":
		return area_materials["park"]
	if properties.get("landuse", "") == "forest" or properties.get("natural", "") in ["wood", "scrub"]:
		return area_materials["forest"]
	if properties.get("aeroway", "") in ["apron", "runway", "taxiway", "terminal", "hangar"]:
		return area_materials["airport"]
	if properties.get("landuse", "") in ["residential", "allotments"]:
		return area_materials["residential"]
	if properties.get("landuse", "") in ["commercial", "retail"]:
		return area_materials["commercial"]
	if properties.get("landuse", "") in ["industrial", "construction"]:
		return area_materials["industrial"]
	return area_materials["other"]

func _add_linear_feature(coords: Array, properties: Dictionary) -> void:
	# Explicit types avoid parser/inference ambiguity across Godot 4 minor versions.
	if coords.size() < 2:
		return
	var feature_type: String = "road"
	var road_class: String = str(properties.get("highway", ""))
	var width: float = 3.2

	if properties.has("waterway"):
		feature_type = "water"
		road_class = str(properties.get("waterway", ""))
		if road_class in ["stream", "drain", "ditch"]:
			width = 2.0
		else:
			width = 8.0
	elif properties.has("railway"):
		feature_type = "rail"
		road_class = str(properties.get("railway", ""))
		width = 2.5
	elif properties.has("aeroway"):
		road_class = str(properties.get("aeroway", ""))
		if road_class == "runway":
			width = 36.0
		elif road_class == "taxiway":
			width = 16.0
		else:
			width = 8.0
	else:
		match road_class:
			"motorway", "trunk":
				width = 11.0
			"primary":
				width = 8.0
			"secondary":
				width = 6.5
			"tertiary":
				width = 5.0
			"residential", "unclassified":
				width = 3.6
			"service":
				width = 2.5
			_:
				width = 3.2

	width *= road_width_scale
	var material: Material = road_material
	if feature_type == "water":
		material = water_material
	elif feature_type == "rail":
		material = rail_material

	for i in range(coords.size() - 1):
		if not (coords[i] is Array) or not (coords[i + 1] is Array):
			continue
		var a: Array = coords[i]
		var b: Array = coords[i + 1]
		if a.size() < 2 or b.size() < 2:
			continue
		var start_point := _to_local(float(a[1]), float(a[0]))
		var end_point := _to_local(float(b[1]), float(b[0]))
		var delta := end_point - start_point
		var segment_length := delta.length()
		# Reject malformed or excessively long segments (usually bad source geometry).
		if segment_length < 0.5 or segment_length > 250.0:
			continue

		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width, 0.16, segment_length)
		mesh_instance.mesh = mesh
		mesh_instance.material_override = material
		mesh_instance.position = (start_point + end_point) * 0.5 + Vector3.UP * (0.06 if feature_type == "water" else 0.03)
		mesh_instance.rotation.y = atan2(delta.x, delta.z)
		add_child(mesh_instance)

func _add_area(rings: Array, properties: Dictionary) -> void:
	if rings.is_empty() or not (rings[0] is Array) or rings[0].size() < 4:
		return
	var ring: Array = rings[0]
	if ring.size() > 600:
		return
	var points := PackedVector2Array()
	var center := Vector2.ZERO
	for point in ring:
		if point.size() < 2:
			continue
		var local := _to_local(float(point[1]), float(point[0]))
		points.append(Vector2(local.x, local.z))
		center += Vector2(local.x, local.z)
	if points.size() < 3:
		return
	var indices := Geometry2D.triangulate_polygon(points)
	if indices.is_empty():
		return
	center /= float(points.size())
	var vertices := PackedVector3Array()
	for index in indices:
		var p := points[index]
		vertices.append(Vector3(p.x - center.x, 0.005, p.y - center.y))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _area_material(properties)
	instance.position = Vector3(center.x, 0.0, center.y)
	add_child(instance)

func _add_poi(coords: Array, properties: Dictionary) -> void:
	if coords.size() < 2:
		return
	var p := _to_local(float(coords[1]), float(coords[0]))
	var marker := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.65
	mesh.bottom_radius = 0.85
	mesh.height = 1.8
	marker.mesh = mesh
	marker.material_override = poi_material
	marker.position = p + Vector3.UP * 0.9
	marker.name = "POI_" + str(properties.get("name", properties.get("amenity", properties.get("shop", "unnamed")))).replace(" ", "_")
	add_child(marker)

func _add_building(rings: Array, properties: Dictionary) -> void:
	if rings.is_empty() or not (rings[0] is Array) or rings[0].size() < 4:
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
	# A simple contrasting roof gives low-rise Brazzaville blocks a clearer silhouette.
	var roof_instance := MeshInstance3D.new()
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(size_x + 0.18, 0.18, size_z + 0.18)
	roof_instance.mesh = roof_mesh
	roof_instance.material_override = roof_material
	roof_instance.position = Vector3(0.0, height * 0.5 + 0.09, 0.0)
	body.add_child(roof_instance)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
