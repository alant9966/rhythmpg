# itch.io / web audio

Project Settings now overrides audio/general/default_playback_type.web to 0
(Stream). In the editor, enable Advanced Settings and select Audio > General >
Default Playback Type.web > Stream. This setting uses different numeric values
from the AudioServer per-player enum; prefer the named option in the editor.

The browser previously defaulted to Sample playback. Entering combat creates a
RhythmStatus audio bus for music muffling. Godot issue #119026 describes an append
bug in the web Sample bus graph that can disconnect Master and silence music AND
SFX even though AudioStreamPlayer.playing remains true. This strongly matches the
reported transition-specific symptom but has not been confirmed against the
hosted game's browser console. The playback watchdog cannot detect that case.
Sample playback also does not support the low-pass AudioEffect used by Tone Deaf.
Stream routes playback through Godot's mixer and supports these effects.

Re-export the Web preset after changing the setting. Upload a fresh ZIP containing
all generated Web files with index.html at the ZIP root; retain their generated
names. Replace the previous itch HTML build and test a hard refresh/private window.
Click inside the game to allow browser audio, then test first-fight entry, note
hits, pause/resume, map return, and later Tone Deaf / Clarity effects.

Thread support remains off for the existing broadly compatible itch export.
Stream can introduce higher latency or crackling depending on browser/hardware.
Use Rhythm Lab's timing offset after listening/testing. If latency is unacceptable,
threaded exports are a separate deployment option requiring cross-origin isolation
and host configuration; do not enable threads without configuring the host too.

Verification: music/encounter, rhythm-status, and tutorial-music suites passed on
native Godot 4.7.2. A Web release export produced HTML, PCK, WASM, JavaScript, and
worklets; the local editor reported a settings-save warning on exit. Hosted audio
has not been verified and must be checked after re-upload.

Sources:
https://github.com/godotengine/godot/issues/119026
https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html
https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-audio-general-default-playback-type-web
