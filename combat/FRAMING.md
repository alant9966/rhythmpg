# Combat framing

The 1200 x 800 combat composition fits uniformly inside the viewport. A dedicated
screen-space frame covers excess left/right space with static, dimmed forest crops; tall
windows also receive top/bottom strips. The frame is independent of camera pan,
shake, character layering, rhythm dimming, and HUD fades. Its CanvasLayer (80)
stays above battle visuals and below pause/tutorial overlays. Margins are
recalculated when the window changes size. The previous viewport-filling static
forest TextureRect is removed. The strips sample the resting backdrop at a fixed
scale, with mirrored edges filling wider margins, and never follow battlefield zoom.

The battlefield's single painted background now covers the entire composition
height, including the area beneath the planning UI. It uses uniform cover scaling
with centered cropping and a small overscan margin for shake. The existing focus
overscan then expands this same image during rhythm framing.

The HUD fades immediately alongside zoom-in (a gradual 0.45 seconds by default), and notes
remain hidden until the 1.1-second camera transition finishes. On return, the
camera starts moving immediately and the HUD fades in during its final 0.25
seconds. Joint handoffs retain their continuous zoom and hidden HUD. Restart and
pause continue to restore/freeze the same presentation state.

Validation on Godot 4.7.2: eight targeted suites passed, including presentation,
menu layout, components, progression, final encounter, tutorial music, tutorial
demos, and the new framing suite (now 114 checks). Geometry checks cover widescreen,
ultrawide, standard, and portrait windows, all three focused heroes, and shake.
Rendered planning, early fade, focused play, joint handoff, return, and ultrawide
views were inspected. The subsequent static-forest revision was checked with the
framing, presentation, and menu suites; rendered margin pixels retain forest detail
and remain identical before and during focus.
