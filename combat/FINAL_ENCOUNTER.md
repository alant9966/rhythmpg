# The Crimson Executioner

The temporary final encounter is `static_enemy_4` at (328, 28) on map three,
behind Aurel. Both the trigger and EncounterFlow reject entry until Aurel's
`static_enemy_3` marker is defeated. Victory returns to map three and clears
only the final marker, preserving Aurel's cleared state. No fourth map or
ending scene has been added. Retry keeps this enemy and resets battle resources.

The shared battle scene uses `executioner_sideview_sheet.png`. This is a 12 x 6
sheet with 96-pixel cells, not the earlier enemies' 9 x 6 sheets. Its custom
animation branch uses eight idle frames, ten casting/attack frames, twelve heavy
attack frames, four hurt frames, and six defeat frames; unused cells stay hidden.
The portrait, scale, orientation, and feet alignment are configured separately.

## Moves and counters

The boss has 2400 HP, 14 DEF, 12 resistance, and 11 DEX. All characters have
all skills, including Guard / Recover. Below or at 25% HP, attacks gain 15% power.

| Round in cycle | Move | Counterplay |
| --- | --- | --- |
| 1 | Iron Toll: 34 power to everyone, 2 MP drain on surviving HP damage | Shields prevent the drain. |
| 2 | Reap the Weak: 42 power to lowest HP percentage; +20 below half health | Heal the announced target, shield, or Guard before it lands. |
| 3 | Death Warrant: announces the next blast, exposing the boss to +25% damage | Prepare party defenses or exploit the opening. |
| 4 | Final Sentence: 76 power to everyone, costing the boss 60 recoil HP | Guard blocks/reduces it; shields absorb it; perfect Thunder Roll delays a stored blast. |
| 5 | Chain Breaker: 48 power to highest-HP ally, destroying shields unless guarding | Guard preserves the shield and reduces the hit. |
| 6 | Iron Respite: a 70 HP barrier instead of an attack | Recover resources, burn through the barrier, or shatter it with Joint Finale. |

All damage goes through normal defense and Guard/shield rules. A lethal burn
prevents the enemy action. Recoil can end the encounter. Final Sentence adds a
crimson burst, beams, and a stronger camera impact. Joint Finale combines three
impact colors and beams from all three heroes. These short-lived effects are
cleared on restart/cancel and use a single low-opacity pulse, not rapid flashes.

## Joint Finale

In the final encounter, every MP actually paid for a character skill fills a
shared meter, capped at **30**. Missed skills still pay MP and charge it. Enemy
MP drain, passive recovery, Rally MP gains, items, and Guard do not add charge.
It starts empty on retry. Combat saves/checkpoints preserve it.

Rowan's main menu replaces Equipment with **Joint Finale**, showing `charge / 30`.
Equipment remains inspectable in earlier fights. At full charge and with all
three heroes standing, choose it as Rowan's action while planning the round.
Lyra and Maro retain their ordinary planned actions. The skill does not spend
additional MP. Its three-part performance is an advanced **guitar -> piano ->
CircleStrike relay**, with the camera following each character. It combines the
modes sequentially so their controls remain readable; it does not overlay all
three input systems at once. Every part selects a fresh synced Bloodlust window.

The three accuracy scores are averaged. The result deals up to **500 damage**,
shatters the enemy barrier on a successful hit, and staggers at 100%. A zero
average has no effect. The meter is consumed once at resolution, even on a miss.
The UI rechecks readiness and living allies before execution. Restart cancels
old callbacks. Mid-performance saves use the existing planning checkpoint,
rather than storing an unfinished relay; loading restarts music as before.

## Bloodlust charts

The approximately 76.0686-second file supports a **132.5 BPM pulse**, mapped at
**66.25 BPM half-time, 84 playable beats / 21 bars**. Percussion onset intervals
support this inferred grid; publisher tempo metadata is unavailable. Loop
selection resets on the actual MP3 length, avoiding accumulated phase drift.
Tempo and offset still benefit from a listening pass and device calibration.

All three instruments have simple/standard/advanced layers over the full song.
Simple keyboard phrases vary quarter/offbeat placement and include occasional
three-note breathing bars. Higher piano layers add chords, offbeats, and holds.
Advanced guitar alternates slower strums with quarter-beat pickups, repeated
ups/downs, and varied rests. Final circle phrases vary intervals and occasionally
omit a note for breathing space. They retain the 0.5-second minimum interval,
220-pixel maximum jump, large targets, and full approach time; they stay easier
than the keyboard modes. These are rhythmic arrangements, not transcriptions.

## Balance and verification

A deterministic strategic player uses limited potions, healing, Guard against
charges, damage skills, Rally, and Joint Finale. It wins with the actual action
queue and accuracy scaling:

| Accuracy | Rounds | Remaining party HP total |
| --- | --- | --- |
| 50% | 19 | 178 |
| 65% | 15 | 232 |
| 80% | 12 | 332 |
| 100% | 5 | 411 |

These are examples, not guarantees for every strategy. Low accuracy produces
long fights, especially with a three-part joint performance. Perfect effects
remain powerful: burn, expose, stagger, and MP recovery reward mastery. Human
playtesting is still useful for fight length and musical phrasing.

`tests/test_final_encounter.gd` covers all chart tiers/phases, chronological
perfect scoring, circle intervals, MP accounting, meter saves/consumption,
readiness, full unlocks, damage/counters, the actual three-mode advanced relay,
map gating and physical reachability, custom sprite selection, retry, music
looping, save return context, and final victory persistence.

Verification on Godot 4.7.2: all 29 test suites passed. The final-encounter
suite completed 3,623 checks, including its live relay, heavy VFX, and MP3 loop.

Joint pacing update: each mode now uses a dedicated four-beat challenge, with
a quick camera handoff at the existing zoom. See [PLAYTEST_POLISH.md](PLAYTEST_POLISH.md).
