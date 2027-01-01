extends SceneTree
## Writes down what every ship model and ship part is made of, as a ShipShape next
## to the model. The game builds its ships from those, so that it never has to fetch
## a model's triangles back from the graphics card.
##
## Run it after a model changes, from the project's folder:
##     godot --headless --path . --script tools/bake_shapes.gd
## "Export AGR.bat" runs it before every build. Models that haven't changed are left
## alone.

## The work itself is in bake_shapes_work.gd. That one names the game's scripts, and named in
## here they would be read before Settings and the like are there.


func _initialize() -> void:
	_run.call_deferred()


## A script error ends only the function it happens in, so this one always gets to
## the end, and says it went wrong.
func _run() -> void:
	quit(0 if load("res://tools/bake_shapes_work.gd").new().bake() else 1)
