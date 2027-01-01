#!/bin/bash
# Testleri koşar, iPhone paketini ve iki APK'yı çıkarır. Depo kökünden:
#   bash .claude/skills/surum-cikar/paketle.sh <cikti_klasoru> [--denet]
# --denet: her görevi oynayan uzun bot taraması (yaklaşık 10 dk).
set -u
C=$(mkdir -p "$1" && cd "$1" && pwd)
export PATH="$PATH:$HOME/araclar/bin"
KOK=$(git rev-parse --show-toplevel); cd "$KOK/Meydan47_Godot" || exit 1
HATA=0
dur() { echo "BAŞARISIZ: $1"; HATA=1; }
temiz() { grep -q "SCRIPT ERROR\|Parse Error" "$1" && dur "$2 (script hatası: $1)"; }

V=$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)
[ "$(grep -c "version/name=\"$V\"" export_presets.cfg)" = 2 ] || dur "export_presets.cfg sürümü $V ile aynı değil"
grep -q "^SÜRÜM $V" <(sed 's/^\xef\xbb\xbf//' BENI_OKU.txt) || dur "BENI_OKU.txt içinde SÜRÜM $V yok"
echo "SÜRÜM $V"

godot --headless --import >"$C/import.log" 2>&1; temiz "$C/import.log" import
for t in gorevler kayit; do
	timeout 900 godot --headless --audio-driver Dummy -s ../test/$t.gd >"$C/$t.log" 2>&1 || dur "$t testi bitmedi"
	temiz "$C/$t.log" $t; grep "^GOREVLER:\|^KAYIT TESTİ" "$C/$t.log"
done
grep -q "^GOREVLER:.* 0 bulgu" "$C/gorevler.log" || dur "görev taramasında bulgu var"
grep -q "^KAYIT TESTİ:.* 0 hata" "$C/kayit.log" || dur "kayıt testinde hata var"
if [ "${2:-}" = --denet ]; then
	for i in 0 1 2; do godot --headless --audio-driver Dummy -s ../test/denet.gd -- $i/3 >"$C/denet$i.log" 2>&1 & done
	wait
	for i in 0 1 2; do temiz "$C/denet$i.log" denet; done
	echo "Botun oynayıp kaybettiği görevler (elle bak):"; grep -h "^SON.* oyna ok=false" "$C"/denet?.log
fi
[ $HATA = 0 ] || { echo "Testler geçmeden paket çıkarılmaz."; exit 1; }

mkdir -p ../cikti/web_acik
godot --headless --export-release "WebAcik" ../cikti/web_acik/index.html >"$C/web.log" 2>&1 || dur "web dışa aktarımı"
cp ../cikti/web_acik/index.pck ../web_iphone/oyun.bin
sed -i "s/PAKET = [0-9]*/PAKET = $(stat -c %s ../web_iphone/oyun.bin)/" ../web_iphone/index.html
if ! gzip -dc ../web_iphone/motor.bin 2>/dev/null | cmp -s - ../cikti/web_acik/index.wasm; then
	gzip -9nc ../cikti/web_acik/index.wasm > ../web_iphone/motor.bin
	sed -i "s/MOTOR = [0-9]*/MOTOR = $(stat -c %s ../cikti/web_acik/index.wasm)/" ../web_iphone/index.html
	cp ../cikti/web_acik/index.js ../cikti/web_acik/index.audio*.js ../web_iphone/
	echo "Motor değişti: motor.bin ve js dosyaları yenilendi."
fi
godot --headless --export-debug "AndroidAcik" "$C/Meydan47_$V.apk" >"$C/apk_acik.log" 2>&1 || dur "APK (açık)"
godot --headless --export-debug "Android" "$C/Meydan47_${V}_normal.apk" >"$C/apk.log" 2>&1 || dur "APK (normal)"
ls -l "$C"/*.apk
[ $HATA = 0 ] && echo "PAKET HAZIR: $C" || exit 1
