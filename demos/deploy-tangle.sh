#!/usr/bin/env bash
# Deployt die Tangle-Apps für die Folien zu Reliabilität/Validität auf den Shiny-Server
# (ssh-Alias "appserver"):
#   https://shiny-appserver.org/tangle/kovarianz/
#   https://shiny-appserver.org/tangle/pearson/
#   https://shiny-appserver.org/tangle/varianz/
#   https://shiny-appserver.org/tangle/standardabweichung/
# Gemeinsame Module (formeln.py, korrelation.py) liegen eine Ebene über den App-Ordnern,
# weil die app.py-Dateien sie über sys.path.insert(parent.parent) importieren.
set -euo pipefail
cd "$(dirname "$0")"

APPS=(kovarianz pearson varianz standardabweichung)
MODULES=(formeln.py korrelation.py)

ssh appserver 'rm -rf /tmp/tangle_deploy && mkdir -p /tmp/tangle_deploy/tangle'
scp "${MODULES[@]/#/tangle-shiny/apps/}" appserver:/tmp/tangle_deploy/tangle/
for app in "${APPS[@]}"; do
  scp -r "tangle-shiny/apps/$app" appserver:/tmp/tangle_deploy/tangle/
done

ssh appserver 'set -e
  sudo cp /tmp/tangle_deploy/tangle/*.py /srv/shiny-server/tangle/
  for app in kovarianz pearson varianz standardabweichung; do
    sudo mkdir -p /srv/shiny-server/tangle/$app
    sudo cp -r /tmp/tangle_deploy/tangle/$app/. /srv/shiny-server/tangle/$app/
    sudo touch /srv/shiny-server/tangle/$app/restart.txt
  done
  rm -rf /tmp/tangle_deploy
  ls -l /srv/shiny-server/tangle'
