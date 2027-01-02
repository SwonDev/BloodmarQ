#!/bin/sh
# Compila la app optimizada y monta empaquetado/salida/BloodmarQ.app con firma local.  Uso: empaquetado/empaquetar.sh [publicar] [con-omp]
# Con `publicar` prepara además lo que se sube a cada versión: el DMG, la app sin el motor, con la que se actualizan las que ya hay, y para las 0.2.0, que
# buscan otro nombre, la app completa. Las dos últimas, con su firma al lado.
# Antes de cada versión, `herramientas/al_dia.sh`: dice qué piezas de las que lleva la app tienen una más nueva.
# Con `con-omp` mete también omp (350 MB). Sin él, quien lo elija en el menú se lo descarga.
set -eu
PUBLICAR= OMP=
for a in "$@"; do case $a in publicar) PUBLICAR=1 ;; con-omp) OMP=1 ;; *) echo "No entiendo: $a" >&2; exit 1 ;; esac; done
cd "$(dirname "$0")/.."
# La app lee por conexiones que no escriben: un INSERT, UPDATE o DELETE que devuelve algo y se lee con `scalar` o `query` no se guardaría, y casi siempre en silencio.
if grep -rnE --include='*.blood' '"(INSERT|UPDATE|DELETE|REPLACE|WITH)[^"]*RETURNING[^"]*"\.(scalar|query)|"PRAGMA wal_checkpoint[^"]*"\.(scalar|query)' apps pkg; then echo "Eso de arriba no se guardaría: usa returning_one, returning_opt o exec_script" >&2; exit 1; fi
# Con qué se firma lo que macOS tiene que reconocer de una versión a otra (la app, la barra y el ayudante de red): el certificado propio que hace
# empaquetado/identidad.sh. Quien compile por su cuenta no lo tiene y firma en local.
F=$(cat empaquetado/firma.huella 2>/dev/null || true)
# El certificado está en un llavero suyo, que solo se abre y se busca en él mientras dura esto.
K=${BLOODMARQ_LLAVERO:-$HOME/.config/bloodmarq-publicar/publicar.keychain-db} L= ANTES=
recoger() { [ -z "$ANTES" ] || { eval "security list-keychains -d user -s $ANTES"; security lock-keychain "$K"; }; [ -z "$L" ] || rm -rf "$L"; }
trap recoger EXIT
# Un tar apunta de quién era cada archivo, con su nombre de usuario: lo que se publica no lo lleva.
empacar() { tar czf "$1" --uid 0 --gid 0 --uname root --gname wheel "$2" "$3" "$4"; [ "$(tar tvzf "$1" | awk '{print $3}' | sort -u)" = root ] || { echo "$1 lleva dentro el nombre de quien publica" >&2; exit 1; }; }
if [ -n "$F" ] && [ -f "$K" ]; then
  ANTES=$(security list-keychains -d user | tr '\n' ' ')
  printf 'unlock-keychain -p %s "%s"\n' "$(security find-generic-password -s "${BLOODMARQ_SERVICIO:-bloodmarq-certificado}" -w)" "$K" | security -i >/dev/null
  eval "security list-keychains -d user -s $ANTES \"$K\""
