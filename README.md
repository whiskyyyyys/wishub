# WISHUB

Encrypted panel payload for Hutan [Voice Chat] (PlaceId 17577256698).

## Place lock

- The payload refuses to load outside Hutan (PlaceId `17577256698`).
- On another place it cleans up any previous Hutan instance, logs a warning,
  shows a transient refusal toast that auto-destroys after 5 seconds, and
  returns before creating the panel, mic HUD, API or any animation/action.

## Use in executor

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/whiskyyyyys/wishub/main/loader.lua"))()
```

Or paste the contents of `loader.lua` straight into the executor.

## Files

- `loader.lua` - fetches, decrypts and runs the payload.
- `wishub.enc` - encrypted panel (base64 of a keyed byte stream). No plaintext source in this repo.

## Keys

- F2 / tap floating W: panel
- F6 ESP / F7 speed / F8 fly / F9 BYPASS MIC

## Troll tab

- Every troll control starts OFF and runs only after you click it.
- `JERK LOOP` loops the clipped jerk segment from public tool assets:
  R15 `698251653` (0.58-0.72), R6 `72042024` (0.5-0.9) plus `168268306`
  pinned at 1.0. `JERK SPEED` scales playback from 30% to 300% (R15 base
  0.7, R6 base 0.65). The asset IDs and frame windows come from public FE
  jerk tools; live playback inside Hutan is not verified. If an asset is
  unavailable the mode stays silent and turning it OFF restores cleanly.
- `SYNC EMOTE (NEARBY)` copies the nearest nearby player's active Roblox
  emote (a Core-priority animation track that is not a default locomotion
  or tool animation) within `SYNC RADIUS` and replays the same asset on the
  local character with Action2 priority. It follows emote changes and stops
  when the nearby player stops, leaves range, or dies. `SYNC RADIUS` is
  5-80 studs (default 30).
- `SPAM EMOTE` cycles default emote names (`Dance`, `Cheer`, `Laugh`,
  `Point`, `Wave`) through `PlayEmoteAsync` on a 0.55 s interval.
- The three modes are mutually exclusive. Turning one ON turns the other two
  OFF. Turning it OFF, `PANIC - ALL OFF`, or unloading stops all tracks.
  The TROLL tab sits between MOVEMENT and MIC and stays in the mobile tab bar.

## Bypass mic

- MIC tab has one switch: `BYPASS MIC`.
- Turning it ON unmutes the mic, runs the voice bypass, hides Roblox's own
  mic control and shows a draggable floating mic-shaped HUD.
- Tap the HUD (or press F9) to mute/unmute while the bypass stays armed.
- Turning `BYPASS MIC` OFF, PANIC, or unloading restores Roblox's mic control,
  voice handlers and the previous pause state.
- The HUD and panel stay inside the viewport when dragged.

## Device support

- Phone and tablet: compact layout with horizontal tabs, viewport-sized panel,
  larger touch rows, full-row toggles, and draggable W reopen button.
- Minimize (-) or close collapses the panel into a round gradient-ring W
  badge; drag it anywhere and tap it to reopen the full panel.
- Sliders lock page scrolling while dragged; touch buttons get press feedback.
- Panel and W badge stay clamped inside the viewport.
- NEMPEL tracks with BodyVelocity + BodyGyro (gain 55 + target-velocity
  feedforward, snap above 12 studs) so it stays glued, replicates the motion to
  other players, survives respawns of either character, and restores
  collision/anchor/Humanoid state when released or unloaded.
