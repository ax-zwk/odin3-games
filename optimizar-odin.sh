#!/usr/bin/env bash
# optimizar-odin.sh — deja el AYN Odin 3 (Armada OS) listo para Hermes Agent + crear juegos.
#
# Uso (en el Odin, Modo Escritorio -> Konsole):
#   curl -fsSL is.gd/odin3ui | bash        (= raw.githubusercontent.com/ax-zwk/odin3-games/main/optimizar-odin.sh)
#   odin3-optimizar --estado               # ver cómo está configurado (queda copiado en ~/.local/bin)
#   odin3-optimizar --revertir             # deshacer (deja todo como estaba)
#
# Qué hace (reversible; guarda el valor anterior en ~/.local/state/odin3-opt):
#   1. Encendido -> Modo Escritorio (steamosctl set-default-login-mode desktop)
#   2. Hermes Desktop se abre solo al iniciar sesión (~/.config/autostart/hermes-desktop.desktop)
#   3. Modo táctil de Plasma activado (kwinrc: Input/TabletMode=on -> controles más grandes)
#   4. El acceso "Crear juego" del menú KDE abre Konsole en ~/Games/odin3 y lanza hermes
set -euo pipefail

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/odin3-opt"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
GAMES="$HOME/Games/odin3"
APPS="$HOME/.local/share/applications"
AUTOSTART="$CFG/autostart/hermes-desktop.desktop"
STEAM_STATE="$CFG/steamos-manager/state.toml"

say()  { printf '\n==> %s\n' "$*"; }
note() { printf '    %s\n' "$*"; }

find_hermes() {
  local c
  for c in "$HOME/.local/bin/hermes" "$(command -v hermes 2>/dev/null || true)"; do
    if [ -n "$c" ] && [ -x "$c" ]; then printf '%s\n' "$c"; return 0; fi
  done
  return 1
}

login_mode_get() {
  if command -v steamosctl >/dev/null 2>&1; then
    steamosctl get-default-login-mode 2>/dev/null | tail -n1 | tr 'A-Z' 'a-z' | tr -d '[:space:]'
  fi
}

toml_login_mode() {
  [ -f "$STEAM_STATE" ] || return 0
  sed -n 's/^default_login_mode[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$STEAM_STATE" | tail -n1 | tr 'A-Z' 'a-z'
}

# Fallback cuando steamosctl no contesta: escribe el estado que lee
# /usr/libexec/armada/session-control default-boot (default_login_mode).
toml_set_login_mode() {
  python3 - "$STEAM_STATE" "$1" <<'PY'
import pathlib, re, sys
path, mode = pathlib.Path(sys.argv[1]), sys.argv[2].capitalize()
text = path.read_text(encoding="utf-8") if path.exists() else ""
if re.search(r"(?m)^default_login_mode\s*=.*$", text):
    text = re.sub(r"(?m)^default_login_mode\s*=.*$",
                  lambda _m: f'default_login_mode = "{mode}"', text, count=1)
elif re.search(r"(?m)^\[session_manager\]\s*$", text):
    text = re.sub(r"(?m)^(\[session_manager\]\s*)$",
                  lambda m: f'{m.group(1)}\ndefault_login_mode = "{mode}"', text, count=1)
else:
    if text and not text.endswith("\n"):
        text += "\n"
    text += f'\n[session_manager]\ndefault_login_mode = "{mode}"\n'
path.parent.mkdir(parents=True, exist_ok=True)
path.write_text(text, encoding="utf-8")
PY
}

uso() {
  cat <<'EOF'
optimizar-odin.sh — Odin 3 (Armada OS) listo para Hermes Agent + crear juegos

  odin3-optimizar              aplica: arranque a Escritorio, Hermes en autostart,
                                        modo táctil y acceso "Crear juego" con hermes
  odin3-optimizar --estado      muestra cómo está configurado
  odin3-optimizar --revertir    deshace (restaura lo que había antes)
  odin3-optimizar --ayuda       esto

(Es la copia que queda en ~/.local/bin después de correrlo una vez por curl.)

Si venís por curl:  curl -fsSL <url> | bash            (o: ... | bash -s -- --revertir)
EOF
}

