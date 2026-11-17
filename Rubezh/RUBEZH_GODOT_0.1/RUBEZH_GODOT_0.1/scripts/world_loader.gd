extends Node3D

const LOCATION_PATH: String = "res://data/location.json"

const SPAWN_X: float = -50.0
const SPAWN_Z: float = -100.0


@onready var world_root: Node3D = $GeneratedWorld
@onready var player: CharacterBody3D = $Player
@onready var status_label: Label = $HUD/Panel/VBox/Status


var location_data: Dictionary = {}
var terrain_data: Dictionary = {}
var preview_ground_y: float = 0.0


func _ready() -> void:
	print("[RUBEZH] WorldLoader 0.1.3")

	status_label.text = "Читаю карту РУБЕЖА..."

	await get_tree().process_frame

	location_data = _load_json(LOCATION_PATH)

	if location_data.is_empty():
		push_error("[RUBEZH] location.json не прочитан.")
		status_label.text = "Ошибка location.json"

		_build_emergency_world()
		return

	var terrain_variant: Variant = location_data.get("terrain", {})

	if terrain_variant is Dictionary:
		terrain_data = terrain_variant as Dictionary

	preview_ground_y = _terrain_height(
		SPAWN_X,
		SPAWN_Z
	)

	# Сначала всегда создаём физическую землю.
	# Даже если дальнейшая генерация сломается,
	# игрок больше не падает в бесконечность.
	_build_safe_ground()
	_place_player()

	status_label.text = "Земля готова · строю посёлок..."

	await get_tree().process_frame

	_build_buildings_preview()
	_build_water_preview()

	var buildings_variant: Variant = location_data.get(
		"buildings",
		[]
	)

	var building_count: int = 0

	if buildings_variant is Array:
		var buildings_array: Array = buildings_variant as Array
		building_count = buildings_array.size()

	status_label.text = (
		"Готово: %d зданий · GODOT 0.1.3"
		% building_count
	)

	print(
		"[RUBEZH] Мир готов. Зданий: ",
		building_count
	)


func _load_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error(
			"[RUBEZH] Нет файла: " + path
		)
		return {}

	var file: FileAccess = FileAccess.open(
		path,
		FileAccess.READ
	)

	if file == null:
		push_error(
			"[RUBEZH] Не удалось открыть: " + path
		)
		return {}

	var text: String = file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)

	if parsed is Dictionary:
		return parsed as Dictionary

	push_error(
		"[RUBEZH] Ошибка JSON: " + path
	)

	return {}


func _terrain_height(
	x: float,
	z: float
) -> float:

	if terrain_data.is_empty():
		return 0.0

	var width: int = int(
		terrain_data.get("width", 0)
	)

	var height: int = int(
		terrain_data.get("height", 0)
	)

	var origin_variant: Variant = terrain_data.get(
		"origin",
		[0.0, 0.0]
	)

	var samples_variant: Variant = terrain_data.get(
		"samples",
		[]
	)

	if not origin_variant is Array:
		return 0.0

	if not samples_variant is Array:
		return 0.0

	var origin: Array = origin_variant as Array
	var samples: Array = samples_variant as Array

	if origin.size() < 2:
		return 0.0

	if width < 2:
		return 0.0

	if height < 2:
		return 0.0

	if samples.size() < width * height:
		return 0.0

	var step_x: float = float(
		terrain_data.get("stepX", 1.0)
	)

	var step_z: float = float(
		terrain_data.get("stepZ", 1.0)
	)

	if absf(step_x) < 0.0001:
		return 0.0

	if absf(step_z) < 0.0001:
		return 0.0

	var vertical_offset: float = float(
		terrain_data.get(
			"verticalOffset",
			0.0
		)
	)

	var origin_x: float = float(origin[0])
	var origin_z: float = float(origin[1])

	var gx: float = clampf(
		(x - origin_x) / step_x,
		0.0,
		float(width - 1) - 0.001
	)

	var gz: float = clampf(
		(z - origin_z) / step_z,
		0.0,
		float(height - 1) - 0.001
	)

	var ix: int = int(floor(gx))
	var iz: int = int(floor(gz))

	var fx: float = gx - float(ix)
	var fz: float = gz - float(iz)

	var ix2: int = mini(
		ix + 1,
		width - 1
	)

	var iz2: int = mini(
		iz + 1,
		height - 1
	)

	var index_a: int = iz * width + ix
	var index_b: int = iz * width + ix2
	var index_c: int = iz2 * width + ix
	var index_d: int = iz2 * width + ix2

	var a: float = float(samples[index_a])
	var b: float = float(samples[index_b])
	var c: float = float(samples[index_c])
	var d: float = float(samples[index_d])

	var h0: float = lerpf(
		a,
		b,
		fx
	)

	var h1: float = lerpf(
		c,
		d,
		fx
	)

	var result: float = lerpf(
		h0,
		h1,
		fz
	)

	return result - vertical_offset


