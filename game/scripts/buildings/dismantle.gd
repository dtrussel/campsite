class_name Dismantle
extends RefCounted

## Dismantle
##
## Taking a finished building down: half of everything paid for it comes
## back, rounded down per item, whatever its HP. Only by day, and what
## does not fit in the stash is lost.


## Half of `paid`, rounded down per item; an item that comes to nothing
## is left out.
static func half_of(paid: Dictionary) -> Dictionary:
	var half: Dictionary = {}
	for id in paid.keys():
		var amount: int = floori(int(paid[id]) * 0.5)
		if amount > 0:
			half[StringName(id)] = amount
	return half


## What dismantling `building` is worth.
static func refund_of(building: Building) -> Dictionary:
	return half_of(building.total_paid())


## The part of the refund that the stash has room for now.
static func comes_back(building: Building) -> Dictionary:
	return what_fits(refund_of(building))


## The part of `items` that the stash has room for now.
static func what_fits(items: Dictionary) -> Dictionary:
	var fits: Dictionary = items.duplicate()
	for id in fits.keys():
		fits[id] = mini(int(fits[id]), ResourceManager.room_for(id))
		if int(fits[id]) <= 0:
			fits.erase(id)
	return fits


## Why `building` cannot be dismantled now, or "" when it can.
static func reason_off(building: Building) -> String:
	if not building.is_standing() or not building.is_built():
		return Upgrade.NOT_BUILT
	if building.upgrade != null:
		return Upgrade.UNDER_WAY
	return "" if TimeManager.is_daytime() else TimeManager.BY_DAY_ONLY


static func dismantle(building: Building) -> bool:
	if reason_off(building) != "":
		return false
	# Before it goes, so that a crate's own room still counts.
	var back: Dictionary = comes_back(building)
	var offset: float = -0.4 * (back.size() - 1)
	for id in back.keys():
		ResourceManager.add(id, int(back[id]))
		Fx.icon_popup(building, ResourceManager.get_definition(id).icon, "+%d" % int(back[id]), Color.WHITE, false, 1.4, offset)
		offset += 0.8
	PlaytestLog.write("building_dismantled id=%s day=%d" % [building.definition.id, TimeManager.day_number])
	building.take_down()
	return true
