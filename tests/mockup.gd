extends Node
## Takes the pictures of a style mockup: --name=clay --views=play,crew,yard --out=shots/mockups
## Everything that is the same in all styles is here: places, cameras, fire, smoke and water.
var main: Node
var world: MockWorld
var cam := Camera3D.new()
var fx := Fx.new()
var flames := MultiMeshInstance3D.new()
var water := MultiMeshInstance3D.new()
var spots: PackedVector3Array = []
var power: PackedFloat32Array = []
var jets: Array = []
var lights: Array[OmniLight3D] = []

const VIEWS: Dictionary = {
	play = [Vector3(1.1, 1.65, -0.6), Vector3(0.1, 1.95, -9.0), 72.0],
	crew = [Vector3(0.1, 1.45, 1.35), Vector3(0.05, 1.12, -3.0), 40.0],
	yard = [Vector3(9.0, 4.4, 9.0), Vector3(-1.4, 1.3, -6.5), 55.0],
}

func _ready() -> void:
	Settings.volume = 0.0
	seed(int(main.args.get("seed", "4")))
	main.menu.visible = false
	main.hud.visible = false
	main.hud.set_process(false)
	main.world.queue_free()
	main.set_process(false)
	Style.sun.visible = false
	for c: Node in Style.get_children():
		if c is WorldEnvironment:
			c.queue_free()
	var n: String = main.args.get("name", "toys")
	var style: GDScript = load("res://mockups/%s/world.gd" % n)
	if style == null or not style.can_instantiate(): # otherwise the test would hang until its time is up
		printerr("SCRIPT ERROR in mockups/%s/world.gd" % n)
		get_tree().quit(1)
		return
	world = style.new()
	world.dir = "res://mockups/%s" % n
	add_child(world)
	world.add_child(world.play)
	world.add_child(world.crew)
	world.sun.shadow_enabled = true
	world.sun.directional_shadow_max_distance = 45.0
	world.sun.rotation_degrees = Vector3(-35, 35, 0)
	world.add_child(world.sun)
	world.env.background_mode = Environment.BG_COLOR
	world.env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.env.glow_enabled = true
	world.env.glow_intensity = 0.6
	world.env.glow_hdr_threshold = 0.95
	var we := WorldEnvironment.new()
	we.environment = world.env
	add_child(we)
	add_child(cam)
	cam.add_child(world.hands)
	world.build()
	Style.sun.basis = world.sun.basis
	for w: String in ["flame", "puff", "water"]:
		var m: ShaderMaterial = Style.fx(w)
		m.set_shader_parameter("sun_dir", world.sun.basis.z)
		m.set_shader_parameter("sun_color", world.sun.light_color * minf(1.0, world.sun.light_energy))
		m.set_shader_parameter("sky_color", world.env.ambient_light_color * minf(1.0, world.env.ambient_light_energy + 0.2))
	add_child(fx)
	_fire()
	run.call_deferred()

## Flames inside and on top of the shed. Back wall, right wall, right half of the roof, two places on the floor
func _fire() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for x in 12:
		for y in 6:
			if x > 2 or y < 2:
				spots.append(Vector3(-2.7 + x * 0.49, 0.3 + y * 0.5, -11.2))
	for z in 9:
		for y in 6:
			if z > 1:
				spots.append(Vector3(2.75, 0.3 + y * 0.5, -6.8 - z * 0.52))
	for z in 9:
		for x in 6:
			spots.append(Vector3(0.1 + x * 0.52, 4.45 - (0.1 + x * 0.52) * 0.53, -6.9 - z * 0.52))
	for k in 9:
		spots.append(Vector3(0.9 + r.randf() * 1.3, 0.2 + r.randf() * 0.7, -9.6 + r.randf() * 1.4))
	for i in spots.size():
		spots[i] += Vector3(r.randf_range(-0.16, 0.16), r.randf_range(-0.12, 0.1), r.randf_range(-0.16, 0.16))
		power.append(r.randf_range(0.55, 1.0))
	flames.multimesh = MultiMesh.new()
	flames.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	flames.multimesh.use_custom_data = true
	flames.multimesh.mesh = Style.flame_mesh()
	flames.multimesh.instance_count = spots.size()
	flames.material_override = Style.fx("flame")
	flames.custom_aabb = AABB(Vector3(-60, -5, -60), Vector3(120, 60, 120))
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flames)
	for i in spots.size():
		flames.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] + Vector3(0, -0.32, 0)))
		flames.multimesh.set_instance_custom_data(i, Color(power[i], r.randf(), (0.35 + 0.75 * power[i]) * (0.98 + 0.45 * pow(r.randf(), 2.2)), 0))
	for p: Vector3 in [Vector3(1.4, 1.6, -9.4), Vector3(0.6, 1.4, -6.2), Vector3(1.8, 4.6, -8.5)]:
		var l := OmniLight3D.new()
		l.position = p
		l.light_color = Color(1.0, 0.55, 0.2)
		l.light_energy = 1.3
		l.omni_range = 8.0
		add_child(l)
		lights.append(l)
	water.multimesh = MultiMesh.new()
	water.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	water.multimesh.use_custom_data = true
	water.multimesh.mesh = Style.picture_mesh()
	water.multimesh.instance_count = 400
	water.material_override = Style.fx("water")
	water.custom_aabb = flames.custom_aabb
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