func _build_safe_ground() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	ground.name = "SafeGround"

	var collision: CollisionShape3D = CollisionShape3D.new()

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(
		3000.0,
		2.0,
		2600.0
	)

	collision.shape = shape

	collision.position = Vector3(
		0.0,
		preview_ground_y - 1.0,
		0.0
	)

	ground.add_child(collision)
	world_root.add_child(ground)

	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.name = "SafeGroundVisual"

	var mesh: BoxMesh = BoxMesh.new()

	mesh.size = Vector3(
		3000.0,
		2.0,
		2600.0
	)

	visual.mesh = mesh

	visual.position = Vector3(
		0.0,
		preview_ground_y - 1.0,
		0.0
	)

	var material: StandardMaterial3D = StandardMaterial3D.new()

	material.albedo_color = Color(
		0.20,
		0.26,
		0.18
	)

	material.roughness = 1.0

	visual.material_override = material

	world_root.add_child(visual)


func _build_buildings_preview() -> void:
	var buildings_variant: Variant = location_data.get(
		"buildings",
		[]
	)

	if not buildings_variant is Array:
		return

	var buildings: Array = buildings_variant as Array

	for building_variant: Variant in buildings:

		if not building_variant is Dictionary:
			continue

		var building: Dictionary = (
			building_variant as Dictionary
		)

		var polygon_variant: Variant = building.get(
			"polygon",
			[]
		)

		if not polygon_variant is Array:
			continue

		var polygon: Array = polygon_variant as Array

		if polygon.size() < 3:
			continue

		var min_x: float = INF
		var max_x: float = -INF
		var min_z: float = INF
		var max_z: float = -INF

		var has_valid_point: bool = false

		for point_variant: Variant in polygon:

			if not point_variant is Array:
				continue

			var point: Array = point_variant as Array

			if point.size() < 2:
				continue

			var x: float = float(point[0])
			var z: float = float(point[1])

			min_x = minf(min_x, x)
			max_x = maxf(max_x, x)

			min_z = minf(min_z, z)
			max_z = maxf(max_z, z)

			has_valid_point = true

		if not has_valid_point:
			continue

		var building_width: float = maxf(
			2.0,
			max_x - min_x
		)

		var building_depth: float = maxf(
			2.0,
			max_z - min_z
		)

		var building_height: float = maxf(
			2.5,
			float(
				building.get(
					"height",
					5.0
				)
			)
		)

		var center_x: float = (
			min_x + max_x
		) * 0.5

		var center_z: float = (
			min_z + max_z
		) * 0.5

var building_name: String = str(
	building.get("name", "")
).strip_edges()

if building_name.is_empty():
	building_name = str(
		building.get("id", "")
	).strip_edges()