fi
[ -n "$F" ] && security find-identity | grep -q "$F" || {
  [ -z "$PUBLICAR" ] || { echo "Falta el certificado con que se firma cada versión: mira empaquetado/identidad.sh" >&2; exit 1; }
  F=-
}
[ -f empaquetado/BloodmarQ.icns ] || sh empaquetado/icono.sh
A=empaquetado/salida/BloodmarQ.app
rm -rf "$A"; mkdir -p "$A/Contents/MacOS" "$A/Contents/Helpers" "$A/Contents/Resources"
sh empaquetado/piezas.sh fijar
.tools/blood/bin/blood build bloodmarq.main -o "$A/Contents/MacOS/BloodmarQ"
# Sus figuras, ya compiladas: la primera vez que se abre no hay nada que esperar.
sh empaquetado/sombras.sh "$A/Contents/MacOS/BloodmarQ" "$A/Contents/Resources/sombras" || { [ -z "$PUBLICAR" ] || exit 1; echo "Sin las herramientas de Metal: la app compilará sus figuras la primera vez que se abra" >&2; }
# El puente MCP, para que otros agentes de este Mac usen la misma biblioteca.
.tools/blood/bin/blood build bloodmarq.mcp.main -o "$A/Contents/Helpers/bloodmarq-mcp"
codesign --sign - --force "$A/Contents/Helpers/bloodmarq-mcp"
# El arnés del asistente. Va con los programas de la app, y no con el motor, para que se actualice con ella.
sh empaquetado/arnes.sh
cp .tools/motor/pi-blood "$A/Contents/Helpers/pi-blood"
codesign --sign - --force "$A/Contents/Helpers/pi-blood"
# El que escucha los vídeos, los pódcast y lo que se dicta, con lo que entiende la voz a su lado: se carga solo al escuchar.
.tools/blood/bin/blood build bloodmarq.habla.main -o "$A/Contents/Helpers/bloodmarq-habla"
sh empaquetado/oido.sh
cp .tools/motor/libbloodmarq-oido.dylib "$A/Contents/Helpers/"
for f in libbloodmarq-oido.dylib bloodmarq-habla; do codesign --sign - --force "$A/Contents/Helpers/$f"; done
# El que lee los PDF, encerrado: es el único que mira por dentro un archivo que puede venir de cualquiera.
.tools/blood/bin/blood build bloodmarq.pdf.main -o "$A/Contents/Helpers/bloodmarq-pdf"
codesign --sign - --force "$A/Contents/Helpers/bloodmarq-pdf"
# El que encierra cada orden de la terminal del asistente, y por el que sale a la red. Es el único que puede dejar la caja del asistente: «runtime» no deja que otro programa se le
# cuele dentro.
.tools/blood/bin/blood build bloodmarq.caja.main -o "$A/Contents/Helpers/bloodmarq-caja"
codesign --sign - --options runtime --force "$A/Contents/Helpers/bloodmarq-caja"
# El que habla con los demás Mac de la persona por la red local.
# Lleva dentro su versión, firmada con él: la clave de este Mac no se le pasa a una más antigua.
V=$(mktemp); printf '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>es.bloodmarq.enlace</string><key>CFBundleVersion</key><string>%s</string></dict></plist>' "$(plutil -extract CFBundleShortVersionString raw empaquetado/Info.plist)" > "$V"
# Blood no deja meter esa ficha al enlazar; `con-ficha.sh` se pone en el lugar de clang y la añade.
FICHA="$V" BLOOD_CC="$PWD/empaquetado/con-ficha.sh" .tools/blood/bin/blood build bloodmarq.enlace.main -o "$A/Contents/Helpers/bloodmarq-enlace"; rm "$V"
# «runtime» cierra la puerta a que otro programa se cuele dentro y lea la clave de este Mac.
codesign --sign "$F" --options runtime --identifier es.bloodmarq.enlace --force "$A/Contents/Helpers/bloodmarq-enlace"
# «Compartir › BloodmarQ». Una extensión va siempre en su caja; con la firma local macOS la admite, y la app la enciende si la persona quiere.
E="$A/Contents/PlugIns/Compartir.appex"; mkdir -p "$E/Contents/MacOS"
.tools/blood/bin/blood build bloodmarq.compartir.main -o "$E/Contents/MacOS/Compartir"
cp apps/bloodmarq-compartir/Info.plist "$E/Contents/"
for k in CFBundleShortVersionString CFBundleVersion; do plutil -replace $k -string "$(plutil -extract $k raw empaquetado/Info.plist)" "$E/Contents/Info.plist"; done
codesign --sign - --force --entitlements apps/bloodmarq-compartir/caja.plist "$E"
# Las licencias de lo que viaja dentro.
cp LICENSE NOTICE.md "$A/Contents/Resources/"
# Las que cita NOTICE.md y las de quien va dentro tienen que estar todas: sin una, no se empaqueta.
for l in $(grep -o 'licencias/[A-Za-z-]*\.[a-z]*' NOTICE.md | sort -u); do [ -s "$l" ] || { echo "Falta $l" >&2; exit 1; }; done
cmp -s .tools/blood/default/THIRD-PARTY-NOTICES.md licencias/Blood-terceros.md || { echo "licencias/Blood-terceros.md no es el del Blood que se usa" >&2; exit 1; }
cp -R licencias "$A/Contents/Resources/licencias"
cp -R .tools/motor/pi-blood.licencias "$A/Contents/Resources/pi-blood"
cp .tools/motor/oido.LICENSE "$A/Contents/Resources/licencias/TinyASR.txt"
# Los sonidos, en un solo sitio: la miniapp de la barra de menús los lee de aquí.
cp -R apps/bloodmarq/sonidos "$A/Contents/Resources/sonidos"
# Lo que ejecuta el modelo, para que funcione en un Mac sin nada: Splash y llama.cpp, en su última versión y comprobados con su suma.
sh empaquetado/piezas.sh ${OMP:+con-omp}
# En Resources y no en Helpers: Splash trae guiones de Python, y macOS exige que todo lo de Helpers sea código firmado.
M="$A/Contents/Resources/motor"; mkdir -p "$M"
for p in splash llama; do cp -R ".tools/motor/$p" "$M/$p"; cp ".tools/motor/$p.version" "$M/"; done
[ -z "$OMP" ] || cp .tools/motor/omp .tools/motor/omp.LICENSE .tools/motor/omp.version "$M/"
# De llama.cpp solo hacen falta el servidor y sus bibliotecas.
find "$M/llama" -type f -perm +111 ! -name 'llama-server' ! -name '*.dylib' -delete
find "$M" -type d -name __pycache__ -prune -exec rm -rf {} +
# La miniapp de la barra de menús: sin icono en el Dock y con vida propia cuando la app está cerrada.
B="$A/Contents/Library/LoginItems/BloodmarQ Barra.app"
mkdir -p "$B/Contents/MacOS" "$B/Contents/Resources"
.tools/blood/bin/blood build bloodmarq.barra.main -o "$B/Contents/MacOS/BloodmarQ Barra"
cp empaquetado/Info.plist "$B/Contents/"
plutil -replace CFBundleIdentifier -string es.bloodmarq.barra "$B/Contents/Info.plist"; plutil -replace CFBundleExecutable -string "BloodmarQ Barra" "$B/Contents/Info.plist"; plutil -replace LSUIElement -bool true "$B/Contents/Info.plist"
# El menú Servicios, ser el navegador del Mac y los permisos de las páginas son cosa de la app, no de la barra. El micrófono sí: es quien dicta.
for k in NSServices NSAppleScriptEnabled OSAScriptingDefinition CFBundleURLTypes CFBundleDocumentTypes NSCameraUsageDescription NSLocationUsageDescription; do plutil -remove $k "$B/Contents/Info.plist"; done
cp empaquetado/BloodmarQ.icns "$B/Contents/Resources/"
# Tiene el micrófono y el permiso de escribir en otros programas: con «runtime», nadie se le cuela dentro para usarlos.
codesign --sign "$F" --options runtime --entitlements empaquetado/permisos-barra.plist --force "$B"
cp empaquetado/Info.plist "$A/Contents/"; cp empaquetado/BloodmarQ.icns empaquetado/BloodmarQ.sdef "$A/Contents/Resources/"
# Cómo se llama en el menú Servicios, en cada idioma.
for x in "es:Guardar en BloodmarQ" "en:Save to BloodmarQ" "zh-Hans:保存到 BloodmarQ"; do
  mkdir -p "$A/Contents/Resources/${x%%:*}.lproj"; printf '"Guardar en BloodmarQ" = "%s";\n' "${x#*:}" > "$A/Contents/Resources/${x%%:*}.lproj/ServicesMenu.strings"
