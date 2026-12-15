# Song-synchronized combat beatmaps

The Warden uses `warden_song.tres`; Vesper uses `witch_song.tres`; Aurel uses
`king_song.tres` (Insidia: 90 BPM, 192 beats, 0.026-second offset). Each has
three full-song charts, one for guitar, piano, and timpani. Skill use selects a future slice of the same chart
at the BGM's current position. Music keeps playing throughout planning, camera
transitions, preparation, performances, and action resolution.

## Timing and selection

- `BattleAudio.song_time()` is the common clock. It uses BGM playback position,
  time since the last mix, and output latency, clamps small backward jitter,
  and unwraps native audio loops. The pause menu freezes this clock and the music. Tutorials keep the music/clock
  running 10 dB quieter and defer note selection until their final card closes.
- The camera/HUD transition finishes before selection. The existing two-second
  countdown runs on that music clock. The window starts on the first whole beat
  with enough approach time after the countdown (1.45 seconds for guitar,
  1.15 for piano, 1.5 for timpani, plus calibration allowance).
- Each note stores its absolute song time and its time relative to the end of
  the countdown. Drawing, input judgment, misses, holds, and completion all use
  this relative BGM clock. No extra backing track or silent timing stream plays.
- Simple and standard skills select four beats; advanced skills select eight.
  Simple uses difficulty-0 heads without holds, standard includes difficulty-1
  heads, chords and holds. Advanced uses its eligible heads, with separate guitar
  phrases replacing the lower-tier strums. The Warden uses **110 BPM**; Vesper uses Leviathan at **90 BPM**.
  Skill-specific guitar fret masks and existing judgment/accuracy rules remain.
- Only note heads inside the slice are included. A hold that started before the
  slice is omitted; a tail crossing its end is shortened. The opening is a single
  head, and circle targets are arranged to prevent simultaneous overlap.
- Windows may cross the loop and keep playing normally. Notes are placed using
  the actual audio length on each repetition, rather than accumulating rounded BPM
  timing forever. Scoring waits for the final judgment/hold to resolve.

## Editing

Open `warden_song.tres`, `witch_song.tres`, or `king_song.tres` in Godot to edit BPM, beat offset in seconds, loop beat
count, and the three chart references. Each enemy profile selects its matching
song and the shared scene configures `Audio/BattleMusic` before playback.
The audio node duplicates the selected stream at runtime to enable whole-file native WAV/MP3 looping without changing practice music.

Each chart is an editable `.tres` resource with an ordered `notes` array:

| Field | Meaning |
| --- | --- |
| `beat` | Beat within this song loop; fractional beats are allowed. |
| `difficulty` | Minimum tier: 0 simple, 1 standard, 2 advanced. |
| `max_difficulty` | Optional maximum tier (default 2). Guitar uses 1 for lower-tier heads and separate difficulty-2 phrases, allowing advanced rests. |
| `mask` | Piano lane bit (1, 2, 4, 8); guitar is replaced by the skill's fret shape. |
| `direction` | Guitar downstroke +1, upstroke -1. |
| `hold_beats` | Piano sustain in beats; omitted means a tap. |
| `position` | Timpani target in normalized playfield coordinates. |

Keep entries ordered by beat, provide playable heads throughout each four-beat
window at every tier, and keep note heads inside the audio loop. Avoid overlapping holds on the same
piano lane. New songs need their own matching charts; swapping only the BGM
does not create a matching map. Tempo changes within a song would require a
tempo map; this implementation assumes constant BPM and a whole-file loop.

`python tools/generate_song_beatmaps.py` reproduces both encounters' arrangements.
It overwrites all six chart files, so edit either the generator or the charts
deliberately. Runtime loads the saved charts and does not generate random notes.

## Significant issues and limits

1. **Source timing:** the supplied WAV is 3,078,912 frames at 44,100 Hz, or
   69.8165986 seconds. This is consistent with 128 beats / 32 bars at 110 BPM
   (69.8181818 seconds). Waveform onset checks support the 110 BPM grid with
   beat zero at the file start. This is inferred timing, not composer-provided
   metadata; final musical alignment should be checked by ear. Adjust
   `beat_offset_seconds` for a consistent onset offset, and BPM for accumulating
   drift. The approximately 1.58 ms loop-length difference is handled at every
   wrap, without changing the music's pitch or speed.
2. **Chart authorship:** these are distinct full-song rhythmic arrangements,
   built from varied bar/section patterns on the beat grid. They are not automatic
   melody transcriptions. A manual musical pass can match accents, rests, fills,
   and sections more closely. Fixed slicing can revisit the same phrase; it
   deliberately does not guarantee a unique pattern on every skill use.
