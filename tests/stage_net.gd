extends "res://tests/net_test.gd"
## Two computers on the clay stage: --role=stagehost, --role=guest. The guest lets the actor move, a can falls over on both, the bucket fills
func _ready() -> void:
	w = main.world
	role = main.args.role
	Net.started.connect(func() -> void: w = main.world)
	call(role)

func stagehost() -> void:
	check(Net.host() == OK, "hosting")
	check(await until(func() -> bool: return Net.crew.size() == 2, 15.0), "guest is here")
	check(await until(func() -> bool: return w.level.move == 2, 10.0), "the guest has changed the move twice")
	check(await until(func() -> bool: return w.sim.count(0)[0] > 0, 10.0), "the guest has lit a fire")
	var can: Prop = w.level.props[0]
	for i in 40:
		can.splashed(can.global_position + Vector3.UP * 0.1, Vector3(0, 0, -12), 1.0, 2)
		await get_tree().physics_frame
	w.level.bucket_fill = 0.6
	check(can.global_position.distance_to(can.home.origin) > 0.2, "a can has been washed away")
	check(await until(func() -> bool: return Net.crew.size() == 1, 15.0), "guest has left")
	Net.stop()
	done()

func guest() -> void:
	await wait(1.0)
	main.build("hose") # another level than the host has
	Net.join("127.0.0.1")
	check(await until(func() -> bool: return Net.playing and Net.crew.size() == 2, 8.0), "joined")
	check(w.named == "stage", "plays the level of the host")
	Net.ask("level", ["move", 1])
	Net.ask("level", ["move", 1])
	check(await until(func() -> bool: return w.level.move == 2, 5.0), "sees the new move")
	Net.ask("level", ["light", 0])
	check(await until(func() -> bool: return w.sim.count(0)[0] > 0, 8.0), "sees the fire")
	var can: Prop = w.level.props[0]
	check(await until(func() -> bool: return can.global_position.distance_to(can.home.origin) > 0.2, 8.0), "sees the can fall")
	check(await until(func() -> bool: return w.level.bucket_fill > 0.4, 5.0), "sees the water in the bucket")
	Net.stop()
	done()
