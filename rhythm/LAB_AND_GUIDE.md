# Rhythm Lab and guide

Rhythm Lab is a free practice room for all three characters, regardless of battle
unlocks. Its header, character tabs, gold accents, forest backdrop, and restrained
panels follow the combat interface. The center is reserved for notes; side rails
show the current keys/chord, accuracy, combo, progress, and judgments. Results use
a compact summary with replay instructions. The mapped replay key (R by default)
starts a fresh attempt with a count-in. Pause, reset, mute, saved calibration,
custom charts/backing tracks, and combat-checkpoint return retain their behavior.

The Rhythm guide button opens the current instrument's lesson, freezing the
attempt and audio safely through the shared pause system. It also remains
available under How to play in the pause menu. Five short pages replace the old
scrolling manual: battle basics, guitar, piano, drums, and late-game tips. The
guide remembers the selected page and uses current keybindings throughout.

Drawings are native Godot controls rather than static screenshots, so keycaps
always match remapped controls. They show the battle sequence, a piano hit line,
held guitar frets and strum directions, and waiting versus hitting circle rings.
The final page explains music effects and the final boss's Joint Finale. Battle
progression now correctly introduces Rowan, then Lyra, then Maro.

Practice retains its existing charts and scoring. Guitar practice changes shapes
between bars; battle guitar retains one displayed shape per phrase. The guide
explicitly explains this difference. The lab's ambient backing is independent
from its training phrases; combat continues using the current song's beatmaps.

The lab/guide integration suite exercises instrument-specific help, tab changes,
pause preservation, remapped drawings, window scaling, replay, mute, and save
compatibility. Rendered views of every guide page, instrument, and results panel
are inspected alongside the existing rhythm and shell regressions.

Validation on Godot 4.7.2: all 34 test suites passed. The lab/guide suite contains
67 checks and was rerun after the final instruction-spacing adjustment.