3. **Audio continuity:** the previous `finished -> play` loop could add a
   frame-sized gap. Combat now uses native whole-file WAV/MP3 looping. The transport
   assumes normal-speed playback and no arbitrary external seeks/restarts during
   a performance. It detects loops by sampling wrapped playback each frame;
   it must sample at least once per half loop (about 34.9 seconds for this track)
   to unwrap time reliably. Longer main-thread stalls can lose a loop count.
   Ordinary frame stalls still recover song phase.
4. **Hardware latency:** output latency is compensated; Bluetooth, display/input
   latency, or driver estimates may still need the existing timing calibration.
5. **Save/load and practice:** save/load still restores the planning checkpoint
   and restarts scene music. It does not restore a partly played chart or song
   position. Rhythm Lab and independently instantiated overlays retain their
   existing teaching/test charts; all three boss encounters use song slices.
6. **Duration:** in the Warden fight, preparation plus a full reading window makes basic performances
   about 5.3–6.2 seconds and advanced performances about 7.5–8.4 seconds after
   the reveal, depending on instrument and song phase. Leviathan's 90 BPM grid
   takes about 5.8-6.9 seconds for four beats and 8.5-9.6 for eight. This preserves fair note
   visibility while the BGM continues; it is longer than the old short phrases.

## Verification

Run `godot --headless --path . --script tests/test_song_beatmaps.gd`.
It checks all three instruments and tiers across 260 song phases, loop seams,
calibration, chronological perfect scoring, bounded holds, circle separation,
immutable source charts, reveal-time selection, countdown timing, and actual
native audio loops with global pause/resume. Existing combat and practice tests
cover the surrounding gameplay.

Audio clock reference: [Godot audio synchronization documentation](https://docs.godotengine.org/en/stable/tutorials/audio/sync_with_audio.html).

## CircleStrike mapping baseline

CircleStrike deliberately stays easier than the keyboard games. All three songs use
three simple circles per bar and at most one circle per beat for higher tiers.
`rhythm/circle_mapping.gd` additionally enforces a 0.5-second minimum interval,
220-pixel maximum cursor jump, and compact paths in every live host, including
practice. Targets have radius 44 and a 1.5-second approach. Preserve this baseline
in future song maps; see `AGENTS.md`. New hosts must apply the same shared policy.

Vesper's moves, Leviathan timing, MP3 loop support, and save behavior are described
in [SECOND_ENCOUNTER.md](../SECOND_ENCOUNTER.md).

Aurel and the full Insidia timing/mapping notes are documented in
[THIRD_ENCOUNTER.md](../THIRD_ENCOUNTER.md).

## Mapping variety update

Maro's simple song layer now averages three targets per four beats, up from two.
Standard/advanced retain at most one target per beat. A slightly wider master
path and shared 0.65 position spread add modest aiming movement across tiers,
including standalone combat and practice. The 0.5-second minimum spacing,
220-pixel maximum jump, 44-pixel radius, 1.5-second approach, and -16 dB hit sounds
remain unchanged. Practice now fills its four bars with 16 quarter-note targets
instead of losing close pairs to the interval limiter.

Advanced guitar uses six distinct phrases: slower downstrokes, upstroke pickups,
syncopated answers, short eighth-note runs, breathing gaps, and repeated ups/downs.
Music playback stays at its original tempo; note density creates the faster and
slower sections. Simple/standard guitar keep their existing heads and directions.
Advanced heads replace them using tier bounds, so deliberate rests survive and
there are no duplicate strums at the same onset. The existing eight-beat advanced
window mixes adjacent phrases, including across the song loop seam.

Edit `ADVANCED_GUITAR` in `tools/generate_song_beatmaps.py`, then run that script.
It writes both the full-song resources and `rhythm/advanced_strums.gd`, which the
standalone combat host shares. Piano charts and skill progression are unchanged.
Run `tests/test_mapping_variation.gd` for density, repeated-direction, pacing,
loop-boundary scoring, and practice/cursor-limit checks.

The final encounter uses `executioner_song.tres` and Bloodlust at 66.25 BPM
half-time. Its varied full-song layers and joint relay are described in
[FINAL_ENCOUNTER.md](../FINAL_ENCOUNTER.md).

The latest playtest notes supersede earlier circle density and volume values:
see [PLAYTEST_POLISH.md](../PLAYTEST_POLISH.md). Simple circles now use four
heads per bar, higher tiers five, with a 0.4-second minimum and -21 dB hit samples.
Joint Finale uses its own denser four-beat challenges and camera handoffs.
