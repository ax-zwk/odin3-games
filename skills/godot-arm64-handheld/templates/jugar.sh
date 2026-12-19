#!/bin/sh
# Lanzador para AYN Odin 3 (Armada OS, ARM64)
# Uso: ./jugar.sh            (pantalla completa)
#      ./jugar.sh --ventana  (ventana, para probar en escritorio)
cd "$(dirname "$0")" || exit 1
BIN=./<Game>.arm64
MODO="--fullscreen"
if [ "$1" = "--ventana" ]; then
	MODO=""
	shift
fi
# Vulkan mobile es lo esperado en Snapdragon 8 Elite / Mesa Turnip.
# Si falla (exit != 0), probar GL Compatibility (zink).
$BIN --rendering-method mobile --rendering-driver vulkan $MODO "$@"
CODIGO=$?
if [ $CODIGO -ne 0 ]; then
	echo "Vulkan/mobile fallo (codigo $CODIGO). Probando GL Compatibility..."
	$BIN --rendering-method gl_compatibility $MODO "$@"
fi
