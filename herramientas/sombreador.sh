#!/bin/sh
# Compila los sombreadores de apps/bloodmarq/sangre.blood, puente.blood y vena.blood con las definiciones de `pkg/ui`, como hará la ventana al abrirse.
# Uso: herramientas/sombreador.sh   (necesita en .references/blood las fuentes de Blood de la versión que diga workspace.blood)
set -eu
cd "$(dirname "$0")/.."
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
U=.references/blood/pkg/ui/mac
for f in sangre vena; do
  grep -hv '^#include "' $U/ui_types.metal.inc $U/shaders.metal.inc > "$T/s.metal"
  # Lo que en la app escribe `tintes`: aquí da igual el color, solo hace falta que esté.
  echo 'struct Tinte { float3 fina; float3 media; float3 honda; float3 brillo; float3 hueso; bool claro; float lustre; int cual; }; constant float TOPE_LETRA = .146; static Tinte tinte(device const QuadInst &q) { return Tinte{float3(q.border.x),float3(1),float3(1),float3(1),float3(1),false,1.,0}; }' >> "$T/s.metal"
  awk '/r#"$/{f=1;next} /^"#$/{exit} f' apps/bloodmarq/$f.blood >> "$T/s.metal"
  [ $f = vena ] || awk '/r#"$/{f=1;next} /^"#$/{exit} f' apps/bloodmarq/puente.blood >> "$T/s.metal"
  xcrun metal -c "$T/s.metal" -o "$T/s.air" 2>&1 | grep -E 'error' -A4 && exit 1
done
echo "ok: los sombreadores compilan"
