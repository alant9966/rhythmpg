# Merge review: 22c8e09

The merge brought in the fourth area's terrain but did not connect it to encounter
flow. It also replaced newer generated Warden/Vesper charts with older data:
Vesper's guitar and both bosses' circle charts were effectively empty, Warden's
advanced guitar lost its varied patterns, and piano resources differed from the
current source. These charts were regenerated from the existing generator, which
retains the current difficulty tiers, timing, and circle spacing limits. All 15
regular/joint charts now exactly match their source.

Combat resource files rewritten during the merge were returned to their explicit
authored definitions rather than retaining editor-added UID references and omitted
default properties. This keeps encounter, equipment, rhythm-profile, song, sound,
and test-fixture data consistent with the known combat implementation.

Map three now has an exit in place of the temporary final-boss trigger, gated by
Aurel's defeat. Map four registers with the shared exploration/return system and
persistent world music. Crimson Executioner stands in the clearing at the end of
its authored path. Physics path checks verify reachability from the entrance.
The map whitelist and final-battle return/save validation now support map four;
older final-boss saves referring to the temporary map-three location remain valid.
Victory returns to the originating map and removes the cleared encounter.

Some regression tests still assumed Vesper's old position and the previous summed
camera/HUD return duration. They now use the relocated trigger and current return
timing. Additional assertions cover the map-four gate, travel, music, new save
origin, and legacy save acceptance. The authored terrain and relocated Vesper
placement were retained.

Validation uses all 36 Godot 4.7.2 suites, deterministic chart comparison, conflict
marker scanning, and inspection of the fourth map. Some pre-existing headless
shutdown runs report two ObjectDB instances after successful checks. One parallel
readability process exited with a Windows shutdown exception after passing its
checks; its isolated rerun completed normally.
