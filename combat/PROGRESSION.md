# Encounter progression and first-use tutorials

The first two encounters now teach the game with restricted parties and skill
sets. This is a fixed progression by area, without experience points or levels.

| Stage | Party | Rowan | Lyra | Maro |
| --- | --- | --- | --- | --- |
| 1: Warden tutorial | Rowan, Lyra | Downstroke | Spark | Not yet present |
| 2: Vesper | All three | Downstroke, Iron Chorus | Spark, Mending Chord | Drumstrike, Rallying Beat |
| 3: later areas | All three | All three character skills | All three character skills | All three character skills |

The strongest attacks, Rending Riff, Flame Sonata, and Thunder Roll, stay locked
through stage two. Guard / Recover is also reserved for stage three so the early
Skills menus contain exactly one and two moves. Shared HP and MP potions remain
available through Items at every stage. The first stage uses simple attack maps;
stage-two support moves use standard maps, including a shorter Rallying Beat.
Later full kits retain their original difficulty selection. The easier
CircleStrike mapping rules remain in effect at every stage.

`progression.gd` owns the availability rules. Each enemy profile exports
`progression_stage`: Warden selects 1, Vesper selects 2. When adding the last two
areas, select 3 in their encounter profiles to unlock the full kits. No extra
areas or automatic full unlock after fight two have been added.

The battle keeps its complete action catalog for skill descriptions and future
content. Menus display only unlocked moves, while planning and execution check
the same rules. Direct action indices cannot bypass locks. Maro is excluded from
the stage-one rules party and hidden in the actor roster, HUD, targeting, status
rows, and turn-order strip. The boss icon remains correct for a two-hero party.

## Short, click-away lessons

`global/tutorials.gd`, `tutorial_content.gd`, and the editor-authored
`tutorial_overlay.tscn` provide a small centered card over a dim background.
Click anywhere, Enter, or Space to continue. Esc opens the normal pause menu;
an unfinished lesson is not marked as read. Closing the window still opens the
normal quit confirmation.

- Warden opening: meet Rowan/Lyra, pick a move for each hero, timing affects
  strength, watch HP, use HP potions, and pause with Esc.
- First guitar turn: hold the currently lit fret keys and use the displayed
  down/up strum keys when arrows reach the white line.
- First piano turn: match each falling note to the key below it.
- Vesper opening: Maro joins, explain the three support moves and MP, and teach
  removing Thorn Hex before Briar Reckoning.
- First circle turn: aim at the gold target and click when its approach ring
  reaches the edge. Both optional hit keys are explained.
- First non-simple piano turn: explain simultaneous notes and holding long notes,
  only when those concepts become relevant.

Key names use the player's current bindings. Lessons are remembered for the
current playthrough and recorded in combat saves; loading merges read lessons so
they do not repeat unnecessarily. Restarting a fight does not reset read lessons.

The tutorial uses GameShell's existing audio/gameplay pause, freezes timers and
animations, and consumes inputs before they reach gameplay. The first instrument
lesson appears after the camera/HUD reveal. Its controls remain visible behind
the dimmer, but no performance advances. Only after dismissal does the host select
the BGM slice and start a fresh countdown with full note approach time. This
preserves music synchronization and prevents the dismissing click from hitting a
note or choosing a command.

## Easier early fights

| Encounter | HP | Speed | Changes |
| --- | --- | --- | --- |
| Warden | 360 | 11 DEX | Only a basic single-target attack at 28 raw power. No charge, barriers, mana drain, shield breaking, slow, or low-HP Fury. Both heroes normally act before it. |
| Vesper | 800 | 11 DEX | Retains her hex/lifesteal/recovery theme, with reduced raw powers and recovery. Rowan and Lyra normally act before her, so healing can remove marks before a burst. |

Vesper's introductory move resources use Glance 28 power / 16-point hex,
Fang 32 power / 50% lifesteal, Reckoning 30 power plus any hex, Nightbloom
40 HP recovery, and Volley 24 power. Damage still passes through DEF and shields.
Support skills, potions, and first-use lessons provide the available counterplay.
Original full-strength move resources remain available for later content.

Deterministic restricted-kit simulations win at 40%, 65%, and 100% accuracy:

| Accuracy | Warden rounds | Vesper rounds |
| --- | --- | --- |
| 40% | 6 | 12 |
| 65% | 4 | 7 |
| 100% | 2 | 3 |

These simulate basic attacks and sensible use of unlocked support/potions, not
new-player input errors or reaction time. They are an initial balance check;
musical timing and usability still benefit from playtesting.

## Saves and migration

Saves record the encounter's progression stage and read tutorials. Existing saves
without a stage remain readable. Loading an old Warden save removes Maro and
now-locked queued moves, then returns to a valid planning point. The easier enemy
balance is applied while preserving the saved HP percentage. If the legacy round
already spent both remaining heroes, migration starts the next planning round
instead of leaving an invalid cursor. Old two-hero Vesper saves gain Maro with
safe starting defaults. Current saves cannot claim a later stage than their
encounter profile permits. Existing origin-map restoration and practice round
trips retain encounter identity and progression.

## Verification

`godot --headless --path . --script tests/test_progression.gd` tests production
party/skill limits, direct-action rejection, save migration, balance, real modal
input, audio freeze, fresh countdowns, read-state persistence, all three first-use
lessons, and interrupted piano lessons. It deliberately uses the production
profiles. Historical combat tests select complete-kit fixtures in `tests/fixtures`
through `Helpers.use_full_kits()` so future unlocked abilities, old complex enemy
mechanics, and full-party battle flows keep their regression coverage.

`tests/preview_progression.gd` renders the intro, restricted skill menu, and first
guitar lesson for visual review using the real UI and production profiles.
