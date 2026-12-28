#!/bin/bash
# Görev taraması, parçalar yan yana koşar: bash test/tum.sh 0/8 1/8 2/8 3/8
T=$(cd "$(dirname "$0")" && pwd); C=$(mktemp -d); cd "$T/../Meydan47_Godot" || exit 1; n=0
for i in "$@"; do timeout 100 godot --headless --audio-driver Dummy -s "$T/denet.gd" -- $i > $C/$n.txt 2>&1 & n=$((n+1)); done; wait
grep -hA3 "SCRIPT ERROR" $C/*.txt | head -24; grep -hE "SON|BULGU|BITTI" $C/*.txt | cut -c1-190
