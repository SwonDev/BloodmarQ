#!/bin/sh
# Compila la app optimizada y monta empaquetado/salida/BloodmarQ.app con firma local.  Uso: empaquetado/empaquetar.sh [publicar]
# Con `publicar` prepara además lo que se sube a cada versión: el DMG completo y la app ligera con la que se actualizan las que ya hay.
set -eu
cd "$(dirname "$0")/.."
[ -f empaquetado/BloodmarQ.icns ] || sh empaquetado/icono.sh
A=empaquetado/salida/BloodmarQ.app
rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Helpers" "$A/Contents/Resources"
.tools/blood/bin/blood build bloodmarq.main -o "$A/Contents/MacOS/BloodmarQ"
# El puente MCP, para que otros agentes de este Mac usen la misma biblioteca.
.tools/blood/bin/blood build bloodmarq.mcp.main -o "$A/Contents/Helpers/bloodmarq-mcp"
codesign --sign - --force "$A/Contents/Helpers/bloodmarq-mcp"
# Las licencias de lo que viaja dentro.
cp LICENSE NOTICE.md "$A/Contents/Resources/"
# El arnés del asistente, para que funcione en un Mac sin nada: omp, Splash y llama.cpp, en su última versión y comprobados con su suma.
sh empaquetado/piezas.sh
# En Resources y no en Helpers: Splash trae guiones de Python, y macOS exige que todo lo de Helpers sea código firmado.
M="$A/Contents/Resources/motor"; mkdir -p "$M"
cp .tools/motor/omp .tools/motor/omp.LICENSE .tools/motor/*.version "$M/"
for p in splash llama; do cp -R ".tools/motor/$p" "$M/$p"; done
# De llama.cpp solo hacen falta el servidor y sus bibliotecas.
find "$M/llama" -type f -perm +111 ! -name 'llama-server' ! -name '*.dylib' -delete
find "$M" -type d -name __pycache__ -prune -exec rm -rf {} +
# La miniapp de la barra de menús: sin icono en el Dock y con vida propia cuando la app está cerrada.
B="$A/Contents/Library/LoginItems/BloodmarQ Barra.app"
mkdir -p "$B/Contents/MacOS" "$B/Contents/Resources"
.tools/blood/bin/blood build bloodmarq.barra.main -o "$B/Contents/MacOS/BloodmarQ Barra"
sed -e 's#<string>es.bloodmarq.app</string>#<string>es.bloodmarq.barra</string>#' -e 's#<key>CFBundleExecutable</key><string>BloodmarQ</string>#<key>CFBundleExecutable</key><string>BloodmarQ Barra</string>#' -e 's#<key>NSHighResolutionCapable</key>#<key>LSUIElement</key><true/>\
  <key>NSHighResolutionCapable</key>#' empaquetado/Info.plist > "$B/Contents/Info.plist"
cp empaquetado/BloodmarQ.icns "$B/Contents/Resources/"
codesign --sign - --force "$B"
cp empaquetado/Info.plist "$A/Contents/"; cp empaquetado/BloodmarQ.icns "$A/Contents/Resources/"
[ "${1:-}" != publicar ] || {
  S=empaquetado/salida; L=$(mktemp -d); trap 'rm -rf "$L"' EXIT
  # La ligera: sin el motor, que la app ya instalada le pasa a la nueva.
  mkdir "$L/ligera"; mv "$M" "$L/motor"; codesign --sign - --force "$A"; cp -Rc "$A" "$L/ligera/"; mv "$L/motor" "$M"
  tar czf "$S/BloodmarQ-ligera.tar.gz" -C "$L/ligera" BloodmarQ.app
  # Firmada con una clave que solo está en el Llavero de quien publica: la app rechaza cualquier otra cosa, aunque venga de GitHub.
  (umask 077; security find-generic-password -s bloodmarq-publicar -w | base64 -d > "$L/clave")
  /usr/bin/openssl dgst -sha256 -sign "$L/clave" -out "$S/BloodmarQ-ligera.tar.gz.firma" "$S/BloodmarQ-ligera.tar.gz"; rm "$L/clave"
  /usr/bin/openssl dgst -sha256 -verify empaquetado/publicar.pub -signature "$S/BloodmarQ-ligera.tar.gz.firma" "$S/BloodmarQ-ligera.tar.gz"
}
codesign --sign - --force "$A"; codesign --verify --deep "$A"
[ "${1:-}" != publicar ] || {
  mkdir "$L/dmg"; cp -Rc "$A" "$L/dmg/"; ln -s /Applications "$L/dmg/Applications"
  hdiutil create -quiet -ov -fs APFS -format ULFO -volname BloodmarQ -srcfolder "$L/dmg" "$S/BloodmarQ.dmg"
  ls -lh "$S"/BloodmarQ*.dmg "$S"/BloodmarQ*.gz
}
du -sh "$A"
