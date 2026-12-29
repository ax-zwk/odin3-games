# Armada OS on the AYN Odin 3

## Device and OS

- AYN Odin 3: Snapdragon 8 Elite (SM8750), 1080p panel, built-in gamepad (Xbox-style
  buttons under Steam Input), dual-screen/external USB-C out.
- Armada OS: SteamOS-like, **Fedora bootc** (image-based, immutable, OTA updates) with
  ROCKNIX device support. KDE Plasma Desktop Mode + Steam Game Mode; ARM64 Steam with
  FEX (x86 translation) and CachyOS Proton; Bazaar app store; Waydroid for Android apps;
  boots from SD card or dual-boots with Android on internal storage.
- Docs: https://armadaos.dev/ (supported devices, flashing, known issues) and
  https://github.com/armada-os/armada. Prototype software: read the docs, don't improvise.
- Alternative target: the Android partition can run a Godot Android export (APK) — needs
  the Android SDK + Android export templates on the build machine.
- Base image packages (`armada-os/armada` → `build_files/10-base-packages.sh`, grep it before
  assuming something is missing): **git**, curl, unzip, python3, firefox, distrobox, konsole
  (via `@kde-desktop`), xdg-terminal-exec, qt6-qtvirtualkeyboard, flatpak + Flathub.
- Session env when reached while Hermes Desktop runs on the Odin: hostname `armada`, user/home
  `armada` / `/var/home/armada`, `DISPLAY=:0`, `WAYLAND_DISPLAY=wayland-1`,
  `XDG_RUNTIME_DIR=/run/user/1000`.

## Running non-Steam games

- Desktop Mode has Konsole and Dolphin; it is the same Steam client in both modes.
- Game Mode: Steam → Biblioteca → Agregar juego → "Agregar un juego que no es de Steam"
  → select the `jugar.sh` launcher (chmod +x first). It then appears in the library
  (Big Picture: Biblioteca → "Juegos que no son de Steam").
- Steam Input presents the pads as an Xbox controller; Godot reads it via SDL.
  `/proc/bus/input/devices` lists `AYN Odin3 Gamepad` and `Microsoft X-Box 360 pad 0`
  (plus `/dev/input/js0`, `js1`).
- `--fullscreen` works in both modes (gamescope in Game Mode is 1080p).
- Armada Control (Decky plugin in the Quick Access Menu) holds per-game settings, TDP,
  fan, sleep/resume.
- In Game Mode the Steam on-screen keyboard is STEAM + X — enough to type in Electron apps
  like Hermes Desktop launched from Big Picture.

### Adding a shortcut without the UI (shortcuts.vdf)

- File: `~/.local/share/Steam/userdata/<steamid3>/config/shortcuts.vdf`, **binary VDF**:
  root key `shortcuts` whose children are the entries keyed "0", "1", … and one extra
  trailing `0x08` byte that must be preserved. Round-trip parse→dump and compare with the
  original bytes before writing; abort on mismatch.
- Use `scripts/steam_shortcut.py list|add …`: computes appid = crc32(exe+name)|0x80000000
  stored as signed int32, quotes Exe/StartDir, writes flags + `sortas` + empty `tags` dict,
  and backs up to `shortcuts.vdf.bak-<timestamp>`.
- **Stop Steam first, edit, then start.** Steam keeps shortcuts in memory and rewrites the
  file on exit, so an edit made while it runs is lost.
- Steam in Desktop Mode is launched by `/usr/libexec/armada/launch-steam --desktop` (the Exec
  line in `/usr/share/applications/steam.desktop`), which execs `steam -steamdeck` (Big
  Picture UI on the desktop). It shows up as a transient user unit
  `app-steam@<hash>.service`; after `systemctl --user stop` that unit is gone and cannot be
  started again by name — relaunch by running `/usr/libexec/armada/launch-steam --desktop`
  in the user session (e.g. as a transient user unit or background process), wait ~15 s,
  and list shortcuts.vdf again to confirm the entry survived startup.
- Armada's own shortcuts (Quiver, Heroic, Firefox, Hydra) all put the same wrapper in
  LaunchOptions: `/usr/libexec/armada/armada-game-launch %command% [args…]` (applies
  FEX/Turnip/perf per-game settings, then `os.execv`s the command — harmless for native
  apps). Mirror that pattern.
