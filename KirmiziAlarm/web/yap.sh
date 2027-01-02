#!/bin/bash
# Web sürümünü web/yayin/ içine kurar. Kullanım: GODOT=/yol/godot bash web/yap.sh
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
rm -rf web/cikti web/yayin; mkdir -p web/cikti web/yayin
"$GODOT" --headless --export-release Web web/cikti/index.html
cp web/cikti/index.js web/cikti/index.audio*.js web/yayin/
cp web/cikti/index.pck web/yayin/oyun.bin
gzip -9 -c web/cikti/index.wasm > web/yayin/motor.bin
sed "s/@MOTOR@/$(stat -c %s web/cikti/index.wasm)/; s/@PAKET@/$(stat -c %s web/cikti/index.pck)/" web/kabuk.html > web/yayin/index.html
ls -l web/yayin
