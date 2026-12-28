#!/bin/bash
# Yangın dengesi: bash test/yangin.sh hic,tek,iyi TEKRAR grup...   (grup: 90,91 gibi görev numaraları)
# ADIM=240 bash test/yangin.sh ... : yavaş tepki veren oyuncu
T=$(cd "$(dirname "$0")" && pwd); C=$(mktemp -d); cd "$T/../Meydan47_Godot" || exit 1; y=$1; k=$2; shift 2; n=0
for x in "$@"; do timeout 75 godot --headless --audio-driver Dummy -s "$T/yangin.gd" -- $x $y $k > $C/$n.txt 2>&1 & n=$((n+1)); done; wait
grep -hA3 "SCRIPT" $C/*.txt | sort | uniq -c | head -12; grep -h "^Y" $C/*.txt
