extends Node

## Main
##
## Gameplay scene root: the world plus HUD and overlays. It makes the world
## the run's campsite before that enters the tree. Once the
## whole scene is in the tree it tells GameManager to start the run, so
## every scene-side listener hears the first day_started. It also adds
## the BarkDirector, so the siblings talk during the run, the Rescue
## rules for a downed hero, and the card a clicked building opens.


func _enter_tree() -> void:
	($TestWorld as CampWorld).set_up(RunSession.config.campsite())


func _ready() -> void:
	add_child(BarkDirector.new())
	add_child(Rescue.new())
	add_child(BuildingCard.new())
	GameManager.on_game_scene_ready.call_deferred()
