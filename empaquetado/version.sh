#!/bin/sh
# Cambia la versión de la app en todas partes a la vez.  Uso: empaquetado/version.sh 0.3.0 [megas del DMG] [megas de la app]
# Lo primero, `herramientas/al_dia.sh`, por si algo de lo que lleva la app tiene versión nueva.
# El número de compilación sube uno. Lo que ocupa se sabe después de empaquetar: con esos dos números lo pone en los tres README.
set -eu
cd "$(dirname "$0")/.."
V=${1:-} DMG=${2:-} APP=${3:-}
echo "$V" | grep -qxE '[0-9]+\.[0-9]+\.[0-9]+' || { echo "Dime la versión, como 0.3.0" >&2; exit 1; }
for m in $DMG $APP; do echo "$m" | grep -qxE '[0-9]+' || { echo "Los megas, solo con cifras: 162" >&2; exit 1; }; done
I=empaquetado/Info.plist
ANTES=$(plutil -extract CFBundleShortVersionString raw $I) N=$(plutil -extract CFBundleVersion raw $I)
# Repetirlo con la misma versión no vuelve a subir la compilación.
[ "$ANTES" = "$V" ] || N=$((N + 1))
# poner <archivo> <expresión> <lo que tiene que quedar>
poner() { sed -i '' -E "$2" "$1"; grep -qF "$3" "$1" || { echo "No he podido cambiarla en $1" >&2; exit 1; }; echo "  $1"; }
echo "$ANTES → $V (compilación $N)"
for f in $I apps/bloodmarq-compartir/Info.plist; do
  poner $f "s|(<key>CFBundleShortVersionString</key><string>)[^<]*|\1$V|; s|(<key>CFBundleVersion</key><string>)[^<]*|\1$N|" "<key>CFBundleShortVersionString</key><string>$V</string>"
  [ "$(plutil -extract CFBundleVersion raw $f)" = "$N" ] || { echo "No he podido cambiar la compilación en $f" >&2; exit 1; }
done
for f in apps/*/package.blood; do poner "$f" "s|^( *version: \")[^\"]*|\1$V|" "version: \"$V\""; done
poner apps/bloodmarq-mcp/main.blood "s|(Config\.new\(\"bloodmarq\.mcp\", \")[^\"]*|\1$V|" "\"bloodmarq.mcp\", \"$V\""
poner apps/bloodmarq/novedades.blood "s|(pub const VERSION: str = \")[^\"]*|\1$V|" "pub const VERSION: str = \"$V\""
for f in README.md README.en.md README.zh.md; do
  [ -z "$DMG" ] || poner $f "/BloodmarQ\\.dmg\"><b>DMG/s/(\\(|（)[0-9]+ MB/\\1$DMG MB/" "$DMG MB"
  [ -z "$APP" ] || poner $f "s/(ocupa|takes|本身占) [0-9]+ MB/\\1 $APP MB/" "$APP MB"
done
grep -q "de: \"$V\"" apps/bloodmarq/novedades.blood || echo "Ojo: apps/bloodmarq/novedades.blood no cuenta nada de la $V. Está bien si solo arregla cosas."
