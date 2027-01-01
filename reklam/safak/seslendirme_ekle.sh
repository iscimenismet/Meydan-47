#!/bin/sh
# Kendi telsiz kaydını videoya ekler: ./seslendirme_ekle.sh video.mp4 kayit.wav cikis.mp4
# Kayıt en çok 1,4 sn olmalı; 25,75. saniyede başlar, telsiz 27,20'de kapanır.
ffmpeg -y -i "$1" -i "$2" -filter_complex "[1:a]highpass=f=300,lowpass=f=3400,acompressor=threshold=-18dB:ratio=4:makeup=6,atrim=0:1.4,adelay=25750:all=1,aformat=sample_rates=48000:channel_layouts=stereo[s];[0:a][s]amix=inputs=2:duration=first:normalize=0,alimiter=limit=0.89:level=disabled[a]" -map 0:v -map "[a]" -c:v copy -c:a aac -b:a 256k "$3"
