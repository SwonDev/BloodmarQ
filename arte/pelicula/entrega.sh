#!/bin/bash
# entrega.sh lista.txt sonido.wav salida.mp4 [kilobits]: une los trozos con el sonido. Con kilobits, a dos pasadas para la web; sin ellos, en alta calidad.
V="-pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -movflags +faststart -map_metadata -1 -profile:v high"
E="ffmpeg -v error -y -f concat -i $1"
if [ -z "$4" ]; then $E -i "$2" -map 0:v -map 1:a -c:v libx264 -preset medium -crf 14 $V -c:a aac -b:a 320k "$3" </dev/null; exit; fi
P=$(mktemp -t pasada); R="-c:v libx264 -preset slow -b:v ${4}k -maxrate 7500k -bufsize 10000k -passlogfile $P $V"
$E -an $R -pass 1 -f mp4 /dev/null </dev/null && $E -i "$2" -map 0:v -map 1:a $R -pass 2 -c:a aac -b:a 192k "$3" </dev/null; rm -f "$P"*
