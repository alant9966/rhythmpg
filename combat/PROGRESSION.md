# Encounter progression and tutorials

Progression follows the encounter's area, rather than experience points. The
complete action catalog stays intact; menus, planning, execution, targeting,
actor visibility, statuses, and turn order all use the same availability rules.

| Fight / stage | Party | Rowan | Lyra | Maro |
| --- | --- | --- | --- | --- |
| 1: Warden | Rowan | Downstroke | Absent | Absent |
| 2: Vesper | Rowan, Lyra | Downstroke, Iron Chorus | Spark | Absent |
| 3: Aurel | All three | Downstroke, Iron Chorus, Rending Riff | Spark, Mending Chord | Drumstrike, Rallying Beat |
| 4: Executioner (temporary map-3 finale) | All three | Full kit | Full kit, including Flame Sonata | Full kit, including Thunder Roll |

HP/MP potions remain available at every stage. Guard / Recover unlocks at stage
4, keeping each character's early Skills page limited to the requested number
of skills. Maro joins with two skills. Each earlier arrival gains one character
skill per fight. Support moves use standard charts until stage 4; basic attacks
use simple charts. Rending Riff uses its advanced chart when unlocked in fight 3.
All chart tiers exist for all three Insidia instruments, including later skills.
CircleStrike retains the easier pointer movement and density limits.

`progression.gd` owns these rules. The three encounter profiles select stages
1, 2, and 3; future encounters should select `Progression.COMPLETE` (4).
Historical full-kit regression fixtures explicitly select stage 4.

## Click-away lessons

The existing small, dimmed popup pauses gameplay and animations while BGM continues 10 dB quieter. Click,
Enter, or Space continues; Esc opens the pause menu. A fresh song segment and
countdown are selected only after dismissal, so reading never consumes notes.
Live key bindings appear in the instrument lessons.

- Fight 1 teaches solo Rowan, choosing Downstroke, timing, health, and potions.
- Fight 2 introduces Lyra, choosing moves for two heroes, Rowan's shield, MP,
  and using HP potions to remove Vesper's marks. Lyra cannot heal in this fight.
- Fight 3 introduces Maro's attack/rally, Rowan's stronger attack, Lyra's heal,
  and using shields before Aurel's announced Royal Pyre.
- The first actual guitar, piano, and circle performances teach their controls.
  Thus piano first appears in fight 2 and CircleStrike first appears in fight 3.
- Piano chords/holds are taught on the first non-simple piano performance,
  normally Mending Chord in fight 3.

Lessons are remembered across retries and recorded in combat saves.

## Balance

| Encounter | HP | DEX | Main pressure |
| --- | --- | --- | --- |
| Warden | 260 | 11 | Predictable single-target attack, 24 raw power; no Fury |
| Vesper | 650 | 11 | Marks, lifesteal, and announced mark detonation; no Fury |
| Aurel | 1350 | 11 | MP tax, party slow, charged blast/opening, 15% Fury at 30% HP |

The Warden is balanced for one free attack and two shared HP potions. Vesper
uses Glance 24 / hex 12, Fang 28 / 50% lifesteal, Reckoning 26 plus hex,
Nightbloom 40 healing, and Volley 22. Rowan's protection and HP potions supply
counterplay while Lyra only has Spark. Aurel adds more pressure with three
heroes, healing, protection, and MP recovery available. See THIRD_ENCOUNTER.md.

The restricted-kit simulation uses the real action queue, speeds, limited
supplies, and accuracy scaling. It chooses protection/healing/potions when
needed, rally for MP/slow, and Rending Riff when energy permits.

| Accuracy | Warden rounds | Vesper rounds | Aurel rounds |
| --- | --- | --- | --- |
| 40% | 9 | 14 | Defeat with this strategy |
| 50% | Not sampled | Not sampled | 24 |
| 65% | 6 | 8 | 12 |
| 100% | 3 | 3 | 4 |

This is an initial tuning check, not a guarantee for every strategy. Aurel
expects better timing and resource decisions; low accuracy can make him a long
fight. Perfect timing sharply reduces all fights through existing perfect
bonuses. Human playtesting remains useful for musical feel and fight length.

## Saves

New captures include `progression_revision = 2`. Previous saves without that
revision (including the old two-/three-hero staged saves) remain readable.
Loading rebuilds the current party, removes absent actors and locked queued
moves, preserves valid hero state, and applies current enemy balance while
preserving its HP percentage. A fully spent legacy round advances safely.
Current saves must match the encounter's stage/party; they cannot unlock skills.

Third-boss saves preserve charge, opening, statuses, tutorial flags, and map-3
origin. Return contexts must match the enemy and map marker. Save/load still
resumes the planning checkpoint with restarted music, not an unfinished chart.

## Verification

Run `tests/test_progression.gd`, `tests/test_third_encounter.gd`, and
`tests/test_map_transitions.gd` with Godot's `--headless --path . --script`.
They cover all three parties, first-use pause/resume and input consumption,
legacy migration, balance, map reachability with the player's real collider,
retry, return after victory, and cleared bosses remaining absent.

The fourth encounter is now implemented behind Aurel on map three. See
[FINAL_ENCOUNTER.md](FINAL_ENCOUNTER.md) for the full-kit fight and Joint Finale.

## Continuing tutorial music

Tutorials use GameShell's music-continuing pause: BGM plays 10 dB below its
current level while combat, animations, effects, and rhythm input stay frozen.
The exact earlier volume and processing mode return after dismissal. Normal
pause-menu behavior remains a full gameplay/audio pause, including when Esc
switches out of a tutorial into the menu.

Opening cards appear before combat planning. Instrument, piano-hold, and music
status lessons finish before the host schedules playable notes. Only then does
it capture the current audible BGM time, select a fresh future song slice, and
start the two-second preparation countdown with full approach time. Reading
cannot consume a performance, score misses, or leave stale notes behind.
BattleAudio samples its transport even during tutorials so native music loop
wraps remain counted, however many pages the player reads. The music pitch and
BPM stay unchanged. Ordinary pause still freezes the clock via stream_paused.

`tests/test_tutorial_music.gd` covers ducking/restoration, continued audible time
through a native loop, no notes behind tutorials, reveal-time segment selection,
full reading time, and the unchanged ordinary pause behavior.
