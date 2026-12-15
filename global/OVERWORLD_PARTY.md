# Overworld party

Maps receive a scene-owned PartyFollowers component after the player return
position is restored. Lyra appears when her post-Warden conversation starts;
Maro appears when his post-Vesper conversation starts. Existing story flags,
cleared encounters, and later-map progression retain the joined members when
entering another zone or returning from combat, including loaded battle saves.

Both characters use their matching four-direction walking sprites from chars_1.
They follow Rowan's sampled path at 26-pixel intervals, including bends, rather
than chasing his current position across corners. They stop and retain their
facing when Rowan stops. Map loads and large position changes reset the trail.
Initial positions use nearby collision-checked segments to form a close group.

Followers are visual AnimatedSprite2D nodes with no collision bodies or encounter
signals. They cannot block Rowan, activate exits, or start fights. Their draw
order uses the maps' existing Y-sort group, including tree canopies and Rowan.
The follower container enables nested Y sorting; no elevated Z layer overrides
scenery occlusion. All following and
walking animation pauses with gameplay.

Recruiting dialogue refreshes the map formation before freezing it. Dialogue
uses a slightly enlarged camera view with its full rectangle constrained to the
map bounds, avoiding exposed background edges. It restores the previous camera
offset and zoom on dismissal. The portrait and existing dialogue
timing/input behavior remain unchanged.

Validation covers membership on all maps, recruitment during dialogue, close
spacing, path corners, stopping, teleports, and non-physical followers. Story,
map travel, final encounter, and victory-return suites also pass. A rendered
recruitment scene was inspected with all three characters visible in the world.
