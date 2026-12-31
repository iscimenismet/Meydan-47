#!/bin/sh
# Kareleri ve sesleri birleştirir. Depo kökünden: sh kaynak/video/ses.sh <kare_klasoru> <cikti.mp4>
# Müzik (ses/muzik/vip_giris.ogg) yalnız taslak içindir; yayından önce lisanslı parçayla değiştirilmeli.
K=$1; C=$2; S=Meydan47_Godot/ses; i=1; G=""; F=""; M=""
ekle() {   # dosya saniye ses
	G="$G -i $1"; ms=$(awk "BEGIN{printf \"%d\", $2*1000}")
	F="$F[$i:a]aformat=sample_rates=48000:channel_layouts=stereo,volume=$3,adelay=$ms|$ms[a$i];"; M="$M[a$i]"; i=$((i+1))
}
ekle $S/muzik/vip_giris.ogg 0 0.7
n=1; for t in 0.15 0.6 1.05 1.7 2.15 2.6; do ekle $S/karayel/bot$n.ogg $t 0.9; n=$((n+1)); done
ekle $S/karayel/mentese.ogg 1.9 0.5
ekle $S/karayel/kapanis.ogg 5.22 1.6
ekle $S/karayel/yol.ogg 5.3 0.22
ekle $S/karayel/yol.ogg 14.6 0.12
ekle $S/konusma/09ebedec46.ogg 15.6 1.5
ekle $S/konusma/85e8035141.ogg 18.5 1.5
ekle $S/konusma/d327b0d5a7.ogg 19.6 1.6
ekle $S/efekt/sert_fren.ogg 19.45 0.8
n=1; for t in 19.95 20.25 20.55 20.8 21.05 21.25; do ekle $S/efekt/silah_tufek_$n.ogg $t 0.7; n=$((n % 3 + 1)); done
ekle $S/efekt/patlama_1.ogg 21.0 0.6
ekle $S/konusma/18f5b5e0ea.ogg 21.5 1.5
ffmpeg -v error -y -framerate 30 -i $K/f%05d.jpg $G -filter_complex "$F${M}amix=inputs=$((i-1)):normalize=0,alimiter=limit=0.89,atrim=0:24[a]" \
	-map 0:v -map "[a]" -c:v libx264 -preset slow -crf 19 -pix_fmt yuv420p -c:a aac -b:a 192k -t 24 -movflags +faststart $C
