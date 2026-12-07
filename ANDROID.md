# Android port

**APK:** *Actions* → *Android Build* → *Run workflow* (also runs on every push to `android-port`).
The APK is uploaded as the `Vs-Impostor-Android` artifact.

## How it works

- **`content/` is read from the APK, not from files.** `source/mobile/vfs/` replaces `sys.FileSystem` / `sys.io.File`
  on mobile (see `import.hx`) with versions that resolve paths against the packed assets first. Images and sounds go
  through `Vfs.bitmap` / `Vfs.sound`; videos are copied once to the app cache because libVLC needs a real file.
- **On-screen controls** (`source/touch/`): they dispatch real key events (arrows / Enter / Esc), so `PlayState`
  and every menu work unchanged. Hitbox or 4-button layout in game, D-pad + A/B in menus.
  Settings: Options → *Mobile* (screen size, style, opacity, hitbox height, button size, vibration, menu pad, side).
- **Resolution:** the game keeps the normal FNF 1280x720 (16:9) and is letterboxed, not stretched. *Screen Size*
  (default 90%) makes that area smaller than the screen.
- Lua and Discord RPC are desktop-only (the content uses hscript, no `.lua`).
