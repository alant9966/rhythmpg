# Rhythm mapping preferences

CircleStrike (the osu!-style timpani game) must stay easier than the keyboard
minigames in all future mapping. Preserve the shared limits in
`rhythm/circle_mapping.gd`: at least 0.5 seconds between targets, at most 220
logical pixels between consecutive targets, compact paths, and no dense streams.
Simple song maps use two targets per four beats; standard/advanced use at most
one per beat. Advanced can be longer without increasing pointer speed.
Keep the 44-pixel targets and 1.5-second approach unless the user requests a change.

Apply shared CircleMapping rules when adding another rhythm host. Do not change
the music tempo to make a chart easier. Hit samples use the shared -16 dB level
in `rhythm/hit_sounds.tres` / `hit_sound_set.gd`.
