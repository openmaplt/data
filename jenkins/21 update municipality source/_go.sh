#!/bin/bash
# Bet kuri klaida turi nutraukti darbą, kad nebūtų paleistas skirtumų skaičiavimas
set -euo pipefail

sav_kodas=$(echo "${1:-}" | awk '{print $1}')
echo Savivaldybės kodas: $sav_kodas
if [[ ! $sav_kodas =~ ^[0-9]+$ ]]; then
  echo "KLAIDA: nenurodytas arba neteisingas savivaldybės kodas" >&2
  exit 1
fi

# atsisiusti <byla> <vietinis failas> <laukiama failo pradžia>
# Neradęs bylos registras grąžina HTML puslapį su HTTP 200, todėl tikrinama failo pradžia
atsisiusti() {
  if ! wget -q "https://www.registrucentras.lt/aduomenys/?byla=$1" -O "$2"; then
    echo "KLAIDA: nepavyko atsisiųsti $1" >&2
    exit 1
  fi
  if [[ $(head -c ${#3} "$2") != "$3" ]]; then
    echo "KLAIDA: $1 turinys ne toks, kokio tikėtasi" >&2
    exit 1
  fi
}

# Pirma atsisiunčiama viskas, tik tada keičiama duomenų bazė
# Bendri duomenys
atsisiusti adr_gyvenamosios_vietoves.csv gyvenvietes.csv 'GYV_KODAS|'
atsisiusti adr_gatves.csv gatves.csv 'GAT_KODAS|'
# Konkrečių savivaldybių duomenys
atsisiusti "adr_stat_${sav_kodas}.csv" adresai.csv 'SAV_KODAS|'
atsisiusti "adr_gra_${sav_kodas}.json" adresai.geojson '{"type":"FeatureCollection"'

# Kol duomenys kraunami, būsena tuščia: nepavykus krovimui, 22 darbas neskaičiuos
psql osm -U osm -v ON_ERROR_STOP=1 -c "truncate table address.status"

psql osm -U osm -v ON_ERROR_STOP=1 < bendri_duomenys.sql
psql osm -U osm -v ON_ERROR_STOP=1 < copy_full.sql

ogr2ogr -f PostgreSQL \
  PG:"dbname=osm user=osm password= host=localhost port=5432" \
  -lco SCHEMA=address \
  -lco GEOMETRY_NAME=geom \
  -lco FID=objectid \
  -lco PRECISION=NO \
  -lco OVERWRITE=YES \
  -t_srs EPSG:4326 \
  -nln addresses \
  adresai.geojson

psql osm -U osm -v ON_ERROR_STOP=1 -v sav_kodas="$sav_kodas" < update_status.sql
