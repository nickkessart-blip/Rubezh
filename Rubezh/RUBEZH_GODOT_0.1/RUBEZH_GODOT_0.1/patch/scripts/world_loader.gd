extends Node3D

const LOCATION_PATH := "res://data/location.json"
const SPAWN_X := -50.0
const SPAWN_Z := -100.0

@onready var world_root: Node3D = $GeneratedWorld
@onready var player: CharacterBody3D = $Player
@onready var status_label: Label = $HUD/Panel/VBox/Status

var location_data: Dictionary = {}
var terrain_data: Dictionary = {}
var preview_ground_y: float = 0.0


func _ready() -> void:
	print("[RUBEZH] world_loader 0.1.2 start")
	status_label.text = "Читаю карту РУБЕЖА…"
	await get_tree().process_frame

	location_data = _load_json(LOCATION_PATH)
	if location_data.is_empty():
		status_label.text = "ОШИБКА: location.json не прочитан"
		_build_emergency_world()
		return

	var terrain_variant: Variant = location_data.get("terrain", {})
	if terrain_variant is Dictionary:
		terrain_data = terrain_variant

	preview_ground_y = _terrain_height(SPAWN_X, SPAWN_Z)

	# Сначала создаём гарантированную физическую землю.
	# Мир больше не может оставить игрока падать бесконечно.
	_build_safe_ground()
	_place_player()

	status_label.text = "Земля готова · строю посёлок…"
	await get_tree().process_frame

	_build_buildings_preview()
	_build_water_preview()

	var buildings_variant: Variant = location_data.get("buildings", [])
	var building_count := 0
	if buildings_variant is Array:
		building_count = buildings_variant.size()

	status_label.text = "Готово: %d зданий · GODOT 0.1.2" % building_count
	print("[RUBEZH] world ready, buildings=", building_count)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("[RUBEZH] Missing JSON: " + path)
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("[RUBEZH] Cannot open JSON: " + path)
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed

	push_error("[RUBEZH] Invalid JSON: " + path)
	return {}


func _terrain_height(x: float, z: float) -> float:
	if terrain_data.is_empty():
		return 0.0

	var width := int(terrain_data.get("width", 0))
	var height := int(terrain_data.get("height", 0))
	var origin_variant: Variant = terrain_data.get("origin", [0.0, 0.0])
	var samples_variant: Variant = terrain_data.get("samples", [])

	if not (origin_variant is Array):
		return 0.0
	if not (samples_variant is Array):
		return 0.0

	var origin: Array = origin_variant
	var samples: Array = samples_variant

	if origin.size() < 2 or width < 2 or height < 2:
		return 0.0
	if samples.size() < width * height:
		return 0.0

	var step_x := float(terrain_data.get("stepX", 1.0))
	var step_z := float(terrain_data.get("stepZ", 1.0))
	if abs(step_x) < 0.0001 or abs(step_z) < 0.0001:
		return 0.0

	var vertical_offset := float(terrain_data.get("verticalOffset", 0.0))
	var gx := clamp((x - float(origin[0])) / step_x, 0.0, float(width - 1) - 0.001)
	var gz := clamp((z - float(origin[1])) / step_z, 0.0, float(height - 1) - 0.001)

	var ix := int(floor(gx))
	var iz := int(floor(gz))
	var fx := gx - float(ix)
	var fz := gz - float(iz)

	var ix2 := min(ix + 1, width - 1)
	var iz2 := min(iz + 1, height - 1)

	var a := float(samples[iz * width + ix])
	var b := float(samples[iz * width + ix2])
	var c := float(samples[iz2 * width + ix])
	var d := float(samples[iz2 * width + ix2])

	var h0 := lerp(a, b, fx)
	var h1 := lerp(c, d, fx)
	return lerp(h0, h1, fz) - vertical_offset


func _build_safe_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "SafeGround"

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3000.0, 2.0, 2600.0)
	collision.shape = shape
	collision.position.y = preview_ground_y - 1.0
	ground.add_child(collision)
	world_root.add_child(ground)

	var visual := MeshInstance3D.new()
	visual.name = "SafeGroundVisual"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(3000.0, 2.0, 2600.0)
	visual.mesh = mesh
	visual.position.y = preview_ground_y - 1.0

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.26, 0.18)
	material.roughness = 1.0
	visual.material_override = material
	world_root.add_child(visual)


