#!/usr/bin/env bash
# Kit para CREAR y JUGAR juegos propios en el AYN Odin 3 (Armada OS, ARM64) sin otra computadora.
#
# Uso (en el Odin, modo Escritorio -> Konsole):
#   curl -fsSL https://raw.githubusercontent.com/ax-zwk/odin3-games/main/setup-odin.sh | bash
#
# Deja instalado:
#   ~/Applications/godot/godot        editor Godot 4.7.2 ARM64 (y symlink ~/.local/bin/godot)
#   ~/Games/odin3/roguelike-sigilo/   proyecto jugable (jugar.sh)
#   ~/.hermes/skills/game-dev/godot-arm64-handheld/   skill para Hermes Agent
#   ~/.local/share/applications/{roguelike-sigilo,godot}.desktop  (menú de KDE)
set -euo pipefail

REPO="ax-zwk/odin3-games"
BRANCH="main"
GODOT_VER="4.7.2-stable"
GODOT_ZIP="Godot_v${GODOT_VER}_linux.arm64.zip"
GODOT_URL="https://github.com/godotengine/godot/releases/download/${GODOT_VER}/${GODOT_ZIP}"

DEST="$HOME/Applications/godot"
GAMES="$HOME/Games/odin3"
APPS="$HOME/.local/share/applications"

say() { printf '\n==> %s\n' "$*"; }

if [ "$(uname -s)" != "Linux" ]; then echo "Esto es para Linux (Armada OS en el Odin)."; exit 1; fi
if [ "$(uname -m)" != "aarch64" ]; then
  echo "Aviso: este kit apunta al Odin (aarch64); esta máquina es $(uname -m). Sigo igual."
fi

mkdir -p "$DEST" "$GAMES" "$HOME/.local/bin" "$APPS" "$HOME/.hermes/skills/game-dev"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# 1) Godot editor ARM64 -------------------------------------------------------
if [ -x "$DEST/godot" ]; then
  say "Godot ya está en $DEST/godot"
else
  say "Descargando Godot ${GODOT_VER} para ARM64 (~77 MB)..."
  curl -fL --retry 3 -o "$TMP/$GODOT_ZIP" "$GODOT_URL"
  unzip -q -o "$TMP/$GODOT_ZIP" -d "$TMP"
  install -m 755 "$TMP/Godot_v${GODOT_VER}_linux.arm64" "$DEST/godot"
  ln -sf "$DEST/godot" "$HOME/.local/bin/godot"
  say "Godot instalado: $DEST/godot  (comando: godot, vía ~/.local/bin)"
fi

# 2) Juegos + skill -----------------------------------------------------------
say "Descargando juegos y skill desde github.com/${REPO}..."
curl -fsSL "https://github.com/${REPO}/archive/refs/heads/${BRANCH}.tar.gz" -o "$TMP/kit.tgz"
mkdir -p "$TMP/kit"
tar xzf "$TMP/kit.tgz" -C "$TMP/kit" --strip-components=1
cp -r "$TMP/kit/juegos/." "$GAMES/"
rm -rf "$HOME/.hermes/skills/game-dev/godot-arm64-handheld"
cp -r "$TMP/kit/skills/godot-arm64-handheld" "$HOME/.hermes/skills/game-dev/godot-arm64-handheld"
chmod +x "$GAMES/roguelike-sigilo/jugar.sh"

# 3) Cache de importación (sin GPU) -------------------------------------------
"$DEST/godot" --headless --path "$GAMES/roguelike-sigilo" --import >/dev/null 2>&1 || true

# 4) Accesos directos del menú de KDE ----------------------------------------
cat > "$APPS/roguelike-sigilo.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Roguelike Sigilo
Comment=Juego propio en Godot 4 - sigilo en un grabado
Exec=$GAMES/roguelike-sigilo/jugar.sh
Terminal=false
Categories=Game;
Icon=applications-games
EOF

cat > "$APPS/godot.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Godot 4.7.2 (editor ARM64)
Comment=Editor de juegos Godot
Exec=$DEST/godot -e
Terminal=false
Categories=Development;IDE;
Icon=applications-development
EOF

cat > "$APPS/crear-juego.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Crear juego (Hermes en ~/Games/odin3)
Comment=Abre la terminal en ~/Games/odin3 y arranca Hermes
Exec=konsole --workdir $GAMES --hold -e bash -lc "hermes"
Terminal=false
Categories=Development;
Icon=utilities-terminal
EOF

command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database "$APPS" >/dev/null 2>&1 || true

say "Listo."
cat <<EOF

  Jugar:        $GAMES/roguelike-sigilo/jugar.sh
  Editar:       $DEST/godot -e --path $GAMES/roguelike-sigilo
  IA en el Odin (una vez):
      curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash
      hermes setup          # proveedor: Nous Portal -> iniciá sesión en el navegador
      hermes model          # elegí el modelo (p. ej. el mismo que usás en la compu)
  Crear un juego nuevo:
      cd $GAMES && hermes   # pedile: "hacé un juego en Godot 4 para el Odin: ..."
  Modo Juego (Steam): Biblioteca -> Agregar juego -> "Agregar un juego que no es de Steam"
      -> elegí $GAMES/roguelike-sigilo/jugar.sh
  Skill de apoyo:   ~/.hermes/skills/game-dev/godot-arm64-handheld/SKILL.md
EOF
