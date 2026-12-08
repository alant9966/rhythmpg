extends RefCounted
## Give the first note its full approach before any beat can be played.
## The audio generator uses this same 1.8-second pickup at the source tempo (120 BPM).
const SOURCE_PICKUP := 1.8
const PIANO_TRAVEL := 1.15
const GUITAR_TRAVEL := 1.45
const CIRCLE_APPROACH := 1.5

static func approach(instrument: String) -> float:
	return {"piano": PIANO_TRAVEL, "guitar": GUITAR_TRAVEL, "timpani": CIRCLE_APPROACH}[instrument]
