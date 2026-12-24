extends Node
## Starts a game alone and lets it run for a moment: any script error shows up here
var main: Node
var t: float = 0.0
func _ready() -> void:
	Net.solo()
func _process(dt: float) -> void:
	t += dt
	if t > 2.0:
		print("spots ", main.world.sim.pos.size(), " pieces ", main.world.view.pieces.size(), " burning ", main.world.sim.count())
		get_tree().quit()