estado() {
  local h t lm
  h="$(find_hermes || true)"
  t=""
  command -v kreadconfig6 >/dev/null 2>&1 &&
    t="$(kreadconfig6 --file kwinrc --group Input --key TabletMode --default auto 2>/dev/null || true)"
  if command -v steamosctl >/dev/null 2>&1; then
    lm="$(login_mode_get || true)"
  else
    lm="$(toml_login_mode || true) (state.toml)"
  fi
  echo "Odin 3 · estado para Hermes + juegos"
  echo "  arranque por defecto : ${lm:-?}"
  echo "  hermes              : ${h:-no encontrado}"
  echo "  autostart Hermes    : $([ -f "$AUTOSTART" ] && echo sí || echo no)  ($AUTOSTART)"
  echo "  modo táctil (kwinrc): ${t:-?}"
  echo "  Godot ARM64         : $([ -x "$HOME/Applications/godot/godot" ] && echo sí || echo no)"
  echo "  juego de ejemplo    : $([ -x "$GAMES/roguelike-sigilo/jugar.sh" ] && echo sí || echo no)"
  echo "  respaldos           : $STATE"
}

aplicar() {
  mkdir -p "$STATE" "$APPS" "$CFG/autostart"
  HERMES="$(find_hermes || true)"

  # 1) Arranque directo a Modo Escritorio -------------------------------------
  say "Encendido -> Modo Escritorio"
  local prev="" applied=0 cur=""
  if command -v steamosctl >/dev/null 2>&1; then prev="$(login_mode_get || true)"; fi
  [ -n "$prev" ] || prev="$(toml_login_mode || true)"
  [ -f "$STATE/login-mode.prev" ] || printf '%s\n' "${prev:-}" > "$STATE/login-mode.prev"
  if command -v steamosctl >/dev/null 2>&1 && steamosctl set-default-login-mode desktop >/dev/null 2>&1; then
    cur="$(login_mode_get || true)"
    if [ "$cur" = "desktop" ]; then
      applied=1
      note "Listo (steamosctl): por defecto arranca en Escritorio."
    fi
  fi
  if [ "$applied" != 1 ]; then
    note "steamosctl no respondió; escribo el estado a mano (state.toml)."
    toml_set_login_mode desktop
    cur="$(toml_login_mode || true)"
    if [ "$cur" = "desktop" ]; then
      note "Listo (state.toml): default_login_mode = \"Desktop\"."
    else
      note "No pude confirmar el cambio. Revisá: $STEAM_STATE"
    fi
  fi
  note "Para volver a Modo Juego como default:  steamosctl set-default-login-mode game"

  # 2) Hermes Desktop al iniciar sesión ---------------------------------------
  say "Hermes Desktop se abre solo al iniciar sesión"
  if [ -n "$HERMES" ]; then
    # Respaldar el archivo original una sola vez: si ya lo escribimos nosotros
    # (corridas repetidas), no pisar el respaldo con nuestra propia versión.
    if [ ! -f "$STATE/autostart.gestionado" ]; then
      if [ -f "$AUTOSTART" ]; then cp -f "$AUTOSTART" "$STATE/autostart.prev"; fi
      : > "$STATE/autostart.gestionado"
    fi
    local workdir="$HOME"
    [ -d "$GAMES" ] && workdir="$GAMES"
    cat > "$AUTOSTART" <<EOF
[Desktop Entry]
Type=Application
Name=Hermes
Comment=Hermes Agent (se abre solo al iniciar sesión)
Exec=$HERMES desktop --skip-build
Path=$workdir
Terminal=false
StartupNotify=false
X-GNOME-Autostart-enabled=true
X-KDE-autostart-after=panel
EOF
    note "autostart -> $AUTOSTART"
    if [ ! -f "${HERMES_HOME:-$HOME/.hermes}/config.yaml" ]; then
      note "Ojo: Hermes todavía no está configurado. Corré una vez:  hermes setup   (Nous Portal)  y  hermes model"
    fi
  else
    note "No encontré el binario hermes: salteo el autostart."
    note "Instalalo y volvé a correr esto:  curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash && hermes setup"
  fi

  # 3) Modo táctil de Plasma ---------------------------------------------------
  say "Modo táctil de Plasma (controles más grandes)"
  if command -v kwriteconfig6 >/dev/null 2>&1 && command -v kreadconfig6 >/dev/null 2>&1; then
    local tprev
    tprev="$(kreadconfig6 --file kwinrc --group Input --key TabletMode --default auto 2>/dev/null || echo auto)"
    [ -f "$STATE/tablet-mode.prev" ] || printf '%s\n' "$tprev" > "$STATE/tablet-mode.prev"
    kwriteconfig6 --file kwinrc --group Input --key TabletMode --notify on
    note "TabletMode=on (antes: $tprev)."
  else
    note "No hay kwriteconfig6; salteo. Se activa en Configuración → Comportamiento general → Modo táctil."
  fi

  # 4) "Crear juego": que abra hermes de verdad ---------------------------------
  say "Acceso 'Crear juego' -> Konsole en ~/Games/odin3 con hermes"
  if [ -n "$HERMES" ]; then
    if [ -f "$APPS/crear-juego.desktop" ] && [ ! -f "$STATE/crear-juego.prev" ]; then
      cp -f "$APPS/crear-juego.desktop" "$STATE/crear-juego.prev"
    fi
    cat > "$APPS/crear-juego.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Crear juego (Hermes en ~/Games/odin3)
Comment=Abre Konsole en ~/Games/odin3 y lanza Hermes
Exec=konsole --workdir $GAMES --hold -e $HERMES
Terminal=false
Categories=Development;
Icon=utilities-terminal
EOF
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" >/dev/null 2>&1 || true
    note "Listo: Exec=konsole --workdir $GAMES --hold -e $HERMES"
  else
    note "Sin hermes no toco el acceso."
  fi

  say "Listo. Resumen"
  cat <<EOF
Ojo:
  - Ahora al encender: Escritorio (KDE) y Hermes Desktop abierto.
  - "Crear juego" (menú o escritorio) abre Konsole en ~/Games/odin3 con hermes.
  - Para jugar: ícono "Return to Game Mode" (vuelve a Steam) o juego en Steam.
  - Volver atrás:  $HOME/.local/bin/odin3-optimizar --revertir
  - Ver estado:    $HOME/.local/bin/odin3-optimizar --estado
EOF
}

