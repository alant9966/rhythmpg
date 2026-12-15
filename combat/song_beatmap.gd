extends Resource
## One immutable full-song chart. Beat positions are relative to the song's beat offset.
@export_enum("guitar", "piano", "timpani") var instrument := "guitar"
## Entries: beat, mask, direction, hold_beats, position, difficulty (0/1/2).
## Optional max_difficulty caps a head's tier; advanced can replace it with a rest/phrase.
@export var notes: Array[Dictionary] = []
