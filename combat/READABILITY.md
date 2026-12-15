# Combat readability

Damage numbers use a compact bold font at 28 px (32 px initial pop), with thick
6 px dark outlines and a soft shadow. Floating damage, secondary text, and status
announcements have no backing plates. Text lingers for 1.9 seconds, stays spaced
apart, and is kept inside the viewport. Rhythm effects announce the affected hero, effect, duration in
performances, and a short explanation. Support skills report grants, refreshes,
and cleanses, including changes that previously had no visible announcement.
Simultaneous cleanse/protection messages combine into one notice per hero.

Party cards use distinct music-effect abbreviations with duration counters and
hover explanations. During a performance, compact 312 x 38 px entries in the upper-right beside the
playfield list that hero's active effects and their actual gameplay impact.
Green/coral accents distinguish beneficial and harmful effects. These changes
do not alter note timing, effect duration, or music playback.

Skill, item, stat, and equipment descriptions share a title/category hierarchy,
a concise description, and consistently spaced mechanical details with colon-separated
labels and values. Existing
preview-only equipment and placeholder-stat limitations remain explicit.

Aurel's original animation speed is restored. Crimson Executioner now plays its
custom combat sheet at 65% speed and its map idle at 3 fps instead of 5.

Validation includes rendered battle/menu inspections and an automated readability
suite checking recipient-specific announcements, cleansing, active-effect data,
badge labels, description clipping, cleanup, and both enemies' animation speeds.

All 33 suites passed on Godot 4.7.2. The readability suite contains 73 checks;
status and presentation suites were rerun after the final duration-notice fix.

The follow-up compact-text and panel revision passed the readability, battle-menu,
and rhythm-UI suites (142 checks) and was inspected in a rendered viewport.
