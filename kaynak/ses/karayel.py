"""Karayel ses paketinden (WAV) oyunda kullanılanları OGG'ye çevirir: karayel.py <paketteki Karayel klasörü>
Çıktı Meydan47_Godot/ses/karayel/. Dizin adı önek olur: Diyalog/x.wav -> d_x.ogg, Telsiz/r_x.wav -> r_x.ogg."""
import pathlib, subprocess, sys

kaynak = pathlib.Path(sys.argv[1])
hedef = pathlib.Path(__file__).resolve().parents[2] / "Meydan47_Godot/ses/karayel"
hedef.mkdir(parents=True, exist_ok=True)

SEC = {"d_" + a: "Diyalog/" + a for a in ["komutan_02", "komutan_03", "komutan_04", "komutan_09", "personel_01", "personel_02",
                                       "personel_04", "personel_05", "personel_07", "personel_10"]}
SEC.update({"r_" + a: "Telsiz/r_" + a for a in ["komutan_01", "komutan_03", "komutan_04", "komutan_05", "komutan_06", "komutan_07",
                                              "komutan_08", "komutan_11", "komutan_12", "merkez_01", "merkez_02", "merkez_04",
                                              "merkez_06", "personel_03", "personel_06", "personel_10", "personel_11"]})
SEC.update({a: "Ortam/" + a for a in ["dag", "motor", "yol"]})
SEC.update({a: "Efekt/" + a for a in ["konvoy", "fren", "kilit", "mentese", "kapanis", "basamak", "inis", "ekipman",
                                    "seri", "tek", "uzak", "tus", "bip"]})
SEC.update({"bot%d" % i: "Adim/bot%d" % i for i in range(1, 7)})
for ad, yol in SEC.items():
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(kaynak / (yol + ".wav")), "-ac", "1", "-ar", "32000",
                    "-c:a", "libvorbis", "-q:a", "3", str(hedef / (ad + ".ogg"))], check=True)
print(len(SEC), "dosya")
