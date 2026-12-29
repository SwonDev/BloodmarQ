#!/bin/bash
# transparencia.sh color.mov blanco.mov salida.mov: une los dos pases de cortina.blood (la cortina o la gota) en un vídeo con transparencia.
ffmpeg -v error -y -i "$1" -i "$2" -filter_complex "[1]format=gray16le,curves=all='0/0 0.55/1 1/1'[m];[0]format=gbrp16le[c];[c][m]alphamerge,format=yuva444p10le" \
  -c:v prores_ks -profile:v 4444 -alpha_bits 16 -color_primaries bt709 -color_trc bt709 -colorspace bt709 "$3"
