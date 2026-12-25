class_name Level
extends Node3D
## What all levels have in common: steps, things to stand on, people, ports of the truck. A level only says what stands where.

## One step of the training
class Step:
	var text: String
	var tip: String
	var test: Callable ## host only
	var start: Callable ## host only, when it is this step's turn
	func _init(t: String, h: String, c: Callable, s: Callable = Callable()) -> void:
		text = t
		tip = h
		test = c
		start = s

var world: World
var title: String = ""
var steps: Array[Step] = []
var now: int = 0
var note: String = "" ## small addition to the current step, such as "embers: 3"
var clock: float = 0.0
var npcs: Dictionary = {}
var truck: Node3D
var _told: int = -1


func begin() -> void:
	pass


func step(dt: float) -> void:
	clock += dt
	if now < steps.size() and steps[now].test.call():
		now += 1
		Net.tell("sound", ["ok"])
		if now < steps.size():
			_start()
		else:
			finished()


func _start() -> void:
	if steps[now].start:
		steps[now].start.call()


func finished() -> void:
	pass


func status() -> Array:
	return [now, note, clock]


func take_status(s: Array) -> void:
	now = s[0]
	note = s[1]
	clock = s[2]


func npc_says(who: String, text: String) -> void:
	if npcs.has(who):
		npcs[who].say(text)
		if npcs[who].global_position.distance_to(world.player.global_position) > 9.0: # too far away to read: over the radio
			world.toast.emit("%s: %s" % [{theo = "Theo", hilda = "Chief Hilda"}[who], text])


func add_npc(who: String, pos: Vector3, yaw: float, helmet: Color, skin: Color) -> Npc:
	var n := Npc.new()
	n.position = pos
	n.rotation.y = yaw
	add_child(n)
	n.setup(who, helmet, skin)
	npcs[who] = n
	return n


func _process(_dt: float) -> void:
	if npcs.has("theo") and Net.playing and _told != now:
		_told = now
		npcs.theo.mark.visible = now < steps.size()


## Things of the level that E can use
func acts(_p: Player) -> Array[Player.Act]:
	var out: Array[Player.Act] = []
	if npcs.has("theo"):
		out.append(Player.Act.new("Ask Theo", npcs.theo.global_position + Vector3.UP * 1.3, func() -> void:
			npcs.theo.say(Keys.fill(steps[now].tip) if now < steps.size() else free_tip())))
	return out


## Fires that can be lit from the tuning panel: name and number of the area
func fires() -> Array[Array]:
	return []


func free_tip() -> String:
	return ""


func asked(_peer: int, _what: String, _a: Array) -> void:
	pass


func on_reset(_area: int) -> void:
	pass


func watered(_p: Vector3, _flow: int) -> void:
	pass


func in_pool(_p: Vector3) -> bool:
	return false


func spawn(i: int) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(i, 0, 0))


func port(i: int) -> Transform3D:
	return truck.get_node("Port%d" % clampi(i, 0, Tune.HOSES - 1)).global_transform


func sheet_place(_i: int) -> Transform3D:
	return Transform3D.IDENTITY
