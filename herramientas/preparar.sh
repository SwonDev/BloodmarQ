#!/bin/sh
# Trae el compilador de Blood que usa el proyecto a .tools/blood, sin tocar el del sistema.  Uso: herramientas/preparar.sh
set -eu
cd "$(dirname "$0")/.."
V=$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)
[ -x .tools/blood/bin/blood ] && [ -d ".tools/blood/toolchains/v$V" ] && { echo "Blood $V ya está"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
curl -sfL -o "$T/install.sh" "https://raw.githubusercontent.com/anomalyco/blood/v$V/tools/install/install.sh"
sh "$T/install.sh" --version "$V" --root "$PWD/.tools/blood"
