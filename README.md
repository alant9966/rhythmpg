# RhythmPG — woodland combat prototype

Press **F5** to explore the overworld and enter the Warden encounter, or press
**F6** with `scenes/combat.tscn` open to test combat directly. Rowan uses
the supplied warrior sprite and guitar; Lyra uses the mage sprite and piano;
Maro uses the fighter sprite and timpani. All three have a small instrument
sprite from `assets/instruments/` floating gently beside them. The old drawn
timpani props have been removed.
The Hollow Warden uses `Monster_4 SV Battler.png`, against `forest_clearing.png`.
This is a fully 2D scene with a receding painted ground, staggered positions and
sprite scales, contact shadows, light shafts, and motes. Ambient color tint and
added foliage overlays have been removed.
The supplied battle sheets provide attack, casting, damage, guard, victory,
and defeat poses; packed effect atlases provide impacts, fire, shielding, and healing.

## Current progression

Fight one is a gentle tutorial with **Rowan and Lyra**, each using only their
basic move. Short click-away cards explain choosing moves, health, and the first
guitar/piano performances while the battle and music pause.

Fight two adds **Maro**. Each hero can use their basic move and one support move:
Iron Chorus, Mending Chord, or Rallying Beat. A first-use circle lesson explains
Maro's controls. Strong attacks and Guard / Recover remain locked for the later
areas. Shared potions stay available. Current bosses have been reduced to
**360 HP** (Warden, basic attacks only) and **800 HP** (Vesper, lighter hex moves).

See [progression and tutorials](combat/PROGRESSION.md) for the exact unlocks,
balance, save migration, and how to enable full kits in the last two areas.
The full-skill reference sections below also describe abilities reserved for
those later stages; the actual Skills menu shows only current unlocks.

## Playing the encounter

- **Esc** opens a global pause menu in combat and practice. Resume, save/load,
  edit keybindings, read the rhythm guide, or exit from this menu. **P** is a
  second pause shortcut by default. The scene, enemy timers, animations, and
  audio all freeze. Resume includes a 0.85-second countdown to ready your hands.
- The main menu offers **Skills, Stats, Items, Equipment, Back**. Use arrows
  and Enter, hover/click, or **1–5** for the visible rows. Skills opens the
  character's instrument actions; Items offers shared HP/MP potions. Ally-targeted
  actions then ask for ally **1/2/3**.
- **Backspace / Back** exits a submenu or targeting. From the main menu it
  releases the previous ally's planned choice so you can select again.
- **Stats** shows HP/MP, DEF, STR, INT, LUK, and DEX. DEF reduces enemy damage;
  DEX sets turn order. STR, INT, and LUK are display-only placeholders for later
  melee, magic, and EXP/loot progression. Equipment descriptions and bonuses
  are previews only; inspecting them never changes stats or spends a turn.
- **Plan the whole party first:** choose each living ally's command and target.
  No rhythm runs during planning. Allies and the Warden then share a DEX-based
  action sequence. Each ally plays their rhythm **immediately before their action**;
  its score applies at once. Items execute without a performance. Small circular portraits in the top right show the active action and the
  remaining order, animating when haste or slow changes their positions.
  Completed actions leave the strip; a new round restores the living combatants.
- **Warrior:** hold the displayed **S/D/F** shape for the whole action and strum
  with **Down/Up arrows**. Combat selects strums from the current part of the
  song's full guitar beatmap; follow the displayed arrow sequence.
- **Mage:** use **D/F/J/K** for the falling notes, chords, and brief holds.
- **Percussionist:** aim with the mouse and **left-click or press D/F** to hit
  the numbered circles in order. Hit when
  the shrinking ring reaches the circle edge. The next target is gold.
- Combat performances stay **inside the battlefield**. A gentle camera move places
  the active ally beside the rhythm playfield, keeps them bright, and dims the
  rest of the scene. The combat HUD and former minigame card are hidden during
  play. Only the gameplay, keybindings, and brief hit judgments remain; skill titles
  and descriptions are hidden. Piano lanes,
  guitar frets/strums, and timpani circles use the open space on the left.
  A brief **3, 2, 1, Start!** countdown begins after the HUD fades out, then leads
  into a skill-specific difficulty tier at the **BGM's 110 BPM**. Simple actions
  select four beats with sparse notes, standard skills select four beats with
  extra notes/chords/holds, and advanced skills select eight denser beats.
  Each instrument has one full-song beatmap; the current music position chooses
  the slice, including slices across the native audio loop. A full note approach
  follows the countdown. Performances take about **5.3-8.4 seconds** after reveal.
  Rhythm Lab shares the countdown and hit feedback while retaining its longer
  teaching charts. See [song beatmaps](combat/beatmaps/README.md) for authoring,
  timing details, validation, and known limitations.
