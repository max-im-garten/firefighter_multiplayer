extends Node
## Pictures of your own gloves: --out=folder. Holds the rolled-up hose, the nozzle, water, looking down, from behind, from the front
var main: Node
var out: String

func _ready() -> void:
	Settings.volume = 0.0
	run.call_deferred()

func shot(name_: String, frames: int = 14) -> void:
	RenderingServer.render_loop_enabled = false
	for i in frames:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))

func run() -> void:
	out = main.args.get("out", "shots/hands")
	DirAccess.make_dir_recursive_absolute(out)
	Net.solo()
	main.menu.show_page("")
	main.hud.visible = false
	var p: Player = main.world.player
	p.bot = func(_p: Player, _dt: float) -> void: pass
	await shot("empty")
	Net.ask("hose", ["take", 0])
	await shot("carry")
	Net.ask("hose", ["connect", 0, 0])
	await shot("nozzle", 30)
	Net.ask("hose", ["water", 0, true])
	Net.ask("hose", ["flow", 0, 2])
	await shot("water", 40)
	p.pitch = -1.0
	await shot("down")
	p.pitch = 0.1
	p.view = 1
	await shot("behind", 20)
	p.view = 2
	await shot("front", 20)
	get_tree().quit()
