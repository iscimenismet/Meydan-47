#!/bin/sh
# APK üretir. Gerekenler: aapt2 dalvik-exchange zipalign apksigner android-sdk-platform-23, JDK.
# Kullanım (yunus01 kökünden, önce npm run build): IMZA=anahtar.jks PAROLA=... sh android/yap.sh cikti.apk
set -e
kok=$(cd "$(dirname "$0")/.." && pwd); a=$kok/android; cikti=${1:-$kok/dist/Yunus01.apk}
jar=${ANDROID_JAR:-/usr/lib/android-sdk/platforms/android-23/android.jar}
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/assets" "$t/sinif"; cp "$kok/dist/yunus01.html" "$t/assets/index.html"
aapt2 compile --dir "$a/res" -o "$t/res.zip"
aapt2 link -o "$t/ham.apk" -I "$jar" --manifest "$a/AndroidManifest.xml" -A "$t/assets" \
  --min-sdk-version 24 --target-sdk-version 34 --version-code 1 --version-name 1.0 "$t/res.zip"
javac -nowarn --release 8 -cp "$jar" -d "$t/sinif" "$a"/java/tr/meydan47/yunus01/*.java
dalvik-exchange --dex --min-sdk-version=24 --output="$t/classes.dex" "$t/sinif"
(cd "$t" && zip -q ham.apk classes.dex)
zipalign -f -p 4 "$t/ham.apk" "$t/hizali.apk"
apksigner sign --ks "$IMZA" --ks-pass env:PAROLA --out "$cikti" "$t/hizali.apk"
rm -f "$cikti.idsig"
echo "$cikti"
