# Combat code guide

Open `scenes/combat.tscn` to see the composition. The root coordinates the round;
child nodes own their own controls, visuals, and audio. The refactor preserves
command selection, speed order, rhythm timing, skill effects, and save formats.

## Scene ownership

| Node | Script | Responsibility |
| --- | --- | --- |
| WoodlandEncounter | `combat_scene.gd` | Planning, action sequencing, phase changes, and the public save/pause interface. |
| ScreenBackdrop | `battle_backdrop.gd` | Fit the design canvas to the viewport and cover its margins with forest artwork. |
| Battlefield | `battle_stage.gd` | Battlefield shake, including cancelling it on restart. |
| Battlefield/Actors | `battle_roster.gd` | Party/enemy references, returning to ground positions, rest poses, and victory poses. |
| Each actor | `battle_actor.gd` | Sprite animation, damage flash, instrument props, and per-actor animation settings. |
| Battlefield/Effects | `battle_effects.gd` | Validate/cache packed atlases and play/clear transient effect sprites. |
| HUD | `battle_hud.gd` | HUD state, health interpolation, and redraws. `battle_hud_view.gd` only paints this node. |
| HUD/*Statuses | `battle_status_row.gd` / `battle_status_icon.gd` | Populate preplaced square icon slots from the rules; hover tooltips explain each effect. |
| HUD/MenuDetails | `battle_menu_details.gd` | Populate the authored title, description, and summary labels on nested pages. |
| HUD/Feedback | `battle_feedback.gd` | Floating damage/heal text and its lifetime. |
| CommandMenu | `battle_menu.gd` | Command, target, and utility buttons; descriptions; signals reporting player intent. |
| HUD/TurnOrder | `battle_turn_order.gd` | Move the four authored circular portraits into the rules' current action order. |
| RhythmFocus | `battle_focus.gd` | Camera framing, actor layering, HUD fades, and revealing the minigame after the HUD disappears. |
| ActionPresentation | `battle_presentation.gd` | Coordinate windup/arrival, then animate resolved impact feedback. |
| RhythmOverlay | `combat_rhythm.gd` | Rhythm input, preparation, song-window selection, scoring, and completion. |
| RhythmOverlay/RhythmAudio | `rhythm_audio.gd` | Sample voice pool; independent timing stream only for standalone overlays. |
| Audio | `battle_audio.gd` | Battle music, native looping, shared audible song clock, performance ducking, and impact sound. |

The reusable overlay is `scenes/components/combat_rhythm.tscn`. Its audio child is
an instance of `scenes/components/rhythm_audio.tscn`. Instantiate the overlay scene
when using it independently; constructing the script with `.new()` does not
construct its editor-authored children.

## Logic that deliberately has no node

- `battle_state.gd`: combat rules and mutable encounter data. It knows nothing
  about sprites, controls, audio, or timers.
- `battle_save.gd`: snapshot capture, validation, and legacy migration. It can be
  tested without loading a scene. Disk I/O remains with the global GameShell.
- `battle_phase.gd`: named phase strings. Strings remain stable for existing
  callers and integration tests.
- `battle_song.gd` / `song_beatmap.gd`: full-song chart resources and current-position slicing.
- `combat_beatmaps.gd`: legacy short charts for standalone overlays and deterministic tests.
- `battle_enemy.gd`: enemy targeting, move resolution, and the editable encounter profile.
- `battle_statuses.gd`: read-only conversion of rule values into icon descriptions.
- `rhythm/rhythm_session.gd`: scene-independent judgment and accuracy scoring.

Keeping these as RefCounted helpers avoids inventing scene nodes for pure data.
The HUD/rhythm view helpers are stateless drawing code; their respective nodes
own the state they render. Neither view reaches back into the root controller.

## Round flow

1. CommandMenu emits `action_chosen` or `target_chosen`. The root validates and
   records the command in BattleState; the menu never applies damage or costs.
2. BattleState selects the next living combatant by effective speed.
3. Before an ally acts, the root asks RhythmFocus to frame it and starts the
   rhythm session. Focus reveals the playfield only after the HUD fade finishes.
4. On rhythm completion, notes form a held charge while the normal battle view
   returns. ActionPresentation plays the swing/cast and musical release; the root
   applies the skill once through BattleState when that release arrives.
5. ActionPresentation consumes that result. It does not change HP, MP, status
   durations, or turn order. The root resumes the sequence after it finishes.
6. After all combatants act, BattleState starts the next planning round.

The HUD receives the root's phase/banner and menu description signals. It reads
encounter data for display and interpolates health locally. Floating feedback
and effect sprites manage their own animation lifetimes.

## Editing common features

- **Skill balance or behavior:** edit BattleState. Add presentation for a new
  effect type in ActionPresentation, not in menu button callbacks.
- **Actor animation:** use `BattleActor.Motion` names in code, or edit the actor
  instance's attack/preparation motion, effect, and lunge settings in the editor.
- **Camera/HUD transition:** select the **RhythmFocus** node in the Inspector.
  Zoom and fade exports have moved here from the combat root.
- **Commands/targets:** edit BattleMenu. Use signals rather than calling the
  controller through `get_parent()`.
- **HUD layout:** edit `battle_hud_view.gd` and the HUD's portrait nodes. Keep
  health interpolation and display-only state in BattleHUD.
- **Rhythm visuals:** edit `combat_rhythm_view.gd`; judgment stays in RhythmSession.
  `start_action()` maps skill ids to chord shapes without hard-coded keybindings.
- **Audio:** set streams/volumes on the Audio children or the reusable rhythm
  audio scene. The controller only asks whether a performance is active.
- **Save schema:** update BattleSave validation and migration together. Preserve
  existing defaults for optional legacy fields.

The prototype still has three authored party slots; adding a fourth member also
requires updating the roster, rules, portrait nodes, and HUD column layout.

The Warden's song/chart configuration and significant synchronization limits are
documented in [beatmaps/README.md](beatmaps/README.md). Skill tiers control note
density and window length at the song tempo; their old BPM settings only affect
independent short-chart overlays.

## Battle-menu pages and editable content

`scenes/components/battle_menu.tscn` owns the five reusable command rows, three
ally-target buttons, utility buttons, and outcome controls. Rows are instances
of `command_row.tscn`; their style boxes and focus settings are authored there.
The menu script changes labels, availability, and focus instead of creating or
removing controls. A generation number invalidates deferred focus from old pages.

The main page retains the original party cards. Skills, Stats, Items, and
Equipment replace that area with `battle_menu_details.tscn`, instanced under HUD
so it follows the normal camera/HUD fades. Its labels, fonts, spacing, and bounds
are editable in the scene. BattleMenuContent builds description data; it neither
paints the screen nor changes combat. Skill damage previews call the same rules
formula as real attacks.

Each character's three default equipment entries are `.tres` resources under
`combat/equipment/`. Edit their title, slot, description, and listed bonuses in
the Inspector. These are visual previews: their bonuses are not applied, and
there is no equip or acquisition action. Current default loadouts are listed in
BattleMenuContent.LOADOUTS.

DEF is the existing flat reduction to enemy damage, with a minimum unguarded hit
of 1. DEX replaces the old speed data field and determines the shared action
queue. STR, INT, and LUK are displayed but deliberately do not feed the prototype's
existing damage formula or reward systems. Older saves migrate speed to dexterity
and receive defaults for the new placeholder stats and MP-potion inventory.

HP and MP potions are encounter-wide supplies, not per-character inventories.
Planning reserves an item; execution consumes it without rhythm. HP potions keep
the old tonic's healing/revival behavior, and MP potions restore up to 12 MP to
a living ally. Internal IDs `tonic` and `ether` preserve existing queued actions.
Back exits one nested page; from the main page it removes the previous queued
choice and releases its reservation. Save checkpoints are refreshed after undo.

## Turn-order display

The four icons are instances of `scenes/components/turn_order_icon.tscn`, already
placed under `HUD/TurnOrder` in the editor. The Mask panel clips its portrait to
a circle; Border supplies the outline. Keep portrait textures, mask styles,
icon size, and the strip's placement in these scenes rather than rebuilding
them in code. Preserve this editor-first approach for future combat UI work.

Assign the TurnOrder script's Icons array in actor-ID order: Rowan, Lyra, Maro,
then Warden. Slot Spacing, Move Seconds, and Swap Height can be adjusted in the
Inspector. A plain Control parent lets icons move freely during a swap.

BattleState.display_action_order() is a read-only view of combat: during planning
it shows living combatants by speed; during execution it keeps the committed
actor first and sorts only the still-waiting actions. Completed actions leave
the strip. The display and execution share their speed comparison and stable
tie break. Never call take_next_action() to refresh the UI: that consumes a turn.

The HUD checks for changes each frame, but unchanged orders create no animation.
An affected icon arcs toward its new slot while neighbours slide aside. Killing
an interrupted tween preserves current positions. New rounds, restart, and load
place icons immediately; the strip inherits HUD fades and gameplay pause.

Keep new scripts focused on their node's responsibility and explain important
blocks with plain-language comments, especially queue timing and cancellation.

## Lifetime and cancellation

Restart increments the root's run id before cancelling focus, presentation,
shake, effects, and feedback. Every awaited action checks that id before changing
phase or advancing the sequence. Presentation waits finish even if their movement
tweens are killed, so awaiting callers can exit instead of waiting forever.

Effect tweens are bound to their effect sprite. Clearing an effect also stops
its tween. Packed-atlas metadata is validated and cached once per effect type;
malformed frames are not used. Only Effects' transient children are removed on
restart, never authored scenery or actors.

Required focus/presentation dependencies are exported node references, assigned
in `combat.tscn`; debug assertions explain missing assignments during development.
No component imports the root controller, avoiding circular script dependencies.

## Verification

Run the existing `tests/test_*.gd` scripts with Godot's headless mode after import.
`test_combat_components.gd` adds scene-independent codec tests, cancellation while
another caller awaits presentation, and restart after visible attack impact.
`preview_combat_flow.gd` and `preview_menu.gd` render the existing presentation.
`test_turn_order.gd` covers preview/execution agreement, speed changes, ties,
dead combatants, animated swaps, interruption, pause, restart, saves, and real
rhythm-to-action integration. `preview_turn_order.gd` renders the initial order,
a swap in progress, and its final placement at two viewport shapes.

## Instrument props and circle input

Each BattleActor contains an instance of `scenes/components/floating_instrument.tscn`.
Its Sprite2D texture is assigned per party member in `combat.tscn`, using the
three images in `assets/instruments/`. The old drawn timpani nodes are removed.
The boss has no instrument texture, so its instrument stays hidden.

The reusable scene sets the instrument to its actor's left at `(-23, -24)` with
scale `0.34`. Its AnimationPlayer loops a smooth 3.2-second vertical bob using
Sprite2D offset (±2.5 source pixels, roughly ±3 screen pixels at party scales).
Edit position/scale on the Instrument node and motion in the Animation panel.
This independent animation keeps floating through attack poses, follows camera
focus and actor movement, and pauses with the game. BattleActor hides the
instrument when its owner falls and restores it on revival.

Utility buttons now use the top row (Y = 18) and HUD/TurnOrder uses Y = 80.
Change their placement in the menu and combat scenes, respectively.

CircleInput shares the mouse/key hit detection between combat and practice.
D/F are independent remappable `circle_1` / `circle_2` bindings in GameShell.
Keys hit the current mouse position using the same circle/time checks as clicks;
there is no auto-aim or key-repeat scoring. On-screen hints use the live bindings.

## Enemy balance and square status icons

Edit `combat/warden_encounter.tres` in the Inspector to adjust starting HP,
attack, DEF/RES, DEX, Fury, and the ordered move resources. Individual `.tres`
entries under `combat/enemy_moves/` define targeting, power, shields,
MP drain, slow, and shield breaking. Powers are raw values before DEF.
BattleEnemy handles these rules without scene nodes or presentation calls.

The current profile has 1,200 HP and 55 base attack. Siphon drains MP only when
HP damage gets through, and slowing waves use the same rule. Shattering Strike
removes unguarded shields, while any active Guard protects them. A charged
Cataclysm survives stagger until the next unstaggered enemy action. Burn ticks
before the move and bypasses enemy barriers. Fury is derived from current HP,
so there is no second saved flag that could become inconsistent.

Enemy barrier and charge values are saved; older saves receive zero/false.
Original 650-HP / 39-attack saves retain their HP and attack values when loaded.

`status_icon.tscn` defines the 26-pixel square, image, and counter; `status_row.tscn`
contains eight authored slots. Four row instances live under HUD, positioned in
`combat.tscn`. The enemy card is shorter to leave space for its row. Party rows
sit between MP and planned-action text, and hide during targeting/detail pages.
BattleStatuses reads rule values, and the row only updates when its entries change.
It never creates nodes, applies effects, or changes their duration. SVG symbols
under `assets/ui/status/` are code-native vector artwork with buff/debuff frames
and hover descriptions. Duration units are explicit in the tooltips.

Edit `rhythm/strum_palette.tres` to change down/up colors consistently in combat
and practice. Existing arrows and judging remain unchanged.

Run `tests/test_enemy_and_statuses.gd` for enemy counterplay, save migration,
icon lifecycle/layout, and deterministic balance checks. `simulate_encounter.gd`
prints several sample accuracy/policy combinations; `preview_statuses.gd`
renders the cards, strums, barrier, and charge feedback.

## Menu affordances and instrument badges

Equipment rows are inspect-only: their text is muted, mouse presses are disabled,
and the pressed style matches the normal style. They stay focusable for hover
and arrow navigation. Reused skill and Back rows restore their actionable style.
The inspection text colors are exported on CommandRow for editor tuning.

HUD/ActiveCharacterHighlight is an authored transparent border that follows the
active portrait's position. Its style is editable in the combat scene; the HUD's
Actor Ring Color / Actor Ring Width properties control the stronger ground ring.
The frame hides alongside party cards on nested detail pages and during enemy turns.

Each turn-order portrait has an Instrument TextureRect beneath its circular mask.
Guitar, piano, and timpani SVG textures are assigned to the party instances in
combat.tscn; the boss's badge stays hidden. Keep the portrait roots at 48 by 48
so their masks stay circular. The enclosing strip includes the badge height,
and animating a portrait automatically carries its badge with it.


## Skill rhythm difficulty

`skill_rhythm.gd` selects a profile from `rhythm_profiles/rules.tres`; the host
and menu preview share this selector. Profiles choose a difficulty key and a
four- or eight-beat window. For the Warden, `battle_song.gd` filters the current
song chart by difficulty at the BGM's fixed 110 BPM. Guitar retains the action's
fret shape; piano adds chords/holds; timpani arranges nonoverlapping targets.
Difficulty does not tighten judgment windows or change combat damage formulas.

BattleAudio owns native WAV looping and the latency-corrected music clock.
CombatRhythm captures a song window after reveal, with a two-second countdown
and a full approach before the first hit. Its `lead_seconds` and `end_seconds`
come from that window, not the old profile BPM. RhythmAudio plays natural-pitch
hit percussion without starting an independent timing stream. See
[beatmaps/README.md](beatmaps/README.md) for configuration, authoring, and limits.

Standalone overlays retain `combat_beatmaps.gd` and the profile BPM for their
legacy short-chart API. `LEAD`, `BEAT`, and `END` refer only to that API;
runtime callers use each performance's `end_seconds`.

`tests/test_song_beatmaps.gd` covers song selection, chronological perfect play,
loop seams, calibration, native audio loops, pause, and live completion.
`test_skill_rhythm.gd` covers tier selection and the independent chart API.


## Live rhythm feedback and performance notes

RhythmSession emits `note_hit` once per successful note head, after its normal
judgement. Sustains still emit their existing judgement for feedback but never
emit another hit. CombatRhythm forwards this signal to two independent visuals:
its HitFeedback child shows hit-line/target bursts, while the combat scene connects
it to Battlefield/PerformanceNotes to gather one musical sprite per note.
The practice scene instances the same HitFeedback scene without combat particles.

HitFeedback draws inside the host's logical 1200×800 layout and owns short-lived
bursts and judgement swells. Countdown drawing uses the host's preparation time;
in combat that time only advances after the HUD fade/reveal. Notes and scoring
remain hidden/disabled until the 3, 2, 1, Start! sequence finishes. Pause freezes
all of these nodes using their normal inherited scene processing.

PerformanceNotes uses 32 authored Sprite2D slots, not runtime-created nodes.
`begin()` assigns the performer and `add_note()` reveals another slot. At phrase
completion, `hold_charge()` collapses the notes into the instrument. The action
windup calls `release_attack()` for an attack or `finish()` for support dispersal. It converts
actor/enemy positions into battlefield-local coordinates, so camera movement,
focus, and enemy placement cannot detach the sprites from their targets. Its
absolute Z=41 keeps the notes above the rhythm dimmer alongside the active actor.
Restart/outcome clears the pool; generation cancellation for battle resolution is
unchanged. This presentation node never writes battle stats or applies damage.

CircleLayout assigns targets to the nearest free slot across the approach window
plus late-hit tolerance. This preserves phrase timing while avoiding repeated
positions that are visible simultaneously, including joins between bars. The
spacing grid fits full hit discs inside the playfield; approach rings remain
free to cross. Practice rearranges its complete combined chart, not each bar alone.

Run `test_rhythm_response.gd` for the new integration and spacing checks. The
normal combat, action-queue, shell, and practice tests remain the regression checks.


## Integrated charge and release

PerformanceNotes/ChargedRelease instances `charged_release.tscn`. Its AnimationPlayer
animates normalized travel progress, with actual duration set by the exported
Flight Seconds property. Charge Seconds controls note collapse, and Windup Seconds
aligns release with the second frame of the existing attack/cast animation
(default 0.125 seconds). Guitar energy forms a crescent, piano a travelling chord
staff, and timpani a ground-level pulse. Perfect performances add a radial flourish;
the number of earned note heads controls visual size.

The camera return no longer launches a separate volley. Notes remain charged and
follow their owner through that transition. ActionPresentation.windup_player starts
the character animation and releases the charge. Once travel finishes it places
the musical impact on the enemy and returns control to CombatScene, which applies
the skill exactly once. play_player then shows the resolved damage/heal text,
enemy reaction, atlas effects, and sound in the same frame. Its optional wound_up
argument preserves standalone presentation callers and conventional item usage.
Items retain their immediate resource-use behavior.

Both windup and flight wait in pausable game time and check the presentation's
cancellation generation. Restart clears the charge and invalidates the pending
rules callback, so an abandoned projectile cannot spend MP or apply late damage.
The save checkpoint still restores to planning rather than a partial animation.

Use `test_charge_release.gd` for real queue-to-impact timing and cancellation;
`preview_charge_release.gd` captures each instrument at charge, release, and impact.


## Full approaches and ground-ring transitions

RhythmTiming centralizes the source pickup and visual travel durations. The
combat charts now begin at a 1.8-second source pickup instead of 0.65 seconds;
the silent clock preserves this pickup independently of the BGM.
At the fastest current tier this still leaves enough time for the full guitar,
piano, or circle approach. No notes are initially revealed halfway down a lane,
and circles enter individually rather than appearing in an opening batch.
The Chord Pulse variation staggers its opening while preserving later chords.

BattleHUD fades the ground ring to zero outside selection/targeting. Its drawing
position converts the actual actor feet into HUD coordinates, including the
camera and actor transforms, so even the short fade follows movement correctly.
The existing portrait-card frame is unaffected. Tune Actor Ring Fade Seconds on
the authored HUD node. Note-entry tests cover all instrument/tier/variation
combinations and the fade/position behavior.


## BGM and per-hit percussion

Combat's authored Audio/BattleMusic stream is `dungeon_theme_1.wav`, looping via
BattleAudio. Rhythm Lab has its own authored BackgroundMusic player using the
same track; mode changes only reset its silent timing player. Default practice
and combat share `rhythm/hit_sounds.tres`, which exposes four quiet percussion
samples and `timing_silence.wav` in the Inspector. The silence contains no click,
metronome, or backing music. Practice and standalone overlays retain this silent
clock; Warden combat follows the BGM directly and only uses the percussion samples.

The note pool's authored sprite scale is now 1.0, and PerformanceNotes draws small
halos/glints. ChargedRelease exposes Visual Scale (default 1.25) and adds stronger
trails and an impact sparkle even on non-perfect releases. These changes never
alter charge duration, travel time, damage formulas, or scoring.

Overworld music is a reusable AudioStreamPlayer scene instanced by both maps.
The encounter trigger owns `enemy.gd`, now based on Node2D so it also supports
Node2D containers with an exported Area2D reference. The old duplicate map-root
encounter callback is removed; scene switching is deferred and guarded against
repeated body-enter events. `test_music_and_encounter.gd` covers the saved maps
and the actual map-to-combat transition.


## Victory returns to exploration

EncounterFlow is an autoload storing the map path, player path/position, and
trigger path when enemy.gd starts combat. After the normal victory pose, the
combat root waits Victory Return Delay in pausable game time and asks that
service to return. Its run-ID check cancels the pending return after restart.
Defeat does not leave combat automatically.

The MapReturn node authored in each map registers it with GameShell and defers
restoration until its actors are ready. Defeated encounter nodes are detached
before being freed, removing their physics bodies before the player is moved
back. This prevents collision recovery from pushing the returning player and
prevents immediate retriggering. Cleared encounters are remembered for the
current game session. Editor-launched combat falls back to overworld_map_1.


## Victory UI and testing skip

BattleMenu.show_defeat and the HUD's defeat renderer are now defeat-only.
Victory clears command/outcome controls, leaves the celebration visible, and
uses the existing automatic return. Rebinding refreshes cannot reopen a victory
menu, and Replay/Practice shortcuts are ignored during victory.

DebugControls instances `scenes/components/battle_debug.tscn` as the combat
scene's last child. Its input handler therefore intercepts F9 before rhythm input
can swallow it. The authored button appears only during selection/targeting;
the shortcut also works during rhythm and action animations. Both the controls
and controller gate skips on OS.is_debug_build and the exported Enabled flag.

skip_battle invalidates the combat run ID, cancels presentation/focus/rhythm,
clears effects, and enters the normal victory return. Older asynchronous action
callbacks cannot apply damage or MP costs afterward. Defeat's retry behavior is
unchanged. The test skip is not included in normal player keybindings.

## Multiple boss profiles

The shared combat root configures the encounter before child audio starts.
`warden_encounter.tres` and `witch_encounter.tres` provide enemy identity, sprite,
rotation, stats, and song charts. Map triggers export an encounter ID; save data
and practice round trips preserve it. The existing actor and turn-order node
paths retain their original names for scene compatibility, while their visible
identity and textures come from the selected profile.

See [SECOND_ENCOUNTER.md](SECOND_ENCOUNTER.md) for Vesper's moves, counterplay,
Leviathan maps, quieter hitsounds, and the easier CircleStrike mapping baseline.

## Area progression and teaching cards

The Warden now selects progression stage 1: two heroes with basic attacks only.
Vesper selects stage 2: Maro joins and each hero adds a support move. The future
complete stage unlocks strong attacks and Guard / Recover. Menus and combat
rules share the unlock checks, and the authored HUD/roster hide absent members.
First-use cards pause through GameShell and delay music-window selection until
the lesson closes. See [PROGRESSION.md](PROGRESSION.md) for current boss balance,
tutorial ownership, migration, and full-kit test fixtures. Earlier full-ability
reference sections describe mechanics that are now reserved for later areas.
