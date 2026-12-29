# odin3-games — crear y jugar tus propios juegos en el AYN Odin 3 (Armada OS)

Todo pasa en el Odin: el editor **Godot 4.7.2 ARM64** corre nativo en el Modo Escritorio,
un agente de IA en la terminal escribe el juego y lo jugás ahí mismo. Sin otra computadora.

## Puesta a punto (una sola vez)

En el Odin → Modo Escritorio (Steam → Encendido → Cambiar al escritorio) → abrí **Konsole** y pegá:

```sh
curl -fsSL https://raw.githubusercontent.com/ax-zwk/odin3-games/main/setup-odin.sh | bash
```

Eso deja:

| Qué | Dónde |
|---|---|
| Editor Godot 4.7.2 ARM64 (+ comando `godot`) | `~/Applications/godot/godot` |
| Juego de ejemplo **Roguelike Sigilo** | `~/Games/odin3/roguelike-sigilo/` |
| Lanzador del juego | `~/Games/odin3/roguelike-sigilo/jugar.sh` |
| Skill de Hermes (Godot → ARM64 / Armada) | `~/.hermes/skills/game-dev/godot-arm64-handheld/` |
| Accesos directos en el menú de KDE | Roguelike Sigilo · Godot · Crear juego |

### IA en el Odin (elegí una)

**A — Hermes Agent** (la misma familia que ya usás):

```sh
curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
hermes setup        # proveedor: Nous Portal → iniciá sesión en el navegador del Odin
hermes model        # elegí el modelo
```

**B — Claude Code** (si preferís tu cuenta de siempre; binario nativo ARM64, sin dependencias):

```sh
curl -fsSL https://claude.ai/install.sh | bash
```

## Interfaz: arranca en Escritorio y Hermes abre solo

En el Odin (Modo Escritorio → Konsole), una vez:

```sh
curl -fsSL https://raw.githubusercontent.com/ax-zwk/odin3-games/main/optimizar-odin.sh | bash
```

Eso deja (todo reversible; respaldos en `~/.local/state/odin3-opt`):

| Qué | Cómo |
|---|---|
| Enciende en **Modo Escritorio** (KDE) en vez de Steam | `steamosctl set-default-login-mode desktop` (Armada lo lee en `~/.config/steamos-manager/state.toml`) |
| **Hermes Desktop se abre solo** al iniciar sesión | `~/.config/autostart/hermes-desktop.desktop` → `hermes desktop --skip-build` |
| **Modo táctil** de Plasma (controles más grandes) | `kwinrc` → `Input/TabletMode=on` |
| El acceso **«Crear juego»** lanza `hermes` de verdad en `~/Games/odin3` | `~/.local/share/applications/crear-juego.desktop` |

Volver atrás: `bash optimizar-odin.sh --revertir` (por curl: `... | bash -s -- --revertir`).
Ver cómo está: `bash optimizar-odin.sh --estado`.

A mano, lo mismo:

- **Arrancar en Escritorio**: en Modo Juego → Steam → Configuración → General →
  *«Default to Desktop Mode on startup»* (en Steam escritorio: Configuración → Interfaz).
  O `steamosctl set-default-login-mode desktop` (mirar con `get-default-login-mode`; volver con `game`).
  Para abrir el Escritorio una sola vez: mantené **Select** 1 s durante el arranque.
  Para volver a Modo Juego: ícono **«Return to Game Mode»** del escritorio.
- **Escala**: Armada ya deja el panel del Odin 3 al **150 %** (720 px lógicos). Si querés todo más
  grande: Configuración del sistema → Pantalla y monitor → Escala.
- **Teclado**: tocás un campo de texto y aparece el teclado en pantalla (plasma-keyboard); en
  Modo Juego es **STEAM + X**.
- **Mando en el escritorio**: Steam → Configuración → Controlador → *Desktop Layout* (el stick
  derecho mueve el mouse).
- **Modo Juego con escritorio adentro**: Armada Store → Aplicaciones → *Nested Desktop* agrega
  el escritorio como juego no-Steam.

## Jugar

```sh
~/Games/odin3/roguelike-sigilo/jugar.sh
~/Games/odin3/roguelike-sigilo/jugar.sh --ventana   # en ventana 1280x720
```

También desde el menú de KDE (**Roguelike Sigilo**) o desde Steam para el Modo Juego:
Biblioteca → Agregar juego → *Agregar un juego que no es de Steam* → elegí `jugar.sh`.

Controles: stick izquierdo mover · LB o RB correr · START salir (teclado: WASD/flechas, Shift, Esc).

## Crear

```sh
cd ~/Games/odin3 && hermes        # o: claude
```

y pedile, por ejemplo:

- *"hacé un juego nuevo en Godot 4 para el Odin: un shmup vertical con naves geométricas, un nivel infinito, marcador y récord"*
- *"agregale a Roguelike Sigilo un menú de pausa con START"*
- *"hacé un puzzle de deslizar fichas 3x3 con el mando"*

Para que corra bien en el Odin: viewport **640x360** (el panel es 1080p), **mando** en el `InputMap`
(stick con `InputEventJoypadMotion`, botones con `InputEventJoypadButton`), **START/Esc para salir**,
y renderer **mobile + Vulkan** (`--rendering-method mobile --rendering-driver vulkan`).
La skill `godot-arm64-handheld` tiene los detalles y las trampas conocidas.

## Contenido del repo

- `setup-odin.sh` — instalador para el Odin (Godot ARM64 + juegos + skill + accesos directos)
- `optimizar-odin.sh` — arranque directo a Escritorio, Hermes en autostart, modo táctil y «Crear juego» arreglado (`--estado`, `--revertir`)
- `juegos/roguelike-sigilo/` — proyecto Godot 4.7.2 jugable: sigilo 3D, 640x360, floor de grabado
- `skills/godot-arm64-handheld/` — skill de Hermes para Godot en ARM64 / Armada OS
- `README.md`

## Notas

- No hace falta exportar para jugar en el Odin: `jugar.sh` corre el proyecto directo con el
  editor-binario `godot --path …`. Si algún día querés un binario suelto, el repo de la skill
  trae `export_presets.cfg` y el paso a paso (necesita las plantillas de exportación de 1.2 GB).
- Snapdragon 8 Elite usa Mesa Turnip (Vulkan); el launcher intenta `mobile`/Vulkan y si falla
  cae a GL Compatibility.
- En Modo Escritorio podés mostrar el teclado en pantalla del panel de Plasma (botón de teclado).
  Un teclado USB-C o Bluetooth ayuda para sesiones largas; para pedirle cosas a la IA alcanza con
  el teclado en pantalla.
- Cada juego nuevo puede vivir en su propia carpeta dentro de `~/Games/odin3/` con su `jugar.sh`.
