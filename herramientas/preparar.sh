#!/bin/sh
# Trae el compilador de Blood que usa el proyecto a .tools/blood, sin tocar el del sistema.  Uso: herramientas/preparar.sh
set -eu
cd "$(dirname "$0")/.."
V=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)
[ -x .tools/blood/bin/blood ] && [ -d ".tools/blood/toolchains/v$V" ] && { echo "Blood $V ya está"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
curl -sfL -o "$T/install.sh" "https://raw.githubusercontent.com/anomalyco/blood/v$V/tools/install/install.sh"
# Solo se ejecuta si es el que se revisó. Al cambiar de versión hay que poner aquí su suma.
[ "$(shasum -a 256 "$T/install.sh" | cut -c1-64)" = aa370ee4ec5204e7c76273840e27af55ca55a72f8171f29de323aae0ad6a2a6e ] || { echo "El instalador de Blood $V no es el esperado" >&2; exit 1; }
sh "$T/install.sh" --version "$V" --root "$PWD/.tools/blood"