- Verified example — Hermes Desktop as a non-Steam game:
  Exe `"/var/home/armada/.local/bin/hermes"`, StartDir `"/var/home/armada/"`,
  LaunchOptions `/usr/libexec/armada/armada-game-launch %command% desktop --skip-build`,
  icon `/var/home/armada/.local/share/icons/hicolor/256x256/apps/hermes.png`.
  Launching it from Game Mode itself was not exercised yet: if the window stays black, try
  adding `--no-sandbox` or `--ozone-platform=wayland` after `desktop`.

## Hermes on the Odin

- `~/.local/bin/hermes` is a shim → `~/.hermes/hermes-agent/.hermes/bin/hermes`.
  Hermes Desktop: `~/.local/bin/hermes desktop --skip-build`; desktop entry
  `~/.local/share/applications/com.nousresearch.hermes.desktop`.
- When Alex chats from Hermes Desktop on the Odin, the cloud's `terminal(device="user")` is
  the Odin itself (see Session env above) — the same session can install and verify the
  on-device kit directly.
- On-device kit repo: https://github.com/ax-zwk/odin3-games — installer commands are in
  SKILL.md § 0.

## Boot to Desktop Mode + desktop tuning

- Default login: `steamosctl set-default-login-mode desktop` (Steam UI: Settings → General →
  "Default to Desktop Mode on startup"); check with `steamosctl get-default-login-mode`; revert
  with `... game`. Armada's `/usr/libexec/armada/session-control default-boot` (run by
  `armada-session-default.service`) reads `default_login_mode = "Desktop"` from
  `~/.config/steamos-manager/state.toml` and autologins `armada-plasma.desktop` (or
  `armada-plasma-mobile.desktop` if `desktop_session` says so). If steamosctl is missing, editing
  that TOML key is the fallback.
- One-shot Desktop: hold SELECT 1 s during the splash (`armada-boot-hotkeys`).
- Desktop scale is automatic: `armada_plasma_scale` = round(min(panel)/7.2) → 150 % on the
  1080p Odin 3 (~720 logical px), applied once via kscreen-doctor by desktop-bootstrap.
- Virtual keyboard: kwinrc `[Wayland] InputMethod=/usr/share/applications/org.kde.plasma.keyboard.desktop`
  + `VirtualKeyboardEnabled=true` (nested desktop: `VirtualKeyboardMode=2`); tap a text field.
  In Game Mode: STEAM + X.
- Touch mode: `kwriteconfig6 --file kwinrc --group Input --key TabletMode --notify on`
  (on/off/auto) = Settings → General Behavior → Touch Mode → Always enabled.
- Nested Desktop: Armada Store → Applications → "Nested Desktop" (exec
  `/usr/bin/armada-nested-desktop`) adds a Steam shortcut that runs Plasma inside Game Mode.
- "Return to Game Mode" desktop entry: `Exec=steamos-session-select gamescope`.
- `is.gd/odin3ui` → `optimizar-odin.sh` (repo): aplica estos defaults (boot Desktop, Hermes
  autostart, modo táctil, acceso "Crear juego" con hermes) y se revierte con
  `~/.local/bin/odin3-optimizar --revertir`.

## Storage and transfer

- exFAT/FAT SD cards mount without exec: extract games under `$HOME` (e.g. `~/Games/odin3`)
  and `chmod +x` the launcher. An exported ARM64 template binary (~67 MB) zips to ~27 MB —
  fine to move by SD or USB-C.
- No tailnet/IP route from Alex's laptop to the Odin exists; deliver by SD/USB, enable sshd
  on the Odin, or — when Hermes Desktop runs on the Odin — use `device="user"` directly.

## Laptop-side paths (Roguelike Sigilo build, Dec 2026)

- Project: `~/roguelike-sigilo` (Godot 4.7.2, gl_compatibility, viewport 640x360)
- Export templates: `~/.local/share/godot/export_templates/4.7.2.stable/`
- Bundle: `~/Games/odin3/RoguelikeSigilo-odin3/` → zip `~/Downloads/RoguelikeSigilo-odin3.zip`
- ARM64 editor zip (optional, runs on the Odin): `~/Downloads/Godot_v4.7.2-stable_linux.arm64.zip`
- Templates tpz kept in `~/Downloads/Godot_v4.7.2-stable_export_templates.tpz`
- Laptop Hermes skill copy: `~/.hermes/skills/game-dev/godot-arm64-handheld/SKILL.md`
  (same name as the cloud skill, refreshed from the GitHub repo's `skills/` dir)
- Vault note: `06-AGENTES/Memoria/Juegos propios - Odin 3 (Armada OS).md`
