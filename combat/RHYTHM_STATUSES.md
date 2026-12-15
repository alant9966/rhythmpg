# Music-themed rhythm effects

Music effects are stored per hero in `rhythm_effects`. They modify presentation,
not song tempo, judgment windows, damage, or DEX. They never move a note off
its authored musical beat. Longer approach can select a slightly later song slice. This keeps combat synced to the actual BGM, including across loops.
Existing haste/slow still control turn order separately.

| Effect | Type | Rhythm behavior |
| --- | --- | --- |
| Adagio | Positive | 20% more travel/approach time for reading notes. |
| Presto | Negative | 15% less travel/approach time: faster moving notes/rings. |
| Fogged Score | Negative | Distant note heads/tails/rings are dimmed to 35%; full visibility returns within 0.45 seconds of the hit. Controls and timing lines stay visible. |
| Tone Deaf | Negative | A 1,200 Hz low-pass filter muffles BGM and hit samples during this hero's performance. No pitch, clock, or system-volume change. |
| Clarity | Positive | Removes and prevents Presto, Fogged Score, and Tone Deaf. |

The status strip shows a counter and explanatory tooltip. The active minigame
also names its music effects. The first affected performance shows a short,
click-away lesson with paused gameplay and quietly continuing BGM, using a new saved tutorial key.

## Progression and counterplay

- Fight one is unchanged: no rhythm effects to learn while playing solo Rowan.
- From fight two, Iron Chorus grants each living ally one performance of Adagio.
- From fight three, Rallying Beat grants two performances of Adagio, and Mending
  Chord cleanses negative music effects and grants two performances of Clarity.
- HP potions cleanse negative music effects at all stages, without a rhythm game.
- In the final fight, a successful Guard / Recover grants one performance of
  Clarity. A failed rhythm action grants nothing. Partial success is enough.
- Aurel's Grave Edict applies Presto; Ember Tithe applies Tone Deaf.
- The Executioner's Iron Toll applies Tone Deaf; Reap the Weak applies Fogged
  Score; Chain Breaker applies Presto. These last one affected performance.
- Enemy music debuffs require surviving HP damage. Full shields or perfect Guard
  prevent them; active Clarity prevents them even after damage.

No extra menus or new skill costs are added. Existing action descriptions and
enemy intent descriptions explain the new interactions. Enemy application also
produces a named popup. Positive effects refresh to the stronger duration instead
of stacking. Adagio and Presto replace each other; Clarity blocks negatives.

## Duration and lifecycle

Counters count completed instrument performances, including forfeits and misses,
not rounds or seconds. Items do not spend a performance charge. Death/idle turns
do not tick counters. Joint Finale snapshots and consumes each participant's own
effects once for their own relay segment. Damage/cost effects still resolve once
for the combined attack. Gameplay pause and tutorial reading never age effects.

Effects snapshot at the start of a performance. They remain consistent until
that performance ends. A newly granted support effect applies to future
performances. Retry clears all effects; saves preserve validated integer counters.
Old saves default to empty effects. Unknown, out-of-range, or contradictory
status data is rejected rather than creating impossible HUD states.

Tone Deaf uses a unique per-battle audio bus, so it does not change Master or
other scenes. Hit voices join that bus only during the affected battle overlay.
The filter is cleared on completion, forfeit, cancellation, and restart; leaving
the scene removes the bus. Hardware volume/mute and pitch remain untouched.

## Fairness and limitations

Visual tempo changes change travel speed, **not BPM or scoring deadlines**.
Longer Adagio windows reserve enough approach time before the first note.
Circle layout also reserves slots for the extended visibility window, maintaining
non-overlapping simultaneous targets and the existing 220-pixel jump limit.
The normal circle approach remains 1.5 seconds; temporary effects scale it to
1.8 (Adagio) or 1.275 (Presto). Target size and minimum note interval stay fixed.

Fog never makes a playable target completely invisible. Tone Deaf still leaves
music audible; latency calibration works as before. Practice remains neutral,
so players can learn the baseline controls. The short negative durations and
readily available cleanses keep the late-game effects bounded. Fixed-accuracy
balance simulations exercise costs/HP decisions but cannot model a person's
response to fog, movement, or muffled audio; human playtesting is still useful.

`tests/test_rhythm_statuses.gd` verifies effects and counters, shield/clarity
protection, cleansing, old/new saves, actual transport/filter routing and cleanup,
first-note approach, unchanged absolute note times across instruments/songs,
readable extended circle layout, controller consumption, forfeit, and retry.

Verification: all 30 test suites passed on Godot 4.7.2, including 1,129 dedicated
rhythm-effect checks and the existing live joint-attack and song-loop tests.
