extends StaticBody3D

## Procedural heightmap terrain. No external voxel module required —
## pure GDScript + SurfaceTool, so it builds clean in headless CI.

@export var size: float = 200.0          # world units, square
@export var resolution: int = 96         # verts per side (keep <=128 for mobile)
@export var height_scale: float = 14.0
@export var noise_frequency: float = 0.015
@export var seed_value: int = 1337

var noise: FastNoiseLite
var mesh_instance: MeshInstance3D
var collision_shape: CollisionShape3D

func _ready() -> void:
	noise = FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_PERLIN
	noise.frequency = noise_frequency
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.5

	_build_mesh_and_collision()

func get_height_at(world_x: float, world_z: float) -> float:
	return noise.get_noise_2d(world_x, world_z) * height_scale

func _build_mesh_and_collision() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half := size * 0.5
	var step := size / float(resolution)

	var verts: Array = []
	for z in range(resolution + 1):
		verts.append([])
		for x in range(resolution + 1):
			var wx := -half + x * step
			var wz := -half + z * step
			var h := get_height_at(wx, wz)
			verts[z].append(Vector3(wx, h, wz))

	for z in range(resolution):
		for x in range(resolution):
			var v00 = verts[z][x]
			var v10 = verts[z][x + 1]
			var v01 = verts[z + 1][x]
			var v11 = verts[z + 1][x + 1]

			_add_tri(st, v00, v10, v11)
			_add_tri(st, v00, v11, v01)

	st.generate_normals()
	var mesh := st.commit()

	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = mesh

	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mesh_instance.material_override = mat

	add_child(mesh_instance)

	var shape := mesh.create_trimesh_shape()
	collision_shape = CollisionShape3D.new()
	collision_shape.shape = shape
	add_child(collision_shape)

func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# color by height — low = dirt brown, high = rock grey, mid = grass green
	var avg_h := (a.y + b.y + c.y) / 3.0
	var col := Color(0.27, 0.42, 0.21)
	if avg_h > height_scale * 0.55:
		col = Color(0.45, 0.45, 0.47)
	elif avg_h < -height_scale * 0.4:
		col = Color(0.36, 0.27, 0.16)

	st.set_color(col)
	st.add_vertex(a)
	st.set_color(col)
	st.add_vertex(b)
	st.set_color(col)
	st.add_vertex(c)
