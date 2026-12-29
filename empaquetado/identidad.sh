#!/bin/sh
# Hace, una sola vez, el certificado con que se firman todas las versiones, y apunta su huella en empaquetado/firma.huella, que sí va al repositorio.
# Uso: empaquetado/identidad.sh [llavero]     sin decirlo, el Llavero de quien publica
# No lo da Apple ni quita el aviso de la primera vez que se abre la app. Sirve para que macOS sepa que la versión siguiente es la misma app: así se
# conservan sus permisos, y el ayudante de red le puede pasar a la siguiente la clave de este Mac. Si se pierde o cambia, todo eso se pide otra vez:
# guarda una copia (Acceso a Llaveros › BloodmarQ › Exportar).
set -eu
cd "$(dirname "$0")/.."; H=empaquetado/firma.huella
[ ! -e $H ] || { echo "Ya hay uno: $(cat $H)" >&2; exit 1; }
L=${1:-$(security default-keychain | sed 's/^ *"//;s/"$//')}
umask 077; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
printf '[req]\ndistinguished_name=d\nx509_extensions=e\nprompt=no\n[d]\nCN=BloodmarQ\n[e]\nbasicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning\n' > "$T/c"
/usr/bin/openssl req -x509 -newkey rsa:3072 -nodes -keyout "$T/k.pem" -out "$T/c.pem" -days 10950 -config "$T/c" 2>/dev/null
/usr/bin/openssl rand -hex 24 > "$T/p"
/usr/bin/openssl pkcs12 -export -inkey "$T/k.pem" -in "$T/c.pem" -out "$T/i.p12" -passout "file:$T/p" -name BloodmarQ
security import "$T/i.p12" -k "$L" -P "$(cat "$T/p")" -T /usr/bin/codesign >/dev/null
/usr/bin/openssl x509 -in "$T/c.pem" -outform der | shasum | cut -c1-40 | tr a-f A-F > $H; chmod 644 $H
echo "Hecho: $(cat $H). Guarda una copia del certificado con su clave."
