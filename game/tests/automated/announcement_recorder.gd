extends RefCounted

## The smoke tests' Announcements display: records what it is handed, in order.

## Everything handed, in order: dictionaries with a "kind" (&"banner",
## &"story", &"toast", &"boss_bar", &"push_warning", &"perk_pick") and that kind's fields.
var handed: Array[Dictionary] = []

## Keeps a perk pick open until answer_perk_pick() instead of answering
## it at once with the first card.
var hold_perk_picks: bool = false

var _on_story_dismissed: Callable = Callable()
var _held_cards: Array[PerkDefinition] = []
var _on_perk_picked: Callable = Callable()


func show_banner(text: String, color: Color, subtitle: String, icon: Texture2D) -> void:
	handed.append({"kind": &"banner", "text": text, "color": color, "subtitle": subtitle, "icon": icon})


func show_story(beat: StoryBeat, hint: String, on_dismissed: Callable) -> void:
	handed.append({"kind": &"story", "beat": beat, "hint": hint})
	_on_story_dismissed = on_dismissed


func show_toast(text: String, icon: String, color: Color, seconds: float) -> void:
	handed.append({"kind": &"toast", "text": text, "icon": icon, "color": color, "seconds": seconds})


func show_boss_bar(boss: BossController) -> void:
	handed.append({"kind": &"boss_bar", "boss": boss, "shown": true})


func hide_boss_bar() -> void:
	handed.append({"kind": &"boss_bar", "boss": null, "shown": false})


func show_push_warning(points: Array[Vector3], seconds: float) -> void:
	handed.append({"kind": &"push_warning", "points": points, "seconds": seconds, "shown": true})


func hide_push_warning() -> void:
	handed.append({"kind": &"push_warning", "points": [], "seconds": 0.0, "shown": false})


func pick_perk(cards: Array[PerkDefinition], _auto_pick_seconds: float, on_picked: Callable) -> void:
	handed.append({"kind": &"perk_pick", "cards": cards})
	if hold_perk_picks:
		_held_cards = cards
		_on_perk_picked = on_picked
		return
	on_picked.call(cards[0] if not cards.is_empty() else null)


## Closes the pick held open without a card, as the HUD's picker does
## when the run ends.
func close_perk_pick() -> void:
	_answer(null)


## Answers the pick held open with card `index`, as the player would.
func answer_perk_pick(index: int) -> void:
	_answer(_held_cards[index] if index >= 0 and index < _held_cards.size() else null)


func _answer(perk: PerkDefinition) -> void:
	var callback: Callable = _on_perk_picked
	_on_perk_picked = Callable()
	_held_cards = []
	if callback.is_valid():
		callback.call(perk)


## Closes the story card last handed, as the player would.
func dismiss_story() -> void:
	var callback: Callable = _on_story_dismissed
	_on_story_dismissed = Callable()
	if callback.is_valid():
		callback.call()


## The texts of the banners handed, in order.
func banner_texts() -> Array[String]:
	var texts: Array[String] = []
	for entry in handed:
		if entry["kind"] == &"banner":
			texts.append(String(entry["text"]))
	return texts


## The story cards handed, in order: dictionaries with the "beat" and
## the "hint".
func stories() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in handed:
		if entry["kind"] == &"story":
			out.append(entry)
	return out
