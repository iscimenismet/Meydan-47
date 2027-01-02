#!/bin/sh
# iPhone sayfasını üretir (depo kökünden değil, her yerden çalışır). *.bin git'e girmez.
set -e
cd "$(dirname "$0")/.."
mkdir -p cikti/web
godot --headless --export-release Web cikti/web/index.html
cp cikti/web/index.js cikti/web/index.audio.worklet.js cikti/web/index.audio.position.worklet.js web_iphone/
cp cikti/web/index.pck web_iphone/oyun.bin
gzip -9nc cikti/web/index.wasm > web_iphone/motor.bin
sed -i "s/MOTOR = [0-9]*/MOTOR = $(wc -c < cikti/web/index.wasm)/; s/PAKET = [0-9]*/PAKET = $(wc -c < web_iphone/oyun.bin)/" web_iphone/index.html
ls -l web_iphone
