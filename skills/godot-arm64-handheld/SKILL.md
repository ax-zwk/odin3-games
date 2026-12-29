---
name: godot-arm64-handheld
description: Use when exporting Godot games to Armada/Odin 3 (ARM64).
---

# Godot 4 → AYN Odin 3 (Armada OS, ARM64)

## When to Use

Alex wants a game he owns (new or changed) to run on his AYN Odin 3: build, export,
bundle or hand over a Godot 4 project for Armada OS / ARM64 Linux handhelds.

Alex plays his own games on an AYN Odin 3 running **Armada OS** (Fedora bootc, KDE
Desktop Mode, ARM64 Steam + FEX/Proton in Game Mode — see
`references/armada-os-odin3.md`). He wants to **create his own games with AI to
play**, not buy them: the deliverable is always a playable build for the Odin.

Projects are Godot 4: `~/roguelike-sigilo` on the laptop (`godot` 4.7.2 from Arch,
`/usr/bin/godot`, usually built by the laptop's `game-engineer-local` profile) and
`~/Games/odin3/<juego>/` on the Odin (on-device kit, section 0). The laptop copy of this
skill lives at `~/.hermes/skills/game-dev/godot-arm64-handheld/SKILL.md` (same name;
refreshed from the GitHub repo's `skills/` dir) — keep both in sync.

From the cloud profile `terminal(device="user")` is whichever machine is running Hermes
Desktop for Alex right now: the laptop (Arch/Omarchy) **or the Odin itself** when he
chats from Hermes Desktop there. Check first: `hostname; uname -m` → `armada` + `aarch64`
means the Odin (home `/var/home/armada`, Godot at `~/Applications/godot/godot`).
`write_file`/`patch` with `device="user"` can be refused (outside
`HERMES_WRITE_SAFE_ROOT=/opt/data`): write the file with a heredoc through
`terminal(device="user")` (write tabs as `\t` in the Python string).

## 0. Crear y jugar en el Odin (sin otra computadora)

Alex quiere crear y jugar **directo en el Odin**, sin pasar por la laptop. Todo corre en
Modo Escritorio → Konsole (Armada trae git, curl, unzip, python3, firefox, distrobox,
konsole y teclado en pantalla qt6-qtvirtualkeyboard).

- Kit público: https://github.com/ax-zwk/odin3-games → `setup-odin.sh`, `juegos/roguelike-sigilo/`,
  copia de esta skill en `skills/godot-arm64-handheld/`. Instalación en el Odin (una vez):
  `curl -fsSL is.gd/odin3games | bash` (redirect a raw `setup-odin.sh`)
  → Godot 4.7.2 ARM64 en `~/Applications/godot/godot` (+ `godot` por `~/.local/bin`), juego en
  `~/Games/odin3/roguelike-sigilo/` con `jugar.sh`, skill en `~/.hermes/skills/game-dev/godot-arm64-handheld/`,
  `.desktop` en el menú de KDE (Roguelike Sigilo · Godot · Crear juego).
- IA en el Odin: `curl -fsSL is.gd/hermesodin | bash` (= install.sh oficial; soporta linux-arm64
  con uv aarch64; requiere git, que Armada ya trae) → `hermes setup` (Nous Portal, login en el
  Firefox del Odin) → `hermes model`. Alternativa sin dependencias: Claude Code
  `curl -fsSL https://claude.ai/install.sh | bash` (binario ARM64).
- En el Odin no hace falta exportar ni plantillas de 1.2 GB: `jugar.sh` corre el proyecto directo
  con el editor-binario: `godot --path <proj> --rendering-method mobile --rendering-driver vulkan --fullscreen`
  (`GODOT=...` para override; cae a gl_compatibility si el exit code != 0). Una vez:
  `godot --headless --path <proj> --import` (lo hace `setup-odin.sh`).
- Verificado en el Odin (Godot 4.7.2): el editor-binario ARM64 oficial corre en Modo
  Escritorio y el proyecto se juega así (Vulkan mobile, Turnip; ~42% CPU, ~350 MB RSS);
  el mando aparece como `AYN Odin3 Gamepad` + `Microsoft X-Box 360 pad 0`. Smoke test sin
  GPU: `godot --headless --path <proj> --quit-after 180` (exit 0, sin errores en consola).
  `computer_use(device="user")` captura la ventana del juego y sirve para confirmar que
  dibuja.
- Apps en Steam Big Picture / Modo Juego: `references/armada-os-odin3.md` (§ Adding a
  shortcut without the UI) y `scripts/steam_shortcut.py` (agrega shortcuts no-Steam en
  `shortcuts.vdf` sin la UI; Hermes Desktop = `hermes desktop --skip-build`).
- Interfaz lista para Hermes + juegos (29/12/26): `curl -fsSL is.gd/odin3ui | bash`
  (= `optimizar-odin.sh` del repo; queda en `~/.local/bin/odin3-optimizar` con `--estado` /
  `--revertir`, respaldos en `~/.local/state/odin3-opt`). Deja: (1) arranque en Modo Escritorio
  (`steamosctl set-default-login-mode desktop`; Armada lee `default_login_mode = "Desktop"` en
  `~/.config/steamos-manager/state.toml` en cada boot; fallback: editar ese TOML),
  (2) Hermes Desktop en autostart (`~/.config/autostart/hermes-desktop.desktop`, Exec
  `hermes desktop --skip-build`), (3) modo táctil (`kwriteconfig6 --file kwinrc --group Input
  --key TabletMode --notify on`), (4) el `.desktop` "Crear juego" lanza de verdad
  `konsole --workdir ~/Games/odin3 --hold -e <hermes>` (antes solo abría Konsole).
- Datos de Armada útiles: el escritorio ya arranca al 150 % (1080/7.2 = 720 px lógicos);
  teclado en pantalla automático al tocar un campo (plasma-keyboard); SELECT 1 s en el splash →
  Escritorio por ese boot; "Return to Game Mode" = `steamos-session-select gamescope`;
  Nested Desktop (Armada Store → Applications) mete el escritorio como juego no-Steam;
  Plasma Mobile se elige en Armada Control → Settings (no conviene para Hermes Desktop + Godot).
- Crear: `cd ~/Games/odin3 && hermes` y pedir el juego. Cada juego nuevo en su carpeta
  `~/Games/odin3/<juego>/` con su `jugar.sh`; Modo Juego: Steam → Agregar juego no-Steam → `jugar.sh`.
- Publicar cambios al kit: commit + push con la cuenta gh `ax-zwk` (cloud logueado; laptop no).

## 1. Smoke-test the project before exporting

```
cd ~/roguelike-sigilo            # or the game's project dir
godot --headless --path . --script tests/test_reglas.gd   # project logic tests (if any)
godot --headless --path . --import                       # refresh import cache before export
```

## 2. One-time: export templates matching the editor version

```
godot --version        # e.g. 4.7.2.stable... → GitHub tag 4.7.2-stable
curl -L -o ~/Downloads/Godot_v4.7.2-stable_export_templates.tpz \
  https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz   # ~1.2 GB
mkdir -p ~/.local/share/godot/export_templates/4.7.2.stable
unzip -j -o ~/Downloads/Godot_v4.7.2-stable_export_templates.tpz \
  'templates/linux_release.arm64' 'templates/linux_debug.arm64' \
  'templates/linux_release.x86_64' 'templates/linux_debug.x86_64' 'templates/version.txt' \
  -d ~/.local/share/godot/export_templates/4.7.2.stable/
```

- The directory name must equal the content of `templates/version.txt` (`4.7.2.stable`), or Godot says the templates are missing.
- `Godot_v<ver>-stable_linux.arm64.zip` (~77 MB) is the arm64 EDITOR — runs natively on the Odin if Alex wants to edit there.

## 3. Export presets

Godot cannot create presets from the CLI. Write `export_presets.cfg` in the project
root from `templates/export_presets.cfg` (replace `<Game>` and export paths):

- `Linux ARM64 (Odin 3)` → `build/odin/<Game>.arm64`: `platform="Linux"`, `binary_format/architecture="arm64"`, `texture_format/s3tc_bptc=true`, `texture_format/etc2_astc=true`, `binary_format/embed_pck=false`, `exclude_filter="tests/*, capturas/*"`.
- `Linux x86_64 (prueba local)` → `build/linux-x86_64/<Game>.x86_64`: same but architecture `x86_64` — the local smoke-test build.

## 4. Export and verify

```
godot --headless --path . --export-release "Linux ARM64 (Odin 3)" build/odin/RoguelikeSigilo.arm64
godot --headless --path . --export-release "Linux x86_64 (prueba local)" build/linux-x86_64/RoguelikeSigilo.x86_64
(cd build/linux-x86_64 && timeout 60 ./RoguelikeSigilo.x86_64 --headless -- --demo)   # must exit 0
file build/odin/RoguelikeSigilo.arm64   # → ELF 64-bit LSB executable, ARM aarch64
```

- The export writes `<Game>.arm64` (official release template, stripped) **plus** `<Game>.pck` — both must travel together (`embed_pck=false`).
- Exporting compiles every script; run the x86_64 export headless to prove the packaged `.pck` loads and the scene's `_ready` loop works (Roguelike Sigilo has `-- --demo`; otherwise any `--headless` run returning 0 is enough).
- No ARM64 runner is needed on the laptop: `file` + the x86_64 smoke test is the verification.

## 5. Rules for Odin-bound game code

- **Gamepad in code**: Godot does not map a pad to custom actions by itself. Register `InputEventJoypadMotion` on `JOY_AXIS_LEFT_X`/`JOY_AXIS_LEFT_Y` (±1.0) for the four move actions and `InputEventJoypadButton` for run (LB + RB) and quit (START) on the same `InputMap` actions the keyboard uses. Steam Input presents the Odin's controls as an Xbox pad and Godot reads it via SDL — no driver work.
- **Stick deadzone**: `InputMap.add_action(name, 0.2)` only sets deadzone when the action is created; call `InputMap.action_set_deadzone(name, 0.2)` for actions that already exist.
- **Always a quit path**: no keyboard on the handheld — handle START (`JOY_BUTTON_START`) and Esc in `_unhandled_input` → `get_tree().quit()`.
- **Renderer**: keep the laptop project on `gl_compatibility`, but launch the Odin build with Vulkan mobile: `--rendering-method mobile --rendering-driver vulkan --fullscreen` (Snapdragon 8 Elite + Mesa Turnip). GL on ARM goes through zink and is the slow/uncertain path; the launcher only falls back to `--rendering-method gl_compatibility` when the Vulkan run exits non-zero.
- Portrait viewport 640x360 + `stretch/mode="viewport"` scales crisp to the 1080p panel; `--fullscreen` takes the screen in both Desktop and Game Mode.
- Optional `--captura`-style flags that write to laptop paths are fine if opt-in (only via `--` user args).

## 6. Bundle for the Odin

Everything in `~/Games/odin3/<Game>-odin3/`:

- `<Game>.arm64` (chmod +x) + `<Game>.pck`
- `jugar.sh` from `templates/jugar.sh` (chmod +x) — accepts `--ventana` to skip fullscreen
- `<Game>.desktop` (Exec=`sh -c 'cd "$HOME/Games/odin3/<Game>-odin3" && exec ./jugar.sh'`, `Categories=Game;`)
- `LEEME.txt` in Spanish: the three install steps, controls, the two manual renderer commands

Then `cd ~/Games/odin3 && zip -r ~/Downloads/<Game>-odin3.zip <Game>-odin3`.

## 7. Handing it over

- ¿Sin laptop? Usá la sección 0 (kit on-device): el Odin baja todo solo.
- There is no network route from the laptop to the Odin — don't probe or scan; tell Alex to copy the zip by SD card or USB, or enable SSH on the Odin.
- On the Odin (Desktop Mode → Konsole):

```
unzip ~/Downloads/<Game>-odin3.zip -d ~/Games/odin3
chmod +x ~/Games/odin3/<Game>-odin3/jugar.sh
~/Games/odin3/<Game>-odin3/jugar.sh
```

  Extract under `$HOME`, never on an exFAT SD sub-mount (can be `noexec`).
- Game Mode: Steam (Desktop Mode) → Biblioteca → Agregar juego → "Agregar un juego que no es de Steam" → pick `jugar.sh`.
- Faster loop if Alex turns on sshd on the Odin: Desktop Mode `sudo systemctl enable --now sshd`, then `scp` the zip from the laptop and run `jugar.sh` over ssh.
- Be explicit that the ARM64 build was not executed on the Odin unless Alex tried it — say so plainly instead of implying it was tested there.

## Files

- `templates/export_presets.cfg` — working two-preset export config (ARM64 + x86_64 smoke test).
- `templates/jugar.sh` — Odin launcher: Vulkan mobile first, GL Compatibility fallback.
- `references/armada-os-odin3.md` — Armada OS / Odin 3 facts, delivery paths, storage gotchas, Steam shortcuts + Hermes on-device notes.
- `scripts/steam_shortcut.py` — lista/agrega shortcuts no-Steam en `shortcuts.vdf` (autodetecta el userdata, hace backup).
