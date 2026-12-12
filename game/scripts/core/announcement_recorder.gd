class_name AnnouncementRecorder
extends RefCounted

## AnnouncementRecorder
##
## The smoke tests' display for Announcements, in the HUD's place: it
## draws nothing and records what it was handed, in order. A story card
## stays open until the test calls dismiss_story(); a perk pick is
## answered at once with the first card.

## Everything handed, in order: dictionaries with a "kind" (&"banner",
## &"story", &"toast", &"boss_bar") and that kind's fields.
var handed: Array[Dictionary] = []

var _on_story_dismissed: Callable = Callable()


func show_banner(text: String, color: Color, subtitle: String) -> void:
	handed.append({"kind": &"banner", "text": text, "color": color, "subtitle": subtitle})


func show_story(beat: StoryBeat, hint: String, on_dismissed: Callable) -> void:
	handed.append({"kind": &"story", "beat": beat, "hint": hint})
	_on_story_dismissed = on_dismissed


func show_toast(text: String, icon: String, color: Color) -> void:
	handed.append({"kind": &"toast", "text": text, "icon": icon, "color": color})


func show_boss_bar(boss: BossController) -> void:
	handed.append({"kind": &"boss_bar", "boss": boss, "shown": true})


func hide_boss_bar() -> void:
	handed.append({"kind": &"boss_bar", "boss": null, "shown": false})


func pick_perk(cards: Array[PerkDefinition], _auto_pick_seconds: float, on_picked: Callable) -> void:
	handed.append({"kind": &"perk_pick", "cards": cards})
	on_picked.call(cards[0] if not cards.is_empty() else null)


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
