extends Resource
## Shared, unpitched hit sounds. The silent stream supplies timing, never a metronome.
@export var timing_stream: AudioStream
@export var samples: Array[AudioStream] = []
## Shared combat/practice level, reduced 9 dB from the former -7 dB.
@export var volume_db := -16.0
