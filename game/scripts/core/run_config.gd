class_name RunConfig
extends RefCounted

## RunConfig
##
## What a run starts from (run lifecycle): the party, the campsite, the
## chapter (or an endless run, or neither), the nights to win, the seeds of the perk deal, the loot
## rolls, the pushes' sides, the day chest and the omens, and the perk
## picker's auto-pick time.
## RunSession holds it for the run in play, and it never changes once
## the run has started; the same config plays the same deals, drops and
## chest, so a test or a bug report can replay a run.
##
## It also answers the run's rules: which night is the Moon-Eater's,
## which omen a night has, which dawn wins, how far an endless run is
## past the story, whether there is a Moon Lantern and it starts full, and
## whether the chapter intro plays. Ask it for a rule, not for the campsite.

## The nights to win of each story chapter.
const CHAPTER_NIGHTS: Dictionary = {1: 3, 2: 7}

## The chapter of a run that belongs to none, and the nights to win of one
## at the Lakeshore.
const NO_CHAPTER: int = 0
const LAKESHORE_NIGHTS: int = 3

## Real seconds the perk picker waits before it takes the first card
## itself, in a normal game.
const DEFAULT_AUTO_PICK_SECONDS: float = 10.0
## The chance a config built for a chapter, or by Again, rolls a day
## chest.
const DAY_CHEST_CHANCE: float = 0.5
## The omen_override that switches omens off.
const NO_OMEN: StringName = &"none"

## The played hero and the companion (HeroRoster ids); set_party keeps
## them to known heroes.
var hero_id: StringName = &"leo"
var companion_id: StringName = &"nela"
## The campsite it is played on (CampsiteDefinition.id).
var campsite_id: StringName = Campsites.HOLLOW_WOOD
## The story chapter: 1 "The Dark Moon" or 2 "Into the Hollow"; or
## NO_CHAPTER, so that nothing which asks for a chapter answers to the run.
var chapter: int = 1
## Endless mode: a Chapter 2 run with no win and no Moon-Eater.
var endless: bool = false
## The nights to survive: the chapter's (CHAPTER_NIGHTS) when built
## for_chapter, though any count can be set (the balance sim does).
var nights_to_win: int = 3
## Seeds PerkManager.rng, which deals the perk cards.
var perk_seed: int = randi()
## Seeds GameManager.loot_rng, which rolls the shard drops.
var loot_seed: int = randi()
## Picks the sides each night's pushes come from (MobSpawner.plan_night).
var wave_seed: int = randi()
## Deals the nights' omens (omen_on). The one seed that is saved: a
## player who was told tonight's omen keeps it through Continue.
var omen_seed: int = randi()
## For tests and the balance sim: the omen (OmenDefinition.id) of every
## night that has one, NO_OMEN for none at all, or &"" to deal them from
## omen_seed. Not saved.
var omen_override: StringName = &""
## Real seconds the perk picker waits before it auto-picks; 0 (or less)
## skips the picker and takes the first card at once.
var perk_auto_pick_seconds: float = DEFAULT_AUTO_PICK_SECONDS
## A perk card the played hero starts the run with,
## or &"" for none. Given only if a badge has unlocked it.
var starting_perk: StringName = &""
## Seeds the day chest's roll (roll_day_chest).
var chest_seed: int = randi()
## The day a day chest appears at the map edge, or
## 0 for a run with none. Rolled from chest_seed when a config is
## built: half the runs get one, on one of their days.
var day_chest_day: int = 0


## A config for a story chapter, with its nights to win, fresh seeds,
## its day chest rolled and the normal auto-pick time. The party is
## added at hero select.
static func for_chapter(number: int) -> RunConfig:
	var config: RunConfig = RunConfig.new()
	config.chapter = number
	config.nights_to_win = int(CHAPTER_NIGHTS.get(number, CHAPTER_NIGHTS[1]))
	config.day_chest_day = config.roll_day_chest(DAY_CHEST_CHANCE)
	return config


## A config for an endless run: Chapter 2 (its nights and moon rows)
## with the endless flag.
static func for_endless() -> RunConfig:
	var config: RunConfig = for_chapter(2)
	config.endless = true
	return config


## A config for a run at the Lakeshore: of no chapter, with fresh seeds.
static func for_lakeshore() -> RunConfig:
	var config: RunConfig = RunConfig.new()
	config.campsite_id = Campsites.LAKESHORE
	config.chapter = NO_CHAPTER
	config.nights_to_win = LAKESHORE_NIGHTS
	return config


## The campsite the run is played on.
func campsite() -> CampsiteDefinition:
	return Campsites.get_campsite(campsite_id)


## Whether a Moon Lantern stands in the camp.
func has_moon_lantern() -> bool:
	return campsite().has_moon_lantern


## Whether the run has a Moon-Eater at all: Chapter 2, not endless.
func has_moon_eater() -> bool:
	return chapter == 2 and not endless


## Whether `night` is the Moon-Eater's: Chapter 2's last night.
func is_moon_eater_night(night: int) -> bool:
	return has_moon_eater() and night == nights_to_win


## Whether the dawn after `night` wins the run: any dawn at or past the
## nights to win, never in an endless run.
func dawn_wins(night: int) -> bool:
	return not endless and night >= nights_to_win


## The omen of `night`, or null: none on night 1 or the Moon-Eater's.
## All but Chapter 2 and an endless run start with an easy one.
func omen_on(night: int) -> OmenDefinition:
	if night <= 1 or is_moon_eater_night(night) or omen_override == NO_OMEN:
		return null
	if omen_override != &"":
		return Omens.get_omen(omen_override)
	# Night 2 has the first. (The Moon-Eater's night is the run's last, so
	# it leaves no gap.)
	var dealt: Array[OmenDefinition] = Omens.deal(omen_seed, night - 1, chapter != 2)
	return dealt.back() if not dealt.is_empty() else null