- Focus loss also opens global pause. **Backspace** deliberately resolves a
  combat performance at 0% accuracy; the action spends its turn and MP but has
  **no effect**. Esc always pauses without forfeiting. Backspace also returns from ally
  targeting and resets a practice phrase.
- **F8** opens Rhythm Lab from combat. Its persistent **Return to battle** button
  or the same shortcut restores the last command-selection point with HP, MP,
  enemy status, items, and round preserved. Opening the lab directly returns to
  a fresh encounter. **R** replays after victory/defeat.
- Rhythm Lab now has character tabs, clearer score panels, and a direct illustrated
  guide. **R** restarts a practice phrase. See [Rhythm Lab and guide](rhythm/LAB_AND_GUIDE.md).
- Controls & keybindings lets you remap the instruments, strum directions,
  commands/targets, and utility shortcuts. Click a binding and press a new key;
  Esc cancels capture. Duplicate keys within one instrument or conflicting global
  shortcuts are rejected. Piano and guitar may share keys. Restore Defaults is
  available. All key prompts and instructions use the live bindings.
- Keybindings and Rhythm Lab's timing offset persist across launches in
  `user://controls.cfg`.

### Save slots

Open **Esc → Save / Load** to create, overwrite, or load one of **three slots**.
Slots show a timestamp and encounter round/instrument. Saves are versioned JSON
under `user://saves`, written via a temporary file with a backup during replacement.
Invalid saves are rejected before the current scene changes.

Combat saves capture the **latest planning point**, including HP/MP, shields,
guard, DEX effects, enemy HP/statuses, round, shared HP/MP potions, selected commands, targets,
and performance history. Saving during a rhythm or action sequence restores
the last planning point before execution. Earlier selections stay selected;
the final command is selected again before replaying the sequence. This prevents duplicate damage or item
costs from partially completed batches. Finished battles can
also be saved. Practice saves restore the selected instrument, ready to start
a new phrase; they do not resume a partially completed practice chart.
Earlier two-member combat saves add Maro when loaded.

### Example combat rules

| Character | HP / MP | ATK / MAG / DEF / DEX | Actions |
| --- | --- | --- | --- |
| Rowan, warrior / guitar | 180 / 24 | 24 / 8 / 14 / 15 | Downstroke; Rending Riff (6 MP); Iron Chorus (4 MP) |
| Lyra, mage / piano | 124 / 32 | 10 / 30 / 8 / 12 | Spark; Flame Sonata (8 MP); Mending Chord (7 MP) |
| Maro, percussionist / timpani | 148 / 28 | 28 / 14 / 12 / 10 | Drumstrike; Thunder Roll (8 MP); Rallying Beat (6 MP) |
| Hollow Warden | 1,200 HP | ATK 55 / DEF 12 / RES 10 / DEX 13 | Cleave, mana drain, slowing waves, barriers, a charged party attack, and shield breaking |

Planning proceeds in party order, skipping fallen allies. Action resolution uses
all combatants' effective speed (normally Rowan 15 → Warden 13 → Lyra 12 → Maro 10).
Ties use stable party order, with the Warden after tied allies. Before every action,
the remaining actors are sorted again; haste and slow can reorder unacted
combatants, and each combatant acts at most once. Fallen actors skip their action
and its rhythm, and victory/defeat cancels the rest of the sequence.
Heroes recover 2 MP each at the start of the next planning round, once per round.
**Guard / Recover also launches the character's
instrument minigame**; its protection and MP recovery depend on accuracy.
Two shared HP potions restore 65 HP or revive a fallen ally with 55 HP.
Two shared MP potions restore 12 MP to a living ally. Queued potions reserve
shared stock so allies cannot promise the same item.
Items and MP are spent once, when the action executes. A revived ally rejoins
planning next round. Victory cancels remaining actions without charging them.
Perfect expose, shielding, healing, and guard take effect in execution order,
so a faster character can set up a slower ally's attack. Existing saves from
the old turn system remain loadable; already-completed actors are not replayed.

