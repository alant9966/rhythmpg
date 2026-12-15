# Playtest adjustments

- Exploration music is 4 dB louder (-12 dB). One autoload-owned, native-looping
  WAV player survives map changes. Map music components request playback without
  restarting it. Combat/practice suspend exploration audio; returning resumes
  its previous position. Scene gaps between maps do not stop playback.
- Warden BGM gains 4 dB in planning and performances, retaining the existing
  2 dB performance reduction and 10 dB tutorial duck. Later boss music is unchanged.
- Shared rhythm hit samples drop from -16 to -21 dB in combat and practice.
- HP/MP numbers end 22 logical pixels inside the selected card border, instead
  of 4. Selected-action text is removed from all character cards; the queue and
  resolution history remain available through the existing combat interface.
- Crimson Executioner's combat sheet playback is 65% of its former speed; its
  map idle animation cycles at 3 rather than 5 frames per second. Aurel retains
  normal combat speed and 5 fps on the map (corrected enemy reference).
- Maro song charts now have four simple targets and five standard/advanced targets
  per four beats. Higher tiers have exclusive heads so rests/spacing survive.
  Practice has twenty targets over four bars. Standalone combat also uses denser
  patterns. Shared minimum spacing is now 0.4 seconds, with wider paths (0.8
  spread), retaining 44-pixel circles and the 220-pixel maximum jump. Baseline
  approach stays 1.5 seconds; music statuses still scale it. This supersedes the
  earlier easier-circle density limits at the user's request.
- Joint Finale uses dedicated Bloodlust challenge charts: four beats per mode,
  rather than eight. Guitar uses ten varied strums per bar with repeated
  directions and quarter-beat pickups; piano adds frequent chords without hold
  tails; circles use six targets per bar while respecting the 0.4-second limit.
- After the initial focus/countdown, the joint camera hands off between heroes
  in 0.18 seconds, keeping zoom, backdrop, and hidden HUD intact. Subsequent
  modes use a 0.35-second preparation plus full approach time. Only the final
  segment zooms out. Each segment still selects from the current audible song
  position. Scores, party charge, damage, status consumption, and restart
  cancellation retain their existing behavior.

Run the normal generator to reproduce all regular and joint charts. No song
playback speed is changed. Tests cover perfect scoring through loop seams,
short joint profiles and hidden-HUD handoffs, persistent map music identity and
position, volume restoration after tutorials, and the surrounding combat flow.

Verification on Godot 4.7.2: all 31 test suites passed. The updated final-fight
suite includes 4,877 checks; the music/encounter suite checks continuity across
all three maps. Chart regeneration is deterministic.
