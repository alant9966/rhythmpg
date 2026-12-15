# Combat presentation polish

The main presentation gaps were identical impact sounds, little anticipation
before enemy attacks, minimal feedback from support/defensive actions, overlapping
floating labels, and a joint-impact shake immediately overwritten by the normal
hit shake. This pass strengthens those points without changing battle rules.

## Feedback hierarchy

- Guitar strikes add directional slash sparks; piano magic adds blue shock rings;
  Flame Sonata sends rising warm embers; drums add cyan lightning and impact rays.
- MP attacks have larger accents than basic attacks. Perfect hits add a gold
  secondary burst and a crisp harmonic accent, with a stronger bounded camera kick.
- Joint Finale retains the three-character beam effect and now keeps its strongest
  camera impulse instead of replacing it with the ordinary-hit shake.
- Enemy attacks gather an inward particle ring and a short rising sound before
  impact. Charged attacks have a larger crimson tell. Heavy executions keep their
  distinctive party-wide treatment.
- Shield grants/blocks send blue ripples. Full enemy barriers use metallic block
  feedback instead of ordinary damage audio. Shield breaks shed larger shards.
  Perfectly guarded party attacks play one shared block accent, avoiding a threefold
  volume spike from identical stacked sounds.
- Heals and Rally produce rising recovery rays and a soft ascending chime. Stagger
  receives a short electric accent. Hit actors recoil briefly and settle back to
  their authored ground position.
- Damage numbers pop in, then settle; nearby status/absorb labels stack vertically.

## Audio

Eight original synthesized PCM sweeteners live in `audio/combat_fx`. Reproduce
them with `python tools/generate_combat_sfx.py`. They use short attack/release
envelopes, normalized 0.65 peaks, and deterministic recipes for strike, magic,
thunder, guard, heal, charge, critical, and finale. Physical accents vary pitch
slightly to reduce repetition; tonal accents and music stay at their original pitch.

Combat uses a six-voice pool. Ordinary accents play at -20 dB, with emphasized
attacks capped at -16 dB before the source peak headroom. This replaces the
old generic -9 dB impact playback. Rhythm note samples remain at the quieter
-21 dB level from the previous playtest pass. BGM gain, song clocks, musical
phrasing, and tutorial ducking are unchanged. These synthetic cues can be swapped
for recorded or designed samples later without changing the presentation API.

## Timing and readability

The added effects are aftermath or windup feedback during action resolution,
not extra layers over playable notes. They use local animation and small camera
motion; there is no global time slowdown or hit-stop that could drift the BGM.
Procedural accents have a short 0.65-second lifetime and bounded particle/node
counts. Joint/execution screen washes retain their existing low-opacity single
pulse; this pass does not add repeated full-screen flashes.

Restart clears procedural/atlas sprites, cancels recoil tweens, resets the camera,
and stops combat-accent tails. Gameplay pause freezes effects and sound. Every
sound/effect remains scene-owned. The procedural render was inspected in a real
Godot viewport; tests verify cleanup, polyphony/gain limits, unchanged BGM,
pause behavior, readable popup stacking, and the existing combat/song flows.

Verification: all 32 test suites passed on Godot 4.7.2. The new combat-polish
suite checks defensive poses, effect lifetimes, audio limits, pause, and cleanup;
a real OpenGL viewport render was also reviewed. Sound regeneration is deterministic.
