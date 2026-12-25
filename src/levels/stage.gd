extends Level
## The clay test stage: a place to look at animation, hose physics, fire and water, each at its own spot.


func _ready() -> void:
	title = "Clay test stage"
	Geo.block(self, Vector3(120, 1, 120), Vector3(0, -0.5, 0), Color("7fae55"), true, "grass")
	truck = Clay.model("truck", self, Vector3(-7, 0, 2), deg_to_rad(36))
	for k in Tune.HOSES:
		var m := Marker3D.new()
		m.name = "Port%d" % k
		m.position = Vector3(1.3, 0.7, -1.0 + k * 0.5)
		m.rotation.y = PI / 2
		truck.add_child(m)


func spawn(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(maxi(i, 0) * 1.1, 0.05, 8.0))


func sheet_place(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(-2.0 + i * 0.9, 0.05, 3.0))
