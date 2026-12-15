# Aurel, the Ashen King

The skeletal, burning-crowned Monster_7 becomes **Aurel, the Ashen King**.
Map 3 places `static_enemy_3` at (272, 48), at the northern end of the shoreline
path. Its trigger uses encounter ID `king`. It opens the same combat scene,
keeping the existing battlefield, UI, rhythm hosts, camera, and turn system.
The Monster_7 RTP Style SV Battler texture also supplies the turn-order portrait.
The sheet has the same 9 x 6, 64-pixel layout as the existing enemy actors.

## Royal fire moveset

| Round in six-round cycle | Move | Effect / response |
| --- | --- | --- |
| 1 | Ember Tithe | 40 raw damage to the living hero with most MP; drains up to 4 MP if they lose HP and survive. Full shielding prevents the drain. |
| 2 | Grave Edict | 28 raw damage to everyone; HP damage applies -3 DEX for two full rounds. Shields block the slow; rally helps restore initiative. |
| 3 | Raise the Pyre | No damage this turn. Stores Royal Pyre for the next enemy response and leaves Aurel exposed to +25% direct damage during the intervening player actions. |
| 4 | Royal Pyre | Releases the stored 68-power party attack. Prepare Iron Chorus, heal, or exploit the opening to finish him. Clears charge and ages the opening. |
| 5 | Scepter Strike | 44 raw damage to the living hero with most HP. |
| 6 | Grave Edict | A lighter party hit before the cycle repeats. |

Damage passes through defense and shields. At 30% HP or below, Fury raises raw
attack power by 15%. He has 1350 HP, 12 DEF, 10 resistance, and 11 DEX.

Unlike the Warden's simple solo tutorial or Vesper's marks/lifesteal/recovery,
Aurel pressures MP and turn order, then offers an opening before a telegraphed
blast. He does not use hexes, lifesteal, self-healing, or shield shattering.
The intent display, charge icon/tooltip, and charge popup identify Royal Pyre.

Charge effects remain in the shared enemy rules. `self_expose` is an optional
move property; legacy charge resources default to zero. Releasing a profile's
charged attack clears charge generically, preserving the older Cataclysm rules.
A stagger delays an already stored release. Killing him before the release
prevents it, including lingering-damage kills.

## Insidia music and maps

`beatmaps/king_song.tres` selects `2-08 295 - Insidia (Battle Loop).mp3` and three
full-track charts. Each includes simple, standard, and advanced layers.
The measured 128.026-second file and repeated percussion onsets support a
**90 BPM, 192-beat / 48-bar grid**, with a 0.026-second leading offset. This is a
half-time playable grid relative to the eighth-note pulse at 180 BPM. Playback
pitch remains unchanged. The native MP3 loop length remains the clock period;
selection resets to that period so the small file padding does not accumulate
phase drift over repeated loops.

The chart generator now supports `king`. Existing Warden/Vesper charts regenerate
unchanged; Insidia uses a different pattern/lane/path phase. Simple/standard
skills select four beats, advanced eight. Keyboard tiers add offbeats, chords,
and holds. CircleStrike stays at three simple targets per bar, at most one per
beat for higher tiers, with the existing 0.5-second / 220-pixel safety limits.
Hit-sample volume remains -16 dB.

These are deterministic rhythmic arrangements, not melody transcriptions.
Tempo/offset are inferred from the supplied audio rather than publisher timing
metadata. The full set of phase/tier tests verifies grid alignment, chronological
perfect scoring, hold bounds, variation, immutability, and relaxed circle limits,
including crossing the loop seam. A listening/playtest pass is still worthwhile
for musical phrasing and hardware latency calibration. All music-clock,
countdown, pause, and save/restart limitations in beatmaps/README.md still apply.

## Flow and progression

Victory clears only map 3's marker and returns to the captured player position.
Defeat/retry leaves the marker uncleared. A standalone third combat scene falls
back to map 3 on victory. Existing travel between maps 1, 2, and 3 remains gated
by the previous boss. No fourth map or exit has been invented.

See PROGRESSION.md for the new join/skill table, simulations, and save migration.

Verification completed with Godot 4.7.2: all 28 test suites passed, including
3,533 third-encounter checks, 92 progression/tutorial checks, and 40 map-flow checks.
