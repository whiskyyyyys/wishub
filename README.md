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
- F6 ESP / F7 speed / F8 fly / F9 mic mute/unmute

## Troll tab

- Every troll control starts OFF and runs only after you click it.
- `JERK LOOP` loops the clipped jerk segment from public tool assets:
  R15 `698251653` (0.58-0.72), R6 `72042024` (0.5-0.9) plus `168268306`
  pinned at 1.0. `JERK SPEED` scales playback from 30% to 300% (R15 base
  0.7, R6 base 0.65). The asset IDs and frame windows come from public FE
  jerk tools; live playback inside Hutan is not verified. If an asset is
  unavailable the mode stays silent and turning it OFF restores cleanly.
- JERK hand sliders: `TANGAN X (KIRI/KANAN)`, `TANGAN Y (ATAS/BAWAH)`,
  `TANGAN Z (MAJU/MUNDUR)` (-2..2 studs, 0.1 step) and `PUTAR TANGAN`
  (-180..180 deg, 5 deg step) offset both shoulder Motor6D `C0` joints in
  torso space on top of the jerk animation, live while jerking, and are
  re-applied every `RenderStepped` so a game script that resets shoulder `C0`
  each frame cannot wipe the offset. Slider rows take a mouse or touch drag
  anywhere on the row. Turning JERK OFF, PANIC, or unloading restores the
  saved original `C0`. API: `getgenv().__HutanCheat.jerkHand(x, y, z, rot)`
  sets/returns the offsets.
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

- MIC tab uses the earlier 3-control layout that worked, all mouse + touch:
  - `VC BYPASS ENGINE`: arms the bypass engine. `leaveVoice` -> wait (LEAVE
    WAIT) -> strip outer `StateChanged` handlers from `STRIP FROM CONN` (default
    7) upward plus every `LocalPlayerModerated` enforcer -> wait -> `joinVoice`,
    then re-publishes live once `Joined` when the mic is not muted.
  - `MICROPHONE (CUSTOM)`: its own `PublishPause` switch, independent of the
    engine. ON unmutes and auto-shows the floating HUD; OFF mutes.
  - `MIC HUD (FLOAT)`: draggable `MIC LIVE` / `MIC MUTED` pill, rebuilt by a
    2 s watchdog if destroyed.
- Also on the MIC page: `LEAVE WAIT` and `STRIP FROM CONN` sliders, `RUN BYPASS
  NOW`, `RESTORE VOICE HANDLERS`, and `PRINT VOICE DIAGNOSTICS` buttons, plus a
  live STATE / ENGINE / MIC / STRIP / MOD status block.
- While the floating HUD is shown, Roblox's native topbar mic control is
  detached from the GUI tree (not merely `Visible = false`) so the topbar
  collapses and leaves no empty pill/slot; hiding the HUD, PANIC, or UNLOAD
  reattaches it in its original parent.
- Overhead speaking UI is never touched: anything inside a `BillboardGui` /
  `SurfaceGui` or under `ExperienceChat` / `BubbleChat` / `VoiceBubble` /
  `VoiceIndicator` (including mic-named icons) is skipped, so the speaker
  indicator above players' heads stays visible to show who is talking.
- The HUD pill and F9 toggle the mic mute/unmute directly and never disarm the
  bypass engine.
- While the engine is armed, `Ended`/`Failed`, a fresh `LocalPlayerModerated`
  signal, or the 2 s watchdog (`Ended`/`Failed`/`Idle`) re-runs the bypass with
  no retry cap.
- Turning `VC BYPASS ENGINE` OFF, PANIC, or unloading re-enables the stripped
  `StateChanged` and `LocalPlayerModerated` handlers; UNLOAD also hides the HUD,
  reattaches the native mic control and restores the initial pause state.
- The HUD and panel clamp inside the viewport when dragged.

## Device support

- Phone and tablet: compact layout with horizontal tabs, viewport-sized panel,
  larger touch rows, full-row toggles, and draggable W reopen button.
- Minimize (-) or close collapses the panel into a round gradient-ring W
  badge; drag it anywhere and tap it to reopen the full panel.
- Sliders lock page scrolling while dragged; touch buttons get press feedback.
- Fly on mobile reads only `PlayerModule:GetControls():GetMoveVector()` every
  RenderStepped (the thumbstick stays live while `PlatformStand` is true).
  `Humanoid.MoveDirection` is never used as a fallback because it can stay
  stuck on the last walking vector under PlatformStand and make fly keep
  drifting after the stick is released; `Humanoid.Jump` is not polled either,
  only `JumpRequest` opens a short ascend window. Releasing the stick zeroes
  the fly velocity; fly OFF destroys the BodyVelocity/BodyGyro, drops
  PlatformStand and zeroes the root's linear/angular velocity. Camera-pitch
  up/down and proportional speed on partial tilt are kept. WASD / Space /
  LeftCtrl still work on desktop; fly still turns off on respawn.
- Panel and W badge stay clamped inside the viewport.
- NEMPEL tracks with BodyVelocity + BodyGyro (gain 70 + smoothed
  destination-motion feedforward, 28 rad/s low-pass, snap above 6 studs,
  800 stud/s ceiling, stiffer P=12000/D=600 gyro) so it sticks tightly,
  replicates the motion to other players, survives respawns of either
  character, detaches after about 2.5 s if the target dies or loses its
  character, and restores collision/anchor/Humanoid state when released or
  unloaded. Body mode rides behind `UpperTorso`/`Torso` with PlatformStand;
  head mode sits on `Head`.
- Touch devices drive toggles, HUD, tab bar, player rows and NEMPEL buttons
  through both `Activated` and `MouseButton1Click`.
