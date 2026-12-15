extends Resource
## Music and its three charts share one tempo and loop definition.
const Timing = preload("res://rhythm/rhythm_timing.gd")
const CircleMapping = preload("res://rhythm/circle_mapping.gd")
const Circles = preload("res://rhythm/circle_visuals.gd")
const Session = preload("res://rhythm/rhythm_session.gd")
@export var stream: AudioStream
@export_range(30.0, 300.0, 0.01) var bpm := 110.0
@export var beat_offset_seconds := 0.0
@export var loop_beats := 128.0
@export var guitar: Resource
@export var piano: Resource
@export var timpani: Resource
@export var joint_guitar: Resource
@export var joint_piano: Resource
@export var joint_timpani: Resource

func seconds_per_beat() -> float:
	return 60.0 / bpm

func loop_seconds() -> float:
	return stream.get_length() if stream else loop_beats * seconds_per_beat()

## Select future onsets only, preserving absolute song phase across any number of loops.
## origin is the audible song time when the countdown ends, not the skill-selection time.
func window(mode: String, origin: float, beats: int, tier: String, mask: int = 3, offset_seconds: float = 0.0, read_approach: float = -1.0, joint: bool = false) -> Dictionary:
	var chart: Resource = get("joint_" + mode) if joint else get(mode)
	assert(chart != null and chart.instrument == mode, "Assign a full-song chart for each instrument.")
	var difficulty: int = {"simple": 0, "standard": 1, "advanced": 2}[tier]
	var period := loop_seconds()
	var beat_seconds := seconds_per_beat()
	# Either calibration sign must retain the full approach before its playable onset.
	var earliest := origin + maxf(Timing.approach(mode), read_approach) + absf(offset_seconds)
	var cycle := int(floor(earliest / period))
	var local_beat := ceilf((earliest - cycle * period - beat_offset_seconds) / beat_seconds - 0.000001)
	var first := cycle * period + beat_offset_seconds + local_beat * beat_seconds
	# Reset the grid at the actual file length instead of accumulating rounding error.
	if local_beat >= loop_beats:
		cycle += 1
		local_beat = 0.0
		first = cycle * period + beat_offset_seconds
	var end_beat := local_beat + beats
	var finish := (cycle + floorf(end_beat / loop_beats)) * period + beat_offset_seconds + fposmod(end_beat, loop_beats) * beat_seconds
	var notes: Array[Dictionary] = []
	for repetition in range(cycle, int(floor(finish / period)) + 1):
		for source in chart.notes:
			if int(source.get("difficulty", 0)) > difficulty or difficulty > int(source.get("max_difficulty", 2)):
				continue
			var absolute := repetition * period + beat_offset_seconds + float(source.beat) * beat_seconds
			if absolute < first - 0.000001 or absolute >= finish - 0.000001:
				continue
			# A single opening head lets players read the first target before any chord.
			if not notes.is_empty() and absf(absolute - first) < 0.000001:
				continue
			var duration := float(source.get("hold_beats", 0.0)) * beat_seconds if difficulty > 0 else 0.0
			# Never require a held key from before the window, or beyond its end.
			duration = minf(duration, maxf(0.0, finish - absolute - Session.GOOD_WINDOW))
			notes.append({"time": absolute - origin, "song_time": absolute, "beat": float(source.beat),
				"mask": mask if mode == "guitar" else int(source.get("mask", 1)),
				"direction": int(source.get("direction", 0)), "duration": duration,
				"position": source.get("position", Vector2.ZERO)})
	if mode == "timpani":
		notes = CircleMapping.relax(notes, Circles.COMBAT_AREA, maxf(Timing.approach(mode), read_approach))
	return {"notes": notes, "lead_seconds": first - origin, "end_seconds": finish - origin,
		"origin": origin, "first_song_time": first, "bpm": bpm}
