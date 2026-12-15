extends Resource
## Shared, unpitched hit sounds. The silent stream supplies timing, never a metronome.
@export var timing_stream: AudioStream
@export var samples: Array[AudioStream] = []
## Shared combat/practice level, now -21 dB after playtest balancing.
@export var volume_db := -21.0