**0% accuracy misses:** no damage, healing, shield, guard, MP recovery, or new
status effects. The skill still spends its turn and MP. Tonics remain usable
without a rhythm performance. **Partial accuracy scales the action linearly**.
Normal full damage is `2 × max(1, power + offensive stat - enemy defense)`;
actual damage is that value times normalized accuracy (0–1), rounded to an
integer, with at least 1 damage for a positive score. Existing expose multiplies
damage afterward. Exactly **100%** adds a skill-specific bonus; 99% does not.

| Skill | Normal potency at full accuracy | Extra effect at exactly 100% |
| --- | --- | --- |
| Downstroke | 72 damage | Critical ×1.5: 108 damage |
| Spark | 84 magic damage | Critical ×1.5: 126 damage |
| Rending Riff | 112 damage and up to -4 enemy DEX | Expose: +25% incoming damage for 2 enemy turns |
| Flame Sonata | 130 magic damage | Burn: 18 HP at the start of each of 2 enemy turns |
| Iron Chorus | 34 shield HP for each living ally | ×1.5 shield potency: 51 HP |
| Mending Chord | 80 HP to one living ally | Also restore 6 MP to that ally |
| Drumstrike | 80 damage | Critical ×1.5: 120 damage |
| Thunder Roll | 116 damage | Stagger: skip the Warden’s next response |
| Rallying Beat | 4 MP and up to +4 DEX to each living ally | Also heal each living ally by 20 HP |
| Guard / Recover | 75% next-hit reduction and up to 4 MP, scaled by accuracy | Fully block the next hit and recover up to 8 MP |

For example, a 50% Downstroke deals 36 damage; a 50% guard reduces the next hit
by 37.5%. Guard is consumed by the next incoming hit, including a party-wide
attack. Shields absorb the remaining damage. HP/MP recovery is capped at the
character's maximum. A burn kill prevents that enemy turn's attack. Partial
Rending Riff and Flame Sonata do not apply expose/burn; those are perfect bonuses.

Haste and slow magnitude from player skills scales with accuracy (minimum 1 on
positive accuracy); 0% creates no effect. They last through the application
round and the next two full rounds, and expire at round boundaries. Reapplying
refreshes duration and keeps the stronger magnitude. Haste and slow coexist;
effective speed is base speed + haste - slow, with a minimum of 1. Dissonant
Wave also inflicts -3 DEX on each surviving ally for the same duration. A perfect
Thunder Roll staggers the Warden's next action, even if it has already acted
this round.

### Editor-authored combat presentation

`scenes/combat.tscn` owns the saved Battlefield, scenery, four actor instances,
Effects container, rhythm overlay, and battle audio players. The controller
references these nodes instead of constructing a duplicate stage. Only temporary
effects are removed on restart. The 1200 × 800 design canvas fits the viewport
without changing authored actor or scenery coordinates.

`scenes/components/battle_actor.tscn` contains the sprite, shadow, floating instrument,
effect anchor, and AnimationPlayer. Hero idle cells 9–11 are pixel-identical, so
heroes use a static frame 9 pose. The Warden loops its distinct first-row frames
0 → 1 → 2 → 1. No idle animation changes sprite scale or offset. Chant, guard,
hurt, attack, drum, cast, victory, and defeat remain saved frame animations. Hero sheets use 48 × 48 cells; the Warden uses 64 × 64 cells.
Edit the instance texture, placement, scale, and child overrides in the editor.
The HUD draws through the editor-owned HUD Control and `battle_hud_view.gd`.
It uses serif headings, a vertical command list, portrait party columns, and a
charcoal/ivory palette with restrained brass, sage HP, and slate MP accents.
Command rows align shortcuts, names, and costs separately and support keyboard
focus. Target buttons line up with the three party columns. The HUD can fade independently
from the battlefield. It stays opaque through zoom-in, fades away only once the
backdrop fills the lower area, and returns before the backdrop shrinks on zoom-out.
Rhythm controls and notes reveal only after the HUD reaches zero opacity. Hidden
rhythm input is not judged, and chart playback waits if the transition outlasts
the normal preparation. The camera timing and framing remain unchanged.
A ScreenBackdrop TextureRect covers the entire viewport behind the moving stage,
including wide-screen margins. Command rows, nested menu panels, status icons,
and utility/target controls now live in reusable editor-authored scenes. Beatmap
notes retain their script-driven drawing. See [combat/README.md](combat/README.md)
for node ownership and editor setup.

Typography pairs `ui/display_font.tres` (Palatino/Georgia/Noto Serif) headings
with the shared scalable body font and theme in `ui/clear_font.tres` and
`ui/clear_theme.tres`, with smooth UI filtering. The battlefield and actor sprites
retain nearest filtering for their pixel artwork. The SystemFont selects Segoe UI
on Windows, with Noto Sans/DejaVu Sans and platform fallbacks elsewhere.

