extends Node3D
## Puts every model on a lawn and takes pictures of it in all four styles.
## Options after "--": out=FOLDER, styles=0,1,2,3, cam=x,y,z,tx,ty,tz (one view of your own).

const VIEWS: Dictionary = {
	wide = [Vector3(1.0, 6.5, 14.0), Vector3(0, 1.4, -3.0)],
	crew = [Vector3(-0.3, 1.9, 8.2), Vector3(-0.3, 0.9, 3.5)],
	truck = [Vector3(5.5, 2.8, 4.8), Vector3(-2.5, 1.4, -2.0)],
	props = [Vector3(6.0, 2.8, 8.5), Vector3(4.5, 0.4, 2.0)],
	back = [Vector3(-0.6, 2.4, -7.9), Vector3(-3.4, 1.3, -3.9)],
	right = [Vector3(-9.5, 2.6, -6.6), Vector3(-4.5, 1.4, -2.5)],
	faces = [Vector3(0.6, 1.6, 6.2), Vector3(0.6, 1.2, 3.6)],
	gear = [Vector3(3.6, 1.6, 4.0), Vector3(3.2, 0.1, 1.8)],
	sky = [Vector3(0, 2.0, 20.0), Vector3(0, 9.0, -20.0)],
}

var _figures: Array[Figure] = []
var _camera: Camera3D


func _ready() -> void:
	var out: String = "shots"
	var styles: PackedStringArray = ["0", "1", "2", "3"]
	var views: Dictionary = VIEWS
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=")
		match kv[0]:
			"out":
				out = kv[1]
			"styles":
				styles = kv[1].split(",")
			"views":
				views = {}
				for v: String in kv[1].split(","):
					views[v] = VIEWS[v]
			"cam":
				var n: PackedFloat64Array = kv[1].split_floats(",")
				views = {cam = [Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5])]}
	_lay_out()
	_camera = Camera3D.new()
	_camera.fov = 60
	add_child(_camera)
	_camera.make_current()
	_shoot(out, styles, views)


func _lay_out() -> void:
	Geo.block(self, Vector3(80, 1, 80), Vector3(0, -0.5, 0), Pal.GREEN, true, "grass")
	Scenery.hills(self)
	Scenery.station(self, Vector3(1.0, 0, -13), 0.0)
	Scenery.truck(self, Vector3(-4.5, 0, -2.5), 2.5)
	Scenery.house(self, Vector3(-14, 0, -10), 0.5, Pal.SAND, Pal.RED)
	Scenery.house(self, Vector3(14, 0, -8), -0.6, Pal.WHITE, Pal.BLUE)
	Scenery.tree(self, Vector3(-10, 0, -3), 1.2)
	Scenery.tree(self, Vector3(10.5, 0, -4), 1.0)
	Scenery.tree(self, Vector3(12.5, 0, 1.5), 0.8)
	Scenery.cloud(self, Vector3(-10, 11, -22), 1.2)
	Scenery.cloud(self, Vector3(9, 13, -26), 1.0)
	Scenery.fence(self, Vector3(8, 0, -1), Vector3(14, 0, 4))
	Scenery.fence(self, Vector3(-12, 0, 0), Vector3(-7, 0, 4))
	Scenery.bunting(self, Vector3(-6.5, 3.9, -9.6), Vector3(3.5, 3.9, -9.6))
	Scenery.sheet(self, Vector3(3.3, 0, 1.8), -0.3)
	Scenery.coil(self, Vector3(2.6, 0.03, 1.7))
	var noz: Node3D = Scenery.nozzle(self, Vector3(3.7, 0.12, 1.9))
	noz.rotation.y = -1.2
	Scenery.pool(self, Vector3(6.6, 0, 1.0))
	Scenery.sign(self, Vector3(2.6, 0, -2.6), -0.2, "Lesson 1: point the hose at the fire. Not at Hilda.")
	Scenery.button(self, Vector3(5.0, 0, 4.0), -0.2, "Start fire")
	Scenery.cone(self, Vector3(3.9, 0, 3.7))
	Scenery.cone(self, Vector3(4.0, 0, 4.7))
	Scenery.bench(self, Vector3(7.6, 0, -3.0), -0.3)
	Scenery.lamp(self, Vector3(-7.5, 0, -6.5))
	Scenery.lamp(self, Vector3(6.0, 0, -6.5))
	Scenery.hydrant(self, Vector3(1.6, 0, 3.0))

	var walker: Figure = _person(Vector3(-2.2, 0, 3.3), PI - 0.5, Pal.RED, Pal.SKIN, "", 2)
	walker.speed = 2.0
	var holder: Figure = _person(Vector3(-0.6, 0, 3.6), PI + 0.35, Pal.SKY, Pal.SKIN3, "", 5)
	holder.holding = true
	var hand: Node3D = holder.find_child("Hand", true, false)
	Scenery.nozzle(hand, Vector3.ZERO)
	var faller: Figure = _person(Vector3(-3.6, 0, 5.0), PI / 2, Pal.LIME, Pal.SKIN2, "", 9)
	faller.lying = 1.0
	_person(Vector3(0.7, 0, 3.8), PI - 0.1, Pal.YELLOW, Pal.SKIN, "theo", 0)
	_person(Vector3(2.0, 0, 3.6), PI + 0.3, Pal.WHITE, Pal.SKIN, "hilda", 0).talk = 1.0


func _person(at: Vector3, yaw: float, helmet: Color, skin: Color, look: String, face: int) -> Figure:
	var f := Figure.new()
	f.face = face
	f.build(helmet, skin, look)
	f.position = at
	f.rotation.y = yaw
	add_child(f)
	_figures.append(f)
	return f


func _shoot(out: String, styles: PackedStringArray, views: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(out)
	for s: String in styles:
		Style.use(int(s))
		for l: Node in get_tree().get_nodes_in_group("styled_label"):
			(l as Label3D).font = Style.font()
		for v: String in views:
			_camera.position = views[v][0]
			_camera.look_at(views[v][1])
			for i in 3:
				await RenderingServer.frame_post_draw
			var path: String = "%s/preview_%d_%s.png" % [out, int(s), v]
			get_viewport().get_texture().get_image().save_png(path)
			print("saved ", path)
	get_tree().quit()
