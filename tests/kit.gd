extends Node
## Every shape of the clay kit must have its outside outside
var main: Node

func _ready() -> void:
	var bad: int = 0
	var all: Dictionary = {
		slab = Clay.slab(Vector3(1, 0.4, 0.6)), lump = Clay.lump(Vector3(0.5, 0.4, 0.3)),
		sausage = Clay.sausage([Vector3(-1, 0, 0), Vector3.ZERO, Vector3(1, 0, 0)], 0.2),
	}
	for n: String in all:
		var a: Array = (all[n] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var out: int = 0
		for i in v.size():
			var from := Vector3(clampf(v[i].x, -0.9, 0.9) if n == "sausage" else 0.0, 0, 0)
			out += int((v[i] - from).dot(normals[i]) > 0.0)
		var share: float = float(out) / v.size()
		print("%s: %d %% of the corners look outwards" % [n, roundi(share * 100.0)])
		bad += int(share < 0.9)
	get_tree().quit(mini(bad, 1))
