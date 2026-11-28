class_name Judge
extends RefCounted
## Turns a click's timing error into a grade.

enum Grade { NONE, PERFECT, GOOD, MISS }


## offset = click_time - hit_time (seconds, negative = early).
## |offset| <= perfect_window -> PERFECT; <= good_window -> GOOD; <= miss_window -> MISS; else NONE (click ignored).
static func grade(offset: float, tuning: BeatTuning) -> Grade:
	var a: float = absf(offset)
	if a <= tuning.perfect_window:
		return Grade.PERFECT
	if a <= tuning.good_window:
		return Grade.GOOD
	if a <= tuning.miss_window:
		return Grade.MISS
	return Grade.NONE


static func grade_text(g: Grade) -> String:
	match g:
		Grade.PERFECT:
			return "Perfect"
		Grade.GOOD:
			return "Good"
		Grade.MISS:
			return "Miss"
	return ""


static func grade_color(g: Grade) -> Color:
	match g:
		Grade.PERFECT:
			return Color(1.0, 0.9, 0.3)
		Grade.GOOD:
			return Color(0.5, 0.9, 1.0)
		Grade.MISS:
			return Color(1.0, 0.4, 0.4)
	return Color.WHITE
