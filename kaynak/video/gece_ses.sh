#!/bin/sh
# Gece konvoyu: kareler + müzik + çok kısık motor ve lastik. Depo kökünden:
#   sh kaynak/video/gece_ses.sh <kare_klasoru> <TikTok_2.mp3> <cikti.mp4>
# 21,09'a kadar parça olduğu gibi; sonrasında güçlü bölümü (5,19'dan itibaren) yeniden çalar. Hız ve ton aynı.
K=$1; M=$2; C=$3; S=Meydan47_Godot/ses/karayel
F="aformat=sample_rates=48000:channel_layouts=stereo"
ffmpeg -v error -y -framerate 60 -i $K/f%05d.jpg -i $M -i $M -i $M -stream_loop -1 -i $S/motor.ogg -stream_loop -1 -i $S/yol.ogg -filter_complex "
[1:a]atrim=0:21.12,asetpts=PTS-STARTPTS,$F[m1];
[2:a]atrim=5.19:21.09,asetpts=PTS-STARTPTS,$F[m2];
[3:a]atrim=5.19:10.5,asetpts=PTS-STARTPTS,$F[m3];
[m1][m2]acrossfade=d=0.03:c1=tri:c2=tri[m12];
[m12][m3]acrossfade=d=0.03:c1=tri:c2=tri,afade=t=out:st=40.6:d=1.4,volume=0.92[m];
[4:a]atrim=0:42,$F,volume='0.05*min(1,max(0,(t-1.2)/1.4))*if(between(t,21.9,29.7),1.9,1)*if(lt(t,38.4),1,2.0*max(0,1-(t-38.4)/3.2))':eval=frame,lowpass=f=900[e];
[5:a]atrim=0:38.4,$F,volume='0.05+0.16*exp(-pow((t-16.2)/0.5,2))+0.34*exp(-pow((t-30.6)/0.28,2))':eval=frame,afade=t=in:st=1:d=2,afade=t=out:st=38.0:d=0.4[y];
[m][e][y]amix=inputs=3:normalize=0:duration=longest,volume=6.2dB,alimiter=limit=0.89,apad,atrim=0:42[a]" \
	-map 0:v -map "[a]" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -r 60 -c:a aac -b:a 224k -t 42 -movflags +faststart $C
