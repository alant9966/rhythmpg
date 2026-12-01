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
| ActionPresentation | `battle_presentation.gd` | Animate an already-resolved combat event and play its feedback. |
| RhythmOverlay | `combat_rhythm.gd` | Rhythm input, preparation, scoring, beatmap variation, and completion. |
| RhythmOverlay/RhythmAudio | `rhythm_audio.gd` | Backing track, speaker-aligned clock, and the sample voice pool. |
| Audio | `battle_audio.gd` | Battle music, performance ducking, and impact sound. |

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
- `combat_beatmaps.gd`: beatmap data and chart construction.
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
4. On rhythm completion, the root waits for the normal battle view to return,
   then applies the skill once through BattleState.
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

The guitar and piano prop instances have been detached from BattleActor for now;
only the timpani props are visible. Their unused reusable scenes remain available
for future work, but no actor script depends on them.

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

`skill_rhythm.gd` selects a profile from `rhythm_profiles/rules.tres`. Both the
combat host and skill preview use this one selector, so they agree on difficulty.
Open that resource in the Inspector to change the cost/power thresholds or the
simple/advanced action ID exceptions. It references the three editable profiles:
100 BPM simple (4 taps), 120 BPM standard (6–8 notes), and 144 BPM advanced
(12–16 notes). Simple maps are one four-beat phrase; advanced maps join two
four-beat phrases. Keep the simple profile at four beats.

`combat_beatmaps.gd` authors beat positions and builds elapsed-second charts at
the profile's BPM. Each instrument/tier keeps its own six-variation shuffle bag.
Guitar uses a constant fret mask through both bars. Piano holds retain their
musical length at the new tempo, and timpani's second bar retraces its path to
avoid an oversized jump between phrases. Difficulty does not tighten judgement
windows or change combat damage formulas.

`RhythmAudio` adjusts the existing authored players' pitch/speed consistently for
the backing and samples. Its clock converts source playback seconds back to real
seconds before applying audio buffering/calibration. Combat backing tracks have
two bars plus a tail; regenerate only these using the audio generator's
`--combat-only` option. The host's `lead_seconds` and `end_seconds` now come from
the selected profile; `LEAD`, `BEAT`, and `END` describe only the legacy standard
chart API used by practice/tests. Runtime callers should use `end_seconds`.

`tests/test_skill_rhythm.gd` covers every generated map, chronological perfect
play including hold releases, no-input misses, live skill profiles, tempo-aware
audio clocks, and independent shuffle bags.
