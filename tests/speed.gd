extends Node
## How long one moment of the game takes on this computer, in the worst case: everything burns, three hoses at full water
var main: Node
var n: int = 0
var t0: int = 0
func _ready() -> void:
	Net.solo()
	var w: World = main.world
	w.player.bot = func(_p: Player, _dt: float) -> void: pass
	w.player.global_position = Vector3(6, 0, -4)
	for k in 7: # seven friends run around
		Net.crew[2 + k] = {name = "", helmet = k, skin = k % 4, face = k * 7}
	Net.crew_changed.emit()
	for k in 7:
		w.people.got(2 + k, PackedFloat32Array([k - 3.0, 0, 2, 0, 0, 4.0, 0, -1, 0, 0]))
	for a in 5:
		w.level.light(a)
	for i in 400:
		w.sim.step(0.1)
	for i in 3:
		var h: Hoses.Hose = w.hoses.list[i]
		h.where = Hoses.GROUND
		h.pos = Vector3(4 + i * 2, 0, -2 - i * 3)
		h.port = i
		h.flow = 2
		h.on = true
func _process(_dt: float) -> void:
	n += 1
	if n == 60:
		t0 = Time.get_ticks_usec()
	if n == 360:
		var w: World = main.world
		print("%.2f ms per frame (goal: below 8), %d drops, %d flames" % [(Time.get_ticks_usec() - t0) / 300000.0, w.water._p.size(), w.sim.count()[0]])
		for part: Array in [["sim", func() -> void: w.sim.step(0.1)], ["water", func() -> void: w.water._physics_process(1.0 / 60)], ["hoses", func() -> void: w.hoses._physics_process(1.0 / 60)], ["view", func() -> void: w.view._process(1.0 / 60)], ["fx", func() -> void: w.fx._process(1.0 / 60)], ["rope", func() -> void: w.hoses._process(1.0 / 60)], ["player", func() -> void: w.player._process(1.0 / 60)], ["people", func() -> void: w.people._process(1.0 / 60)], ["hud", func() -> void: main.hud._process(1.0 / 60)]]:
			var t: int = Time.get_ticks_usec()
			for k in 10:
				part[1].call()
			print("  %-7s %.2f ms" % [part[0], (Time.get_ticks_usec() - t) / 10000.0])
		get_tree().quit()
