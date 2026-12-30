#!/bin/bash
# Bet kuri klaida turi pažymėti darbą kaip nepavykusį
set -euo pipefail

#psql osm -U osm < 00_create_initial_tables.sql

echo Prepare OSM data
psql osm -U osm -v ON_ERROR_STOP=1 < 01_prepare_tables.sql

echo Calculate the difference
psql osm -U osm -v ON_ERROR_STOP=1 < 02_calculate_diff.sql

echo Done