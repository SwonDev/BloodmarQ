#!/bin/bash
# prepara.sh entrada.mov|foto.png salida.mov semáforo.png desde duración: deja una toma lista para la película.
# La recorta, la fija a 60 fotogramas y la amplía con Lanczos (hasta 3840 de ancho) para que lo que sale de la ventana no pierda nitidez.
# Repone el semáforo con el de una captura, porque macOS lo cambia por su aviso de «se está grabando». Una foto se convierte en una toma quieta.
W=$(ffprobe -v error -show_entries stream=width -of csv=p=0 "$1"); E=$((W * 2)); [ $E -gt 3840 ] && E=3840
case "$1" in *.png) I=(-loop 1 -framerate 60 -t "$5" -i "$1");; *) I=(-ss "$4" -t "$5" -i "$1");; esac
ffmpeg -v error -y "${I[@]}" -i "$3" -filter_complex "[1]crop=146:52:6:6[l];[0]fps=60[v];[v][l]overlay=6:6:format=auto,scale=$E:-2:flags=lanczos,unsharp=3:3:0.35:3:3:0[o]" \
  -map "[o]" -an -c:v prores_videotoolbox -profile:v lt -color_primaries bt709 -color_trc bt709 -colorspace bt709 "$2" </dev/null
