#!/bin/sh
# Trae a .tools/motor lo que ejecuta el modelo, Splash y llama.cpp, y con `con-omp` también el arnés omp, en la versión y con la suma que dice empaquetado/piezas.lock.
# Uso: empaquetado/piezas.sh [con-omp]   lo que dice el .lock
#      empaquetado/piezas.sh actualizar  apunta en el .lock lo último de cada proyecto, para revisarlo antes de guardarlo
#      empaquetado/piezas.sh fijar       lleva el .lock a la app, que solo baja lo que diga; lo hacen también los otros dos
set -eu
cd "$(dirname "$0")/.."; M=.tools/motor; L=empaquetado/piezas.lock; mkdir -p $M

fijar() {
  { printf '/// Las piezas que ejecuta la app, con su versión y su suma. Lo escribe `empaquetado/piezas.sh` a partir de piezas.lock.\nnamespace bloodmarq\n\nconst PIEZAS: str = r#"\n'; cat $L; printf '"#\n'; } > apps/bloodmarq/piezas.blood
}
[ "${1:-}" != fijar ] || { fijar; exit; }

if [ "${1:-}" = actualizar ]; then
  ultima() { u=$(curl -sIL -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest"); echo "${u##*/}"; }
  # pieza repo versión archivo
  apunta() {
    suma=$(curl -sfL "https://github.com/$2/releases/expanded_assets/$3" | grep -o "/$4\"\|sha256:[0-9a-f]*" | grep -A1 "/$4" | sed -n 's/sha256://p' | head -1)
    [ ${#suma} = 64 ] || { echo "sin suma publicada: $4" >&2; exit 1; }
    echo "$1 $2 $3 $4 $suma"
  }
  v=$(ultima can1357/oh-my-pi); apunta omp can1357/oh-my-pi "$v" omp-darwin-arm64 > $L.nuevo
  v=$(ultima incoai/splash); apunta splash incoai/splash "$v" "splash-$v-arm64-macos26.tar.gz" >> $L.nuevo
  # La estable de llama.cpp apunta a la compilación que le corresponde.
  e=$(ultima ggml-org/llama.cpp); v=$(curl -sfL "https://github.com/ggml-org/llama.cpp/releases/download/$e/nightly-tag.txt" || echo "$e")
  apunta llama ggml-org/llama.cpp "$v" "llama-$v-bin-macos-arm64.tar.gz" >> $L.nuevo
  # Tor lo publica el Tor Project, con sus sumas al lado. No va en la app: se la baja quien enciende la conexión privada.
  T=https://dist.torproject.org/torbrowser; v=$(curl -sfL $T/ | sed -n 's/.*href="\([0-9][0-9.]*\)\/".*/\1/p' | sort -V | tail -1); a="tor-expert-bundle-macos-aarch64-$v.tar.gz"
  suma=$(curl -sfL "$T/$v/sha256sums-signed-build.txt" | awk -v a="$a" '$2==a{print $1}'); [ ${#suma} = 64 ] || { echo "sin suma publicada: $a" >&2; exit 1; }
  echo "tor torproject.org $v $a $suma" >> $L.nuevo
  mv $L.nuevo $L; fijar; cat $L; exit
fi

fijar
while read -r pieza repo v archivo suma; do
  [ "$pieza" != omp ] || [ "${1:-}" = con-omp ] || continue
  [ "$pieza" != tor ] || continue
  # Lo que ya está vale si se instaló desde un archivo con esta misma suma.
  [ "$(cat "$M/$pieza.suma" 2>/dev/null)" = "$suma" ] && [ -e "$M/$pieza" ] && continue
  rm -f "$M/$pieza.suma"
  T="$M/$pieza.bajando"
  curl -sfL --retry 5 -o "$T" "https://github.com/$repo/releases/download/$v/$archivo"
  [ "$(shasum -a 256 "$T" | cut -c1-64)" = "$suma" ] || { echo "la suma no cuadra: $archivo" >&2; rm -f "$T"; exit 1; }
  rm -rf "${M:?}/$pieza"
  case $pieza in
    omp) chmod 755 "$T"; mv "$T" $M/omp; $M/omp --version >/dev/null; curl -sfL -o $M/omp.LICENSE "https://raw.githubusercontent.com/$repo/$v/LICENSE" ;;
    *) tar xzf "$T" -C $M; rm "$T"
       case $pieza in splash) mv "$M/splash-$v-arm64-macos26" $M/splash ;; llama) mv "$M/llama-$v" $M/llama ;; esac ;;
  esac
  echo "$v" > "$M/$pieza.version"; echo "$suma" > "$M/$pieza.suma"
done < $L
cut -d' ' -f1,3 $L
