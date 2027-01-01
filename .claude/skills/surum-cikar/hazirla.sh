#!/bin/sh
# Sürüm araçlarını boş bir makineye kurar (Godot, dışa aktarım şablonları, Android build-tools).
# Kurulu olanı atlar. Depo kökünden:  sh .claude/skills/surum-cikar/hazirla.sh [imza_yedegi.keystore]
set -e
V=4.7.2
A="$HOME/araclar"
T="$HOME/.local/share/godot/export_templates/$V.stable"
K="$HOME/.local/share/godot/keystores/debug.keystore"
GH="https://github.com/godotengine/godot/releases/download/$V-stable"
mkdir -p "$A/bin" "$T" "$(dirname "$K")"

if ! command -v godot >/dev/null 2>&1 && [ ! -x "$A/bin/godot" ]; then
	curl -fsSL -o "$A/godot.zip" "$GH/Godot_v$V-stable_linux.x86_64.zip"
	unzip -oq "$A/godot.zip" -d "$A" && rm "$A/godot.zip"
	ln -sf "$A/Godot_v$V-stable_linux.x86_64" "$A/bin/godot"
fi

if [ ! -f "$T/android_debug.apk" ] || [ ! -f "$T/web_nothreads_release.zip" ]; then
	curl -fsSL -o "$A/sablon.tpz" "$GH/Godot_v$V-stable_export_templates.tpz"
	unzip -oj -q "$A/sablon.tpz" templates/android_debug.apk templates/android_release.apk templates/web_nothreads_release.zip templates/version.txt -d "$T"
	rm "$A/sablon.tpz"
fi

SDK="$HOME/Android/Sdk"
if [ ! -d "$SDK/build-tools/35.0.0" ]; then
	mkdir -p "$SDK"
	curl -fsSL -o "$A/cmd.zip" https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip
	unzip -oq "$A/cmd.zip" -d "$SDK" && rm "$A/cmd.zip"
	yes | "$SDK/cmdline-tools/bin/sdkmanager" --sdk_root="$SDK" "platform-tools" "build-tools;35.0.0" >/dev/null
fi

# İmza: APK'nın eskisinin üstüne kurulması aynı anahtara bağlı.
if [ -n "$1" ]; then
	cp "$1" "$K"
elif [ ! -f "$K" ]; then
	echo "UYARI: imza yedeği verilmedi, YENİ anahtar üretiliyor. Eski APK silinmeden yenisi kurulamaz."
	keytool -genkeypair -keystore "$K" -storepass android -keypass android -alias androiddebugkey \
		-dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000 >/dev/null 2>&1
fi

E="$HOME/.config/godot/editor_settings-4.7.tres"
if [ ! -f "$E" ]; then
	mkdir -p "$(dirname "$E")"
	JDK=$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")
	printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\nexport/android/debug_keystore = "%s"\nexport/android/debug_keystore_pass = "android"\nexport/android/java_sdk_path = "%s"\nexport/android/android_sdk_path = "%s"\n' "$K" "$JDK" "$SDK" > "$E"
fi
echo "HAZIR. PATH'e ekle: $A/bin"