done
# La app lee del Llavero la llave de las contraseñas: con «runtime», ningún otro programa se le puede colar dentro. A cambio hay que decir qué usa.
R="--options runtime --entitlements empaquetado/permisos.plist"
# Para qué pide cada permiso; en español ya lo dice Info.plist.
permisos() { for d in "$A" "$B"; do mkdir -p "$d/Contents/Resources/$1.lproj"; printf '"NSAppleEventsUsageDescription" = "%s";\n"NSLocalNetworkUsageDescription" = "%s";\n"NSCameraUsageDescription" = "%s";\n"NSMicrophoneUsageDescription" = "%s";\n"NSLocationUsageDescription" = "%s";\n' "$2" "$3" "$4" "$6" "$5" > "$d/Contents/Resources/$1.lproj/InfoPlist.strings"; done; }
permisos en "To save the tabs you have open, only when you ask. BloodmarQ reads their titles and addresses, nothing else." "To find your other Macs and keep your library up to date on all of them. Nothing leaves your network." "For the pages you allow in the browser. BloodmarQ uses it for nothing else." "For the pages you allow in the browser. BloodmarQ doesn't keep it." "To dictate, and for the pages you allow. What you say is typed on this Mac: the audio is never saved or sent."
permisos zh-Hans "仅在你要求时用于保存已打开的标签页。BloodmarQ 只读取标题和地址。" "用于查找你的其他 Mac，让每台上的书签库保持最新。任何内容都不会离开你的网络。" "供你在浏览器中允许的网页使用。BloodmarQ 不作其他用途。" "供你在浏览器中允许的网页使用。BloodmarQ 不会保存位置。" "用于听写，以及你允许的网页。语音只在这台 Mac 上转成文字，录音不会保存，也不会外传。"
codesign --sign "$F" --options runtime --entitlements empaquetado/permisos-barra.plist --force "$B"
[ -z "$PUBLICAR" ] || {
  S=empaquetado/salida; L=$(mktemp -d)
  # La ligera: sin el motor, que la app ya instalada le pasa a la nueva.
  mkdir "$L/ligera"; mv "$M" "$L/motor"; codesign --sign "$F" $R --force "$A"; cp -Rc "$A" "$L/ligera/"; mv "$L/motor" "$M"
  empacar "$S/BloodmarQ-actualizacion.tar.gz" -C "$L/ligera" BloodmarQ.app
}
codesign --sign "$F" $R --force "$A"; codesign --verify --deep "$A"
[ -z "$PUBLICAR" ] || {
  mkdir "$L/dmg"; cp -Rc "$A" "$L/dmg/"; ln -s /Applications "$L/dmg/Applications"
  # ULMO comprime una quinta parte más que ULFO; se abre en cualquier macOS desde el 10.15.
  hdiutil create -quiet -ov -fs APFS -format ULMO -volname BloodmarQ -srcfolder "$L/dmg" "$S/BloodmarQ.dmg"
  # La completa va con el nombre que busca la 0.2.0. A una sin motor se lo pondría ella y la firmaría en local: adiós al certificado y a «runtime».
  empacar "$S/BloodmarQ-ligera.tar.gz" -C "$(dirname "$A")" BloodmarQ.app
  # Firmadas con una clave que solo está en el Llavero de quien publica: la app rechaza cualquier otra cosa, aunque venga de GitHub.
  (umask 077; security find-generic-password -s bloodmarq-publicar -w | base64 -d > "$L/clave")
  for x in ligera actualizacion; do
    /usr/bin/openssl dgst -sha256 -sign "$L/clave" -out "$S/BloodmarQ-$x.tar.gz.firma" "$S/BloodmarQ-$x.tar.gz"
    /usr/bin/openssl dgst -sha256 -verify empaquetado/publicar.pub -signature "$S/BloodmarQ-$x.tar.gz.firma" "$S/BloodmarQ-$x.tar.gz"
  done; rm "$L/clave"
  ls -lh "$S"/BloodmarQ*.dmg "$S"/BloodmarQ*.gz
}
du -sh "$A"
