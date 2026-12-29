#!/bin/bash
# muestra.sh 0.2.0 mas-0.2: hace la muestra de una versión publicada, con su código y el compilador de entonces, y la deja en apps/bloodmarq/muestras.
# Al publicar una versión se hace la suya. `muestras_tests.blood` abre todas con la app de ahora y comprueba que no falta nada.
set -e
v=$1; mas=$2; [ -n "$mas" ] || { echo "muestra.sh versión mas-…" >&2; exit 64; }
R=$(cd "$(dirname "$0")/.." && pwd); T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git -C "$R" archive "v$v" | tar x -C "$T"
# Sin sus pruebas, que aquí no pintan nada y podrían llamarse igual.
rm -f "$T"/apps/bloodmarq/*_tests.blood
cp "$R/herramientas/muestras/siembra.blood" "$T/apps/bloodmarq/siembra_tests.blood"
cp "$R/herramientas/muestras/$mas.blood" "$T/apps/bloodmarq/siembra_mas_tests.blood"
B="$R/.tools/blood/toolchains/v$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' "$T/workspace.blood")/blood"
(cd "$T" && "$B" pkg fetch && MUESTRA="$T/muestra" "$B" test apps/bloodmarq/siembra_tests.blood --timeout 60)
sqlite3 "$T/muestra/biblioteca.sqlite" "PRAGMA wal_checkpoint(TRUNCATE); PRAGMA journal_mode = DELETE; VACUUM;" > /dev/null
# Los *.sqlite no entran en el repositorio: se llama de otra manera.
D="$R/apps/bloodmarq/muestras/$v"; rm -rf "$D"; mkdir -p "$D"; mv "$T/muestra/biblioteca.sqlite" "$D/biblioteca"; rm -f "$T"/muestra/biblioteca.sqlite*; cp -R "$T/muestra/." "$D/"
ls -lR "$D" | awk 'NF > 8 { s += $5 } END { print s " bytes" }'
