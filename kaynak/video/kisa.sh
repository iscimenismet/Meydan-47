#!/bin/sh
# 23 saniyelik kısa kesim: biniş + uzun filmden en güçlü planlar + bitiş kartı. Depo kökünden:
#   sh kaynak/video/kisa.sh <uzun_film_kareleri> <binis_kareleri> <bos_klasor> <TikTok_2.mp3> <cikti.mp4>
U=$1; B=$2; D=$3; M=$4; C=$5; S=Meydan47_Godot/ses/karayel
mkdir -p $D && rm -f $D/*.jpg
python3 - "$U" "$B" "$D" <<'PY'
import os, sys
u, b, d = sys.argv[1:]
n = 0
def koy(klasor, bas, adet):
    global n
    for i in range(bas, bas + adet):
        os.symlink(os.path.abspath("%s/f%05d.jpg" % (klasor, i)), "%s/f%05d.jpg" % (d, n)); n += 1
def plan(a, z): koy(u, round(a * 60), round((z - a) * 60))
koy(b, 0, 260)                 # biniş (müziğin sakin girişi)
plan(5.26, 8.69)               # güçlü giriş: tampondan konvoya
plan(8.69, 10.31)              # tekerlek
plan(10.31, 12.69)             # iki makam
plan(21.09, 23.69)             # tünele giriş
plan(29.75, 31.49)             # yakın geçiş
plan(26.45, 29.40)             # ağır çekim
plan(19.88, 21.09)             # kahraman planı
plan(38.42, 41.12)             # "Konvoyu sen yönet"
print(n, n / 60)
PY
SURE=$(python3 -c "import os;print(len(os.listdir('$D'))/60)")
F="aformat=sample_rates=48000:channel_layouts=stereo"
# Müzik 0,93'ten başlar: güçlü giriş (5,26) biniş biterken gelir.
ffmpeg -v error -y -framerate 60 -i $D/f%05d.jpg -i $M -i $M -stream_loop -1 -i $S/motor.ogg -stream_loop -1 -i $S/yol.ogg -filter_complex "
[1:a]atrim=0.93:21.12,asetpts=PTS-STARTPTS,$F[m1];
[2:a]atrim=5.19:8.6,asetpts=PTS-STARTPTS,$F[m2];
[m1][m2]acrossfade=d=0.03:c1=tri:c2=tri,afade=t=in:d=0.2,afade=t=out:st=21.6:d=1.2,volume=0.92[m];
[3:a]atrim=0:$SURE,$F,volume='0.05*min(1,max(0,(t-3.8)/0.8))*if(lt(t,20.2),1,2.0*max(0,1-(t-20.2)/2.4))':eval=frame,lowpass=f=900[e];
[4:a]atrim=0:20.2,$F,volume='0.04*min(1,max(0,(t-4.2)/0.5))+0.3*exp(-pow((t-15.0)/0.3,2))':eval=frame,afade=t=out:st=19.8:d=0.4[y];
[m][e][y]amix=inputs=3:normalize=0:duration=longest,volume=6.2dB,alimiter=limit=0.89,apad,atrim=0:$SURE[a]" \
	-map 0:v -map "[a]" -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -r 60 -c:a aac -b:a 224k -t $SURE -movflags +faststart $C
