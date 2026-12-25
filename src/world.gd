class_name World
extends Node3D
## Holds everything of a running game together, and passes on what the host decides (told) and what players ask for (asked)

signal toast(text: String)

const LEVELS: Dictionary = {stage = "Clay test stage", hose = "Training: the hose (old models)"}

## Which level the next World builds
static var choice: String = "stage"

var named: String = choice

var sim := FireSim.new()
var fx := Fx.new()
var puddles := Puddles.new()
var view := FireView.new()
var water := Water.new()
var hoses := Hoses.new()
var people := People.new()
var player := Player.new()
var level: Level
var _fire: float = 0.0
var _slow: float = 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	Net.world = self
	view.sim = sim
	for n: Node in [view, water, hoses, people, player]:
		n.set("world", self)
	add_child(fx)
	add_child(puddles)
	add_child(view)
	level = load("res://src/levels/%s.gd" % named).new()
	level.world = self
	add_child(level)
	view.ready_to_burn()
	for n: Node in [water, people, hoses, player]:
		add_child(n)
	level.begin()


func _physics_process(dt: float) -> void:
	if not Net.is_host():
		return
	_fire += dt
	if _fire >= 0.1: # the fire is worked out 10 times a second
		_fire -= 0.1
		sim.step(0.1)
		if Net.playing:
			level.step(0.1)
	_slow -= dt
	if _slow <= 0.0 and Net.playing:
		_slow = 0.2
		if multiplayer.get_peers().size() > 0:
			var d: PackedByteArray = sim.pack_changes()
			if d.size() > 0:
				_send_fire.rpc(d)
			Net.hint("status", [hoses.tank, hoses.used, level.status()])


@rpc("authority", "reliable", "call_remote", 3)
func _send_fire(d: PackedByteArray) -> void:
	sim.unpack(d)


## Everything somebody needs who has just joined
func snapshot() -> Dictionary:
	return {level = named, fire = sim.pack_changes(true), hoses = hoses.pack(), tank = hoses.tank, status = level.status(), tune = Tune.pack()}


func restore(s: Dictionary) -> void:
	sim.restore()
	sim.unpack(s.fire)
	Tune.unpack(s.tune)
	hoses.unpack(s.hoses)
	hoses.tank = s.tank
	level.take_status(s.status)


## Only on the host: somebody asks for something
func asked(peer: int, what: String, a: Array) -> void:
	match what:
		"hose":
			hoses.ask(peer, a[0], a.slice(1))
		"tune":
			Net.tell("tune", a)
		"level":
			level.asked(peer, a[0], a.slice(1))
		"shout":
			Net.tell("shout", [peer])
		"faint":
			Net.tell("npc", ["theo", str(a[0])])
		"heat": # somebody with burning trousers touches things
			for i: int in sim.around(a[0], 0.8):
				if randf() < 0.25 and sim.wet[i] < 0.1:
					sim.light(i, 0.15)


## The host has decided something. Comes to everybody, also to the host
func told(what: String, a: Array) -> void:
	match what:
		"hoses":
			hoses.unpack(a)
		"snake":
			var h: Hoses.Hose = hoses.list[a[0]]
			h.pos = a[1]
			h.yaw = a[2]
			h.pitch = a[3]
		"status":
			hoses.tank = a[0]
			hoses.used = a[1]
			level.take_status(a[2])
		"tune":
			Tune.unpack(a[0])
		"npc":
			level.npc_says(a[0], a[1])
		"toast":
			toast.emit(a[0])
		"sound":
			Snd.play(a[0])
		"shout":
			people.shout(a[0])
		"reset":
			sim.restore(a[0])
			level.on_reset(a[0])


## The floor below a point
func floor_under(p: Vector3) -> float:
	_ray.from = p + Vector3.UP * 0.6
	_ray.to = p + Vector3.DOWN * 20.0
	_ray.collision_mask = 3
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(_ray)
	return hit.position.y if hit else 0.0


## Moves a point, but not through walls
func slide(p: Vector3, d: Vector3) -> Vector3:
	_ray.from = p + Vector3.UP * 0.3
	_ray.to = _ray.from + d + d.normalized() * 0.2
	_ray.collision_mask = 3
	return p if get_world_3d().direct_space_state.intersect_ray(_ray) else p + d


## A word that pops up in the world and flies away
func word(text: String, p: Vector3, color: Color, size: float = 1.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = Style.font()
	l.font_size = 96
	l.outline_size = 28
	l.modulate = color
	l.outline_modulate = Pal.BLACK
	l.pixel_size = 0.006 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = p
	l.scale = Vector3.ONE * 0.2
	add_child(l)
	var t: Tween = create_tween()
	t.tween_property(l, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "position", p + Vector3.UP * 0.9, 1.1)
	t.tween_callback(l.queue_free)
