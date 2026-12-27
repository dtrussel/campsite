extends Node

## Makes one node's global random draws repeat from run to run.
##
## The sides on the Moon-Eater's night, its summons and the companion's sidestep
## draw from the engine's one global stream, which cosmetic picks (sound
## variants, popup jitter) draw from too. How many of those there are
## depends on real time, so seeding the stream once is not enough. This
## seeds it again each step, just before `watched` takes its own.

var _run_seed: int = 0
var _steps: int = 0


## Watches `node`. `order` keeps it in place among the watched nodes: a
## lower one steps first, and all of them step before the rest of the
## scene.
static func watch(node: Node, run_seed: int, order: int) -> void:
	var dice: Node = new()
	dice.set("_run_seed", hash([run_seed, order]))
	dice.process_priority = -1000 + order * 2
	dice.process_physics_priority = dice.process_priority
	node.process_priority = dice.process_priority + 1
	node.process_physics_priority = node.process_priority
	node.add_child(dice)


func _process(_delta: float) -> void:
	_reseed()


func _physics_process(_delta: float) -> void:
	_reseed()


func _reseed() -> void:
	_steps += 1
	seed(hash([_run_seed, _steps]))
