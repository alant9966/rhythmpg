# Finale, audio, and final-area polish

Hover/focus on Joint Finale now replaces the party-card area with the skill
description. Portraits, selection borders, status badges, and drawn card values
are hidden together and restored when focus leaves the description.

Joint Finale's friendly beams/fire overlays are replaced by three colored voices
of musical notes, converging into staff lines, harmonic rings, and scattered
notes. The convergence runs during the cancellable windup; damage and the impact
sound land after the note travel. Enemy crimson effects retain their own look.
The new effect is scene-owned, pauses with gameplay, and clears on restart.

The final-fight audio cutout could not be independently reproduced. Review found
native looping already configured for Bloodlust and muffle/restore paths covered
by existing tests. Tone Deaf intentionally muffles music; normal pause intentionally
suspends it. No confirmed platform-specific cause was identified.

Defensive changes explicitly route the battle's temporary filter bus to Master,
clear stale playback pause state when configuring a new song, and recover playback
that unexpectedly stops for 0.3 seconds during unpaused combat. Recovery seeks to
the retained song phase and preserves the unwrapped beatmap clock; it never runs
over intentional pause. A diagnostic warning is emitted if recovery occurs. This
does not recover a device/OS mute or a decoder that claims it is still playing.

Map three's final exit spans its entire 560-pixel upper boundary. Aurel's trigger
and sprite move together to (272, 160), along the upward path. The existing Aurel
victory requirement still gates travel to map four.

Seven targeted Godot 4.7.2 suites passed: new finale/UI/audio checks, map travel,
final encounter, battle menu, rhythm statuses, tutorial music, and music/encounter
integration. Description and animation renders were inspected. Audio recovery was
verified by forcing a stopped stream and testing pause separately.
