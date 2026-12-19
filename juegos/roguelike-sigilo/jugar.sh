#!/bin/sh
# Roguelike Sigilo - lanzador on-device (AYN Odin 3, Armada OS)
# Corre el proyecto directo con el Godot ARM64 (~/Applications/godot/godot): no hace falta exportar.
# Uso: ./jugar.sh            (pantalla completa)
#      ./jugar.sh --ventana  (ventana, para probar en escritorio)
cd "$(dirname "$0")" || exit 1
GODOT="${GODOT:-$HOME/Applications/godot/godot}"
if [ ! -x "$GODOT" ]; then
	echo "No encuentro Godot en $GODOT"
	echo "Corre setup-odin.sh, o pasá la ruta:  GODOT=/ruta/a/godot ./jugar.sh"
	exit 1
fi
MODO="--fullscreen"
if [ "$1" = "--ventana" ]; then
	MODO=""
	shift
fi
# Vulkan mobile es lo esperado en Snapdragon 8 Elite / Mesa Turnip.
# Si falla (exit != 0), probar GL Compatibility (zink).
"$GODOT" --path "$PWD" --rendering-method mobile --rendering-driver vulkan $MODO "$@"
CODIGO=$?
if [ $CODIGO -ne 0 ]; then
	echo "Vulkan/mobile fallo (codigo $CODIGO). Probando GL Compatibility..."
	"$GODOT" --path "$PWD" --rendering-method gl_compatibility $MODO "$@"
fi
