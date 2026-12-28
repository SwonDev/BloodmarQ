#!/bin/sh
# Compila el sombreador de apps/bloodmarq/sangre.blood con las definiciones de `pkg/ui`, como hará la ventana al abrirse.
# Uso: herramientas/sombreador.sh   (necesita .references/blood, las fuentes de Blood 0.0.25)
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
U=.references/blood/pkg/ui/mac
grep -hv '^#include "' $U/ui_types.metal.inc $U/shaders.metal.inc > "$T/s.metal"
awk '/r#"$/{f=1;next} /^"#$/{f=0} f' apps/bloodmarq/sangre.blood >> "$T/s.metal"
xcrun metal -c "$T/s.metal" -o "$T/s.air" 2>&1 | grep -E 'error' -A4 && exit 1
echo "ok: el sombreador compila"
