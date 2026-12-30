#!/bin/bash
# Rehace la banda sonora entera. BS = binario bloodsynth (solo hace falta si cambia la partitura o una voz); OBRA = carpeta de trabajo.
set -e; cd "$(dirname "$0")"; export OBRA=${OBRA:-$(mktemp -d)}; mkdir -p "$OBRA" partitura musica
PY="uv run -q --with numpy --with scipy --with soundfile python"
if [ -n "$BS" ]; then python3 partitura.py refuerzo; $PY musica.py mixta "$OBRA/musica.wav"; $PY -c "import sys,soundfile as s;x,r=s.read(sys.argv[1]);s.write(sys.argv[2],x/2,r,subtype='PCM_24')" "$OBRA/musica.wav" musica/musica.flac; fi
$PY -c "import sys,soundfile as s;x,r=s.read(sys.argv[1]);s.write(sys.argv[2],x*2,r,subtype='FLOAT')" musica/musica.flac "$OBRA/musica.wav"
for i in es en zh; do
  $PY efectos.py "$OBRA/efectos-$i.wav" "marcas-$i.json" $i
  $PY mezcla.py "$OBRA/musica.wav" "$OBRA/efectos-$i.wav" "sonido-$i.wav"
  $PY sincronia.py "marcas-$i.json" > "sincronia-$i.txt"; tail -3 "sincronia-$i.txt"
done
