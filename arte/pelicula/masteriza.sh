#!/bin/bash
# masteriza.sh cruda.wav final.wav: a −14 LUFS y con el pico verdadero por debajo de −1,5 dB, para que el AAC no recorte.
G=$(ffmpeg -hide_banner -i "$1" -af ebur128=framelog=quiet -f null - 2>&1 | awk '/I:/{v=$2} END{print -13.7-v}')
ffmpeg -v error -y -i "$1" -af "volume=${G}dB,aresample=192000,alimiter=limit=0.80:attack=3:release=60:level=0,aresample=48000" -c:a pcm_s24le "$2"
ffmpeg -hide_banner -i "$2" -af ebur128=peak=true:framelog=quiet -f null - 2>&1 | grep -E "I:|LRA:|Peak:"
