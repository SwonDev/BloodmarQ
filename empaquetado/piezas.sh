#!/bin/sh
# Trae a .tools/motor la última versión de lo que mueve al asistente: omp, Splash y llama.cpp. Solo se queda lo que cuadra con la suma que publica
# cada proyecto.  Uso: empaquetado/piezas.sh
set -eu
cd "$(dirname "$0")/.."; M=.tools/motor; mkdir -p $M
ultima() { u=$(curl -sIL -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest"); echo "${u##*/}"; }
# pieza repo versión archivo destino
pieza() {
  suma=$(curl -sfL "https://github.com/$1/releases/expanded_assets/$2" | grep -o "/$3\"\|sha256:[0-9a-f]*" | grep -A1 "/$3" | sed -n 's/sha256://p' | head -1)
  [ ${#suma} = 64 ] || { echo "sin suma publicada: $3" >&2; exit 1; }
  curl -sfL --retry 5 -o "$4" "https://github.com/$1/releases/download/$2/$3"
  [ "$(shasum -a 256 "$4" | cut -c1-64)" = "$suma" ] || { echo "la suma no cuadra: $3" >&2; rm -f "$4"; exit 1; }
}
puesta() { [ "$(cat "$M/$1.version" 2>/dev/null)" = "$2" ] && [ -e "$M/$1" ]; }

v=$(ultima can1357/oh-my-pi)
puesta omp "$v" || { pieza can1357/oh-my-pi "$v" omp-darwin-arm64 $M/omp.nuevo; chmod 755 $M/omp.nuevo; $M/omp.nuevo --version >/dev/null; mv $M/omp.nuevo $M/omp; echo "$v" > $M/omp.version; }

[ -s $M/omp.LICENSE ] || curl -sfL -o $M/omp.LICENSE "https://raw.githubusercontent.com/can1357/oh-my-pi/$v/LICENSE"

v=$(ultima incoai/splash)
puesta splash "$v" || { pieza incoai/splash "$v" "splash-$v-arm64-macos26.tar.gz" $M/splash.tgz; rm -rf $M/splash; tar xzf $M/splash.tgz -C $M; mv "$M/splash-$v-arm64-macos26" $M/splash; $M/splash/python/bin/python3 --version >/dev/null; rm $M/splash.tgz; echo "$v" > $M/splash.version; }

e=$(ultima ggml-org/llama.cpp); v=$(curl -sfL "https://github.com/ggml-org/llama.cpp/releases/download/$e/nightly-tag.txt" || echo "$e")
puesta llama "$v" || { pieza ggml-org/llama.cpp "$v" "llama-$v-bin-macos-arm64.tar.gz" $M/llama.tgz; rm -rf $M/llama; tar xzf $M/llama.tgz -C $M; mv "$M/llama-$v" $M/llama; $M/llama/llama-server --version >/dev/null 2>&1; rm $M/llama.tgz; echo "$v" > $M/llama.version; }
head -1 $M/*.version
