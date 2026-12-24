# WISHUB

Encrypted panel payload for Hutan [Voice Chat] (PlaceId 17577256698).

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