Select the combat root's **Rhythm Focus** properties in the Inspector to adjust
camera zoom, actor enlargement, actor framing, and transition durations. Select RhythmOverlay to adjust
**Dim Opacity**. Focus uses a 5% camera zoom and 4% actor enlargement, easing in over 1.1 seconds
and out over 1 second after a 0.25-second HUD fade-in. Each action waits for the return to the full combat view.
The dimmer fades with the camera and covers the entire viewport, including fitted
canvas margins. Focus restores original positions, scales, and layers before
an action resolves, and on restart/load; the real actor remains above
the dimmer. `tests/test_presentation.gd` checks idle animation, text settings,
focus, pause, reveal timing, and restoring the scene after a performance or
interrupted zoom. `tests/test_menu_layout.gd` drives the real mouse input through
commands and ally targeting, checks for HUD/playfield overlap, and finishes a round.
The visual reference is the traditional command-menu treatment in
[Octopath Traveler II](https://www.jp.square-enix.com/octopathtraveler2/system/);
no external game artwork is copied into the interface.
`tests/preview_menu.gd` renders commands, targeting, victory, pause, and practice
for visual review. Pause and practice now fit the same 1200 × 800 design canvas
so their typography and placement remain consistent at different window sizes.

### Beatmap variety

The Warden uses three full-song resources in `combat/beatmaps/`, selected by
instrument. Each skill reads the next playable slice at the BGM's current song
position, after the camera reveal and countdown. Timing follows the audible music
at 110 BPM, including native loop crossings and global pause/resume.

| Difficulty | Song tempo / length | Pattern | Current actions |
| --- | --- | --- | --- |
| Simple | 110 BPM / 4 beats | Sparse taps or strums | Basic attacks and Guard / Recover |
| Standard | 110 BPM / 4 beats | Extra notes, chords, and holds | Iron Chorus and Mending Chord |
| Advanced | 110 BPM / 8 beats | Denser, longer phrases | Rending Riff, Flame Sonata, Thunder Roll, Rallying Beat |

Each chart carries minimum difficulty tags, so all tiers follow the same song
map. Guitar retains the skill's fret shape; piano has independent lanes/chords
and holds; timpani uses numbered targets with overlap prevention. Skill previews
show tier, beat count, and BGM tempo. Judgment windows, calibration, scoring,
and perfect bonuses are unchanged. Hit percussion retains its natural pitch.

Open `combat/rhythm_profiles/rules.tres` to tune skill-to-tier selection and the
profile resources to set phrase length. Their old tempo properties apply only
to independent overlays. The Warden uses `warden_song.tres` for BPM, beat offset,
and chart references. `combat/combat_beatmaps.gd` retains the old short charts
for independent overlays and compatibility tests; Rhythm Lab retains its teaching
charts. See [song beatmaps](combat/beatmaps/README.md) for authoring and known limits.

Run `godot --headless --path . --script tests/test_song_beatmaps.gd` for full-song
selection, loops, scoring, and live audio verification. `test_skill_rhythm.gd`
retains coverage of skill selection and the independent short-chart API.
`python tools/generate_song_beatmaps.py` reproduces the three song arrangements;
`generate_practice_audio.py --combat-only` rebuilds older unused placeholder audio.

The always-running `global/game_shell.gd` autoload owns pause, controls, settings,
and save/load. The battle is split into `combat/battle_state.gd` (rules), `combat/combat_scene.gd`
(turn flow and HUD), `combat/combat_rhythm.gd` (compact performance using the same
`RhythmSession` as practice), `combat/combat_rhythm_view.gd` (large overlay), and
actor/stage presentation scripts. The overlay and Rhythm Lab share presentation
styles in `rhythm/rhythm_theme.gd`. Placeholder
music, note samples, and impact audio are generated originally by the included tool.

Run `godot --headless --path . --script tests/test_combat.gd` for combat rules,
all skill paths, full victory through instrument input, real-time audio completion,
revival, replay, defeat, and packed-atlas checks. Render battle previews with
`godot --path . --rendering-method gl_compatibility --script tests/preview_combat.gd`.

`godot --headless --path . --script tests/test_combat_accuracy.gd` covers zero
effects, 1–99% damage scaling, strict perfect bonuses, guard consumption, all
twelve perfectly playable keyboard maps, and shuffle-bag coverage/repeat prevention.
`tests/preview_combat_rework.gd` renders variation, miss, perfect, and guard states.

`tests/test_action_queue.gd` checks deferred effects, speed changes and ties,
execution-time rhythms, mixed enemy order, speed effects, shared-item reservation, round recovery, fallen/revived
actors, early victory, pause, save/load, legacy-save migration, and Lab return.
Run with `godot --headless --path . --script tests/test_action_queue.gd`.
`godot --path . --rendering-method gl_compatibility --script tests/preview_combat_flow.gd`
renders command selection, the guitar performance, an interleaved enemy turn,
and the following piano/timpani performances. The older combat and action-queue
preview entry points forward to this preview.

Run `godot --headless --path . --script tests/test_shell.gd` for global pause,
resume countdown, preparation, rebinding persistence/conflicts, slot creation,
overwrite, load, validation, and paused enemy/rhythm timing. It uses slots 1/2;
run it with an isolated user-data directory when preserving personal saves.
`tests/preview_pause.gd` renders the menu pages and empty rhythm opening.

`tests/test_rhythm_ui.gd` checks overlay coverage, pause above the performance,
return navigation during practice, preserved battle progress, and standalone
lab navigation. Run it with `godot --headless --path . --script tests/test_rhythm_ui.gd`.

Run `godot --headless --path . --script tests/test_timpani.gd` to check
all six circle maps, mouse input, shuffled patterns, a full three-hero round,
and compatibility with two-hero saves. `tests/preview_timpani.gd` renders the
three-hero formation, combat circles, and Rhythm Lab.

## Standalone rhythm practice

Open `project.godot` in Godot 4.7 and press **F6** on `scenes/rhythm_lab.tscn`,
or enter **Rhythm Lab / F8** from combat.
Choose Piano, Guitar, or Timpani, then click **Start phrase**. Follow the visual
countdown and incoming notes; successful hits play quiet percussion. Piano and
guitar notes reach a hit line, while timpani uses shrinking timing rings.
The lab uses the battle's forest backdrop, gold trim, and dark panels. The
**Return to battle** button stays available at the top right while practicing.

| Mode | Controls |
| --- | --- |
| Piano / Chordfall | D, F, J, K play the four lanes. Press simultaneous notes together. Hold keys through long tails. |
| Guitar / Strumline | Hold S, D, F chord shapes. DOWN ARROW strums down (`v`); UP ARROW strums up (`^`). Keep the same shape for each three-second bar. |
| Timpani / CircleStrike | Left-click the numbered circles in order as their approach rings reach the target. The opening pattern varies each run. |
| All modes | Esc or P opens global pause. Backspace or Reset clears the phrase. Start/Restart replays from the beginning. |

The game automatically pauses on focus loss. To resume a sustain, re-hold its
keys during the resume countdown. Timing offset is adjustable from -250 to +250 ms;
positive values accept later input. This setting shifts judgment, not the note
display. Mute preserves the audio clock so silent practice still works.

Guitar runs at a relaxed **80 BPM**, so each four-beat bar lasts exactly **three
seconds**. Hold **S+D → D+F → S+F → S+D**, changing shape once per bar.
The current shape, next shape, and change countdown appear on the left. Required
frets are highlighted across their full area in gold, turning green when held;
an incorrect held fret turns red. Full up/down arrows show strum directions in
both practice and combat. Only strum cues fall toward the hit line in practice.
Frets can be prepared freely; they are checked when you strum, rather than judged
as separate timed notes. The same common **down, down-up, up, down-up** pattern
repeats in every bar, on counts **1, 2, & of 2, & of 3, 4, & of 4**.
Piano remains at **100 BPM**.

## Scoring

- Perfect: within 65 ms; Good: within 140 ms. Later notes become misses.
- Piano chord keys are judged separately; each guitar strum judges one chord.
- A note onset is worth one unit; a sustain tail adds one more. Perfect earns
  100% of a unit, Good earns 70%. Hold tails inherit the onset quality.
- For piano sustains (or custom charts with sustains), releasing more than 80 ms
  before the tail ends breaks the hold and combo. Default guitar has no timed
  fret holds or sustain-tail judgments; only the strums are scored.
- Stray presses, incorrect guitar frets, and wrong strum directions reset combo
  and deduct 0.1 units. They do not consume an otherwise valid pending note.
- Accuracy uses the full chart's possible units, so it rises during the phrase.
  An untouched phrase finishes with 0%; every supplied chart can reach 100%.

## Structure and future integration

- `rhythm/rhythm_session.gd`: scene-independent judgment, holds, combo, scoring.
- `rhythm/practice_charts.gd`: 100 BPM piano and timpani charts and 80 BPM guitar charts, each with
  a four-beat lead-in; guitar also defines three-second chord blocks.
- `rhythm/rhythm_lab.gd`: visual host, keyboard and mouse input, audio clock, test controls.
- `scenes/rhythm_lab.tscn`: independently instantiable practice scene.
- `audio/bgm/`: supplied overworld/combat music. `audio/rhythm/`: light percussion
  hit sounds and the inaudible timing stream. Older placeholder audio is unused.
  Python is **not** required to play. `python tools/generate_practice_audio.py`
  regenerates those assets using only Python's standard library.

To integrate later, instantiate the scene, connect `performance_finished`, and
call `start_performance("piano")`, `start_performance("guitar")`, or
`start_performance("timpani")`. The signal
returns an instrument ID, normalized `accuracy` (0–1), perfect/good/miss counts,
broken holds, stray inputs, maximum combo, and note count. Backspace cancels practice
without emitting a completed result; Esc opens pause. No combat formulas exist in the rhythm scorer.

Custom charts can be supplied as the second argument and a matching non-looping
`AudioStream` as the third. Each chart entry contains `time` (seconds from audio
start), `mask` (piano D=1/F=2/J=4/K=8; guitar S=1/D=2/F=4), `duration` (seconds), and `direction`
(piano=0, guitar down=1/up=-1). Use one entry per piano key, guitar strum, or timpani circle. For timpani, also
set `position` to a normalized Vector2 inside the play area.
Charts should be time-sorted with a count-in, and avoid same-lane overlapping holds.
Default charts use 100 BPM for piano and timpani and 80 BPM for guitar. Background
music is independent; custom chart/backing pairs remain supported by the practice API.
The host continues its clock silently if a custom chart outlasts the recording.

Audio timing follows [Godot's speaker-aligned playback clock guidance](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html),
including mix timing, output latency compensation, and monotonic progression.

## Checks

Run `godot --headless --path . --script tests/test_rhythm.gd` after importing
the project. Checks cover judgments, piano chords, guitar fret/direction errors,
hold release, both complete charts, zero-input completion, and the scene's input,
pause, reset, replay, and completion flow.

`godot --headless --path . --script tests/test_realtime.gd` also verifies both
phrases against actual audio playback, including preparation, pause and completion (~38 seconds).

Optional visual check: `godot --path . --rendering-method gl_compatibility
--script tests/preview_rhythm.gd` writes preview PNGs under `tests/`.

`godot --headless --path . --script tests/test_combat_components.gd` checks the
save codec independently of a scene, cancellation of an awaited presentation,
and restart after an attack impact. Runtime effect-atlas frames are cached and
validated by the Effects node; rhythm audio players are authored in their own
reusable scene rather than created by the controller.

`tests/test_battle_menu.gd` checks nested navigation, read-only stats/equipment,
shared item reservations and execution, DEF/DEX behavior, and older-save migration.
`tests/preview_battle_menu.gd` renders each section and a wider viewport for layout review.

`tests/test_instruments_and_circle_keys.gd` verifies the swapped HUD rows,
removal of the guitar/piano props, and mouse/D/F input (including remapping,
preparation, pause, and resized canvases). It uses a SubViewport cursor and runs
headlessly without moving the operating-system mouse.

### Warden strategy and status icons

The default eight-round rotation is **Heavy Cleave → Siphoning Aria → Dissonant
Wave → Ironbark Ward → Gathering Storm → Shattering Strike → Dissonant Wave →
Siphoning Aria**, then it repeats. A stored charge replaces the next unstaggered
action with **Cataclysm**, so the normal sixth-round Shattering Strike is replaced
when the charge succeeds. Stagger delays the storm rather than clearing it.

Use Guard or shields to prepare for Cataclysm. Fully blocked hits prevent the
wave's slow and Siphon's MP drain. Guard also preserves a shield against
Shattering Strike. Ironbark absorbs 120 direct damage; lingering burn bypasses
it. Below 35% HP, Fury increases the Warden's raw attack damage by 20%.

Small square icons beneath the boss card and each ally's MP bar show active
statuses. Hover for the effect and duration; corner counters show remaining
rounds/actions or shield HP. Icons hide with their cards on nested menus and
while ally-target buttons occupy the same space.

Guitar down cues use warm amber and up cues use cool blue, including the key
areas, moving notes, and practice patterns. Both directions retain full arrows.

`tests/test_enemy_and_statuses.gd` covers enemy interactions, status icons and
lifetimes, saves, and simulated balance. `tests/simulate_encounter.gd` prints
sample basic/strategic results at several accuracy levels. At 75% accuracy the
current sample basic-attack policy loses in 7 rounds; a resource-aware support
policy wins in 10. These deterministic samples are an initial tuning aid, not a
substitute for player playtesting. `tests/preview_statuses.gd` renders the icons,
strum colors, barrier, and charge presentation.


### Rhythm hit feedback and musical energy

All instruments now have a small burst at the hit line/target on successful hits,
and judgement labels briefly swell before settling and fading. Combat piano
notes travel for 1.15 seconds, guitar arrows for 1.45 seconds, and circle approach
rings for 1.2 seconds; these visual speeds give more reading time while leaving
skill BPM, scoring windows, and damage rules intact. Practice scrolling has also
slowed slightly (2.35-second travel). The 3, 2, 1, Start! introduction lasts two
seconds, accepts fret preparation without scoring, and pauses with the game.

Each successful combat note creates one tiny musical sprite around the active
character. Chords create a sprite per key; sustaining a held key does not create
extra sprites. The sprites ease outward and bob gently during the phrase. At its
end, they collapse into the instrument and remain charged while the camera
returns. Rowan releases a sound slash, Lyra a chord spell (warm-colored for Flame
Sonata), and Maro a ground pulse. The character's swing/cast/drum strike releases
that single attack. Its arrival synchronizes HP/MP/status changes, impact art,
enemy reaction, sound, and damage text. Perfect scores add a larger finishing
flourish; more earned notes increase the release's visual strength.
Support/guard charges disperse with the character's action; missed/forfeited
attempts never launch an attack. Battle formulas and accuracy rules are unchanged.

`scenes/components/rhythm_feedback.tscn` supplies shared combat/practice feedback;
its script exposes burst lifetime and judgement swell in the Inspector.
`scenes/components/performance_notes.tscn` supplies 32 editor-authored reusable
sprites under Battlefield/PerformanceNotes. This separate node handles gathering,
flight, and fading, so scoring does not need to know about combat visuals.

Timpani maps use `rhythm/circle_layout.gd` to reserve separate target slots over
the full visible approach/judgement interval. Solid target discs cannot overlap,
including between bars and across practice phrases; decorative approach rings
can still cross. Timing and six-map variation bags are preserved.

`tests/test_rhythm_response.gd` verifies circle spacing, countdown sequencing,
per-hit feedback/particle counts, sustain handling, pause behavior, attack/support
endings, and restart cleanup. `tests/preview_rhythm_response.gd` renders the new
countdown and all three modes. `preview_charge_release.gd` renders the three
instrument charges, releases, and impacts.


`scenes/components/charged_release.tscn` owns the shared travel AnimationPlayer.
Its Inspector settings control charge, windup, and flight duration. The node's
script draws the instrument-specific release. `tests/test_charge_release.gd`
checks damage/cost timing, enemy impact feedback, perfect flourishes, pausing in
flight, missed phrases, and cancellation before impact.


### Readable note entrances and active-character ring

Combat charts use a 1.8-second source pickup on their silent timing clock, giving the
first note its full travel time at every current difficulty tier. Piano notes
enter at the top of the lanes; guitar arrows enter at the far right. CircleStrike
introduces its first circle alone, with later circles appearing on their own
approach schedule. The Chord Pulse variation opens with two staggered single
notes before its later chords. Beat spacing and skill BPM remain unchanged.
Shared entrance/travel settings live in `rhythm/rhythm_timing.gd`; the original
audio generator uses the same source pickup.

The ground ring fades out during rhythm focus, camera return, action resolution,
and enemy turns, then fades back in during selection/targeting. While fading it
tracks the actual transformed character feet, so it cannot remain at an old
screen position. Actor Ring Fade Seconds is editable on HUD in the Inspector.
`tests/test_note_entry.gd` checks all 54 openings and the ring transitions;
`tests/preview_note_entry.gd` renders the first two entrances for each instrument.


### Music, percussion, and brighter effects

Both overworld maps instance `scenes/components/overworld_music.tscn`, which plays
and repeats `audio/bgm/field_theme_1.wav`. Combat and Rhythm Lab play
`audio/bgm/dungeon_theme_1.wav`. The BGM runs at its original playback speed and
drives the Warden's song-synchronized beatmaps. Rhythm Lab retains independent
teaching charts.

Default rhythm hosts no longer play the old metronome/backing phrases or pitched
instrument samples. They share four quiet percussion transients through the
Inspector-editable `rhythm/hit_sounds.tres`. Combat uses the BGM as its audio
clock; practice and independent overlays retain the silent timing stream.
Percussion pitch stays natural across difficulty tiers; guitar plays one sound
per successful strum rather than stacking one per held fret. Practice mute
covers its BGM and percussion. Regenerate the original percussion/silence assets
with `python tools/generate_rhythm_hits.py`; the older placeholder generator's
outputs are no longer used by the default game.

Floating musical sprites are larger with soft halos and twinkling glints. Charged
releases have a modest size increase, stronger strokes, and additional impact
sparks. Visual Scale on ChargedRelease and Glow Opacity on PerformanceNotes are
editable in the scene Inspector; gameplay timing and damage remain unchanged.

`enemy.gd` now extends Node2D, making it safe for a Node2D container or Area2D.
The actual overworld encounter area uses this script and connects its trigger
once. It ignores non-player bodies and defers the combat scene change until the
physics callback finishes. Containers can assign their Area2D through the
Encounter Area property. `tests/test_music_and_encounter.gd` checks map loading,
real encounter transitions, music selection/looping/pause, and percussion routing.


### Returning after victory

Winning shows the victory pose briefly, then automatically returns to the map
where the encounter began. EncounterFlow remembers the player's map position
and removes the defeated enemy/trigger before restoring it, preventing an
immediate repeat encounter. Cleared encounters remain removed while this game
session runs. Combat opened directly in the editor returns to the first map.
Defeat keeps the existing retry flow. Pause freezes the return delay, and restart
cancels a pending return. The delay is editable as Victory Return Delay on the
combat root (default 1.25 seconds).

Both maps contain an authored MapReturn component. `global/encounter_flow.gd`
holds the cross-scene context; the combat controller only requests the return
after victory. `tests/test_victory_return.gd` exercises a real lethal action,
position restoration, cleared collision/trigger removal, pause, restart,
defeat, and the standalone-combat fallback.


### Quiet victory and test skip

Victory now shows the character celebration without a results popup or
Replay/Practice menu, then returns to the map automatically. Replay/practice
shortcuts are ignored during that return. Defeat retains its retry menu.

In debug/editor builds, press **F9** during any combat phase to skip the battle,
or use **Skip battle (test)** in the planning header. Skipping cancels pending
rhythm, attacks, and effects, then follows the same victory/map-return path and
clears the encounter. It does not spend pending skill MP. Global pause blocks
skip input. Release builds cannot use the shortcut or button. To disable it in
the editor, clear Enabled on the authored DebugControls instance.

`tests/test_skip_battle.gd` covers the button, real F9 input during rhythm and
attack flight, disabled/paused controls, popup-free victory, shortcut blocking,
and map return. The natural victory-return test checks the same menu-free flow.

### Second encounter and relaxed circle mapping

The northeast end of map two now leads to **Vesper, Thorn Witch**, using
`Monster_6 SV Battler.png` and **2-07 294 - Leviathan (Battle Loop)**. Both bosses
use the same combat scene, UI, party, and battle flow. Vesper uses hex marks,
life-stealing bites, party-wide thorn bursts, and healing rather than the
Warden's moves. Mending Chord and HP potions cleanse her marks before they burst.
Leviathan has three full-song charts on a 90 BPM half-time grid.

Note-hit percussion is 9 dB quieter, at -16 dB. CircleStrike now has larger
targets, a longer approach, fewer notes, and shorter cursor jumps across both
fights and practice. The shared mapping rules and beatmap authoring instructions
preserve this easier baseline for future tracks. See
[second encounter details](combat/SECOND_ENCOUNTER.md) for the moveset, timing,
save/load behavior, verification, and initial balance limits.

### Map transitions

The authored route is map one → map two → map three. Each of the first two exits
opens only after its boss is defeated. Encounter entry, map exits, and victory
returns share a single deferred transition handler, so overlapping area signals
cannot skip a fight or replace the scene twice. Map two's exit sits beyond the
normal Vesper return position. Map three registers with the pause/exploration
flow and plays the shared overworld music.

`godot --headless --path . --script tests/test_map_transitions.gd` checks actual
player movement through both exits, reachable paths using the player collider,
encounter selection, defeat/retry, victory returns, and cleared-boss persistence
when revisiting the earlier maps.
