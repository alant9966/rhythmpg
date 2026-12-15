# Demo dialogue

The Story autoload presents the supplied dialogue verbatim at the beginning of
map one and after each of the four boss victories. Victory dialogue begins on
the returning map after the defeated trigger is removed and player position is
restored. Defeat never schedules a story scene. The first victory introduces
Lyra, the second introduces Maro, and existing combat unlocks remain unchanged.

The bottom dialogue box includes the speaker's name, an enlarged pixel sprite
overlapping its left/top edge, and a page counter. Text reveals at 35 characters
per second. Clicking, Enter, or Space first reveals the current line and then
advances on a separate press. Inputs are consumed so they cannot select commands
or move the player underneath the conversation.

Movement and encounters freeze through the shared modal pause system while
exploration music continues at reduced volume. Completion restores the original
audio volume. Each conversation is remembered for the session; combat saves
include validated `story_seen` flags, while older saves default to none.

After Rowan's final interrupted line, a full-screen thank-you message ends the
demo. Exploration remains frozen, with an explicit Exit demo button. Dialogue
and ending backgrounds cover wide viewport margins as well as the design canvas.

Existing isolated gameplay tests explicitly disable Story so narrative pauses
do not mask mechanics regressions. The dedicated story integration test keeps it
enabled and checks typewriter/click behavior, every real victory/return, music,
movement blocking, replay prevention, save flags, and the terminal end screen.
The character boxes and ending are also inspected in a rendered viewport.

Validation on Godot 4.7.2: all 38 suites passed. The dedicated narrative suite
contains 31 checks, including save-flag validation and all four victory scenes.
