class_name CareerShop
extends GarageShop
## The parts shop of the campaign, where parts cost money and are paid for once. A part can be
## bought right away, or tried on: then it stays on the ship while the player looks further, and
## everything that is tried on is paid for together. What isn't paid for goes off again when
## they leave. A new ship is tried on as a whole, see build(). Some parts can be had used or
## better than plain, and those the player has can be paid up: see Career.USED and GRADES.

## The third button, as in Arcade's garage: E, or triangle or Y. It is for those.
const THIRD_KEY := KEY_E

## The parts that are tried on, by slot.
var tried := {}
## Whether the ship is a new one, which doesn't exist until all of it is paid for.
var building := false
## Called once such a ship is paid for.
var built := Callable()
var _racer := false


static func at_place(place: GaragePlace) -> CareerShop:
	var made := CareerShop.new(place.ship, place.crane, place.wall)
	made.stops.append_array(["number", "name"])
	made.owned = Career.owns
	made.money = func() -> int: return Career.now.money
	made.price = func(slot: String, id: Variant) -> int: return 0 if not ShipBuild.SLOTS.has(slot) or Career.owns(slot, id) else Career.price_of(slot, id)
	made.take = made._buy
	made.took.connect(func(_stop: String, _id: Variant) -> void: place.wear(made.fitted))
	return made


## Changes the ship the player flies. One of the racers' ships has its colors and the number.
func open(with: GarageLook, choice: Dictionary, first := "") -> void:
	_racer = Career.is_racer_ship(choice)
	super(with, choice, first)
	if _racer:
		here.append("number")
		look.retell()


## Starts a new ship, or goes on with one that was left before it was paid for.
func build(with: GarageLook, draft := {}) -> void:
	building = true
	ship.show_damage(0.0)
	var fresh := GarageShop.new_ship().merged({"name": Career.now.racer if Career.now.racer else Career.UNNAMED, "pilot": Career.now.pilot, "used": Career.now.used, "grades": Career.now.grades}, true).merged(draft, true)
	for slot: String in ShipTune.PARTS:
		tried[slot] = fresh[slot]
	open(with, fresh)


func begin() -> void:
	super()
	look.get_window().window_input.connect(_hear)


func end() -> void:
	look.get_window().window_input.disconnect(_hear)
	super()


## GarageLook knows two buttons. This is the one for used and better parts.
func _hear(event: InputEvent) -> void:
	var pad := event as InputEventJoypadButton
	var key := event as InputEventKey
	if (pad and pad.pressed and pad.button_index == JOY_BUTTON_Y or key and key.pressed and not key.echo and key.physical_keycode == THIRD_KEY) and not look.is_busy():
		asked("third")


func _start_stop() -> void:
	trial = fitted.merged(tried, true)
	trial.number = ShipBuild.number()
	_hang(false)
	_prepare()


## What is tried on sits on the ship like what is paid for.
func is_fitted() -> bool:
	return _is_plain(now_at()) or trial[now_at()] == tried.get(now_at(), _on_ship(now_at()))


## What everything that is tried on costs together.
func bill() -> int:
	return Career.cost_of(fitted.merged(tried, true))


## Pays for one thing and nothing that is only tried on.
func _buy(at: String, id: Variant, _trial: Dictionary) -> bool:
	if building:
		if tried.has(at):
			tried[at] = id
		return true
	if at == "number":
		return true
	if not Career.fit(fitted.merged({at: id}, true)):
		return false
	tried.erase(at)
	return true


func select() -> void:
	if tried and is_fitted() and not _is_plain(now_at()):
		_pay()
	elif _is_worn():
		_renew()
	else:
		super()


func can_pay() -> bool:
	return building or super()


## Tries it on, or takes it off again.
func extra() -> void:
	if building or not _is_part():
		super()
		return
	if is_fitted():
		if not tried.erase(now_at()):
			return
		_start_stop()
	elif cost() > 0:
		tried[now_at()] = trial[now_at()]
		_put_on()
	look.follow_hand(true)


func _pay() -> void:
	if not Career.fit(fitted.merged(tried, true)):
		return
	fitted = Career.now.ship.duplicate()
	tried = {}
	took.emit(now_at(), trial[now_at()])
	if building:
		built.call()
		return
	_start_stop()
	look.retell()


# --- Used and better parts ---

## What the part that is looked at costs used, or 0. A new ship is built from new ones.
func _used_price() -> int:
	return Career.used_price(now_at(), trial[now_at()]) if _is_part() and not building else 0


## Whether what is looked at is on the ship and a used one, so that there is a new one to buy.
func _is_worn() -> bool:
	return _is_part() and not building and is_fitted() and ShipTune.is_used(trial, now_at())


## The grade of the one on offer that is better than plain, or 0. Not for a new ship either.
func _rare() -> int:
	return Career.rare_grade(now_at(), trial[now_at()]) if _is_part() and not building else 0


## What the next grade of the part that is looked at costs, or 0 if it isn't the player's.
func _grade_price() -> int:
	return Career.grade_price(now_at(), trial[now_at()]) if _is_part() and not building else 0


## The third button: buys it used or better, and puts it on, or pays the player's own one up.
func asked(what: String) -> void:
	var at := now_at()
	var on := is_fitted()
	if what != "third":
		super(what)
		return
	if _grade_price():
		if Career.buy_grade(at, trial[at]):
			took.emit(at, trial[at])
			look.retell()
		return
	if not (Career.buy_rare(at, trial[at]) if _rare() else _used_price() > 0 and Career.buy_used(at, trial[at])):
		return
	tried.erase(at)
	fitted[at] = trial[at]
	fitted.logos = ship.settled()
	Career.fit(fitted)
	if on:
		_start_stop()
	else:
		_put_on()
	took.emit(at, trial[at])
	look.retell()


