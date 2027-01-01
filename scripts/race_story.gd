class_name RaceStory
## What the results say about the player's own race: how long each lap took, and where the winner
## got away. Only what happened, never what somebody should have done.

## Seconds a lap has to differ by to be worth a word.
const WORTH := 0.1


## `laps` is how long each lap of the player took.
static func of(racers: Racers, laps: Array[float]) -> String:
	if laps.is_empty():
		return ""
	var text := "Your laps   " + "    ".join(laps.map(func(time: float) -> String: return Hud.format_time(time)))
	var more := _against(racers, laps.size())
	return text if more == "" else text + "\n" + more


## The player's race next to the winner's.
static func _against(racers: Racers, laps: int) -> String:
	var mine := racers.own()
	var first := racers.order[0]
	if first == mine or not racers.times.has(mine) or not racers.times.has(first):
		return ""
	var gaps: Array[float] = []
	for lap in range(1, laps + 1):
		var gap := racers.behind_at(mine, first, lap)
		if is_nan(gap) or is_inf(gap):
			return ""
		gaps.append(gap - (gaps.reduce(func(sum: float, one: float) -> float: return sum + one, 0.0)))
	var most := gaps.find(gaps.max())
	var best := gaps.find(gaps.min())
	var who := racers.name_of(first)
	var away := "got away on lap %d, by %.1f seconds." % [most + 1, gaps[most]]
	if gaps[best] < -WORTH:
		return "You were quicker than %s on lap %d. They %s" % [who, best + 1, away]
	return "%s %s" % [who, away] if gaps[most] > WORTH else ""
