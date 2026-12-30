#!/bin/sh
# Hace, una sola vez, el certificado con que se firman todas las versiones, y apunta su huella en empaquetado/firma.huella, que sí va al repositorio.
# Uso: empaquetado/identidad.sh [llavero] [servicio]
# Va en un llavero suyo, y no en el de quien publica: así firmar no saca ninguna ventana y no hay que dar permiso a nadie sobre las claves de la persona. En el
# suyo solo se guarda la contraseña que lo abre, con el nombre de `servicio`.
# No lo da Apple ni quita el aviso de la primera vez que se abre la app. Sirve para que macOS sepa que la versión siguiente es la misma app: así se
# conservan sus permisos, y el ayudante de red le puede pasar a la siguiente la clave de este Mac. Si se pierde o cambia, todo eso se pide otra vez:
# guarda una copia del llavero y de su contraseña.
set -eu
cd "$(dirname "$0")/.."; H=empaquetado/firma.huella
[ ! -e $H ] || { echo "Ya hay uno: $(cat $H)" >&2; exit 1; }
K=${1:-$HOME/.config/bloodmarq-publicar/publicar.keychain-db}; S=${2:-bloodmarq-certificado}
[ ! -e "$K" ] || { echo "Ya hay un llavero en $K" >&2; exit 1; }
umask 077; mkdir -p "$(dirname "$K")"; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
printf '[req]\ndistinguished_name=d\nx509_extensions=e\nprompt=no\n[d]\nCN=BloodmarQ\n[e]\nbasicConstraints=critical,CA:false\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=critical,codeSigning\n' > "$T/c"
/usr/bin/openssl req -x509 -newkey rsa:3072 -nodes -keyout "$T/k.pem" -out "$T/c.pem" -days 10950 -config "$T/c" 2>/dev/null
/usr/bin/openssl rand -hex 24 > "$T/p"; C=$(/usr/bin/openssl rand -hex 24)
/usr/bin/openssl pkcs12 -export -inkey "$T/k.pem" -in "$T/c.pem" -out "$T/i.p12" -passout "file:$T/p" -name BloodmarQ
# Las órdenes le llegan por la entrada, para que las contraseñas no se vean en la lista de procesos.
security -i >/dev/null <<FIN
create-keychain -p $C "$K"
set-keychain-settings "$K"
unlock-keychain -p $C "$K"
import "$T/i.p12" -k "$K" -P $(cat "$T/p") -T /usr/bin/codesign
set-key-partition-list -S apple-tool:,apple: -s -k $C "$K"
add-generic-password -U -s $S -a BloodmarQ -w $C
FIN
/usr/bin/openssl x509 -in "$T/c.pem" -outform der | shasum | cut -c1-40 | tr a-f A-F > $H
security find-identity "$K" | grep -q "$(cat $H)" || { rm -f $H; echo "No se ha podido guardar el certificado en $K" >&2; exit 1; }
chmod 644 $H
echo "Hecho: $(cat $H). Guarda una copia de $K y de su contraseña."
