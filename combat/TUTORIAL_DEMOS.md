# Animated tutorial examples

First-use popups now include short silent looping animations drawn by
`ui/tutorial_demo.gd`. These are live diagrams rather than encoded videos: they
stay sharp, use current keybindings and the actual guitar fret mask, and require
no video codec or additional audio track.

Examples show guitar travel and strumming, piano presses, alternating chord/hold
lessons, aimed circle hits, shields, healing, MP recovery, music-effect reading
time, and the Joint Finale meter/relay. The captions label them as looping
examples. Each card resets the demonstration clock. Animations use an isolated
UI clock while gameplay is paused; they cannot create notes, score hits, spend
resources, or change the battle song clock. Hidden examples stop updating.

Tutorial text now gives brief skill descriptions. Exact costs, damage, healing,
and Perfect bonuses remain in the gameplay menus. Card sizing follows the same
1200 x 800 design scale as the battle interface and shrinks when needed to fit.
Click-away controls, completed-lesson flags, cancellation, and save behavior are
retained. BGM continues quietly; the real song segment is selected after the
rhythm lesson is dismissed.

Validation on Godot 4.7.2: tutorial demos (84 checks), tutorial music (14),
progression (93), final encounter (4,877), lab/guide (67), and shell (48) passed.
The demo suite was rerun after the final scaling adjustment. Rendered popups were
inspected for rhythm modes, advanced piano, skills, effects, and Joint Finale.
