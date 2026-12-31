#!/bin/sh
# Dice en unos segundos qué piezas de las que lleva la app tienen versión nueva. No descarga ni cambia nada.  Uso: herramientas/al_dia.sh
# Se mira antes de cada versión. Sale con 1 si hay algo que subir y con 2 si alguna no se ha podido mirar.
set -eu
cd "$(dirname "$0")/.."; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; L=empaquetado/piezas.lock
trae() { curl -sfL --max-time 15 --retry 2 "$1"; }
ultima() { u=$(curl -sfIL --max-time 15 --retry 2 -o /dev/null -w '%{url_effective}' "https://github.com/$1/releases/latest") || return 0; case $u in */tag/*) echo "${u##*/}" ;; esac; }
# El último cambio de una carpeta, visto desde una revisión o una rama: si es el mismo, no hay nada nuevo en ella.
cambio() { trae "https://github.com/$1/commits/$2/$3.atom" | sed -n 's/.*Commit\/\([0-9a-f]\{40\}\).*/\1/p' | head -1; }
puesta() { awk -v p="$1" '$1==p{print $3}' $L; }
# mira <orden> <nombre> <la nuestra> <la última> <qué se hace para subirla>
mira() {
  if [ -z "$3" ] || [ -z "$4" ]; then e=2 t="no se ha podido mirar"; elif [ "$3" = "$4" ]; then e=0 t="al día"; else e=1 t="hay $4 → $5"; fi
  printf '%-12s %-14s %s\n' "$2" "$3" "$t" > "$T/$1"; echo $e > "$T/$1.e"
}
corta() { echo "$1" | cut -c1-10; }

{ v=$(ultima anomalyco/blood); mira 1 Blood "$(sed -n 's/.*toolchain: "\(.*\)".*/\1/p' workspace.blood)" "${v#v}" "workspace.blood y la suma del instalador en herramientas/preparar.sh"; } &
{ r=$(sed -n 's/^R=\([0-9a-f]*\).*/\1/p' empaquetado/arnes.sh)
  n=$(git ls-remote --tags https://github.com/arhen/pi-blood 2>/dev/null | sed 's/\^{}$//' || true); u=$(ultima arhen/pi-blood)
  s=$(echo "$n" | awk -v t="refs/tags/$u" '$2==t{x=$1} END{print x}'); m=$(echo "$n" | awk -v r="$r" '$1==r{sub("refs/tags/","",$2); print $2}' | tail -1)
  mira 2 pi-blood "${m:-$(corta "$r")}" "$([ -z "$s" ] || echo "$u")" "R en empaquetado/arnes.sh, repasando su parche"; } &
{ mira 3 omp "$(puesta omp)" "$(ultima can1357/oh-my-pi)" "empaquetado/piezas.sh actualizar"; } &
{ mira 4 Splash "$(puesta splash)" "$(ultima incoai/splash)" "empaquetado/piezas.sh actualizar"; } &
# La estable de llama.cpp apunta a la compilación que le corresponde.
{ e=$(ultima ggml-org/llama.cpp); v=; [ -z "$e" ] || v=$(trae "https://github.com/ggml-org/llama.cpp/releases/download/$e/nightly-tag.txt" || true); mira 5 llama.cpp "$(puesta llama)" "$v" "empaquetado/piezas.sh actualizar"; } &
{ mira 6 Tor "$(puesta tor)" "$(trae https://dist.torproject.org/torbrowser/ | sed -n 's/.*href="\([0-9][0-9.]*\)\/".*/\1/p' | sort -V | tail -1)" "empaquetado/piezas.sh actualizar"; } &
{ r=$(sed -n 's/^V=\([0-9a-f]\{40\}\).*/\1/p' empaquetado/oido.sh); a=$(cambio dkaraush/tinyasr "$r" src); b=$(cambio dkaraush/tinyasr main src); mira 7 TinyASR "$(corta "$a")" "$(corta "$b")" "V, SUMA y FUENTES en empaquetado/oido.sh"; } &
{ v=$(ultima rafadc/sanguina); mira 8 Sanguina "$(sed -n 's/.*version: "\(.*\)".*/\1/p' pkg/sanguina/package.blood)" "${v#v}" "como dice pkg/sanguina/README.md"; } &
{ r=$(sed -n 's/^BloodmarQ took.*commit \([0-9a-f]*\) of.*/\1/p' pkg/sanguina/README.md); a=$(cambio nathanhoulamy/hyssop "$r" vendor/sanguina); b=$(cambio nathanhoulamy/hyssop main vendor/sanguina); mira 9 Hyssop "$(corta "$a")" "$(corta "$b")" "lo suyo de pkg/sanguina, como dice su README.md"; } &
wait
cat "$T"/[0-9]
sort -n "$T"/*.e | tail -1 | { read -r e; exit "$e"; }
