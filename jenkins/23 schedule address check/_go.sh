#!/bin/bash
# Paleidžia vienos savivaldybės adresų tikrinimą, jei tokio reikia.
# Pabaigus tikrinimą, 22 darbas vėl paleidžia šį darbą, taip po vieną patikrinamos visos.
set -euo pipefail

# JENKINS_URL nustato pats Jenkins, kitus du - darbo „Bindings“ nustatymas
: "${JENKINS_URL:?nenurodytas}" "${JENKINS_API_USER:?nenurodytas}" "${JENKINS_API_TOKEN:?nenurodytas}"

sav_kod=$(psql osm -U osm -v ON_ERROR_STOP=1 -qtA < pick_next.sql)
if [[ -z $sav_kod ]]; then
  echo "Šiandien daugiau tikrinti nereikia"
  exit 0
fi

# Vilniaus adresai imami iš miesto savivaldybės, kitų - iš Registrų centro
if [[ $sav_kod == 13 ]]; then
  kelias="job/20%20update%20vilnius%20address%20source/build"
else
  kelias="job/21%20update%20municipality%20source/buildWithParameters?sav_kod=${sav_kod}"
fi

echo "Paleidžiamas savivaldybės $sav_kod tikrinimas"
# Prisijungimas perduodamas per stdin, kad raktas nesimatytų procesų sąraše
curl -sS --fail -o /dev/null -X POST -K - "${JENKINS_URL%/}/${kelias}" <<< "user = \"${JENKINS_API_USER}:${JENKINS_API_TOKEN}\""

# Bandymas pažymimas tik sėkmingai paleidus darbą
psql osm -U osm -v ON_ERROR_STOP=1 -q -v sav_kod="$sav_kod" < mark_attempt.sql
