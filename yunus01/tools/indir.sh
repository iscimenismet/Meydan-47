#!/bin/sh
# OSM verisini bir kez indirir. Overpass sırası: güney,batı,kuzey,doğu (sınır dışı kavşaklar için ~200 m pay).
set -e
cd "$(dirname "$0")/.."
B="36.9872,35.3108,37.0098,35.3392"
Q="[out:json][timeout:120][bbox:$B];(way[highway];way[building];way[leisure=park];way[landuse~\"grass|recreation_ground|cemetery\"];way[natural=water];way[waterway=river];relation[type=restriction];relation[leisure=park];node[highway~\"traffic_signals|crossing|bus_stop\"];node[natural=tree];);out body;>;out skel qt;"
curl -sS --fail -m 180 -A "yunus01-import/1.0" --data-urlencode "data=$Q" https://overpass.kumi.systems/api/interpreter -o data/adana-osm.json
