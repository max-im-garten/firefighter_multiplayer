class_name MockWorld
extends Node3D
## One complete style for the mockups. Every style has its own mockups/<name>/world.gd that extends this and fills in build().
## See mockups/README.md for where things stand and which views are taken.

var dir: String ## folder of this style
var env := Environment.new()
var sun := DirectionalLight3D.new()
var play := Node3D.new() ## only in the view "play" and "yard": the two colleagues at work
var crew := Node3D.new() ## only in the view "crew": two firefighters close up
var hands := Node3D.new() ## your own hands and nozzle; is hung on the camera in the view "play" (camera looks along -Z, right is +X)
var nozzle: Vector3 = Vector3(-2.0, 1.25, -4.2) ## tip of the colleague's nozzle, in the world
var my_nozzle: Vector3 = Vector3(0.32, -0.22, -0.95) ## tip of your own nozzle, seen from the camera


func build() -> void:
	pass


## Loads a model made with Blender (out/<file>.glb) and puts it somewhere. yaw in degrees
func put(file: String, pos: Vector3 = Vector3.ZERO, yaw: float = 0.0, size: float = 1.0, parent: Node3D = self) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_file(ProjectSettings.globalize_path("%s/out/%s.glb" % [dir, file]), state)
	if err != OK:
		printerr("missing model %s/out/%s.glb" % [dir, file])
		return Node3D.new()
	var n: Node3D = doc.generate_scene(state)
	n.position = pos
	n.rotation_degrees.y = yaw
	n.scale = Vector3.ONE * size
	parent.add_child(n)
	return n


## The same mesh many times (grass, leaves, bricks): much cheaper than put() in a loop
func many(mesh: Mesh, places: Array[Transform3D], material: Material = null, colors: PackedColorArray = []) -> MultiMeshInstance3D:
	var m := MultiMeshInstance3D.new()
	m.multimesh = MultiMesh.new()
	m.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	m.multimesh.use_colors = colors.size() > 0
	m.multimesh.mesh = mesh
	m.multimesh.instance_count = places.size()
	for i in places.size():
		m.multimesh.set_instance_transform(i, places[i])
		if colors.size() > 0:
			m.multimesh.set_instance_color(i, colors[i])
	m.material_override = material
	add_child(m)
	return m


static func first_mesh(n: Node) -> Mesh:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		return m.mesh
	return null


## Gives every part below n the same change, for example to swap materials
func each_mesh(n: Node, what: Callable) -> void:
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		what.call(m)
