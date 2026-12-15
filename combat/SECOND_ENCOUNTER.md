# Vesper, Thorn Witch

Progression now introduces Lyra here with Spark only; Rowan also has Iron Chorus.
Maro joins in fight three. See [PROGRESSION.md](PROGRESSION.md) for current unlocks.

Map two's northeast passage contains `static_enemy_2` at (532, 272). Its trigger
uses encounter ID `witch` and opens the existing `scenes/combat.tscn`. The battle
stage, backdrop, party, camera, menus, scoring, and turn sequence are shared with
the first encounter. Profile data swaps the enemy sprite, turn-order portrait,
identity, stats, move rotation, and music; it does not duplicate the battle scene.

Vesper uses **Monster_6 SV Battler.png** and **2-07 294 - Leviathan (Battle Loop).mp3**.
Her current introductory profile is `witch_encounter.tres`: 650 HP, 50 base ATK,
12 DEF, 10 resistance, 11 DEX, and no low-HP Fury. Move-specific powers are
lower than her original full-strength versions. Starting party stats and supplies remain unchanged.

## Moves and counterplay

| Round in cycle | Move | Behavior and response |
| --- | --- | --- |
| 1 and 3 | Hexing Glance | 24 raw damage to the ally with the most HP. HP damage marks them with Thorn Hex; full shielding prevents the mark. |
| 2 | Velvet Fang | 28 raw damage to the ally with the lowest HP percentage; heals Vesper for 50% of actual HP lost. Shields deny lifesteal, and overkill grants no extra healing. |
| 4 | Briar Reckoning | 26 raw damage to everyone, plus 12 on marked allies, then consumes their marks. HP potions cleanse marks beforehand (Lyra learns Mending Chord in fight three); shields mitigate the burst. |
| 5 | Nightbloom | Gives up attacking to recover up to 40 HP and cleanse remaining Burn. Use the quiet turn to heal, shield, or attack. |
| 6 | Thorn Volley | 22 raw damage to everyone; a lighter round before the cycle repeats. |

All damage is before DEF and shields. Guard becomes available in later areas. Hex marks do not stack. A failed
0%-accuracy heal does not cleanse; a successful heal does, even at full HP.
Marks appear in the existing status row with a tooltip explaining counterplay.
The Warden is now a basic-attack tutorial; Vesper has no mana drain,
barrier, shield-breaking, slow, charged Cataclysm, or Fury moves.

## Song maps and easier CircleStrike

`beatmaps/witch_song.tres` supplies Leviathan's three complete charts: guitar,
piano, and timpani. The track is approximately 74.664 seconds, consistent with
112 beats / 28 bars at **90 BPM** (a half-time grid relative to 180 BPM).
Duration and onset checks support this grid; it is inferred rather than supplied
composer metadata. Beat offset starts at zero and remains editable. A listening
pass can refine musical accents. Native MP3 looping replaces callback restarts;
window selection uses the actual file length at every wrap.

The shared CircleStrike mapping policy now uses at least 0.5 seconds between
hits, at most 220 logical pixels per cursor jump, compact paths, 44-pixel targets,
and a 1.5-second approach. Both songs and Rhythm Lab follow these rules. Simple
song maps have two circles per bar; standard and advanced have at most one per
beat, with advanced extending the phrase rather than adding dense streams.
Future mapping guidance is persisted in `beatmaps/AGENTS.md` and enforced by
`rhythm/circle_mapping.gd`.

Hit samples are **-16 dB**, reduced by 9 dB from -7 dB, in both combat and practice.
The sound-set resource exposes the common level; toggling practice mute restores
this quieter level. BGM and action-impact levels are unchanged.

Run `python tools/generate_song_beatmaps.py` to rebuild all six song charts.
This overwrites saved arrangements, so retain hand-authored edits deliberately.

## Persistence and verification

The encounter ID is part of combat saves. Loading, restarting, and returning
from Rhythm Lab retain the appropriate enemy and music. New saves also preserve
the originating map, player position, and trigger, so victory after a fresh load
returns to map two. Old saves default to the Warden and remain supported.
Defeated triggers remain cleared for the current exploration session, following
the existing map-return behavior.

`test_second_encounter.gd` covers unique move IDs, damage/status counterplay,
lifesteal, healing, save migration/identity, both songs' circle limits across
their full loops, actual map-trigger entry, sprite/portrait/music selection,
practice round trips, live performance completion, MP3 loop continuity, and
victory returning to map two. It checks a route from the entrance with the actual
player collider, and plays Glance and Nightbloom through the live battle queue.
Its deterministic 80%-accuracy strategic player
wins in nine rounds; this is an initial balance check, not a substitute for playtesting.

The party enters this fight at stage two: Rowan has Downstroke and Iron Chorus;
Lyra has Spark. Maro, Lyra's healing, and Rowan's Rending Riff arrive in fight three.
Guard / Recover and the remaining strongest attacks unlock in the later area.
First-use lessons introduce Lyra and shielding here, then Maro in fight three.
See [PROGRESSION.md](PROGRESSION.md) for current unlocks, balance, and production
verification. Historical full-kit regressions use the original encounter in a
stage-four test fixture; their simulation figures do not describe the live fight.
