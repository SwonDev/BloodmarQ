#!/bin/sh
# Compila pi-blood, el arnés nativo del asistente, y lo deja en .tools/motor/pi-blood con sus licencias.  Uso: empaquetado/arnes.sh
# Sale de una revisión fija de sus fuentes, que git comprueba por su identificador, y de empaquetado/pi-blood.patch: lo justo para compilar con el
# Blood de este proyecto. Es una versión alfa: para subir de revisión, léela, cambia R y repasa el parche y las pruebas del asistente.
set -eu
cd "$(dirname "$0")/.."; RAIZ=$PWD; M=$RAIZ/.tools/motor; P=$RAIZ/empaquetado/pi-blood.patch; B=$RAIZ/.tools/blood/bin/blood
DE=${PI_BLOOD_REPO:-https://github.com/arhen/pi-blood}
R=29ad5c49f0d7d07a52c27bd4a5813d58aabc70c8 # 0.1.14-alpha
SELLO="$R $(shasum -a 256 "$P" | cut -c1-64) $(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)"
mkdir -p "$M"
[ -x "$M/pi-blood" ] && [ "$(cat "$M/pi-blood.sello" 2>/dev/null)" = "$SELLO" ] && { echo "pi-blood ya está"; exit 0; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
git init -q "$T/f"
git -C "$T/f" fetch -q --depth 1 "$DE" "$R"
git -C "$T/f" checkout -q "$R"
patch -s -p1 -d "$T/f" < "$P"
(cd "$T/f" && "$B" pkg fetch >/dev/null && "$B" --frozen build pi.main -o "$T/pi-blood")
"$T/pi-blood" --version >/dev/null
rm -rf "$M/pi-blood.sello" "$M/pi-blood.licencias"; mkdir "$M/pi-blood.licencias"
cp "$T/f/LICENSE" "$T/f/NOTICE" "$M/pi-blood.licencias/"; cp "$T/f/vendor/quickjs/LICENSE" "$M/pi-blood.licencias/QuickJS-LICENSE"
mv "$T/pi-blood" "$M/pi-blood"; echo "$SELLO" > "$M/pi-blood.sello"
ls -lh "$M/pi-blood"
