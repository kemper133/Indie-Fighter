# Training and combat controls (0.8.5)

After entering combat, restarting, rematching or resuming, release any held
attack/taunt buttons before pressing them again. Menu confirmation will not
accidentally trigger an attack. Held movement directions remain responsive.

## Training dummy and reset drills

Enter Training through the title and confirm both fighters. Training starts
with P2 human-controlled. **F2** cycles the dummy policy; **F3** selects a reset
setup; **F4** resets health, meter, stun, motion history and positions.

Dummy choices: P2 Human, Stand Still, Stand Guard, Low Guard, Crouch, Jump,
CPU Easy, CPU Normal and CPU Hard. Automatic modes replace only P2's input;
P1 stays under your control. Stand/low guard use ordinary directional blocking,
so low/overhead rules still apply. These are not invincibility or perfect-AI modes.

Reset choices: Centre, Close, Left Corner, Right Corner and Swap Sides.
For controller-only use, pause and select **DUMMY** or **RESET**, then use
left/right (or accept to cycle). **RESET & RESUME** applies the selected setup.
Choices persist through a pause/restart, but return to defaults on entering a
new combat scene. No persistent game preferences are changed by these choices.

The existing LP+LK reset chord remains available. Its direction chooses the
setup directly: neutral centre, down close, left/right the corresponding corner,
up swapped sides. Diagonals select the left/right corner. F3's selection applies
to F4 and the pause-menu reset, not to the chord. The reset chord works for either
human-controlled player. F4/menu reset injects a release tick then the reset
input, preventing a held chord from swallowing the request.

MP+MK toggles hit/hurt boxes; HP+HK exits to character selection during live
training only. The pause screen cannot be bypassed by the exit chord. On-screen
combat shortcuts reflect saved bindings. Training has no KO/timer win condition.

## Remap combat input

Open **Options > Combat Controls**. Choose the player, then a keyboard or
controller cell. Press the new input. Esc, Start or **Cancel capture** cancels
listening without changing the draft. Changes apply only after **Save & apply**;
Back offers a discard confirmation when there are unsaved changes.

- Keyboard: letters, digits, numpad digits, arrows, Space and common punctuation.
  Use one unmodified physical key. Esc, Enter, Tab, modifiers, function/system
  keys remain reserved. Bindings describe physical positions, not typed text.
- Controller: standard face buttons, shoulders, stick clicks, View, D-pad
  buttons and LT/RT triggers. Use the selected player's controller. Start/Guide
  are reserved. Left-stick movement remains available at a 0.5 deadzone.
- One key cannot be assigned to two combat actions, including across players.
  Each controller input can be assigned once per player. Conflicts are rejected,
  not silently swapped; use an unused temporary input when rearranging bindings.
- **Restore defaults** changes the draft for both players. Save to keep it.
- Menus and character selection retain their original controls. Remapping
  combat LP to B, for example, cannot make character selection inaccessible.

Mappings are local in `%APPDATA%\Godot\app_userdata\Indie Fighter\combat_bindings.cfg`.
Saving uses a temporary file and replacement; a save failure leaves the active
map unchanged. Invalid saved profiles fall back to defaults with a warning on
the controls screen, without rewriting the invalid file automatically. Audio,
fullscreen and CPU preferences remain in their separate existing file.

## Limits and determinism

Device assignment remains Godot controller 0 to P1 and 1 to P2. This screen
does not reassign devices, calibrate arbitrary raw axes or add controller drivers.
Physical hotplug/fightstick testing is still required. Synthesized event tests
cannot certify your particular controller. Auto-dummy P2 does not require a
connected P2 pad; loss of a human-controlled participant's pad still pauses.

Only resolved direction/button frames enter simulation and recording. Training
dummy configuration and remap drafts are local input-source settings, not hidden
simulation state. Directional resets are encoded in the recorded reset input.
Snapshot schema stays 7; training reset behaviour changed in 0.8.4, so older
training recordings containing directional resets may fail verification. Normal
Versus/Exhibition move data and balance are unchanged.
