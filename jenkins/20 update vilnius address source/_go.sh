#!/bin/bash
# Bet kuri klaida turi nutraukti darbą, kad nebūtų paleistas skirtumų skaičiavimas
set -euo pipefail

python3 download.py

# Kol duomenys kraunami, būsena tuščia: nepavykus krovimui, 22 darbas neskaičiuos
psql osm -U osm -v ON_ERROR_STOP=1 -c "truncate table address.status"

ogr2ogr -f PostgreSQL \
  PG:"dbname=osm user=osm password= host=localhost port=5432" \
  -lco SCHEMA=address \
  -lco GEOMETRY_NAME=geom \
  -lco FID=objectid \
  -lco PRECISION=NO \
  -lco OVERWRITE=YES \
  -nln vilnius_addresses \
  vilnius_addr.ndjson

psql osm -U osm -v ON_ERROR_STOP=1 < 00_prepare_vilnius_source.sql