## Drops that are in the air at this moment, from the nozzle to the target
func _jet(from: Vector3, to: Vector3, first: int) -> void:
	var v: float = 13.0
	var d: Vector3 = to - from
	var t1: float = Vector2(d.x, d.z).length() / v
	var up: float = (d.y + 4.9 * t1 * t1) / t1
	var r := RandomNumberGenerator.new()
	r.seed = first + 1
	for i in 200:
		var t: float = t1 * (i + r.randf()) / 200.0
		var vel := Vector3(d.x / t1, up, d.z / t1) + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.32
		var p: Vector3 = from + vel * t + Vector3(0, -4.9 * t * t, 0)
		var now: Vector3 = vel + Vector3(0, -9.8 * t, 0)
		var y: Vector3 = now.normalized()
		var x: Vector3 = y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		water.multimesh.set_instance_transform(first + i, Transform3D(Basis(x, y, x.cross(y)), p))
		water.multimesh.set_instance_custom_data(first + i, Color(r.randf(), t, 0.04 * r.randf_range(0.7, 1.25), now.length() * 0.03 * minf(1.0, t * 6.0 + 0.3)))

func _smoke(dt: float) -> void:
	for i in spots.size():
		if randf() < dt * 0.36 * power[i]:
			fx.puff("smoke", spots[i] + Vector3(0, 0.9, 0), Vector3(randf_range(-0.2, 0.5), 2.2, randf_range(-0.3, 0.3)), Fx.smoke_color(randf()), 1.5)
		if randf() < dt * 0.2:
			fx.puff("spark", spots[i] + Vector3.UP * 0.4, Vector3(randf_range(-0.8, 1.0), randf_range(1.0, 2.5), randf_range(-0.8, 0.8)), Color(1.0, 0.7, 0.2))
	for t: Vector3 in jets:
		if randf() < dt * 9.0:
			fx.puff("steam", t, Vector3(randf_range(-0.6, 0.6), 1.5, randf_range(-0.2, 0.8)), Color(0.93, 0.95, 1.0))
		if randf() < dt * 25.0:
			fx.puff("mist", t, Vector3(randf_range(-1.2, 1.2), randf_range(0.2, 1.4), randf_range(0.2, 1.8)), Color(0.95, 0.98, 1.0))

func run() -> void:
	var out: String = main.args.get("out", "shots/mockups")
	DirAccess.make_dir_recursive_absolute(out)
	for v: String in main.args.get("views", "play,crew,yard").split(","):
		var c: Array = VIEWS[v] if VIEWS.has(v) else [str_to_var("Vector3(%s)" % main.args.from), str_to_var("Vector3(%s)" % main.args.to), float(main.args.get("fov", "40"))] # --views=free --from=x,y,z --to=x,y,z
		cam.position = c[0]
		cam.look_at(c[1])
		cam.fov = c[2]
		cam.make_current()
		cam.near = 0.03
		world.hands.visible = v == "play"
		world.play.visible = v != "crew"
		world.crew.visible = v == "crew"
		water.visible = v != "crew"
		var mine: Vector3 = cam.to_global(world.my_nozzle)
		jets = [Vector3(1.1, 1.0, -10.2), Vector3(-1.0, 1.7, -11.0)] if v != "crew" else []
		_jet(world.nozzle, Vector3(-1.0, 1.7, -11.0), 0)
		if v == "play":
			_jet(mine, Vector3(1.1, 1.0, -10.2), 200)
		water.multimesh.visible_instance_count = 400 if v == "play" else 200
		RenderingServer.render_loop_enabled = false
		for i in 130:
			if i == 127:
				RenderingServer.render_loop_enabled = true
			_smoke(0.05)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, main.args.get("name", "toys"), v])
	get_tree().quit()
