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
- F6 ESP / F7 speed / F8 fly / F9 BYPASS MIC on when off, mute/unmute when on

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
  torso space on top of the jerk animation, live while jerking. Turning JERK
  OFF, PANIC, or unloading restores the saved original `C0`. API:
  `getgenv().__HutanCheat.jerkHand(x, y, z, rot)` sets/returns the offsets.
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

- MIC tab has one switch: `BYPASS MIC`. It works with mouse and touch
  (`Activated` + `MouseButton1Click`).
- Turning it ON builds the floating mic HUD, runs the voice bypass, and
  unmutes the mic by itself once voice reaches `Joined`; no second tap is
  needed. The bypass completion re-applies `PublishPause(false)` and verifies
  it so leave/join cannot leave the HUD stuck on MUTED.
- The native Roblox topbar mic control is detached from the GUI tree while ON
  (not merely `Visible = false`) so the topbar collapses its layout and leaves
  no empty pill/slot; OFF/UNLOAD reattaches it in its original parent.
- Overhead speaking UI is never touched: anything inside a `BillboardGui` /
  `SurfaceGui` or under `ExperienceChat` / `BubbleChat` / `VoiceBubble` /
  `VoiceIndicator` (including mic-named icons) is skipped, so the speaker
  indicator above players' heads stays visible to show who is talking.
- Tap the HUD (or press F9 while bypass is ON) to mute/unmute while the bypass
  stays armed. Pressing F9 while OFF turns `BYPASS MIC` on.
- Turning `BYPASS MIC` OFF, PANIC, or unloading restores Roblox's mic control,
  voice handlers and the initial pause state.
- The bypass engine is the earlier working build: ON publishes the mic live,
  runs `leaveVoice` -> wait -> strip outer `StateChanged` handlers (`index 7+`)
  and all `LocalPlayerModerated` enforcers -> `joinVoice`, then re-publishes
  live once `Joined`.
- While active, `Ended`/`Failed`, a fresh `LocalPlayerModerated` signal, or
  the 2 s watchdog (`Ended`/`Failed`/`Idle`) re-runs the bypass with no retry
  cap. The mic HUD click / F9 toggles mute without disarming it.
- Turning `BYPASS MIC` OFF, PANIC, or unloading restores Roblox's mic control,
  re-enables the stripped `StateChanged` and `LocalPlayerModerated` handlers,
  and puts back the initial pause state.
- The HUD and panel stay inside the viewport when dragged.

## Device support

- Phone and tablet: compact layout with horizontal tabs, viewport-sized panel,
  larger touch rows, full-row toggles, and draggable W reopen button.
- Minimize (-) or close collapses the panel into a round gradient-ring W
  badge; drag it anywhere and tap it to reopen the full panel.
- Sliders lock page scrolling while dragged; touch buttons get press feedback.
- Fly on mobile reads `PlayerModule:GetControls():GetMoveVector()` every
  RenderStepped (the thumbstick stays live while `PlatformStand` is true,
  unlike `Humanoid.MoveDirection`), with camera-pitch up/down, `JumpRequest`
  to ascend, and proportional speed on partial stick tilt. WASD / Space /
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
