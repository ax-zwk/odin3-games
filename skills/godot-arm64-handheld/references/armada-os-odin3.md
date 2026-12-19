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

## Running non-Steam games

- Desktop Mode has Konsole and Dolphin; it is the same Steam client in both modes.
- Game Mode: Steam → Biblioteca → Agregar juego → "Agregar un juego que no es de Steam"
  → select the `jugar.sh` launcher (chmod +x first). It then appears in the library.
- Steam Input presents the pads as an Xbox controller; Godot reads it via SDL.
- `--fullscreen` works in both modes (gamescope in Game Mode is 1080p).
- Armada Control (Decky plugin in the Quick Access Menu) holds per-game settings, TDP,
  fan, sleep/resume.

## Storage and transfer

- exFAT/FAT SD cards mount without exec: extract games under `$HOME` (e.g. `~/Games/odin3`)
  and `chmod +x` the launcher. An exported ARM64 template binary (~67 MB) zips to ~27 MB —
  fine to move by SD or USB-C.
- No tailnet/IP route from Alex's laptop to the Odin exists; deliver by SD/USB or enable
  sshd on the Odin (Desktop Mode: `sudo systemctl enable --now sshd`) and `scp` from the laptop.

## Laptop-side paths (Roguelike Sigilo build, Dec 2026)

- Project: `~/roguelike-sigilo` (Godot 4.7.2, gl_compatibility, viewport 640x360)
- Export templates: `~/.local/share/godot/export_templates/4.7.2.stable/`
- Bundle: `~/Games/odin3/RoguelikeSigilo-odin3/` → zip `~/Downloads/RoguelikeSigilo-odin3.zip`
- ARM64 editor zip (optional, runs on the Odin): `~/Downloads/Godot_v4.7.2-stable_linux.arm64.zip`
- Templates tpz kept in `~/Downloads/Godot_v4.7.2-stable_export_templates.tpz`
- Laptop Hermes skill copy: `~/.hermes/skills/game-dev/godot-odin3-arm64-export/SKILL.md`
- Vault note: `06-AGENTES/Memoria/Juegos propios - Odin 3 (Armada OS).md`