if building_name.is_empty():
	building_name = "Building_%d" % world_root.get_child_count()

		var body: StaticBody3D = StaticBody3D.new()

		body.name = building_name

		var collision: CollisionShape3D = CollisionShape3D.new()

		var shape: BoxShape3D = BoxShape3D.new()

		shape.size = Vector3(
			building_width,
			building_height,
			building_depth
		)

		collision.shape = shape

		collision.position = Vector3(
			center_x,
			preview_ground_y + building_height * 0.5,
			center_z
		)

		body.add_child(collision)
		world_root.add_child(body)

		var visual: MeshInstance3D = MeshInstance3D.new()

		var mesh: BoxMesh = BoxMesh.new()

		mesh.size = Vector3(
			building_width,
			building_height,
			building_depth
		)

		visual.mesh = mesh

		visual.position = Vector3(
			center_x,
			preview_ground_y + building_height * 0.5,
			center_z
		)

		var kind: String = str(
			building.get(
				"kind",
				"building"
			)
		)

		visual.material_override = (
			_material_for_kind(kind)
		)

		world_root.add_child(visual)


func _build_water_preview() -> void:
	var reservoir_variant: Variant = location_data.get(
		"reservoir",
		{}
	)

	if not reservoir_variant is Dictionary:
		return

	var reservoir: Dictionary = (
		reservoir_variant as Dictionary
	)

	var polygon_variant: Variant = reservoir.get(
		"polygon",
		[]
	)

	if not polygon_variant is Array:
		return

	var polygon: Array = polygon_variant as Array

	if polygon.size() < 3:
		return

	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF

	var has_valid_point: bool = false

	for point_variant: Variant in polygon:

		if not point_variant is Array:
			continue

		var point: Array = point_variant as Array

		if point.size() < 2:
			continue

		var x: float = float(point[0])
		var z: float = float(point[1])

		min_x = minf(min_x, x)
		max_x = maxf(max_x, x)

		min_z = minf(min_z, z)
		max_z = maxf(max_z, z)

		has_valid_point = true

	if not has_valid_point:
		return

	var water: MeshInstance3D = MeshInstance3D.new()

	water.name = "ReservoirPreview"

	var mesh: BoxMesh = BoxMesh.new()

	mesh.size = Vector3(
		maxf(
			1.0,
			max_x - min_x
		),
		0.2,
		maxf(
			1.0,
			max_z - min_z
		)
	)

	water.mesh = mesh

	water.position = Vector3(
		(min_x + max_x) * 0.5,
		preview_ground_y + 0.05,
		(min_z + max_z) * 0.5
	)

	var material: StandardMaterial3D = StandardMaterial3D.new()

	material.albedo_color = Color(
		0.12,
		0.30,
		0.40
	)

	material.roughness = 0.6

	water.material_override = material

	world_root.add_child(water)


func _material_for_kind(
	kind: String
) -> StandardMaterial3D:

	var material: StandardMaterial3D = StandardMaterial3D.new()

	material.roughness = 0.95

	match kind:

		"residential":
			material.albedo_color = Color(
				0.58,
				0.55,
				0.49
			)

		"retail", "market_candidate":
			material.albedo_color = Color(
				0.50,
				0.37,
				0.27
			)

		"school", "kindergarten":
			material.albedo_color = Color(
				0.56,
				0.48,
				0.31
			)

		"balneo", "pool":
			material.albedo_color = Color(
				0.40,
				0.51,
				0.49
			)

		_:
			material.albedo_color = Color(
				0.45,
				0.46,
				0.42
			)

	return material


func _place_player() -> void:
	player.global_position = Vector3(
		SPAWN_X,
		preview_ground_y + 2.0,
		SPAWN_Z
	)

	player.velocity = Vector3.ZERO


func _build_emergency_world() -> void:
	preview_ground_y = 0.0

	_build_safe_ground()

	player.global_position = Vector3(
		0.0,
		2.0,
		0.0
	)

	player.velocity = Vector3.ZERO