func _renew() -> void:
	if Career.renew(now_at(), trial[now_at()]):
		_start_stop()
		took.emit(now_at(), trial[now_at()])
		look.retell()


## The line under the price, for a part that can be had used or better, or is.
func _tell_kind(note: Node) -> void:
	if not _is_part():
		return
	var less := "1 less %s" % ShipTune.STATS.get(Career.used_loses(now_at(), trial[now_at()]), "")
	if _rare():
		look.notes.text(note, "Rare find, %s: %s credits, %s" % [Career.GRADES[_rare()], Career.count(Career.rare_price(now_at(), trial[now_at()])), _words_at(_rare())], GarageNotes.SMALL, GarageNotes.GOOD)
	elif _grade_price():
		var next := ShipTune.grade_on(trial, now_at()) + 1
		look.notes.text(note, "%s: %s" % [Career.GRADES[next], _words_at(next)], GarageNotes.SMALL, GarageNotes.YOU)
	elif _used_price():
		look.notes.text(note, "Used: %s credits, %s" % [Career.count(_used_price()), less], GarageNotes.SMALL, GarageNotes.YOU)
	elif ShipTune.is_used(trial, now_at()):
		look.notes.text(note, "Used: %s" % less, GarageNotes.SMALL, GarageNotes.BAD)


## What the part that is looked at does at this grade, in words.
func _words_at(grade: int) -> String:
	return ShipTune.words(ShipTune.graded(now_at(), trial[now_at()], grade))


## The part's name says its grade.
func _title() -> String:
	var grade := ShipTune.grade_on(trial, now_at()) if _is_part() and Career.owns(now_at(), trial[now_at()]) else 0
	return super() + (", %s" % Career.GRADES[grade] if grade else "")


func _price_tag(at: String, id: Variant) -> Dictionary:
	var tag := super(at, id)
	var rare := 0 if building else Career.rare_grade(at, id)
	if rare:
		var needs := Career.rare_price(at, id)
		return {"less": "%s %s" % [Career.GRADES[rare], Career.count(needs)], "less_color": GarageNotes.GOOD if needs <= int(Career.now.money) else GarageNotes.BAD}
	var used := 0 if building or not look.notes.has_buttons() else Career.used_price(at, id)
	if used:
		return {"less": "Used %s" % Career.count(used), "less_color": GarageNotes.YOU if used <= int(Career.now.money) else GarageNotes.BAD}
	if Career.owns(at, id) and Career.grade_of(at, id):
		tag.less = Career.GRADES[Career.grade_of(at, id)]
	return tag


## The third button, beside the one for a new part.
func _tell_act_third(line: Node) -> void:
	var needs := _grade_price()
	var words := ""
	if needs:
		words = "Make it %s for %s" % [Career.GRADES[ShipTune.grade_on(trial, now_at()) + 1], Career.count(needs)]
	elif _rare():
		needs = Career.rare_price(now_at(), trial[now_at()])
		words = "Buy the %s one" % Career.GRADES[_rare()]
	elif _used_price():
		needs = _used_price()
		words = "Buy it used"
	else:
		return
	var made := look.notes.act(line, "advanced", words, "third", needs <= int(Career.now.money))
	if Prompts.style == "keys":
		var picture := TextureRect.new()
		picture.texture = Prompts.picture("k%d" % THIRD_KEY)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.custom_minimum_size = Vector2.ONE * GarageNotes.ICON
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if made is GarageButton:
			(made as GarageButton).add_icon(picture.texture, 28.0)
			return
		made.add_child(picture)
		made.move_child(picture, 0)


# --- What is said ---

func _tell_price(note: Node) -> void:
	var mine: bool = not _is_part() or Career.owns(now_at(), trial[now_at()])
	if not tried.has(now_at()) or not is_fitted():
		super(note)
	elif mine:
		look.notes.text(note, "Yours", GarageNotes.MID, GarageNotes.GOOD)
	else:
		look.notes.text(note, "%s credits%s" % [Career.count(cost()), "" if building else ", tried on"], GarageNotes.MID, GarageNotes.YOU)
	_tell_kind(note)


func _tell_acts(note: Node) -> void:
	var notes := look.notes
	# What several parts cost together takes the whole line.
	var line: Node = notes.row(note, 26) if (_used_price() or _rare()) and tried.size() < 2 else note
	if tried and is_fitted():
		var short: int = bill() - int(Career.now.money)
		notes.act(line, "select", _what_paying_does() if short <= 0 else "%s for %s, %s short" % ["Build it" if building else "Buy", Career.count(bill()), Career.count(short)], "select", short <= 0)
		_tell_act_third(line)
		if tried.has(now_at()) and not building:
			notes.act(note, "stats", "Take it off", "extra")
		return
	if _is_worn():
		var price := Career.price_of(now_at(), trial[now_at()])
		notes.act(note, "select", "Buy a new one for %s" % Career.count(price), "select", price <= int(Career.now.money))
		return
	super(line)
	_tell_act_third(line)

	if _is_part() and not is_fitted() and cost() > 0 and not building:
		notes.act(note, "stats", "Try it on", "extra")


func _what_paying_does() -> String:
	if building:
		return "Build it for %s" % Career.count(bill())
	return "Buy it" if tried.size() == 1 else "Buy %s for %s" % ["both" if tried.size() == 2 else "all %d" % tried.size(), Career.count(bill())]


func _what_select_does() -> String:
	return "Take this one" if building and _is_part() else super()