func _build_buildings_preview() -> void:
	var buildings_variant: Variant = location_data.get("buildings", [])
	if not (buildings_variant is Array):
		return

	var buildings: Array = buildings_variant

	for building_variant in buildings:
		if not (building_variant is Dictionary):
			continue

		var building: Dictionary = building_variant
		var polygon_variant: Variant = building.get("polygon", [])
		if not (polygon_variant is Array):
			continue

		var polygon: Array = polygon_variant
		if polygon.size() < 3:
			continue

		var min_x := INF
		var max_x := -INF
		var min_z := INF
		var max_z := -INF

		for point_variant in polygon:
			if not (point_variant is Array):
				continue
			var point: Array = point_variant
			if point.size() < 2:
				continue

			var x := float(point[0])
			var z := float(point[1])
			min_x = min(min_x, x)
			max_x = max(max_x, x)
			min_z = min(min_z, z)
			max_z = max(max_z, z)

		if min_x == INF or min_z == INF:
			continue

		var width := max(2.0, max_x - min_x)
		var depth := max(2.0, max_z - min_z)
		var building_height := max(2.5, float(building.get("height", 5.0)))
		var center_x := (min_x + max_x) * 0.5
		var center_z := (min_z + max_z) * 0.5

		var body := StaticBody3D.new()
		body.name = str(building.get("name", building.get("id", "Building")))

		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(width, building_height, depth)
		collision.shape = shape
		collision.position = Vector3(center_x, preview_ground_y + building_height * 0.5, center_z)
		body.add_child(collision)
		world_root.add_child(body)

		var visual := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(width, building_height, depth)
		visual.mesh = mesh
		visual.position = Vector3(center_x, preview_ground_y + building_height * 0.5, center_z)
		visual.material_override = _material_for_kind(str(building.get("kind", "building")))
		world_root.add_child(visual)


func _build_water_preview() -> void:
	var reservoir_variant: Variant = location_data.get("reservoir", {})
	if not (reservoir_variant is Dictionary):
		return

	var reservoir: Dictionary = reservoir_variant
	var polygon_variant: Variant = reservoir.get("polygon", [])
	if not (polygon_variant is Array):
		return

	var polygon: Array = polygon_variant
	if polygon.size() < 3:
		return

	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF

	for point_variant in polygon:
		if not (point_variant is Array):
			continue
		var point: Array = point_variant
		if point.size() < 2:
			continue
		var x := float(point[0])
		var z := float(point[1])
		min_x = min(min_x, x)
		max_x = max(max_x, x)
		min_z = min(min_z, z)
		max_z = max(max_z, z)

	if min_x == INF or min_z == INF:
		return

	var water := MeshInstance3D.new()
	water.name = "ReservoirPreview"

	var mesh := BoxMesh.new()
	mesh.size = Vector3(max(1.0, max_x - min_x), 0.2, max(1.0, max_z - min_z))
	water.mesh = mesh
	water.position = Vector3(
		(min_x + max_x) * 0.5,
		preview_ground_y + 0.05,
		(min_z + max_z) * 0.5
	)

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.30, 0.40)
	material.roughness = 0.6
	water.material_override = material
	world_root.add_child(water)


func _material_for_kind(kind: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.roughness = 0.95

	match kind:
		"residential":
			material.albedo_color = Color(0.58, 0.55, 0.49)
		"retail", "market_candidate":
			material.albedo_color = Color(0.50, 0.37, 0.27)
		"school", "kindergarten":
			material.albedo_color = Color(0.56, 0.48, 0.31)
		"balneo", "pool":
			material.albedo_color = Color(0.40, 0.51, 0.49)
		_:
			material.albedo_color = Color(0.45, 0.46, 0.42)

	return material


func _place_player() -> void:
	player.global_position = Vector3(SPAWN_X, preview_ground_y + 2.0, SPAWN_Z)
	player.velocity = Vector3.ZERO


func _build_emergency_world() -> void:
	preview_ground_y = 0.0
	_build_safe_ground()
	player.global_position = Vector3(0.0, 2.0, 0.0)
	player.velocity = Vector3.ZERO
