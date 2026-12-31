#!/bin/sh
# Gece konvoyu: kareler + müzik + çok kısık motor ve lastik. Depo kökünden:
#   sh kaynak/video/gece_ses.sh <kare_klasoru> <TikTok_2.mp3> <cikti.mp4>
K=$1; M=$2; C=$3; S=Meydan47_Godot/ses/karayel
ffmpeg -v error -y -framerate 60 -i $K/f%05d.jpg -i $M -stream_loop -1 -i $S/motor.ogg -stream_loop -1 -i $S/yol.ogg -filter_complex "
[1:a]atrim=0:21.34,afade=t=out:st=21.09:d=0.25,aformat=sample_rates=48000:channel_layouts=stereo,volume=0.92[m];
[2:a]atrim=0:24,aformat=sample_rates=48000:channel_layouts=stereo,volume='0.05*min(1,max(0,(t-1.2)/1.4))*if(lt(t,21.1),1,2.2*max(0,1-(t-21.1)/2.6))':eval=frame,lowpass=f=900[e];
[3:a]atrim=0:21.1,aformat=sample_rates=48000:channel_layouts=stereo,volume='0.05+0.16*exp(-pow((t-16.2)/0.5,2))':eval=frame,afade=t=in:st=1:d=2,afade=t=out:st=20.8:d=0.3[y];
[m][e][y]amix=inputs=3:normalize=0:duration=longest,volume=6.2dB,alimiter=limit=0.89,apad,atrim=0:24[a]" \
	-map 0:v -map "[a]" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -r 60 -c:a aac -b:a 224k -t 24 -movflags +faststart $C
