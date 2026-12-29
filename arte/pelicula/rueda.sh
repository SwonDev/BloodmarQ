#!/bin/bash
# rueda.sh h|45 bloodmarq tomas carpeta: rueda la película en seis trozos a la vez, en ProRes, y deja en la carpeta los trozos y su lista.
# «bloodmarq» es el programa compilado dentro de bloodshot; hay que lanzarlo desde la raíz de bloodshot.
export BLOODMARQ_FORMATO=$1 BLOODMARQ_TOMAS=$3; mkdir -p "$4"; C=(0 480 960 1440 1800 2160 2370); : > "$4/lista.txt"
for i in 0 1 2 3 4 5; do echo "file t$i.mov" >> "$4/lista.txt"; "$2" -o "$4/t$i.mov" --from f${C[$i]} --to f${C[$((i+1))]} --no-audio > "$4/t$i.log" 2>&1 & done; wait