## What `night`'s omen does to it: the omen, or Omens.plain() for none.
func omen_effects(night: int) -> OmenDefinition:
	var omen: OmenDefinition = omen_on(night)
	return omen if omen != null else Omens.plain()


## How many nights `night` is past the story's last (0 outside an
## endless run, and on the story's nights).
func nights_past_story(night: int) -> int:
	return maxi(0, night - nights_to_win) if endless else 0


## Whether the Moon Lantern starts fully lit: in an endless run, so its
## shards go to Glow Lanterns and tool tiers.
func lantern_starts_full() -> bool:
	return endless


## Whether the chapter intro plays: never in an endless run, which comes
## after the story.
func plays_intro() -> bool:
	return not endless


## Again: a copy of this config for the next try, with the same
## campsite, chapter, mode, nights to win, party, starting perk and auto-pick
## time, plus fresh seeds (so fresh omens) and a fresh day chest roll.
func again() -> RunConfig:
	var config: RunConfig = RunConfig.new()
	config.hero_id = hero_id
	config.companion_id = companion_id
	config.campsite_id = campsite_id
	config.chapter = chapter
	config.endless = endless
	config.nights_to_win = nights_to_win
	config.perk_auto_pick_seconds = perk_auto_pick_seconds
	config.starting_perk = starting_perk
	config.omen_override = omen_override
	config.day_chest_day = config.roll_day_chest(DAY_CHEST_CHANCE)
	return config


## Takes `other`'s seeds (the perk deal, loot rolls, the pushes' sides
## and day chest) and its test settings (the auto-pick time and the omen
## override), keeping this config's shape, party and own omen seed.
func take_seeds_of(other: RunConfig) -> void:
	perk_seed = other.perk_seed
	loot_seed = other.loot_seed
	wave_seed = other.wave_seed
	chest_seed = other.chest_seed
	perk_auto_pick_seconds = other.perk_auto_pick_seconds
	omen_override = other.omen_override


## Sets the party (hero select does, on a draft config); an unknown
## hero is Leo, and an empty, unknown or same-as-the-hero companion is
## the hero's default one.
func set_party(hero_pick: StringName, companion_pick: StringName = &"") -> void:
	hero_id = hero_pick if HeroRoster.has_hero(hero_pick) else &"leo"
	if companion_pick == &"" or companion_pick == hero_id or not HeroRoster.has_hero(companion_pick):
		companion_pick = HeroRoster.default_companion(hero_id)
	companion_id = companion_pick


## The played hero's definition.
func hero() -> HeroDefinition:
	return HeroRoster.get_hero(hero_id)


## The companion's definition.
func companion() -> HeroDefinition:
	return HeroRoster.get_hero(companion_id)


## Writes the config into the save `data`, under the save's run keys:
## the campsite, the chapter, the run length, the endless flag, the party, the day
## chest's day and the omen seed. The other seeds and the test settings
## are not saved: a continued run gets fresh ones.
func write_save(data: Dictionary) -> void:
	data["campsite"] = String(campsite_id)
	data["chapter"] = chapter
	data["nights_to_win"] = nights_to_win
	data["endless"] = endless
	data["party"] = {"hero": String(hero_id), "companion": String(companion_id)}
	data["day_chest_day"] = day_chest_day
	data["omen_seed"] = omen_seed


## Whether the campsite a save `data` names is one there is. A save from
## before there were several names none, and is in Hollow Wood.
static func knows_campsite_of(data: Dictionary) -> bool:
	return not data.has("campsite") or Campsites.get_campsite(StringName(str(data["campsite"]))) != null


## The config a save `data` was made with, the other seeds fresh. Missing
## keys are what older saves meant: no campsite is Hollow Wood, no endless flag is a story run, no
## party is Leo with Nela, no day chest's day is none, no omen seed is one
## made from the save itself (kept from the next save on), and no chapter
## (saves from before it was stored) is read from the run length, 7 or
## more nights being Chapter 2.
static func from_save(data: Dictionary) -> RunConfig:
	var config: RunConfig = RunConfig.new()
	config.nights_to_win = int(data.get("nights_to_win", CHAPTER_NIGHTS[1]))
	config.endless = bool(data.get("endless", false))
	config.campsite_id = StringName(str(data.get("campsite", Campsites.HOLLOW_WOOD)))
	if data.has("chapter"):
		config.chapter = int(data["chapter"])
	else:
		config.chapter = 2 if config.nights_to_win >= CHAPTER_NIGHTS[2] else 1
	var party: Dictionary = GameManager.party_of(data)
	config.set_party(party["hero"], party["companion"])
	config.day_chest_day = int(data.get("day_chest_day", 0))
	config.omen_seed = int(data.get("omen_seed", _omen_seed_for(data)))
	return config


## The omen seed of a save `data` from before it was stored: the same save
## always gives the same one, so quitting before the next autosave does
## not change the omen already told.
static func _omen_seed_for(data: Dictionary) -> int:
	return JSON.stringify(data, "", true).hash()


## The day chest's day this config's chest_seed rolls: with `chance`,
## one of the run's days, else 0 (none). The same seed always rolls the
## same day.
func roll_day_chest(chance: float) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = chest_seed
	if rng.randf() >= chance:
		return 0
	return rng.randi_range(1, maxi(nights_to_win, 1))
