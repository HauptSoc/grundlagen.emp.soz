#!/usr/bin/env bash
# Deployt die interaktiven Apps für Vorlesung 5 (Skalierung) auf den Shiny-Server
# (ssh-Alias "appserver"):
#   https://www.shiny-appserver.org/tangle/irt-gleichung/
#   https://www.shiny-appserver.org/tangle/irt-kennlinie/
#   https://www.shiny-appserver.org/tangle/irt-schwellen/
#   https://www.shiny-appserver.org/ordinal-distributions/   (URL-Parameter: k, labels, cuts, h)
set -euo pipefail
cd "$(dirname "$0")"

ssh appserver 'rm -rf /tmp/vl5_deploy && mkdir -p /tmp/vl5_deploy/tangle /tmp/vl5_deploy/ordinal-distributions'
scp -r tangle-shiny/apps/irt_formeln.py tangle-shiny/apps/irt-gleichung \
  tangle-shiny/apps/irt-kennlinie tangle-shiny/apps/irt-schwellen appserver:/tmp/vl5_deploy/tangle/
scp ordinal-distributions/app.R appserver:/tmp/vl5_deploy/ordinal-distributions/

ssh appserver 'set -e
  sudo cp -r /tmp/vl5_deploy/tangle/* /srv/shiny-server/tangle/
  for app in irt-gleichung irt-kennlinie irt-schwellen; do
    sudo touch /srv/shiny-server/tangle/$app/restart.txt
  done
  sudo cp /tmp/vl5_deploy/ordinal-distributions/app.R /srv/shiny-server/ordinal-distributions/app.R
  sudo touch /srv/shiny-server/ordinal-distributions/restart.txt
  rm -rf /tmp/vl5_deploy
  ls -l /srv/shiny-server/tangle /srv/shiny-server/ordinal-distributions'
