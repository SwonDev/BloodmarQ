#!/bin/sh
# Compila las figuras de la app para que no haya que hacerlo al abrirla.  Uso: empaquetado/sombras.sh programa carpeta
# Los textos los da el propio programa, tal como los pide su ventana, y cada biblioteca se llama como el resumen del suyo: una de otra versión no se usa nunca.
# Hacen falta las herramientas de Metal de Xcode (xcodebuild -downloadComponent MetalToolchain). Sin ellas la app funciona igual y las compila la primera vez.
set -eu
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
"$1" sombras "$T"; mkdir -p "$2"
for f in "$T"/*.metal; do
  n=$(basename "$f" .metal)
  # Las mismas opciones con que lo compilaría la ventana: el dibujo tiene que salir idéntico.
  xcrun --sdk macosx metal -std=metal3.2 -mmacosx-version-min=15.0 -fmetal-math-mode=safe -c "$f" -o "$T/$n.air"
  xcrun --sdk macosx metallib "$T/$n.air" -o "$2/$n.metallib"
done