# Si se ejecutó por curl (sin archivo en disco), deja una copia local para
# poder correr --estado / --revertir más tarde sin volver a bajarlo.
guardar_copia() {
  local url="${ODIN_OPT_URL:-https://raw.githubusercontent.com/ax-zwk/odin3-games/main/optimizar-odin.sh}"
  local dst="$HOME/.local/bin/odin3-optimizar"
  mkdir -p "$HOME/.local/bin"
  if [ -r "$0" ] && [ "$(basename -- "$0")" = "optimizar-odin.sh" ]; then
    install -m 755 "$0" "$dst" 2>/dev/null || true
  else
    curl -fsSL "$url" -o "$dst" 2>/dev/null && chmod +x "$dst" || return 0
  fi
}

revertir() {
  say "Revirtiendo optimizar-odin.sh"
  if [ -f "$STATE/login-mode.prev" ]; then
    local prev
    prev="$(head -n1 "$STATE/login-mode.prev" | tr -d '[:space:]' | tr 'A-Z' 'a-z')"
    case "$prev" in
      desktop|game) ;;
      *) prev="game" ;;
    esac
    if command -v steamosctl >/dev/null 2>&1 && steamosctl set-default-login-mode "$prev" >/dev/null 2>&1; then
      note "arranque por defecto -> $prev (steamosctl)"
    else
      toml_set_login_mode "$prev"
      note "state.toml -> default_login_mode = \"${prev^}\""
    fi
  else
    note "No había login-mode.prev: no toco el arranque."
  fi

  if [ -f "$STATE/autostart.prev" ]; then
    cp -f "$STATE/autostart.prev" "$AUTOSTART"
    note "autostart de Hermes restaurado"
  elif [ -f "$STATE/autostart.gestionado" ]; then
    rm -f "$AUTOSTART"
    note "autostart de Hermes eliminado"
  else
    note "autostart de Hermes: no lo había tocado este script."
  fi
  rm -f "$STATE/autostart.gestionado" "$STATE/autostart.prev"

  if [ -f "$STATE/tablet-mode.prev" ] && command -v kwriteconfig6 >/dev/null 2>&1; then
    kwriteconfig6 --file kwinrc --group Input --key TabletMode --notify "$(head -n1 "$STATE/tablet-mode.prev")"
    note "TabletMode restaurado a $(head -n1 "$STATE/tablet-mode.prev")"
  fi

  if [ -f "$STATE/crear-juego.prev" ]; then
    cp -f "$STATE/crear-juego.prev" "$APPS/crear-juego.desktop"
    note "acceso 'Crear juego' restaurado"
  fi
  say "Listo (los respaldos quedan en $STATE)."
}

case "${1:-}" in
  --estado)   estado ;;
  --revertir) revertir ;;
  -h|--help|--ayuda) uso ;;
  "") aplicar; guardar_copia ;;
  *) echo "Opción desconocida: $1 (usá --estado, --revertir o --ayuda)" >&2; exit 2 ;;
esac
